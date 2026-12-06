# OTA + snapshots — v0.3

Sistema de atualização do FoxOS: `ota/fox-ota` (bash). Integrado ao
Centro de Controle (página Atualizações) e ao `foxctl ota`.

## O que "OTA" significa aqui (honesto)

Não há servidor próprio de OTA nem imagem diferencial. "OTA" = **atualizar
o sistema via apt + flatpak, depois de criar um snapshot**. A versão do
FoxOS é o arquivo `VERSION` na raiz do repo (ex.: `0.3.0`): ela indica o
conjunto de configs/scripts do projeto, não um pacote do sistema.

## Comandos

```bash
fox-ota check                    # compara VERSION local x GitHub + pacotes apt atualizaveis
fox-ota status                   # versao, backend de snapshot, ultimos snapshots, pacotes
fox-ota snapshot                 # cria snapshot agora
fox-ota list                     # lista snapshots
fox-ota update [--no-snapshot]   # snapshot -> apt dist-upgrade -> flatpak update
fox-ota rollback <id|nome>       # restaura snapshot (timeshift); depois reinicie
fox-ota version
FOX_OTA_DRY_RUN=1 fox-ota update --dry-run
```

## Snapshot — qual backend, e por quê

| Backend | Quando usa | Como funciona |
|---|---|---|
| **timeshift (rsync)** — padrão | Sempre que o `timeshift` estiver instalado | Copia arquivos do sistema (exclui `/home` por padrão). Funciona em **ext4**, que é o layout padrão do instalador Calamares. |
| **snapper (btrfs)** | Só se a raiz for btrfs e o snapper estiver instalado | Snapshots de subvolume. Rollback automático **não** implementado na v0.3 (ver abaixo). |
| nenhum | Sem timeshift nem snapper | `fox-ota` avisa e não atualiza sem `--no-snapshot`. Instale: `sudo apt install timeshift`. |

## Rollback — o que acontece de verdade

- **Timeshift/rsync:** `fox-ota rollback <id>` roda
  `timeshift --restore --snapshot <id> --scripted`, que reescreve os
  arquivos do sistema com o conteúdo do snapshot. **Depois, reinicie o
  notebook.** Não é rollback de boot: se o sistema não bootar, restaure
  pelo live USB do FoxOS (instale o timeshift no live e restaure de lá).
- **Snapper/btrfs:** a v0.3 **não automatiza** o rollback — o procedimento
  depende do layout de subvolumes (`@`, `@home`) do seu disco. Use
  `snapper rollback` manualmente, com o layout documentado, ou prefira o
  timeshift.

## O que é funcional vs. esqueleto

| Item | Estado |
|---|---|
| `check` / `status` / `list` / `version` | Funcional (leitura; sem root) |
| `snapshot` (timeshift) | Funcional — testado só em dry-run no sandbox; **não testado com timeshift real** (ausente aqui) |
| `snapshot` (snapper) | Funcional (cria snapshot), rollback não automatizado |
| `update` | Funcional (apt + flatpak reais), com snapshot antes por padrão |
| `rollback` (timeshift) | Funcional (chama o timeshift), **nunca testado** — testar primeiro numa VM |
| OTA por imagem/servidor próprio | Não existe — fora do escopo da v0.3 |

## Testar em VM (antes de usar no LOQ)

1. Gere a ISO v0.3 e instale numa VM UEFI (ver `installer/README.md`).
2. Na VM: `sudo apt install timeshift && fox-ota snapshot && fox-ota list`.
3. `sudo fox-ota update` e confira que o snapshot foi criado antes.
4. `sudo fox-ota rollback <id>` e reinicie — o sistema volta ao estado do snapshot.
5. Só depois repita no LOQ físico, com backup dos seus arquivos.
