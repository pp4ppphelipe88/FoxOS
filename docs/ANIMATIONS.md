# Animações — FoxOS v0.2

Objetivo: sensação do macOS — janelas que "respiram", workspaces que deslizam,
tudo com blur e cantos arredondados. Implementado no **Hyprland** (`desktop/hyprland/hyprland.conf`).

## O que existe de verdade (Hyprland)

| Efeito | Como | Config |
|---|---|---|
| Abrir/fechar janela | `popin 80%` + curva `fox` (0.05, 0.9, 0.1, 1.05) | `animation = windows, 1, 7, fox` |
| Minimizar (genie-like) | Janela vai para o workspace especial `minimized` com slide para baixo + fade (`slidefade`, curva `genie`) — aproximação do genie, ver abaixo | `SUPER+M` → `desktop/scripts/minimize.sh`; `animation = specialWorkspace, 1, 8, genie, slidefade` |
| Restaurar minimizada | `SUPER+SHIFT+M` | `togglespecialworkspace minimized` |
| Mover janela | Curva `genie` | `animation = windowsMove, 1, 7, genie` |
| Troca de workspace | Slide horizontal | `animation = workspaces, 1, 6, fox, slide` |
| Mission Control-like | Visão de workspaces (atalho `SUPER+↑`) | `togglespecialworkspace magic` |
| Blur | Fundo translúcido da Waybar e de janelas | `decoration.blur` (size 8, 2 passes) |
| Cantos arredondados | 14 px | `decoration.rounding` |
| Dock | Magnificação ao passar o mouse | `nwg-dock-hyprland` |

## Genie: o que foi feito e o que NÃO existe

**Genie de verdade não existe no Hyprland.** No macOS, a janela se deforma
progressivamente até virar o ícone do dock. O Hyprland não deforma janelas:
não há animação de "morph" nem plugin oficial de genie. Não inventamos um.

A aproximação da v0.2 (o mais próximo possível com o compositor atual):

1. `SUPER+M` executa `desktop/scripts/minimize.sh`, que despacha a janela
   ativa para o workspace especial `minimized`.
2. A animação `specialWorkspace, 1, 8, genie, slidefade` faz a janela
   deslizar para baixo, encolher e sumir — a direção é a do dock (embaixo),
   e a curva `genie` (0.05, 0.9, 0.1, 1.0) é a mais próxima do timing do macOS.
3. `SUPER+SHIFT+M` restaura a janela do workspace especial.

**Limites honestos da aproximação:** a janela não se deforma nem "mira" no
ícone do app no dock; ela some no centro inferior da tela. Clicar no ícone
do dock não restaura a janela (o `nwg-dock-hyprland` não sabe do workspace
especial). Genie com deformação real exigiria um plugin de compositor próprio
ou outro compositor — fora do escopo da v0.2 e sem previsão no roadmap.

## O que NÃO existe (não inventado)

- **Exposé com miniaturas ao vivo:** o atalho atual abre um workspace especial;
  miniaturas ao vivo dos apps são fase 3.

## Como ajustar

Edite `desktop/hyprland/hyprland.conf`, seção `animations`, recarregue com
`hyprctl reload`. Curvas: https://easings.net (a `fox` é próxima de `easeOutBack` suave).
