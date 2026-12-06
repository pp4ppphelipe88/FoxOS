# Build da ISO — FoxOS

Base: **Ubuntu 24.04 LTS (`noble`) amd64**, montada com `debootstrap` + chroot.

Pré-requisitos do host: `debootstrap squashfs-tools xorriso grub-common
grub-pc-bin grub-efi-amd64-bin mtools dosfstools python3-yaml`.

## Como funciona (`build-iso.sh`)

1. `debootstrap --variant=minbase noble chroot/` — sistema mínimo.
2. Dentro do chroot: instala kernel, `packages.txt`, NVIDIA (módulos
   pré-compilados, `packages-nvidia.txt` — sem DKMS, ver abaixo),
   PPA Hyprland (`packages-ppa.txt`), firmware LOQ. Depois verifica
   os pacotes-chave com `dpkg-query` (fonte de verdade) e os binários
   pelo host (`test -x` no caminho real dentro do chroot) — o binário
   do Hyprland é `Hyprland` (H maiúsculo). Atenção: nunca verificar
   binário com `chroot ... command -v ...`: `command` é builtin de
   shell, não binário, e o chroot falha sempre com exit 127 — foi o
   que quebrou o build duas vezes em 2026-12-06 (ver
   docs/ISO-RELEASES.md, "Falha 2026-12-06 (3)" e "(4)").
3. Copia `desktop/`, `foxctl/` e `installer/` (Calamares) para dentro da imagem
   (`/etc/skel` + `/usr/local/bin` + `/etc/calamares`).
4. `mksquashfs` do chroot para `filesystem.squashfs`.
5. Monta a ISO bootável (GRUB EFI + BIOS) com `grub-mkrescue` para
   `out/foxos-<versao>-amd64.iso` — a versão vem de `FOXOS_VERSION`
   ou do arquivo `VERSION`.

> O passo 5 antigo usava `xorriso` com imagens `eltorito.img`/`efi.img`
> que nunca eram criadas — o build falhava ali. O `grub-mkrescue` gera
> as imagens de boot (BIOS + UEFI) sozinho a partir do `grub.cfg`.

## Build no GitHub (Releases)

A ISO também é gerada pelo GitHub Actions e publicada em Releases:
ver [`docs/ISO-RELEASES.md`](../docs/ISO-RELEASES.md) e o workflow
`.github/workflows/build-iso.yml` (tag `v*` ou disparo manual).

## Pacotes

Ver `packages.txt` (só Ubuntu: main/universe/restricted),
`packages-nvidia.txt` (NVIDIA pré-compilada, sem DKMS) e
`packages-ppa.txt` (PPA `cppiber/hyprland`: hyprland, hyprlock,
hypridle, hyprpaper, hyprpolkitagent, `xdg-desktop-portal-hyprland`).
O `build-iso.sh` habilita os 4 componentes do Ubuntu dentro do
chroot e adiciona o PPA antes de instalar — o debootstrap sozinho
só cria sources com `main`, e foi isso que quebrou o build no
Actions em 2026-12-06 (ver `docs/ISO-RELEASES.md`).

**NVIDIA sem DKMS:** o `nvidia-driver-550` de hoje é só um pacote de
transição para o `nvidia-driver-580`, que depende de
`nvidia-dkms-580` — e o DKMS compilando dentro do chroot quebrou o
build no Actions em 2026-12-06 (exit 100). Por isso o driver entra
como módulos **pré-compilados** (`linux-modules-nvidia-580-generic`,
para o kernel stock 6.8.0-155) + userspace 580, num passo separado
do `build-iso.sh`, e o `validate-packages.sh` falha se `nvidia-dkms`
aparecer no conjunto a instalar. Detalhes em
`docs/ISO-RELEASES.md` ("Falha 2026-12-06 (2)").

Pacotes que **não** vão na lista (e por quê): `lupin-casper`
(removido do arquivo do Ubuntu, LP #1960457 — usar só `casper`) e
`nwg-dock-hyprland` (sem pacote no Ubuntu; compilado do fonte no
host se o `go` existir, senão a ISO sai sem dock, com aviso).
`polkit-kde-agent-1` foi trocado por `policykit-1-gnome`, que é o
agente que o `hyprland.conf` realmente executa.

## Testar

```bash
make check
sudo ./build/validate-packages.sh   # so o passo do chroot (sem ISO)
sudo ./build/build-iso.sh           # precisa de root + rede; demora 20-60 min
make vm
```

## Limitações da v0.2

## Limitações da v0.2

- O instalador Calamares está incluído e configurado, mas a instalação
  completa ainda não foi testada em VM nem em hardware real (ver `installer/README.md`).
- Secure Boot desligado; a ISO é assinada apenas com as chaves do Ubuntu.
- O script não foi testado em todas as variantes de host — rode num Ubuntu 24.04 limpo ou VM.
