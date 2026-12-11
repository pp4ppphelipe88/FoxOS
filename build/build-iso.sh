#!/usr/bin/env bash
# FoxOS — build da ISO live (Ubuntu 24.04 LTS, amd64)
# Uso: sudo ./build/build-iso.sh [--dry-run]
#   Versao: env FOXOS_VERSION (ex.: 0.4.1 ou v0.4.1) ou arquivo VERSION.
# Saida: out/foxos-<versao>-amd64.iso
# Requer root (debootstrap/chroot) + rede; demora 20-60 min.
# No GitHub Actions o build roda via .github/workflows/build-iso.yml.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
WORK="$ROOT/build/work"
CHROOT="$ROOT/build/chroot"
VERSION="${FOXOS_VERSION:-$(cat "$ROOT/VERSION" 2>/dev/null || echo 0.4.0)}"
# Normaliza a tag: "v0.4.1" -> "0.4.1", "Beta-0.0.1b" -> "0.0.1b".
# A versao da ISO vem da TAG que disparou o build (workflow), nao do
# arquivo VERSION — foi por isso que a run manual com a tag "0.0.1b"
# imprimiu "FoxOS build v0.0.1b" mesmo com VERSION=0.4.0 no repo.
VERSION="${VERSION#v}"
VERSION="${VERSION#Beta-}"
VERSION="${VERSION#beta-}"
FILE_VERSION="$(cat "$ROOT/VERSION" 2>/dev/null || echo "")"
if [ -n "$FILE_VERSION" ] && [ "$VERSION" != "$FILE_VERSION" ]; then
  echo "AVISO: versao da tag ($VERSION) difere do arquivo VERSION ($FILE_VERSION)."
  echo "A ISO vai sair como $VERSION. Se for release estavel, alinhe o"
  echo "arquivo VERSION no proximo commit (ou use a tag v$FILE_VERSION)."
fi
OUT="$ROOT/out/foxos-${VERSION}-amd64.iso"
CODENAME="noble"
DRY_RUN=0
[ "${1:-}" = "--dry-run" ] && DRY_RUN=1

need() { command -v "$1" >/dev/null 2>&1 || { echo "FALTA: $1 (apt install $1)"; exit 1; }; }

echo "== FoxOS build v$VERSION =="
# grub-mkrescue (pacote grub-common) gera a ISO bootavel (BIOS + UEFI).
# O passo 5 antigo usava xorriso com imagens boot/grub/i386-pc/eltorito.img
# e boot/grub/efi.img que nunca eram criadas — o build falhava ali.
for t in debootstrap mksquashfs xorriso grub-mkrescue mtools; do need "$t"; done
[ "$DRY_RUN" = 1 ] && { echo "[dry-run] dependencias OK; nada foi baixado."; exit 0; }
[ "$(id -u)" = 0 ] || { echo "Rode com sudo."; exit 1; }

mkdir -p "$WORK" "$ROOT/out"

# Monta /proc, /sys e /dev no chroot ANTES do apt install: varios
# postinsts (update-initramfs e outros) precisam deles, e sem isso
# alguns falham dentro do chroot. Desmontados logo apos o passo [2/5],
# antes do squashfs — nada disso pode entrar na ISO.
mount_chroot() {
  mount -t proc proc "$CHROOT/proc" 2>/dev/null || true
  mount --bind /sys "$CHROOT/sys" 2>/dev/null || true
  mount --bind /dev "$CHROOT/dev" 2>/dev/null || true
  mount -t devpts devpts "$CHROOT/dev/pts" 2>/dev/null || true
}
umount_chroot() {
  umount "$CHROOT/dev/pts" 2>/dev/null || true
  umount "$CHROOT/dev" 2>/dev/null || true
  umount "$CHROOT/sys" 2>/dev/null || true
  umount "$CHROOT/proc" 2>/dev/null || true
}
trap umount_chroot EXIT

echo "[1/5] debootstrap $CODENAME ..."
[ -d "$CHROOT" ] || debootstrap --variant=minbase "$CODENAME" "$CHROOT" http://archive.ubuntu.com/ubuntu/

