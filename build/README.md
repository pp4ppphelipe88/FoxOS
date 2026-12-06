# Build da ISO — FoxOS v0.1

Base: **Ubuntu 24.04 LTS (`noble`) amd64**, montada com `debootstrap` + chroot.

## Como funciona (`build-iso.sh`)

1. `debootstrap --variant=minbase noble chroot/` — sistema mínimo.
2. Dentro do chroot: instala kernel, `packages.txt`, drivers NVIDIA, firmware LOQ.
3. Copia `desktop/` e `foxctl/` para dentro da imagem (`/etc/skel` + `/usr/local/bin`).
4. `mksquashfs` do chroot para `filesystem.squashfs`.
5. Monta a ISO bootável (GRUB EFI + BIOS) com `xorriso` para `out/foxos-0.1-amd64.iso`.

## Pacotes

Ver `packages.txt`. Grupos: kernel/firmware, Wayland/Hyprland, NVIDIA, rede, ferramentas do `foxctl` (`brightnessctl`, `upower`, `tlp`, `lm-sensors`).

## Testar

```bash
make check
sudo ./build/build-iso.sh        # precisa de root + rede; demora 20-60 min
make vm
```

## Limitações da v0.1

- Sem instalador gráfico próprio (usa o live padrão; fase 2 = Calamares).
- Secure Boot desligado; a ISO é assinada apenas com as chaves do Ubuntu.
- O script não foi testado em todas as variantes de host — rode num Ubuntu 24.04 limpo ou VM.
