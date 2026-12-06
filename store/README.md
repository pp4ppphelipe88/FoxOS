# Fox Store — v0.3

Loja gráfica do FoxOS. A GUI (`store/fox-store.py`, GTK4/libadwaita) é só
a interface; o trabalho real é do backend `store/foxstore` (CLI em Python).

## O que é — e o que NÃO é

- **É** um frontend sobre fontes que já existem: **apt (Ubuntu 24.04)** e
  **Flathub (flatpak)**, mais **web apps** (atalho `.desktop` que abre a URL).
- **NÃO é** um repositório próprio de pacotes. O FoxOS não hospeda `.deb`
  nem runtime próprio; o catálogo (`store/catalog.json`) só aponta para IDs
  reais dessas fontes, verificados em 2026-12-06.

## Catálogo inicial (17 apps)

| Categoria | Apps |
|---|---|
| Navegadores | Firefox (apt/Flatpak), Brave, Chromium (Flatpak) |
| Comunicação | Discord, Telegram, Thunderbird (apt/Flatpak), **Foxcord** (web app) |
| Jogos | Steam (apt/Flatpak), Lutris, Heroic (Flatpak) |
| Desenvolvimento | VS Code (Flatpak; apt exige o repo da Microsoft, não configurado) |
| Multimídia | VLC, OBS Studio, GIMP, Kdenlive (apt/Flatpak), Spotify (Flatpak) |
| Produtividade | LibreOffice (apt/Flatpak) |

Foxcord é a plataforma do Pedro — entra como web app apontando para
`https://foxcord.tail8e15bf.ts.net`.

## Uso

```bash
foxstore list [--category Jogos] [--installed]
foxstore search steam
foxstore info steam
foxstore install steam            # prefere flatpak; --source apt|flatpak|webapp
foxstore remove steam
foxstore status                   # apt/flatpak/flathub OK? quantos instalados
foxstore update                   # apt update + flatpak update
```

- Instalação **apt** precisa de root (`sudo`).
- Instalação **flatpak** sem root usa `--user`; com root, `--system`.
  Se o Flathub não estiver configurado, o `foxstore` avisa o comando para
  adicioná-lo — ele não adiciona repositório sozinho sem avisar.
- Web app cria `~/.local/share/applications/foxos-<id>.desktop`.

## GUI

```bash
python3 store/fox-store.py   # ou "Fox Store" no Launchpad
```

Busca, filtro por categoria, botão Instalar/Remover por app e estado
"instalado (fonte)". Requer `python3-gi gir1.2-gtk-4.0 gir1.2-adw-1`
(já em `build/packages.txt`). Sem GTK, o script avisa e indica o CLI.

## Limitações (honestas, v0.3)

- Sem capturas de tela, avaliações, nem "destaques" — o catálogo é uma
  lista curada, não uma loja com servidor.
- Sem fila de downloads nem progresso: a instalação roda e o botão só
  atualiza no fim.
- Sem verificação de assinatura além da que apt/flatpak já fazem.
- Adicionar um app = editar `store/catalog.json` (com `apt` e/ou `flatpak`
  reais) e rodar `foxstore list` para validar.