echo "[2/5] pacotes dentro do chroot ..."
# CAUSA RAIZ DA FALHA DE 2026-12-06 (Actions): o debootstrap
# --variant=minbase cria as sources do chroot apenas com o componente
# `main`. O apt update dentro do chroot so buscava noble/main — por
# isso quase tudo deu "Unable to locate package" (waybar, wofi,
# kitty, calamares, flatpak, nvidia-driver-550, etc. estao em
# universe/restricted) e "no installation candidate" (lm-sensors,
# polkit-kde-agent-1, mesa-utils, que so existem fora do main).
# Sem habilitar os componentes, nenhum pacote fora do main instala.
#
# 1) Reescreve as sources do chroot (formato DEB822, padrao do noble)
#    com os 4 componentes, para noble + noble-updates + noble-security.
cat > "$CHROOT/etc/apt/sources.list.d/ubuntu.sources" <<SOURCES
Types: deb
URIs: http://archive.ubuntu.com/ubuntu/
Suites: noble noble-updates noble-security
Components: main restricted universe multiverse
Signed-By: /usr/share/keyrings/ubuntu-archive-keyring.gpg
SOURCES
rm -f "$CHROOT/etc/apt/sources.list"
mount_chroot
chroot "$CHROOT" apt-get update
# 2) PPA Hyprland (cppiber/hyprland): hyprland, hyprlock, hypridle,
#    hyprpaper, hyprpolkitagent e xdg-desktop-portal-hyprland NAO
#    existem no Ubuntu 24.04 (so a partir do 24.10, universe).
#    O PPA e de terceiros (Constantin Piber), com builds para noble.
#    software-properties-common/gnupg ja vao no packages.txt (main).
chroot "$CHROOT" apt-get install -y --no-install-recommends software-properties-common gnupg
if ! chroot "$CHROOT" add-apt-repository -y ppa:cppiber/hyprland; then
  echo "ERRO: nao consegui adicionar o PPA cppiber/hyprland dentro do chroot."
  echo "Sem ele nao ha hyprland no Ubuntu 24.04. Veja docs/ISO-RELEASES.md."
  exit 1
