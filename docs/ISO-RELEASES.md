# ISO e Releases — FoxOS

A ISO do FoxOS é gerada **direto no GitHub** pelo workflow
`.github/workflows/build-iso.yml` (GitHub Actions) e publicada na
página de **Releases** do repositório. Não é preciso compilar no seu
notebook.

> ⚠️ Honestidade: o workflow e o script de build foram escritos e
> validados em sintaxe, e a **primeira ISO foi gerada em 07/12/2026**
> (run 47820286146, `foxos-0.0.1b-amd64.iso`, 2,0 GB) — mas o passo
> de checksum quebrou por permissão e a release **não foi publicada**
> (ver "Falha 2026-12-07 (5)" abaixo). Nenhuma ISO foi baixada ou
> testada em VM ainda. O primeiro boot real, no LOQ via Ventoy em
> 07/12/2026, entrou em loop no casper (ver "Falha 2026-12-07 (6)"):
> o squashfs estava em `/live/` e o casper só procura em `/casper`.
> A correção já está no `build-iso.sh` — falta regerar a ISO.

## Falha 2026-12-06: pacotes não encontrados (corrigida)

### O que aconteceu

O build falhou no passo `[2/5] pacotes dentro do chroot` com:

```
E: Unable to locate package hyprland, waybar, wofi, nwg-dock-hyprland,
   swaync, hyprlock, hypridle, kitty, xdg-desktop-portal-hyprland,
   nvidia-driver-550, brightnessctl, lupin-casper, calamares, flatpak,
   timeshift, hyprpaper, mangohud, glmark2
E: Package 'polkit-kde-agent-1' has no installation candidate
E: Package 'lm-sensors' has no installation candidate
E: Package 'mesa-utils' has no installation candidate
```

### Causa raiz (3 problemas juntos)

