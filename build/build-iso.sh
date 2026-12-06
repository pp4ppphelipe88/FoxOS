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
VERSION="${VERSION#v}"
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
echo "[1/5] debootstrap $CODENAME ..."
[ -d "$CHROOT" ] || debootstrap --variant=minbase "$CODENAME" "$CHROOT" http://archive.ubuntu.com/ubuntu/

echo "[2/5] pacotes dentro do chroot ..."
cp "$ROOT/build/packages.txt" "$CHROOT/tmp/packages.txt"
chroot "$CHROOT" apt-get update
# shellcheck disable=SC2046
chroot "$CHROOT" apt-get install -y --no-install-recommends $(grep -v '^#' "$CHROOT/tmp/packages.txt" | grep -v '^$')
chroot "$CHROOT" apt-get clean

echo "[3/5] FoxOS: desktop + foxctl ..."
mkdir -p "$CHROOT/etc/skel/.config" "$CHROOT/usr/local/bin"
cp -r "$ROOT/desktop/hyprland" "$CHROOT/etc/skel/.config/hypr"
cp -r "$ROOT/desktop/waybar"  "$CHROOT/etc/skel/.config/waybar"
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
cp "$ROOT/installer/foxos-installer.desktop" "$CHROOT/usr/share/applications/foxos-installer.desktop"
cp "$ROOT/installer/foxos-installer.desktop" "$CHROOT/etc/skel/Desktop/" 2>/dev/null || true
cp "$ROOT/desktop/scripts/minimize.sh" "$CHROOT/etc/skel/.config/foxos/minimize.sh"
chmod +x "$CHROOT/etc/skel/.config/foxos/minimize.sh"
# Temas + benchmarks + hyprglass (v0.4)
mkdir -p "$CHROOT/usr/share/foxos/desktop/themes" "$CHROOT/usr/share/foxos/wallpapers" "$CHROOT/usr/share/foxos/desktop/hyprglass"
cp "$ROOT/desktop/themes/theme-dark.conf" "$ROOT/desktop/themes/theme-light.conf" "$CHROOT/usr/share/foxos/desktop/themes/"
cp "$ROOT/desktop/waybar/style-light.css" "$CHROOT/etc/skel/.config/foxos/style-light.css"
cp "$ROOT/desktop/wallpapers/fox-dark.svg" "$ROOT/desktop/wallpapers/fox-light.svg" "$CHROOT/usr/share/foxos/wallpapers/"
cp "$ROOT/desktop/hyprland/hyprglass/install-hyprglass.sh" "$ROOT/desktop/hyprland/hyprglass/README.md" "$CHROOT/usr/share/foxos/desktop/hyprglass/"
cp "$ROOT/benchmarks/fox-bench" "$CHROOT/usr/local/bin/fox-bench"
chmod +x "$CHROOT/usr/local/bin/fox-bench" "$CHROOT/usr/share/foxos/desktop/hyprglass/install-hyprglass.sh"
cp "$ROOT/desktop/hyprland/hyprland.conf" "$CHROOT/etc/skel/.config/hypr/hyprland.conf"
cp "$ROOT/hardware/lenovo-loq/ryzen.md" "$CHROOT/usr/share/foxos/ryzen.md" 2>/dev/null || true
echo 'foxos' > "$CHROOT/etc/hostname"

echo "[4/5] squashfs ..."
mksquashfs "$CHROOT" "$WORK/filesystem.squashfs" -comp xz -noappend

echo "[5/5] ISO (grub-mkrescue: BIOS + UEFI) ..."
mkdir -p "$WORK/iso/live" "$WORK/iso/boot/grub"
cp "$WORK/filesystem.squashfs" "$WORK/iso/live/filesystem.squashfs"
cp "$CHROOT"/boot/vmlinuz-* "$WORK/iso/live/vmlinuz"
cp "$CHROOT"/boot/initrd.img-* "$WORK/iso/live/initrd"
cat > "$WORK/iso/boot/grub/grub.cfg" <<GRUB
set timeout=5
menuentry "FoxOS $VERSION Live" {
  linux /live/vmlinuz boot=casper quiet splash ---
  initrd /live/initrd
}
GRUB
grub-mkrescue -o "$OUT" "$WORK/iso" -- -volid "FoxOS-${VERSION}"

echo "OK: $OUT"
ls -lh "$OUT"