fi
chroot "$CHROOT" apt-get update
# 3) Pacotes do Ubuntu (main/universe/restricted) e do PPA, em passos
#    separados — se o PPA falhar, o log mostra em qual passo e com qual
#    pacote, em vez de misturar tudo num unico erro.
cp "$ROOT/build/packages.txt" "$CHROOT/tmp/packages.txt"
cp "$ROOT/build/packages-ppa.txt" "$CHROOT/tmp/packages-ppa.txt"
# shellcheck disable=SC2046
chroot "$CHROOT" apt-get install -y --no-install-recommends $(grep -v '^#' "$CHROOT/tmp/packages.txt" | grep -v '^$')
# 3b) NVIDIA — passo SEPARADO e DEPOIS dos pacotes do Ubuntu, para o
#     kernel + headers ja estarem configurados e uma falha aqui
#     aparecer com o nome do pacote NVIDIA, nao misturada com o resto.
#     O driver entra como MODULOS PRE-COMPILADOS
#     (linux-modules-nvidia-580-generic), NAO via DKMS: o
#     nvidia-driver-550 de hoje e so transicao para o 580, que depende
#     de nvidia-dkms-580 — e o DKMS compilando dentro do chroot quebrou
#     o build no Actions em 2026-12-06 (exit 100). Ver
#     build/packages-nvidia.txt e docs/ISO-RELEASES.md ("Falha
#     2026-12-06 (2): DKMS da NVIDIA").
cp "$ROOT/build/packages-nvidia.txt" "$CHROOT/tmp/packages-nvidia.txt"
# shellcheck disable=SC2046
chroot "$CHROOT" apt-get install -y --no-install-recommends $(grep -v '^#' "$CHROOT/tmp/packages-nvidia.txt" | grep -v '^$')
# shellcheck disable=SC2046
chroot "$CHROOT" apt-get install -y --no-install-recommends $(grep -v '^#' "$CHROOT/tmp/packages-ppa.txt" | grep -v '^$')
chroot "$CHROOT" apt-get clean
# 4) Verificacao: os PACOTES-chave tem que estar instalados no chroot.
#    CAUSA RAIZ DA FALHA DE 2026-12-06 (4) — a correcao anterior (3)
#    NAO resolveu porque o problema nunca foi o nome do binario, e sim
#    o MECANISMO da checagem: ela fazia
#        chroot "$CHROOT" command -v "$bin"
#    mas `command` e um builtin do shell — NAO existe como binario em
#    /usr/bin nem /bin. O chroot nao consegue executa-lo e falha sempre
#    com exit 127 ("failed to run command 'command': No such file or
#    directory"), para QUALQUER pacote. Reproduzido em 2026-12-06:
#        $ chroot / command -v ls   -> exit 127
#        $ chroot / /bin/sh -c 'command -v ls'  -> /usr/bin/ls, exit 0
#    Por isso a run 47709482017 mostra "Setting up hyprland
#    (0.57.2-1ppa3) ..." e, logo depois, "ERRO: binario 'Hyprland'
#    (pacote 'hyprland') nao encontrado no chroot." — o pacote estava
#    instalado; quem falhou foi a checagem.
#    Sobre o caminho real do binario: o pacote Hyprland instala
#    /usr/bin/Hyprland (H maiusculo; a lista de arquivos do pacote
#    Debian confirma /usr/bin/Hyprland, e o Debian ainda empacota um
#    /usr/bin/hyprland minusculo como wrapper). O PPA cppiber compila
#    do mesmo fonte upstream, entao o binario e `Hyprland` — mas a
#    checagem abaixo aceita os dois casos, para nao depender disso.
#    Nova regra: a FONTE DE VERDADE e o status do pacote (dpkg-query,
#    que e um binario de verdade e roda no chroot sem problema) — falha
#    fatal se o pacote nao estiver instalado. O binario e verificado
#    pelo HOST (test -x no caminho real dentro do chroot), sem executar
#    nada dentro dele; se nao for achado, vira AVISO com a lista de
#    arquivos do pacote (dpkg -L) no log — e NAO falha o build.
#    Justificativa: as duas ultimas falhas do build (3) e (4) foram
#    falsos negativos da propria checagem de binario, enquanto o
#    status do dpkg nunca mentiu. Uma ausencia real de binario
#    continua visivel no log pela lista de arquivos.
verify_pkg() {
  local pkg="$1" bin="${2:-$1}"
  chroot "$CHROOT" dpkg-query -W -f='${Status}' "$pkg" 2>/dev/null | grep -q "install ok installed" \
    || { echo "ERRO: pacote '$pkg' nao foi instalado no chroot."; exit 1; }
  local found=""
  local cand
  for cand in "$CHROOT/usr/bin/$bin" "$CHROOT/bin/$bin" \
              "$CHROOT/usr/bin/${bin,}" "$CHROOT/bin/${bin,}"; do
    if [ -x "$cand" ]; then found="$cand"; break; fi
  done
  if [ -n "$found" ]; then
    echo "OK: $pkg -> $found"
  else
    echo "AVISO: binario '$bin' (pacote '$pkg') nao encontrado em /usr/bin no chroot."
    echo "AVISO: arquivos instalados pelo pacote '$pkg':"
    chroot "$CHROOT" dpkg-query -L "$pkg" 2>/dev/null | sed 's/^/AVISO:   /' || true
    echo "AVISO: seguindo com o build — o status do pacote (dpkg) e a fonte de verdade."
  fi
}
verify_pkg hyprland Hyprland
verify_pkg waybar
verify_pkg wofi
verify_pkg kitty
verify_pkg hyprpaper
verify_pkg hyprlock
verify_pkg hypridle
verify_pkg calamares
verify_pkg flatpak
# Hyprland 0.57 removeu o formato hyprland.conf (hyprlang) — so Lua.
# O FoxOS agora ships desktop/hyprland/hyprland.lua (API hl.*) junto com
# o .conf legado; o build copia os dois para o skel (passo [3/5]) e o
# 0.57 le o .lua. So avisa a versao instalada, sem falhar o build.
HYPR_VERSION="$(chroot "$CHROOT" dpkg-query -W -f='${Version}' hyprland 2>/dev/null || echo "?")"
echo "INFO: Hyprland $HYPR_VERSION no chroot — config Lua em desktop/hyprland/hyprland.lua."
# NVIDIA: o modulo pre-compilado tem que existir e NENHUM DKMS da
# NVIDIA pode ter sido instalado — e o que quebrou o build de 2026-12-06.
find "$CHROOT/lib/modules" -name 'nvidia.ko*' -print -quit | grep -q . \
  || { echo "ERRO: modulo pre-compilado nvidia.ko nao encontrado no chroot."; exit 1; }