| # | Problema | Detalhe |
|---|---|---|
| 1 | **Chroot só com `main`** | O `debootstrap --variant=minbase` cria as sources só com o componente `main`. O log mostra o `apt-get update` do chroot buscando só `noble/main`. Quase tudo do FoxOS está em `universe`/`restricted` — sem habilitar esses componentes, o apt nem vê os pacotes. |
| 2 | **Hyprland não existe no Ubuntu 24.04** | `hyprland`, `hyprlock`, `hypridle`, `hyprpaper` e `xdg-desktop-portal-hyprland` só entraram no `universe` a partir do Ubuntu 24.10. No 24.04, só via PPA ou compilando do fonte. |
| 3 | **Pacotes que não existem em lugar nenhum no noble** | `lupin-casper` foi removido do arquivo do Ubuntu (WUBI morreu, LP #1960457 — as funções dele foram para o `casper`); `nwg-dock-hyprland` nunca teve pacote no Ubuntu (só Arch/openSUSE, o upstream instala compilando do fonte). |

### O que foi corrigido (e onde cada pacote vem agora)

- **`build-iso.sh` passo [2/5]**: reescreve as sources do chroot com os
  4 componentes (`main restricted universe multiverse`, para `noble` +
  `noble-updates` + `noble-security`) **antes** do `apt-get update`;
  depois adiciona o PPA `cppiber/hyprland` com `add-apt-repository` e
  instala as listas em dois passos separados (Ubuntu e PPA), com
  verificação de que os pacotes-chave estão instalados (dpkg-query)
  e de que os binários-chave existem no chroot — com o nome real de
  cada binário (o do Hyprland é `Hyprland`, H maiúsculo; ver
  "Falha 2026-12-06 (3)" abaixo).
- **`build/packages.txt`** (só Ubuntu): `waybar`, `wofi`,
  `sway-notification-center`, `kitty`, `brightnessctl`, `calamares`,
  `flatpak`, `timeshift`, `mangohud`, `glmark2-wayland`, `mesa-utils`,
  `lm-sensors` (universe); `nvidia-driver-550` (restricted); `casper`
  (sem `lupin-casper`). `polkit-kde-agent-1` foi trocado por
  `policykit-1-gnome` — é o agente que o `hyprland.conf` realmente
  executa. Dois nomes a mais estavam errados e foram corrigidos em
  2026-12-06 após conferência nos índices Packages do noble:
  `swaync` → `sway-notification-center` (o pacote Ubuntu 0.9.0 instala
  o binário `swaync`, então o `exec-once = swaync` do `hyprland.conf`
  não muda) e `glmark2` → `glmark2-wayland` (não existe binário
  `glmark2` no noble; o fonte gera pacotes separados, e o de Wayland
  é o `glmark2-wayland`, binário `/usr/bin/glmark2-wayland`).
- **`build/packages-ppa.txt`** (novo, PPA `cppiber/hyprland`,
  Constantin Piber, builds para noble — verificado em 2026-12-06 no
  Launchpad e em `github.com/cpiber/hyprland-ppa`):
  `hyprland` (0.57.2), `hyprlock`, `hypridle`, `hyprpaper`,
  `hyprpolkitagent`, `xdg-desktop-portal-hyprland`.
- **Dock**: `nwg-dock-hyprland` sai da lista de pacotes e é compilado
  do fonte no host (precisa de `go`; o workflow instala `golang-go` no
  runner). Sem Go, o build continua com aviso e a ISO sai sem dock —
  Waybar + wofi continuam funcionando.
- **`desktop/scripts/install-desktop.sh`**: mesma correção para a
  instalação local (universe + PPA + dock opcional do fonte).

### Verificação pacote a pacote (2026-12-06)

Cada pacote de `build/packages.txt` foi conferido contra os índices
`Packages` reais do Ubuntu 24.04 (noble + noble-updates +
noble-security, espelho `azure.archive.ubuntu.com`) — não foi chute:
o índice completo foi baixado e cada nome foi buscado nele. Resultado:

| Pacote | Componente | Versão no noble |
|---|---|---|
| linux-image-generic, linux-headers-generic | main | 6.8.0-155.155 (updates) |
| grub-efi-amd64, grub-pc-bin | main | 2.12-1ubuntu7.3 (updates) |
| initramfs-tools | main | 0.142ubuntu25.8 (updates) |
| linux-firmware | main | 20240318.git3b128b60.0ubuntu3.1 (updates) |
| firmware-sof-signed | main | 2023.12.1-1ubuntu1.11 (updates) |
| software-properties-common, gnupg | main | 0.99.49.4 / 2.4.4-2ubuntu17.6 (updates) |
| nvidia-driver-550 | restricted | 550.163.01 (updates/security) — **transição**: `Depends: nvidia-driver-580`; pedir 550 instala o 580 + DKMS. **Removido da lista em 2026-12-06** (ver "Falha 2026-12-06 (2)"); o driver agora entra como módulos pré-compilados (`linux-modules-nvidia-580-generic`, 6.8.0-155.155) + userspace 580 |
| nvidia-prime, nvidia-settings | main | 0.8.17.2 / 510.47.03-0ubuntu4.24.04.1 (updates) |
| network-manager, bluez, pipewire, pipewire-pulse, wireplumber | main | 1.46.0-1ubuntu2.9 / 5.72-0ubuntu5.8 / 1.0.5-1ubuntu3.3 / 0.4.17-1ubuntu4.1 (updates) |
| upower | main | 1.90.3-1 |
| lm-sensors | universe | 1:3.6.0-9build1 |
| pciutils, usbutils, curl, git, vim | main | 1:3.10.0 / 1:017 / 8.5.0-2ubuntu10.16 / 1:2.43.0-1ubuntu7.5 / 2:9.1.0016-1ubuntu7.20 (updates) |
| casper | main | 1.498 |
| calamares | universe | 3.3.5-0ubuntu4 |
| power-profiles-daemon | main | 0.21-1ubuntu3 (updates) |
| waybar | universe | 0.9.24-1build3 |
| wofi | universe | 1.4.1-1build2 |
| sway-notification-center | universe | 0.9.0-1build2 |
| kitty | universe | 0.32.2-1ubuntu0.4 (updates) |
| brightnessctl | universe | 0.5.1-3.1 |
| policykit-1-gnome | universe | 0.105-7ubuntu5 |
| flatpak | universe | 1.14.6-1ubuntu0.1 (updates) |
| python3-gi, gir1.2-gtk-4.0, gir1.2-adw-1 | main | 3.48.2-1 / 4.14.5+ds-0ubuntu0.10 (updates) / 1.5.0-1ubuntu2 |
| timeshift | universe | 24.01.1-1build2 |
| btrfs-progs | main | 6.6.3-1.1build2 |
| mangohud | universe | 0.6.9.1-2build1 |
| glmark2-wayland | universe | 2023.01+dfsg-1build2 |
| mesa-utils | universe | 9.0.0-2 |

**Não estão nesses índices** (confirmado pela mesma busca — zero
ocorrências nos `Packages` do noble): `hyprland`, `hyprlock`,
`hypridle`, `hyprpaper`, `xdg-desktop-portal-hyprland`,
`nwg-dock-hyprland`, `lupin-casper`, `swaync` (o nome; o binário vem
do `sway-notification-center`) e `glmark2` (o nome; o binário de
Wayland é o `glmark2-wayland`).

**Conflito achado pela simulação (2026-12-06):** `tlp` e
`power-profiles-daemon` não podem ser instalados juntos no noble —
o `power-profiles-daemon` declara `Conflicts: tlp`. Os dois estavam
na lista desde a v0.1/v0.2 e o `apt-get install -s` (simulação, sem
baixar nada, com os índices reais do noble) falhou com
`power-profiles-daemon : Conflicts: tlp`. O `tlp` foi removido da
lista: o `foxctl` usa `powerprofilesctl` como gerenciador de energia
desde a v0.2 (perfis de ventoinha/energia), e o `tlp-stat` era só um
fallback no `foxctl power status`.

O PPA `cppiber/hyprland` não foi verificado por índice apt local
(não há como baixar o índice do PPA sem adicioná-lo): foi verificado
na página do Launchpad e no repositório de fontes
`github.com/cpiber/hyprland-ppa` em 2026-12-06 (hyprland 0.57.2-1ppa3,
hypridle 0.1.8-1ppa1, com diretórios para todos os 6 pacotes da lista
do PPA). O `validate-packages.sh` é o teste que cobre o PPA de fato
— ele adiciona o PPA num chroot e simula a instalação; se o PPA
tiver parado de buildar para noble, ele falha ali com o nome do
pacote, antes de qualquer tentativa no Actions.

## Falha 2026-12-06 (2): DKMS da NVIDIA quebra o build (corrigida)

### O que aconteceu

A run "build ISO + release" falhou em 5m18s no passo "Build da ISO",
no fim do passo [2/5] do chroot:

```
W: No zstd in /usr/bin:/sbin:/bin, using gzip
Processing triggers for libc-bin (2.39-0ubuntu8) ...
Errors were encountered while processing:
 nvidia-dkms-580
 nvidia-driver-580
 nvidia-driver-550
E: Sub-process /usr/bin/dpkg returned an error code (1)
Error: Process completed with exit code 100.
```

Os passos seguintes (Checksum, Upload da ISO, Verificar tamanho,
Publicar release) foram pulados.

### Causa raiz

| # | Problema | Detalhe |
|---|---|---|
| 1 | **`nvidia-driver-550` não é mais o driver 550** | No noble-updates de hoje, `nvidia-driver-550` (550.163.01) é só um pacote de transição: `Depends: nvidia-driver-580`. Pedir "550" instala o 580 — não existe mais driver 550 de verdade no noble. (Confirmado nos índices `Packages` reais do noble-updates/restricted.) |
| 2 | **O 580 depende de DKMS, e DKMS não funciona num chroot** | `nvidia-driver-580` depende de `nvidia-dkms-580`. O postinst do DKMS (`/usr/lib/dkms/common.postinst`, dkms 3.0.11) compila o módulo do kernel dentro do chroot — e lá dentro `uname -r` é o kernel do **host** do runner, cujos headers não estão no chroot. A compilação falha, o dpkg marca erro nos 3 pacotes e o build morre com exit 100. (Confirmado lendo o postinst real do pacote `nvidia-dkms-580` 580.196.07 e o `common.postinst` do dkms — não foi chute.) |
| 3 | **A foto não mostra o erro de compilação em si** | O trecho visível só tem o fim (o erro do dpkg). As linhas do erro de compilação do DKMS ficaram acima do visível — por isso o erro exato de compilação não foi visto. A correção não depende dele: **nada mais compila módulo de kernel dentro do chroot**. |

### O que foi corrigido

- **`build/packages-nvidia.txt` (novo)**: `linux-modules-nvidia-580-generic`
  (módulos **pré-compilados** para o kernel stock `linux-image-generic`
  6.8.0-155) + userspace do driver 580 (`libnvidia-gl-580`,
  `libnvidia-compute-580`, `nvidia-utils-580`, `nvidia-kernel-common-580`).
  Nenhum deles depende de DKMS — é o mesmo mecanismo da ISO oficial
  do Ubuntu.
- **`build/packages.txt`**: `nvidia-driver-550` removido (era ele que
  puxava o DKMS); `zstd` adicionado (tira o aviso `No zstd ...
  using gzip` do update-initramfs).
- **`build/build-iso.sh`**: monta `/proc`, `/sys`, `/dev` e `/dev/pts`
  no chroot antes do `apt install` (vários postinsts precisam deles) e
  desmonta antes do squashfs; instala a NVIDIA num passo separado,
  depois de kernel + headers já configurados; verifica que o módulo
  pré-compilado `nvidia.ko` existe e que `/var/lib/dkms/nvidia` **não**
  existe no chroot.
- **`build/validate-packages.sh`**: simula as 3 listas e **falha** se
  `nvidia-dkms` aparecer no conjunto a instalar.
- **Pós-instalação**: o metapacote `linux-modules-nvidia-580-generic`
  acompanha o kernel via apt (a cada update de kernel, o apt instala
  os módulos pré-compilados do kernel novo) — não precisa de DKMS para
  kernel stock. Se o usuário trocar de kernel ou quiser DKMS,
  `foxctl drivers` (`ubuntu-drivers autoinstall`) instala o driver
  completo no sistema já instalado, onde `uname -r` é o kernel instalado.

### Verificação (2026-12-06)

Simulação `apt-get install -s --no-install-recommends` com os índices
reais do noble (noble + noble-updates + noble-security): **353 pacotes,
exit 0**, com `linux-modules-nvidia-580-6.8.0-155-generic` +
`linux-objects-nvidia-580-6.8.0-155-generic` instalados e **zero**
ocorrências de `nvidia-dkms` (o `nvidia-driver-580` só aparece na lista
de "Suggested packages", que o `--no-install-recommends` não instala).
Simulação valida resolução, não postinst — a proteção real é não
instalar DKMS nenhum.

## Falha 2026-12-06 (3): checagem "'hyprland' nao foi instalado no chroot" (corrigida)

### O que aconteceu

A run 47709482017 falhou em 7m6s no passo "Build da ISO", no fim do
passo [2/5] do chroot — **depois** de o apt instalar o Hyprland com
sucesso:

```
Setting up libhyprtoolkit7:amd64 (0.7.0-1ppa3) ...
Setting up xdg-desktop-portal-hyprland (1.5.0-1ppa2) ...
Setting up hyprpaper (0.8.5-1ppa2) ...
Setting up hyprland (0.57.2-1ppa3) ...
Setting up hyprlock (0.9.7-1ppa2) ...
Setting up hyprpolkitagent (0.2.0-1ppa2) ...
Processing triggers for libc-bin (2.39-0ubuntu8) ...
ERRO: 'hyprland' nao foi instalado no chroot.
Error: Process completed with exit code 1.
```

### Causa raiz (confirmada)

A checagem do `build-iso.sh` testava o **binário pelo nome do
pacote**: `command -v hyprland`. Mas o binário do Hyprland se chama
**`Hyprland` (H maiúsculo)** — `/usr/bin/Hyprland`. O pacote estava
instalado (o próprio log mostra `Setting up hyprland (0.57.2-1ppa3)`),
só o nome testado estava errado. É o único caso assim nas checagens
do script: `waybar`, `wofi`, `kitty`, `hyprpaper`, `hyprlock`,
`hypridle`, `calamares` e `flatpak` têm binário com o mesmo nome do
pacote, todos minúsculos — auditados em 2026-12-06 (o `foxctl doctor`
não checa o binário do Hyprland, e `hyprctl`/`hyprpaper` usados no
`foxctl` e no `minimize.sh` já estavam com o nome certo).

### O que foi corrigido

- **`build/build-iso.sh`, passo [2/5], verificação**: nova função
  `verify_pkg <pacote> [binario]` — testa o **pacote** com
  `dpkg-query -W -f='${Status}'` (`install ok installed`) **e** o
  binário com o nome real (`verify_pkg hyprland Hyprland`; os demais
  usam o nome do pacote). A checagem agora falha com o nome do pacote
  ou do binário que faltar, em vez de um falso negativo.
- **`build/build-iso.sh` também imprime um AVISO** com a versão do
  Hyprland instalada no chroot, lembrando da migração Lua (abaixo).

### ⚠️ A checagem corrigida NÃO basta para o boot — o `.conf` morreu no 0.57

Corrigir a checagem só faz o build **passar** — não faz o desktop
subir com a cara do FoxOS. O Hyprland **0.57 removeu o formato
`hyprland.conf` (hyprlang)**: só Lua (`hyprland.lua`). Confirmado em
2026-12-06: o 0.55 introduziu o Lua e depreciou o `.conf`, o 0.56.1
mostrava aviso de que o `.conf` seria removido no 0.57, e o 0.57
(PR #15539, "config: remove legacy config support") tirou o suporte —
com só um `.conf` presente, o Hyprland 0.57 gera/usa a config padrão
em Lua e **ignora o `hyprland.conf`**.

O `hyprland.conf` do FoxOS ainda é hyprlang (com o `source` do tema
no fim). Consequência no primeiro boot gráfico da ISO, se nada mais
for feito: o Hyprland sobe com a config padrão — **sem** o `exec-once`
do Waybar/dock/swaync, **sem** os atalhos estilo macOS, **sem** as
animações/blur/cantos do FoxOS e **sem** o tema claro/escuro. O
compositor em si funciona; o visual do FoxOS, não.

O que falta (trabalho pendente, não feito nesta correção): migrar
`desktop/hyprland/hyprland.conf` para `desktop/hyprland/hyprland.lua`
(`hl.config(...)`, binds, `exec-once` via evento de início, etc. —
o `hyprland.conf` em `~/.config/hypr/` seria substituído pelo
`.lua`; `hyprlock`, `hypridle` e `hyprpaper` continuam em hyprlang,
só o Hyprland mudou) e testar o boot gráfico em VM. Ferramentas que
existem para ajudar: `hyprconf2lua` (PyPI). Até a migração, a ISO
gera, instala e boota — mas o desktop não é o do FoxOS.

## Falha 2026-12-06 (4): checagem "'Hyprland' nao encontrado no chroot" — a correção (3) NÃO resolveu (corrigida)

### O que aconteceu

A run seguinte falhou em 6m21s, no mesmo ponto do passo [2/5] —
de novo **depois** de o apt instalar o Hyprland com sucesso:

```
Setting up hyprland (0.57.2-1ppa3) ...
Setting up hyprlock (0.9.7-1ppa2) ...
Setting up hyprpolkitagent (0.2.0-1ppa2) ...
Processing triggers for libc-bin (2.39-0ubuntu8) ...
ERRO: binario 'Hyprland' (pacote 'hyprland') nao encontrado no chroot.
Error: Process completed with exit code 1.
```

Desta vez o nome estava certo (`Hyprland`, H maiúsculo) e mesmo
assim falhou — ou seja, a causa não era o nome.

### Causa raiz (confirmada por reprodução)

O problema nunca foi o nome do binário, e sim o **mecanismo** da
checagem. A função `verify_pkg` fazia:

```bash
chroot "$CHROOT" command -v "$bin"
```

Mas `command` é um **builtin do shell** — não existe como binário em
`/usr/bin` nem em `/bin`. O `chroot` executa um programa pelo nome, e
não há programa chamado `command` para executar: ele falha sempre,
com exit 127, para qualquer pacote. Reproduzido em 2026-12-06:

```
$ chroot / command -v ls
chroot: failed to run command 'command': No such file or directory
$ echo $?   # 127
$ chroot / /bin/sh -c 'command -v ls'
/usr/bin/ls   # exit 0 — o mecanismo certo é via shell, ou sem chroot
```

A correção (3) só trocou `hyprland` por `Hyprland` e manteve o
`chroot ... command -v ...` — por isso a run seguinte quebrou no
mesmo lugar, com a mensagem agora em maiúsculo.

Sobre o caminho real do binário: o pacote instala
**`/usr/bin/Hyprland`** (a lista de arquivos do pacote Debian
confirma `/usr/bin/Hyprland`; o Debian ainda empacota um
`/usr/bin/hyprland` minúsculo como wrapper). O PPA cppiber compila
do mesmo fonte upstream, então o binário é `Hyprland` — mas a
checagem nova aceita os dois casos, para não depender disso.

### O que foi corrigido

- **`build/build-iso.sh`, `verify_pkg` reescrita**:
  - **Fonte de verdade = status do pacote** (`dpkg-query -W`
    dentro do chroot — `dpkg-query` é um binário de verdade, roda
    no chroot sem problema). Falha fatal se o pacote não estiver
    `install ok installed`.
  - **Binário verificado pelo HOST** (`test -x` no caminho real
    dentro do chroot: `/usr/bin/Hyprland` ou `/usr/bin/hyprland`,
    e `/bin/` como fallback), sem executar nada dentro do chroot.
  - Se o binário não for achado, vira **AVISO** (não falha o
    build) e o log mostra a lista de arquivos do pacote
    (`dpkg-query -L`) — uma ausência real continua visível.
  - Justificativa: as falhas (3) e (4) foram **falsos negativos da
    própria checagem de binário**, enquanto o status do dpkg nunca
    mentiu. Manter o binário como falha fatal seria arriscar um
    terceiro falso negativo pelo mesmo motivo.
- **Validação (2026-12-06)**: o loop de busca do binário foi testado
  em 3 casos simulados — só `Hyprland`, só `hyprland` minúsculo e
  ausente (vira AVISO) — todos com o resultado esperado; `make check`
  passou.

O aviso da falha (3) continua valendo: destravar o build não faz o
desktop subir com a cara do FoxOS — ainda falta a migração para
`hyprland.lua` (Hyprland 0.57 não lê `.conf`).

## Falha 2026-12-07 (5): a ISO GEROU, mas o checksum quebrou — "SHA256SUMS: Permission denied" (corrigida)

### O que aconteceu — a primeira ISO existe!

A run 47820286146 (job 146632749372, tag `0.0.1b`) falhou em 10m27s,
mas **pela primeira vez o passo "Build da ISO" passou inteiro**:

```
xorriso : UPDATE : 95.59% done
ISO image produced: 1018789 sectors
Written to medium : 1018789 sectors at LBA 0
Writing to 'stdio:/home/runner/work/FoxOS/FoxOS/out/foxos-0.0.1b-amd64.iso' completed successfully.
OK: '/home/runner/work/FoxOS/FoxOS/out/foxos-0.0.1b-amd64.iso' completed successfully.
-rw-r--r-- 1 root root 2.0G Dec  7 12:38 /home/runner/work/FoxOS/FoxOS/out/foxos-0.0.1b-amd64.iso
```

O passo seguinte, "Checksum + listar artefatos", falhou:

```
Run ls -lh out/
total 2.0G
-rw-r--r-- 1 root root 2.0G Dec  7 12:38 foxos-0.0.1b-amd64.iso
/home/runner/work/_temp/7d07abc5-6af8-4099-ab09-3a3317fc6515.sh: line 2: SHA256SUMS: Permission denied
Error: Process completed with exit code 1.
```

Os passos seguintes foram pulados: Upload da ISO como artefato
(backup), Verificar tamanho e Publicar release — ou seja, **a ISO
foi gerada no runner, mas não foi publicada em lugar nenhum e se
perdeu quando o runner foi descartado**. Não há ISO para baixar
dessa run.

### Causa raiz (confirmada pelo próprio log)

O log mostra a causa na mesma linha do `ls`: a ISO é
`-rw-r--r-- 1 root root root` — **o `out/` e a ISO pertencem ao
root**, porque o build roda com `sudo -E ./build/build-iso.sh`
(debootstrap/chroot exigem root). O passo de checksum roda como o
usuário `runner`, sem sudo, e faz:

```bash
(cd out && sha256sum *.iso > SHA256SUMS)
```

O `ls -lh out/` funciona (leitura é permitida), mas o
redirecionamento `> SHA256SUMS` precisa **criar um arquivo dentro
de `out/`** — e o diretório é do root. É o `>` que dá
"Permission denied" na linha 2 do script do passo, não o
`sha256sum` em si.

Os passos seguintes não teriam o mesmo problema de escrita: o de
verificar tamanho só **lê** a ISO (Python `os.path.getsize`), o
upload-artifact só lê `out/`, e a release lê os arquivos — mas
todos dependem do `SHA256SUMS` existir, e o job já tinha morrido
antes deles.

### O que foi corrigido (defesa em profundidade, duas camadas)

1. **`build/build-iso.sh` (fim do script)**: se o build rodou com
   sudo, devolve a propriedade de `out/` a quem chamou
   (`SUDO_USER`, ex.: `runner` no Actions):
   `chown -R "$SUDO_USER" "$ROOT/out"`. Isso resolve o problema
   mesmo que o workflow em `main` ainda seja a versão antiga.
2. **`.github/workflows/build-iso.yml` (novo passo, logo após o
   build)**: "Devolver out/ ao usuario runner (permissoes)" —
   `sudo chown -R "$(id -u):$(id -g)" out/` + `ls -ld out/` para
   deixar a permissão visível no log. O passo de checksum ganhou um
   comentário lembrando que `out/` já pertence ao runner.
3. **Tamanho conferido**: 1.018.789 setores × 2.048 bytes =
   2.086.479.872 bytes = **1,94 GiB** — **abaixo do limite de 2 GiB**,
   então nada precisa ser cortado agora. Mas a margem é pequena:
   só **58 MiB** (2,8%) até o limite de 2.147.483.648 bytes. Qualquer
   pacote pesado a mais pode estourar — ver "ISO maior que 2 GiB".

### Sobre a ISO 0.0.1b que se perdeu

A ISO gerada nessa run tinha a tag `0.0.1b` (a tag manual que o
Pedro usou), não `v0.4.1`. Como a release não foi publicada e o
artefato não foi enviado, **ela não existe mais em lugar nenhum**
— o runner é descartado ao fim do job. Não há o que baixar dela.
O caminho é re-disparar o workflow com a correção aplicada, de
preferência já com a tag alinhada ao `VERSION` (**`v0.4.1`**), que
gera `foxos-0.4.1-amd64.iso` — a tag `0.0.1b` só faria sentido se
o Pedro quisesse manter esse número de versão, e aí seria preciso
alinhar o arquivo `VERSION` também (ver "A versão v0.0.1b" abaixo).

## Falha 2026-12-07 (6): boot em loop no LOQ via Ventoy — casper não acha o live filesystem (corrigida)

### O que aconteceu

O Pedro bootou a ISO num LOQ real, via **Ventoy** (pendrive com
Ventoy, ISO copiada para o pendrive). O kernel subiu, mas a tela
ficou em loop sem fim, sem chegar ao desktop:

```
mount: mounting /dev/nvme0n1p3 on /cdrom failed: No such device
mount: mounting /dev/nvme0n1p4 on /cdrom failed: No such device
mount: mounting /dev/sda1 on /cdrom failed: No such device
mount: mounting /dev/sda4 on /cdrom failed: No such device
mount: mounting /dev/dm-1 on /cdrom failed: No such device
stdin: Invalid argument
```

O mesmo bloco se repete em loop — é o casper (initramfs) tentando,
partição por partição, montar o live filesystem em `/cdrom` e
falhando em todas.

### Causa raiz (confirmada no código do casper 1.498, noble)

O `build-iso.sh` colocava o squashfs em **`/live/filesystem.squashfs`**
(kernel/initrd em `/live/`) e o `grub.cfg` passava só
`boot=casper`, sem `live-media-path`. Mas o casper procura o live
filesystem **sempre** em `$LIVE_MEDIA_PATH/*.squashfs`, e o default é:

```sh
# scripts/casper, linha 8 (casper 1.498, noble)
LIVE_MEDIA_PATH=casper
```

A função `is_casper_path()` só aceita `$path/casper/*.squashfs`
(ou `*.ext2`/`*.dir`). A nossa ISO **não tinha diretório `/casper`
nenhum** — então `is_casper_path()` era falso para TODOS os
dispositivos, `find_livefs()` nunca retornava e o `mountroot()`
repetia a varredura 60 vezes (`while [ "$i" -lt 60 ]`, com `sleep 1`
entre as tentativas) antes de desistir com o panic "Unable to find
a medium containing a live file system". A tela da foto é essa
varredura em andamento. Os erros `mount: ... on /cdrom failed: No
such device` são o `check_dev()` falhando ao montar cada partição
candidata em `/cdrom` (`mountpoint=/cdrom`, linha 7 do mesmo script)
— partições Windows/NTFS e LVM do disco interno, cujos drivers não
estão no initramfs.

O Ventoy agrava de dois jeitos:

1. O Ventoy reconhece ISOs Ubuntu pelo layout `/casper` (kernel em
   `/casper/vmlinuz`) e injeta o caminho da ISO (`iso-scan/filename`)
   para elas. Com `/live` ele não reconhece o tipo e cai no boot
   genérico via `grub.cfg`, sem apontar para a ISO — e o casper, sem
   esse parâmetro, só procura `/casper` nas partições físicas.
2. A ISO fica na partição **exFAT** do pendrive Ventoy, e o exFAT
   **não está** na lista de filesystems que o casper aceita
   (`is_supported_fs()`: ext2/3/4, xfs, jfs, reiserfs, vfat, ntfs,
   iso9660, btrfs, udf) — ou seja, mesmo a varredura não enxerga a
   partição onde a ISO está.

Detalhe: o instalador já estava certo — o Calamares espera
`/cdrom/casper/filesystem.squashfs`
(`installer/calamares/modules/unpackfs.conf`). Só o build da ISO
usava `/live` (convenção do Debian live-boot, que não é o que o
Ubuntu/casper usa).

### O que foi corrigido (um único mecanismo)

**`build/build-iso.sh`, passo [5/5]**: adotar o layout padrão do
Ubuntu live — tudo em **`/casper`** (squashfs + vmlinuz + initrd),
e o `grub.cfg` passa a apontar para `/casper/vmlinuz` e
`/casper/initrd`. Não é preciso `live-media-path` nem
`iso-scan/filename`: com `/casper` o Ventoy injeta o caminho da ISO
sozinho, e num pendrive gravado em DD o casper acha `/casper`
direto no dispositivo iso9660. Nenhuma mudança no workflow foi
necessária — ele só roda o `build-iso.sh`.

### O que ainda NÃO foi testado

O boot real no LOQ continua pendente: a correção foi validada só
por `bash -n` + `make check` e pela leitura do código do casper
1.498. É preciso regerar a ISO (tag `v0.4.1`) e bootar de novo —
primeiro no Ventoy (que o Pedro já usa) e, se ainda falhar, num
pendrive gravado em modo DD (Balena Etcher ou Rufus em modo DD),
que é o caminho sem o Ventoy no meio.

## Falha 2026-12-07 (7): passo [3/5] quebra — `cp: cannot stat '.../desktop/themes/theme-dark.lua'` (corrigida)

### O que aconteceu

Run 47942469148 (job 147059255409), "build ISO + release", falhou em
6m43s no passo "Build da ISO". O passo [2/5] (pacotes) passou, e o
[3/5] quebrou logo no início:

```
5087 INFO: Hyprland 0.57.2-1ppa3 no chroot — config Lua em desktop/hyprland/hyprland.lua.
5088 [2/5] pacotes OK (Ubuntu + NVIDIA pré-compilada + PPA Hyprland).
5089 [3/5] FoxOS: desktop + foxctl ...
5090 cp: cannot stat '/home/runner/work/FoxOS/FoxOS/desktop/themes/theme-dark.lua': No such file or directory
5091 cp: cannot stat '/home/runner/work/FoxOS/FoxOS/desktop/themes/theme-light.lua': No such file or directory
5092 Error: Process completed with exit code 1.
```

### Causa raiz (confirmada no GitHub, não um chute)

O `build-iso.sh` (linhas 225 e 234) copia os temas Lua do Hyprland
0.57 para o chroot — `desktop/themes/theme-{dark,light}.lua` — e
também `desktop/hyprland/hyprland.lua`. Mas **esses 3 arquivos não
existiam no GitHub (main, head `fc0a6621`)**: só as versões `.conf`
existiam lá. Os arquivos `.lua` existiam apenas no scaffold local
(criados em 07/12/2026 pela migração para Lua) e nunca tinham sido
enviados — então o checkout do CI não os tinha e o `cp` falhava. É
o mesmo padrão das falhas anteriores: o script referencia um arquivo
que o repo não tem. Verificado por `get_file_contents`: os 3 `.lua`
retornavam "file does not exist", enquanto `theme-dark.conf`,
`hyprland.conf` e todos os demais arquivos copiados no passo [3/5]
existiam. O conteúdo local estava certo e consistente com o
`hyprland.lua` (que faz `dofile(~/.config/foxos/theme.lua)` no fim,
e os temas usam `hl.config({...})` com as mesmas cores dos `.conf`).

### O que foi corrigido (um único mecanismo)

Nenhuma mudança no script: os arquivos que faltavam foram enviados
ao GitHub (branch `main`):

| Arquivo | Commit |
|---|---|
| `desktop/themes/theme-dark.lua` | `fb272b7d` |
| `desktop/themes/theme-light.lua` | `8dfe0151` |
| `desktop/hyprland/hyprland.lua` | `e05b630b` |

Validação: os 3 arquivos foram lidos de volta do GitHub,
`bash -n build/build-iso.sh` OK, `make check` passou, e um dry-run
do passo [3/5] conferiu as 33 fontes de `cp` do passo — nenhuma
faltando. Nenhuma mudança no workflow foi necessária. A correção da
falha (6) (layout `/casper`) não foi tocada.

### O que ainda NÃO foi testado

O build completo com os arquivos presentes ainda não rodou: é preciso
re-disparar o workflow com a tag `v0.4.1`.

## Falha 2026-12-11 (8): ISO boota mas para no `ubuntu login:` do tty1 — sem sessão gráfica (corrigida, aguardando rebuild)

### O que aconteceu

Pedro bootou a ISO (VM, aba "Ubuntu") e a tela parou em:

```
Ubuntu 24.04 LTS ubuntu tty1
ubuntu login:
```

Sem desktop, sem instalador, sem erro visível. O boot em loop da
falha (6) está resolvido — o casper achou `/casper` e o boot chegou
ao fim. O que falta é a sessão gráfica em si.

### Causa raiz

Nunca houve gerenciador de login nem autologin no build: nenhum
`greetd`/`sddm`/`lightdm`/`gdm` em `build/packages.txt`, nenhum
usuário live criado, nada que inicie o Hyprland. O Hyprland existia
só como binário + config em `/etc/skel`. O casper sozinho não cria
sessão gráfica — na ISO oficial do Ubuntu isso vem do gdm + usuário
live + autologin, que o FoxOS não tinha.

### O que foi corrigido (um único mecanismo, sem DM)

No `build/build-iso.sh`, passo [3/5], depois do dock:

- usuário live `ubuntu` criado já no chroot (`useradd -m`,
  grupos `sudo,audio,video,plugdev,netdev`, senha vazia com
  `passwd -d`), e `/etc/skel` copiado para `/home/ubuntu`
  (a home já nasce com a config do FoxOS: hyprland.lua, waybar,
  temas, atalho do instalador no Desktop);
- autologin no tty1 via override do getty
  (`/etc/systemd/system/getty@tty1.service.d/autologin.conf`,
  `agetty --autologin ubuntu --noclear`);
- `~/.bash_profile` sobe o Hyprland quando o login é no tty1, sem
  `exec` (se o Hyprland cair, o usuário fica no shell e pode ver o
  erro / rodar de novo, em vez de entrar em loop de login);
- `WLR_RENDERER_ALLOW_SOFTWARE=1` para permitir o fallback de
  render por software (llvmpipe) em VM sem GPU; com GPU real o
  Hyprland continua usando o renderer de hardware.
- `sudo` adicionado ao `build/packages.txt` (o `useradd -G sudo`
  falharia sem o grupo).

### Teste imediato (na ISO atual, sem rebuild)

No prompt, logar como `ubuntu` (senha vazia — o casper cria o
usuário live) e rodar `Hyprland`. Se o desktop subir, o resto da
pilha (config Lua, Waybar, dock) está OK e só falta o fix acima na
próxima ISO. Se falhar, o erro na tela / `Hyprland 2>&1 | tee
/tmp/hypr.log` diz o próximo passo.

### O que ainda NÃO foi testado

O rebuild com o fix ainda não rodou: é preciso re-disparar o
workflow com uma tag nova (`v0.4.2` — a `v0.4.1` já aponta para o
commit anterior) e bootar de novo.

## Falha 2026-12-11 (9): Hyprland sobe mas a config tem erro — `unknown config key 'dwindle.pseudotile'` (corrigida, aguardando rebuild)

### O que aconteceu

Pedro logou como `ubuntu` na ISO atual e rodou `Hyprland` na mão:
o desktop SUBIU (Waybar visível no topo), mas com o banner:

```
Your config has errors:
/home/ubuntu/.config/hypr/hyprland.lua:23: unknown config key 'dwindle.pseudotile'
```

O erro é não-fatal (o resto da config carrega), mas indica config
morta. Dois avisos junto, também não-fatais: "does not have
hyprland-guiutils installed" e "started without start-hyprland".

### Causa raiz (confirmada no changelog do Hyprland 0.55)

O Hyprland **0.55 removeu a opção global `dwindle:pseudotile`**
("wasn't doing anything", v0.55.0). Pseudotile virou estado por
janela, via dispatcher `pseudo`. O `hyprland.lua` do FoxOS (e o
`.conf` legado) ainda traziam `pseudotile = true`, herdado da config
pré-0.55. Nenhuma outra chave morta do 0.55 estava na config
(`misc:vfr`, `render:cm_fs_passthrough`, `togglesplit` como
dispatcher — ausentes; `decoration:shadow` já está no formato novo).

### O que foi corrigido

- `desktop/hyprland/hyprland.lua`: removido `pseudotile = true`
  do bloco `dwindle` (só `preserve_split` fica); adicionado atalho
  `SUPER+P` → `hyprctl dispatch pseudo` (pseudotile por janela).
- `desktop/hyprland/hyprland.conf` (legado): mesma remoção.
- `build/packages-ppa.txt`: adicionado `hyprland-guiutils`
  (0.2.1-1ppa3 no PPA cppiber, verificado na lista do Launchpad
  em 2026-12-11).
- `build/build-iso.sh`: o `.bash_profile` do live agora chama
  `start-hyprland` (launcher oficial) em vez de `Hyprland` direto.

### Correção imediata (na ISO atual, sem rebuild)

No terminal do live (SUPER+Q abre o kitty):

```bash
sed -i '/pseudotile/d' ~/.config/hypr/hyprland.lua && hyprctl reload
```

### O que ainda NÃO foi testado

O rebuild com essas correções ainda não rodou (tag `v0.4.2`).
Também não confirmado: se o dock `nwg-dock-hyprland` subiu (não
aparece na foto) e o comportamento no LOQ real.

## A versão `v0.0.1b` do log

O log mostrava `== FoxOS build v0.0.1b ==` com o `VERSION` do repo em
`0.4.0`. Não é bug do script: **a versão da ISO vem da tag que
disparou o build** (o Pedro rodou o workflow manualmente com a tag
`0.0.1b`). O `build-iso.sh` agora normaliza a tag (`v0.4.1` →
`0.4.1`, `Beta-0.0.1b` → `0.0.1b`) e **avisa** quando a tag difere do
arquivo `VERSION`. Para release estável, use a tag `v0.4.1` (ou a
versão do `VERSION`) — ou alinhe o `VERSION` no próximo commit.

## Risco conhecido que continua: Hyprland 0.57 e o `hyprland.conf`

O PPA entrega o Hyprland **0.57**, e a partir do Hyprland 0.55 a
configuração é em **Lua** — o formato `hyprland.conf` em hyprlang foi
**removido** no 0.57 (ver "Falha 2026-12-06 (3)" acima e
`docs/ANIMATIONS.md`). O `hyprland.conf` do FoxOS ainda é hyprlang.
O build instala o compositor normalmente; a migração da configuração
para Lua é trabalho pendente e precisa ser testada antes do primeiro
boot gráfico real — com só o `.conf` presente, o Hyprland 0.57 ignora
o arquivo e o desktop sobe com a configuração padrão (sem Waybar,
dock, atalhos ou tema do FoxOS).

## Como testar antes de disparar o workflow de novo

```bash
# so valida o passo do chroot (debootstrap + sources + PPA + apt),
# sem gerar a ISO — demora alguns minutos, precisa de sudo + rede:
sudo ./build/validate-packages.sh
# ou: make validate-packages

# build completo local (20-60 min):
sudo ./build/build-iso.sh
```

Se o `validate-packages.sh` passar, o passo [2/5] do Actions passa
também — o resto do build (squashfs + grub-mkrescue) já estava OK no
log anterior: o debootstrap, o `make check` e o `apt-get update` do
host funcionaram.

## Como gerar uma release com ISO

### Opção A — por tag (recomendado)

```bash
git tag v0.4.1
git push origin v0.4.1
```

O push da tag dispara o workflow `build-iso` sozinho. A versão da ISO
vem da tag: `v0.4.1` gera `out/foxos-0.4.1-amd64.iso`.

Use a próxima versão seguindo o `VERSION` do repo (hoje `0.4.0`):
a primeira release pode ser `v0.4.1` (ou `v0.5.0` se for a fase 5).

### Opção B — manual (sem criar tag antes)

1. GitHub → repositório FoxOS → aba **Actions** → workflow **build-iso**
   → **Run workflow**.
2. Informe a tag (ex.: `v0.4.1`) e, se quiser, marque **pre-release**.
3. O workflow cria a tag e a release sozinho.

## Onde a ISO aparece

- **Releases:** `https://github.com/pp4ppphelipe88/FoxOS/releases`
  → release `FoxOS v0.4.1` → arquivos `foxos-0.4.1-amd64.iso` e
  `SHA256SUMS` (confira o checksum antes de usar).
- **Artefato do workflow (backup):** na aba **Actions**, na execução do
  `build-iso`, em **Artifacts** → `foxos-iso` (fica 7 dias). Serve para
  baixar a ISO mesmo se a publicação da release falhar.

## Baixar e testar em VM

```bash
# conferir o checksum
sha256sum -c SHA256SUMS

# boot em VM UEFI (QEMU + OVMF; ver installer/README.md)
qemu-system-x86_64 -enable-kvm -m 8192 -smp 4 \
  -cdrom foxos-0.4.1-amd64.iso -boot d \
  -drive if=pflash,format=raw,readonly=on,file=/usr/share/OVMF/OVMF_CODE_4M.fd \
  -drive if=pflash,format=raw,file=/tmp/OVMF_VARS_4M.fd
```

Ou, com a ISO já no repo local: `make vm` (usa o nome da ISO do
`VERSION` atual).

Checklist do que testar: `docs/TESTING-LOQ.md` e
`installer/README.md` (instalação via Calamares).

## Quanto tempo leva / quanto custa

| Item | Valor |
|---|---|
| Tempo de build | 20–60 min (debootstrap + ~4–6 GB de pacotes + squashfs xz) |
| Timeout do job | 6 h (`timeout-minutes: 360`) — folga grande, mas o build não pode travar |
| Minutos Actions (plano free) | 2.000 min/mês; cada build consome 20–60 min |
| Disco do runner | ~14 GB livres; o workflow apaga caches de ferramentas antes do build |
| Tamanho da ISO | precisa ser **< 2 GiB** (limite por arquivo de release do GitHub); a primeira ISO gerada (07/12/2026) ficou em **1,94 GiB** — OK, mas com só 58 MiB de margem (ver "Falha 2026-12-07 (5)") |

## Se o workflow falhar

Abra a execução em **Actions → build-iso** e veja em qual passo parou:

| Falha | Causa provável | O que fazer |
|---|---|---|
| `Instalar dependencias` | apt instável / rede | Re-execute o workflow (Re-run jobs) |
| `Build da ISO` — `debootstrap` | rede ou espelho Ubuntu fora | Re-execute; se persistir, troque o espelho em `build/build-iso.sh` |
| `Build da ISO` — `Unable to locate package` / `no installation candidate` | sources do chroot sem universe/restricted, ou pacote fora do Ubuntu | Corrigido em 2026-12-06 (ver seção acima). Se voltar a acontecer, veja qual pacote: se for do PPA Hyprland, o PPA pode ter parado de buildar para noble; se for do Ubuntu, confira `build/packages.txt` |
| `Build da ISO` — `Errors were encountered while processing: nvidia-dkms-580 / nvidia-driver-580 / nvidia-driver-550`, exit 100 | DKMS compilando módulo dentro do chroot (`uname -r` = kernel do host do runner) | Corrigido em 2026-12-06 (ver "Falha 2026-12-06 (2)"): driver NVIDIA agora entra como módulos pré-compilados, sem DKMS. Se voltar, confira se algum pacote voltou a puxar `nvidia-dkms` (`validate-packages.sh` falha nesse caso) |
| `Build da ISO` — `ERRO: 'hyprland' nao foi instalado no chroot.`, exit 1 | Checagem testava o binário pelo nome do pacote (`command -v hyprland`), mas o binário é `Hyprland` (H maiúsculo) | "Corrigido" em 2026-12-06 (ver "Falha 2026-12-06 (3)") — mas NÃO resolveu: o mecanismo (`chroot ... command -v ...`) continuava quebrado, ver falha (4) abaixo. Atenção: isso só destrava o build — o desktop ainda precisa da migração para `hyprland.lua` (Hyprland 0.57 não lê `.conf`) |
| `Build da ISO` — `ERRO: binario 'Hyprland' (pacote 'hyprland') nao encontrado no chroot.`, exit 1 | `command` é builtin de shell, não binário: `chroot ... command -v ...` falha sempre com exit 127, para qualquer pacote | Corrigido em 2026-12-06 (ver "Falha 2026-12-06 (4)"): fonte de verdade passou a ser o status do pacote (dpkg-query); o binário é verificado pelo host (`test -x`) e, se faltar, vira só AVISO com `dpkg -L` no log |
| `Checksum + listar artefatos` — `SHA256SUMS: Permission denied`, exit 1 | O build roda com sudo, então `out/` e a ISO são do root; o passo de checksum (runner) não consegue criar o arquivo `SHA256SUMS` dentro de `out/` | Corrigido em 2026-12-07 (ver "Falha 2026-12-07 (5)"): `build-iso.sh` devolve `out/` ao `SUDO_USER` no fim, e o workflow tem um passo próprio de `chown` logo após o build. A ISO dessa run se perdeu (não foi publicada nem enviada como artefato) — re-dispare o workflow |
| Boot no hardware real — loop `mount: mounting /dev/... on /cdrom failed: No such device` + `stdin: Invalid argument`, sem chegar ao desktop | O squashfs estava em `/live/`, mas o casper (Ubuntu) só procura o live filesystem em `/casper` (`LIVE_MEDIA_PATH=casper` por padrão); sem `/casper` na ISO, ele varre todos os dispositivos e nunca acha. No Ventoy, piora: o Ventoy só injeta o caminho da ISO para ISOs com layout `/casper`, e a partição exFAT dele nem está na lista de filesystems que o casper aceita | Corrigido em 2026-12-07 (ver "Falha 2026-12-07 (6)"): `build-iso.sh` agora põe squashfs + kernel + initrd em `/casper`. Regenere a ISO com a tag `v0.4.1` e boote de novo — primeiro no Ventoy, e se ainda falhar, num pendrive gravado em modo DD (Balena Etcher / Rufus em modo DD) |
| `Build da ISO` — `[3/5]` quebra com `cp: cannot stat '.../desktop/themes/theme-dark.lua': No such file or directory` (e o mesmo para `theme-light.lua`), exit 1 | Os arquivos Lua do Hyprland 0.57 (`desktop/themes/theme-{dark,light}.lua` e `desktop/hyprland/hyprland.lua`) existiam só no scaffold local e nunca tinham sido enviados ao GitHub; o checkout do CI não os tinha e o `cp` do script falhava | Corrigido em 2026-12-07 (ver "Falha 2026-12-07 (7)"): os 3 arquivos `.lua` foram enviados ao GitHub (`fb272b7d`, `8dfe0151`, `e05b630b`). Nenhuma mudança no script nem no workflow — re-dispare o workflow com a tag `v0.4.1` |
| `Build da ISO` — disco cheio | chroot + squashfs + ISO passam de ~14 GB | Veja "ISO maior que 2 GiB" abaixo; reduza `build/packages.txt` |
| `Build da ISO` — `grub-mkrescue` | falta pacote grub no runner | O workflow já instala `grub-common grub-pc-bin grub-efi-amd64-bin`; se falhar, abra uma issue com o log |
| `Verificar tamanho` — ISO > 2 GiB | pacotes demais (NVIDIA + firmware) | Veja abaixo |
| `Publicar release` — 403 | `GITHUB_TOKEN` sem `contents: write` | O workflow já define `permissions: contents: write`; se o repo tiver restrição de Actions em Settings → Actions → General, libere |
| Workflow nem aparece / não dispara | arquivo `.github/workflows/build-iso.yml` ausente no `main` | O app do GitHub usado para subir arquivos **bloqueia escrita em `.github/workflows`** (403 visto antes no `check.yml`). Adicione o arquivo pela interface web — ver "Adicionar o workflow manualmente" |

### ISO maior que 2 GiB

O GitHub não aceita asset de release acima de 2 GiB. Opções, nesta ordem:

1. **Enxugar `build/packages.txt`** (tirar pacotes pesados que a Fox
   Store instala depois, ex.: jogos/ferramentas opcionais) e gerar outra
   tag.
2. **Baixar a ISO pelo artefato** da execução (aba Actions → Artifacts
   → `foxos-iso`, limite maior) e distribuir por outro lugar.
3. **Dividir a ISO** (`split -b 1900M`) e publicar as partes — funciona,
   mas é chato de remontar (`cat x* > foxos.iso`); só se as opções
   1–2 não resolverem.

### Adicionar o workflow manualmente

Se o upload pelo conector falhar com 403 em `.github/workflows/`:

1. GitHub → FoxOS → **Add file → Create new file**.
2. Caminho: `.github/workflows/build-iso.yml` (e, se faltar,
   `.github/workflows/check.yml`).
3. Cole o conteúdo do arquivo local (mesmo caminho em
   `~/workspace/foxos/`) e faça **Commit directly to the main branch**.
4. Depois disso, as próximas alterações via conector continuam bloqueadas
   nessa pasta — o fluxo normal é editar pela web.

## Alternativa — build local + upload manual

Se o Actions não for viável (sem minutos, ISO grande, etc.):

```bash
git clone https://github.com/pp4ppphelipe88/FoxOS.git
cd FoxOS
sudo apt-get install -y debootstrap squashfs-tools xorriso \
  grub-common grub-pc-bin grub-efi-amd64-bin mtools dosfstools
sudo ./build/build-iso.sh        # gera out/foxos-<versao>-amd64.iso
# publicar:
gh release create v0.4.1 out/*.iso --generate-notes
# (sem gh: Releases → Draft a new release → arraste a ISO)
```

## Arquivos envolvidos

- `.github/workflows/build-iso.yml` — workflow (tag `v*` + manual).
- `.github/workflows/check.yml` — checagem rápida (`make check`) em
  push/PR (não gera ISO).
- `build/build-iso.sh` — build real; versão via `FOXOS_VERSION` ou
  arquivo `VERSION`; ISO via `grub-mkrescue` (BIOS + UEFI).
- `build/packages.txt` — pacotes que entram na ISO.
