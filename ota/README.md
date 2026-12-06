# OTA — v0.3

`ota/fox-ota`: atualização do sistema (apt + flatpak) com snapshot antes
(timeshift/rsync por padrão, snapper em btrfs). Ver `docs/OTA.md` para o
que é funcional, o que é esqueleto e como testar numa VM antes do LOQ.

```bash
fox-ota status
fox-ota check
sudo fox-ota snapshot
sudo fox-ota update            # snapshot -> apt dist-upgrade -> flatpak update
fox-ota list
sudo fox-ota rollback <id>     # depois, reinicie
```

Instalação: `make install-ota` (copia `fox-ota` para `/usr/local/bin` e
`VERSION` para `/usr/share/foxos/VERSION`). O build da ISO já inclui
ambos (ver `build/build-iso.sh`).