[ ! -d "$CHROOT/var/lib/dkms/nvidia" ] \
  || { echo "ERRO: DKMS da NVIDIA presente no chroot (nao deveria estar)."; exit 1; }
umount_chroot
echo "[2/5] pacotes OK (Ubuntu + NVIDIA pre-compilada + PPA Hyprland)."

echo "[3/5] FoxOS: desktop + foxctl ..."
mkdir -p "$CHROOT/etc/skel/.config/hypr" "$CHROOT/etc/skel/.config/waybar" "$CHROOT/usr/local/bin"
cp -r "$ROOT/desktop/hyprland/." "$CHROOT/etc/skel/.config/hypr/"
cp -r "$ROOT/desktop/waybar/." "$CHROOT/etc/skel/.config/waybar/"
cp "$ROOT/desktop/waybar/config.json" "$CHROOT/etc/skel/.config/waybar/config.jsonc"
cp "$ROOT/foxctl/foxctl" "$CHROOT/usr/local/bin/foxctl"
chmod +x "$CHROOT/usr/local/bin/foxctl"
cp -r "$ROOT/hardware/lenovo-loq/udev/"*.rules "$CHROOT/etc/udev/rules.d/" 2>/dev/null || true
cp "$ROOT/hardware/lenovo-loq/modprobe/"*.conf "$CHROOT/etc/modprobe.d/" 2>/dev/null || true
# Instalador Calamares (v0.2) + script de minimizar genie-like
# Fox Store + Centro de Controle + OTA (v0.3)
mkdir -p "$CHROOT/usr/share/foxos/store" "$CHROOT/usr/share/foxos/control-center" "$CHROOT/usr/share/foxos"
cp "$ROOT/store/foxstore" "$CHROOT/usr/local/bin/foxstore"
cp "$ROOT/store/catalog.json" "$ROOT/store/fox-store.py" "$CHROOT/usr/share/foxos/store/"
cp "$ROOT/store/fox-store.desktop" "$CHROOT/usr/share/applications/fox-store.desktop"
cp "$ROOT/control-center/fox-control-center.py" "$CHROOT/usr/share/foxos/control-center/"
cp "$ROOT/control-center/fox-control-center.desktop" "$CHROOT/usr/share/applications/fox-control-center.desktop"
cp "$ROOT/ota/fox-ota" "$CHROOT/usr/local/bin/fox-ota"
cp "$ROOT/VERSION" "$CHROOT/usr/share/foxos/VERSION"
chmod +x "$CHROOT/usr/local/bin/foxstore" "$CHROOT/usr/local/bin/fox-ota"
mkdir -p "$CHROOT/etc/calamares/modules" "$CHROOT/etc/calamares/branding/foxos" "$CHROOT/etc/skel/.config/foxos" "$CHROOT/usr/share/applications" "$CHROOT/etc/skel/Desktop"
cp "$ROOT/installer/calamares/settings.conf" "$CHROOT/etc/calamares/settings.conf"
cp "$ROOT/installer/calamares/branding.desc" "$CHROOT/etc/calamares/branding/foxos/branding.desc"
cp "$ROOT/installer/calamares/modules/"*.conf "$CHROOT/etc/calamares/modules/"
cp "$ROOT/installer/foxos-installer.sh" "$CHROOT/usr/local/bin/foxos-installer"
cp "$ROOT/installer/foxos-installer.desktop" "$CHROOT/usr/share/applications/foxos-installer.desktop"
cp "$ROOT/installer/foxos-installer.desktop" "$CHROOT/etc/skel/Desktop/" 2>/dev/null || true
chmod +x "$CHROOT/usr/local/bin/foxos-installer"
mkdir -p "$CHROOT/etc/skel/.config/nwg-dock-hyprland"
cp "$ROOT/desktop/dock/dock.json" "$CHROOT/etc/skel/.config/nwg-dock-hyprland/dock.json"
cp "$ROOT/desktop/launchpad/launchpad.sh" "$CHROOT/etc/skel/.config/foxos/launchpad.sh"
cp "$ROOT/desktop/scripts/minimize.sh" "$CHROOT/etc/skel/.config/foxos/minimize.sh"
cp "$ROOT/desktop/scripts/terminal.sh" "$CHROOT/usr/local/bin/foxos-terminal"
chmod +x "$CHROOT/etc/skel/.config/foxos/launchpad.sh" "$CHROOT/etc/skel/.config/foxos/minimize.sh" "$CHROOT/usr/local/bin/foxos-terminal"
# Temas + benchmarks + hyprglass (v0.4)
mkdir -p "$CHROOT/usr/share/foxos/desktop/themes" "$CHROOT/usr/share/foxos/desktop/waybar" "$CHROOT/usr/share/foxos/desktop/scripts" "$CHROOT/usr/share/foxos/wallpapers" "$CHROOT/usr/share/foxos/desktop/hyprglass"
cp "$ROOT/desktop/themes/theme-dark.conf" "$ROOT/desktop/themes/theme-light.conf" "$ROOT/desktop/themes/theme-dark.lua" "$ROOT/desktop/themes/theme-light.lua" "$CHROOT/usr/share/foxos/desktop/themes/"
cp "$ROOT/desktop/waybar/style.css" "$ROOT/desktop/waybar/style-light.css" "$CHROOT/usr/share/foxos/desktop/waybar/"
cp "$ROOT/desktop/scripts/install-end4-pc.sh" "$CHROOT/usr/share/foxos/desktop/scripts/install-end4-pc.sh"
cp "$ROOT/desktop/scripts/install-sekaipop.sh" "$CHROOT/usr/share/foxos/desktop/scripts/install-sekaipop.sh"
cp "$ROOT/desktop/scripts/install-archeclipse.sh" "$CHROOT/usr/share/foxos/desktop/scripts/install-archeclipse.sh"
cp "$ROOT/desktop/waybar/style-light.css" "$CHROOT/etc/skel/.config/foxos/style-light.css"
cp "$ROOT/desktop/wallpapers/fox-dark.svg" "$ROOT/desktop/wallpapers/fox-light.svg" "$CHROOT/usr/share/foxos/wallpapers/"
if [ -x "$CHROOT/usr/bin/rsvg-convert" ]; then
  chroot "$CHROOT" rsvg-convert -w 1920 -h 1080 /usr/share/foxos/wallpapers/fox-dark.svg -o /usr/share/foxos/wallpapers/fox-dark.png || true
  chroot "$CHROOT" rsvg-convert -w 1920 -h 1080 /usr/share/foxos/wallpapers/fox-light.svg -o /usr/share/foxos/wallpapers/fox-light.png || true
