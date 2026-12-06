# Build da ISO — FoxOS

Base: **Ubuntu 24.04 LTS (`noble`) amd64**, montada com `debootstrap` + chroot.

Pré-requisitos do host: `debootstrap squashfs-tools xorriso grub-common
grub-pc-bin grub-efi-amd64-bin mtools dosfstools python3-yaml`.

## Como funciona (`build-iso.sh`)

1. `debootstrap --variant=minbase noble chroot/` — sistema mínimo.
2. Dentro do chroot: instala kernel, `packages.txt`, drivers NVIDIA, firmware LOQ.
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

Ver `packages.txt`. Grupos: kernel/firmware, Wayland/Hyprland, NVIDIA, rede, ferramentas do `foxctl` (`brightnessctl`, `upower`, `tlp`, `lm-sensors`).

## Testar

```bash
make check
sudo ./build/build-iso.sh        # precisa de root + rede; demora 20-60 min
make vm
```

## Limitações da v0.2

- O instalador Calamares está incluído e configurado, mas a instalação
  completa ainda não foi testada em VM nem em hardware real (ver `installer/README.md`).
- Secure Boot desligado; a ISO é assinada apenas com as chaves do Ubuntu.
- O script não foi testado em todas as variantes de host — rode num Ubuntu 24.04 limpo ou VM.
