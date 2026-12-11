# Instalador — FoxOS v0.2 (Calamares)

O FoxOS usa o **Calamares 3.3.5** (pacote `calamares` do Ubuntu 24.04) como
instalador gráfico. Não foi criado um instalador próprio do zero: o Calamares
já resolve particionamento (manual e automático), criação de usuário e
bootloader UEFI, e é o instalador usado por várias distros baseadas em Ubuntu.

## Arquivos

| Arquivo | Para onde vai | O que faz |
|---|---|---|
| `calamares/settings.conf` | `/etc/calamares/settings.conf` | Ordem dos passos: boas-vindas, idioma, teclado, partição, usuário, resumo, instalação |
| `calamares/branding.desc` | `/etc/calamares/branding/foxos/` | Nome, versão, cores (roxo/laranja FoxOS) |
| `calamares/modules/partition.conf` | `/etc/calamares/modules/` | EFI 512 MiB, swap padrão = tamanho da RAM (hibernar) |
| `calamares/modules/unpackfs.conf` | `/etc/calamares/modules/` | Descompacta `/cdrom/casper/filesystem.squashfs` para `/` |
| `calamares/modules/bootloader.conf` | `/etc/calamares/modules/` | GRUB UEFI, entrada "FoxOS", fallback EFI |
| `calamares/modules/users.conf` | `/etc/calamares/modules/` | Grupos padrão (sudo, audio, video...) |
| `calamares/modules/finished.conf` | `/etc/calamares/modules/` | Oferece reiniciar ao fim |
| `install-calamares.sh` | — | Instala o Calamares e copia a config; valida o YAML |
| `foxos-installer.desktop` | `/usr/share/applications/` | Atalho "Instalar FoxOS" no live |

O `build/build-iso.sh` já inclui o Calamares na ISO (ver `build/packages.txt`)
e copia estes arquivos para dentro da imagem.

## Particionamento recomendado (LOQ, SSD NVMe 512 GB)

| Partição | Tamanho | Sistema de arquivos | Obs. |
|---|---|---|---|
| EFI System | 512 MiB | FAT32 | `/boot/efi` |
| `/` (raiz) | 60 GiB ou mais | ext4 | Sistema + apps |
| swap | = RAM (16 GiB no 15IAX9E) | swap | Permite hibernar |
| `/home` | restante do disco | ext4 | Dados separados — **só no particionamento manual** |

No modo automático ("Apagar disco"), o Calamares cria EFI + `/` e o swap
escolhido; `/home` separado não é criado automaticamente — limitação do
Calamares, não do FoxOS.

## Como testar em VM

Pré-requisitos: QEMU/KVM, ISO gerada com `make build` (ou `sudo ./build/build-iso.sh`).

```bash
# VM UEFI (recomendado — testa o caminho EFI de verdade):
qemu-system-x86_64 -enable-kvm -m 8192 -smp 4 -cdrom out/foxos-0.2-amd64.iso \
  -boot d -drive file=/tmp/foxos-test.qcow2,format=qcow2 \
  -bios /usr/share/OVMF/OVMF_CODE_4M.fd -vga virtio -display gtk,gl=on
# (crie o disco antes: qemu-img create -f qcow2 /tmp/foxos-test.qcow2 60G)
```

1. Boot na ISO live, abra **Instalar FoxOS** (ou rode `foxos-installer -d` no terminal).
2. Teste o particionamento automático num disco vazio **e** o manual com o
   layout da tabela acima (EFI + `/` + swap + `/home`).
3. Complete a instalação, reinicie, e confira: boot pelo GRUB, login no
   Hyprland, Wi-Fi, `foxctl doctor`.

> ⚠️ **Não testado ainda:** a instalação completa em VM e em hardware real
> ainda não foi executada — ver `docs/TESTING-LOQ.md`. O Calamares 3.3.5 é
> o da base Ubuntu 24.04; a lista de módulos em `settings.conf` deve ser
> validada com `sudo calamares -d` na VM antes da ISO final, porque um
> módulo ausente só aparece no log de debug.