fi
cp "$ROOT/desktop/hyprland/hyprglass/install-hyprglass.sh" "$ROOT/desktop/hyprland/hyprglass/README.md" "$CHROOT/usr/share/foxos/desktop/hyprglass/"
cp "$ROOT/benchmarks/fox-bench" "$CHROOT/usr/local/bin/fox-bench"
chmod +x "$CHROOT/usr/local/bin/fox-bench" "$CHROOT/usr/share/foxos/desktop/hyprglass/install-hyprglass.sh" "$CHROOT/usr/share/foxos/desktop/scripts/install-end4-pc.sh" "$CHROOT/usr/share/foxos/desktop/scripts/install-sekaipop.sh" "$CHROOT/usr/share/foxos/desktop/scripts/install-archeclipse.sh"
cp "$ROOT/desktop/hyprland/hyprland.conf" "$CHROOT/etc/skel/.config/hypr/hyprland.conf"
cp "$ROOT/desktop/hyprland/hyprland.lua" "$CHROOT/etc/skel/.config/hypr/hyprland.lua"
mkdir -p "$CHROOT/etc/skel/.config/foxos"
cp "$ROOT/desktop/themes/theme-dark.lua" "$CHROOT/etc/skel/.config/foxos/theme.lua"
cp "$ROOT/desktop/themes/theme-dark.conf" "$CHROOT/etc/skel/.config/foxos/theme.conf"
echo "dark" > "$CHROOT/etc/skel/.config/foxos/theme"
echo "macos" > "$CHROOT/etc/skel/.config/foxos/ui"
WALL_DEF="/usr/share/foxos/wallpapers/fox-dark.svg"
[ -f "$CHROOT/usr/share/foxos/wallpapers/fox-dark.png" ] && WALL_DEF="/usr/share/foxos/wallpapers/fox-dark.png"
cat > "$CHROOT/etc/skel/.config/hypr/hyprpaper.conf" <<HYPRPAPER
splash = false
wallpaper {
    monitor =
    path = $WALL_DEF
    fit_mode = cover
}
HYPRPAPER
cp "$ROOT/hardware/lenovo-loq/ryzen.md" "$CHROOT/usr/share/foxos/ryzen.md" 2>/dev/null || true
# Dock nwg-dock-hyprland: NAO existe pacote no Ubuntu 24.04 (so
# Arch/openSUSE; o upstream instala compilando do fonte: Go + gtk3 +
# gtk-layer-shell). Compila no HOST (precisa de `go`) e copia so o
# binario para o chroot — o toolchain Go nao entra na ISO.
# Sem Go (ou se o build falhar), o dock fica ausente e o build
# CONTINUA com aviso: Waybar + wofi continuam funcionando, e o
# exec-once do dock no hyprland.conf apenas nao encontra o binario.
# No GitHub Actions o workflow instala golang-go no runner antes.
if command -v go >/dev/null 2>&1; then
  if [ ! -x "$WORK/nwg-dock-hyprland/bin/nwg-dock-hyprland" ]; then
    echo "[3/5] dock: compilando nwg-dock-hyprland do fonte ..."
    rm -rf "$WORK/nwg-dock-hyprland"
    git clone --depth 1 https://github.com/nwg-piotr/nwg-dock-hyprland.git "$WORK/nwg-dock-hyprland" \
      && (cd "$WORK/nwg-dock-hyprland" && GOTOOLCHAIN=auto make get && GOTOOLCHAIN=auto make build) \
      || echo "AVISO: build do nwg-dock-hyprland falhou — ISO sem dock."
  fi
  if [ -x "$WORK/nwg-dock-hyprland/bin/nwg-dock-hyprland" ]; then
    cp "$WORK/nwg-dock-hyprland/bin/nwg-dock-hyprland" "$CHROOT/usr/local/bin/nwg-dock-hyprland"
    chmod +x "$CHROOT/usr/local/bin/nwg-dock-hyprland"
    mkdir -p "$CHROOT/usr/share/nwg-dock-hyprland"
    cp -r "$WORK/nwg-dock-hyprland/images" "$CHROOT/usr/share/nwg-dock-hyprland/" 2>/dev/null || true
    cp "$WORK/nwg-dock-hyprland/config/"* "$CHROOT/usr/share/nwg-dock-hyprland/" 2>/dev/null || true
    echo "[3/5] dock: nwg-dock-hyprland instalado no chroot."
  fi
else
  echo "AVISO: 'go' nao encontrado no host — ISO sem o dock nwg-dock-hyprland."
  echo "Instale golang-go e rode o build de novo, ou instale o dock depois (ver desktop/dock/README.md)."
fi
echo "[3/5] live: usuario ubuntu + autologin tty1 + Hyprland ..."
# FALHA 2026-12-11: a ISO bootava, o casper achava /casper e o boot
# chegava ao fim, mas parava no prompt "ubuntu login:" do tty1, sem
# desktop nenhum. Causa: nunca houve gerenciador de login
# (greetd/sddm/lightdm/gdm) nem autologin no build — o Hyprland so
# existia como binario + config, nada o iniciava.
# Correcao (sem DM, para nao puxar um stack grafico inteiro so para
# o live): usuario live `ubuntu` criado ja no chroot (o casper tambem
# o criaria no boot, mas assim a home ja nasce com a config do
# FoxOS), autologin no tty1 via getty e Hyprland subindo do
# .bash_profile quando o login e no tty1 (sem `exec`: se o Hyprland
# cair, o usuario fica no shell e pode ver o erro / rodar de novo).
# O instalador Calamares so roda com sessao grafica — sem isso ele
# nunca apareceria.
# WLR_RENDERER_ALLOW_SOFTWARE=1: permite o fallback para render por
# software (llvmpipe) em VM sem GPU (VirtualBox); com GPU real o
# Hyprland continua usando o renderer de hardware.
LIVE_GROUPS=""
for g in sudo audio video plugdev netdev; do
  if chroot "$CHROOT" getent group "$g" >/dev/null 2>&1; then
    LIVE_GROUPS="${LIVE_GROUPS:+$LIVE_GROUPS,}$g"
  fi
done
if ! chroot "$CHROOT" id -u ubuntu >/dev/null 2>&1; then
  if [ -n "$LIVE_GROUPS" ]; then
    chroot "$CHROOT" useradd -m -s /bin/bash -G "$LIVE_GROUPS" ubuntu
  else
    chroot "$CHROOT" useradd -m -s /bin/bash ubuntu
  fi
fi
chroot "$CHROOT" passwd -d ubuntu
cp -r "$CHROOT/etc/skel/." "$CHROOT/home/ubuntu/"
mkdir -p "$CHROOT/etc/systemd/system/getty@tty1.service.d"
# Autologin apenas no live (boot=casper no cmdline); no sistema instalado pede login normal.
cat > "$CHROOT/etc/systemd/system/getty@tty1.service.d/autologin.conf" <<'AUTOLOGIN'
[Service]
ExecStart=
ExecStart=-/bin/sh -c 'if grep -qw boot=casper /proc/cmdline; then exec /sbin/agetty --autologin ubuntu --noclear %I $TERM; else exec /sbin/agetty --noclear %I $TERM; fi'
AUTOLOGIN
cat > "$CHROOT/home/ubuntu/.bash_profile" <<'PROFILE'
# FoxOS live: sobe o Hyprland ao logar no tty1.
# start-hyprland e o launcher oficial (evita o aviso "started
# without start-hyprland").
export WLR_RENDERER_ALLOW_SOFTWARE=1
if command -v systemd-detect-virt >/dev/null 2>&1 && systemd-detect-virt -q 2>/dev/null; then
  export LIBGL_ALWAYS_SOFTWARE=1
fi
if [ -z "$WAYLAND_DISPLAY" ] && [ "${XDG_VTNR:-0}" = 1 ]; then
  start-hyprland
fi
PROFILE
chroot "$CHROOT" chown -R ubuntu:ubuntu /home/ubuntu
echo 'foxos' > "$CHROOT/etc/hostname"

rm -f "$CHROOT/tmp/packages.txt" "$CHROOT/tmp/packages-nvidia.txt" "$CHROOT/tmp/packages-ppa.txt"
echo "[4/5] squashfs ..."
mksquashfs "$CHROOT" "$WORK/filesystem.squashfs" -comp xz -noappend

echo "[5/5] ISO (grub-mkrescue: BIOS + UEFI) ..."
# FALHA 2026-12-07 (6) — boot em loop no LOQ via Ventoy (ver
# docs/ISO-RELEASES.md): a ISO bootava o kernel, mas o casper
# (initramfs) entrava em loop infinito tentando montar cada particao
# em /cdrom e nunca achava o live filesystem:
#   mount: mounting /dev/nvme0n1p3 on /cdrom failed: No such device
#   mount: mounting /dev/sda1 on /cdrom failed: No such device
#   stdin: Invalid argument
# CAUSA RAIZ: o squashfs estava em /live/filesystem.squashfs e o
# grub.cfg passava so `boot=casper`, sem live-media-path. Mas o casper
# 1.498 (noble) procura o live filesystem SEMPRE em
# $LIVE_MEDIA_PATH/*.squashfs, e o default e LIVE_MEDIA_PATH=casper
# (scripts/casper, linha 8: `LIVE_MEDIA_PATH=casper`; a funcao
# is_casper_path() so aceita `$path/casper/*.squashfs`). A ISO nao
# tinha diretorio /casper nenhum, entao is_casper_path() era falso
# para TODOS os dispositivos, find_livefs() nunca retornava e o
# mountroot() repetia a varredura 60x (o bloco da foto).
# O Ventoy agrava de dois jeitos: (1) ele reconhece ISOs Ubuntu pelo
# layout /casper (kernel em /casper/vmlinuz) e injeta o caminho da ISO
# (iso-scan/filename) para elas — com /live ele nao reconhece o tipo e
# cai no boot generico via grub.cfg, sem apontar para a ISO; (2) a ISO
# fica na particao exFAT do pendrive Ventoy, e o exFAT NAO esta na
# lista de filesystems que o casper aceita (is_supported_fs():
# ext2/3/4, xfs, jfs, reiserfs, vfat, ntfs, iso9660, btrfs, udf) — ou
# seja, mesmo a varredura nao enxerga a particao onde a ISO esta.
# CORRECAO (um unico mecanismo): adotar o layout padrao do Ubuntu
# live — tudo em /casper (squashfs + vmlinuz + initrd). Isso tambem
# alinha o build com o instalador: o Calamares ja esperava
# /cdrom/casper/filesystem.squashfs (installer/calamares/modules/
# unpackfs.conf) — so o build usava /live. Nao e preciso
# live-media-path nem iso-scan/filename: com /casper o Ventoy injeta
# o caminho da ISO sozinho, e num pendrive gravado em DD o casper
# acha /casper direto no dispositivo iso9660.
mkdir -p "$WORK/iso/casper" "$WORK/iso/boot/grub"
cp "$WORK/filesystem.squashfs" "$WORK/iso/casper/filesystem.squashfs"
VMLINUZ="$(ls -1v "$CHROOT"/boot/vmlinuz-* | tail -1)"
INITRD="$(ls -1v "$CHROOT"/boot/initrd.img-* | tail -1)"
cp "$VMLINUZ" "$WORK/iso/casper/vmlinuz"
cp "$INITRD" "$WORK/iso/casper/initrd"
cat > "$WORK/iso/boot/grub/grub.cfg" <<GRUB
set timeout=5
menuentry "FoxOS $VERSION Live" {
  linux /casper/vmlinuz boot=casper quiet splash ---
  initrd /casper/initrd
}
GRUB
grub-mkrescue -o "$OUT" "$WORK/iso" -- -volid "FoxOS-${VERSION}"

echo "OK: $OUT"
ls -lh "$OUT"

# FALHA 2026-12-07 (5), run 47820286146: a ISO gerou, mas o passo
# "Checksum + listar artefatos" do workflow morreu com
# "SHA256SUMS: Permission denied" (exit 1). Causa: o build roda com
# sudo, entao out/ e a ISO sao do root; o passo de checksum roda como
# o usuario runner e o redirecionamento `> SHA256SUMS` nao consegue
# criar o arquivo dentro de um diretorio do root. Correcao: devolver
# a propriedade de out/ a quem chamou o sudo (SUDO_USER, ex.: runner
# no GitHub Actions), para que os passos seguintes (checksum, upload,
# size check, release) consigam ler e escrever ali. O workflow tambem
# faz esse chown num passo proprio — defesa em profundidade, caso o
# script em main esteja desatualizado quando a run disparar.
if [ -n "${SUDO_USER:-}" ]; then
  chown -R "$SUDO_USER" "$ROOT/out" || echo "AVISO: nao consegui devolver out/ a $SUDO_USER."
fi
