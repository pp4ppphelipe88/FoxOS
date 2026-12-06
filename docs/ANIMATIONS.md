# Animações — FoxOS v0.1

Objetivo: sensação do macOS — janelas que "respiram", workspaces que deslizam,
tudo com blur e cantos arredondados. Implementado no **Hyprland** (`desktop/hyprland/hyprland.conf`).

## O que existe de verdade (Hyprland)

| Efeito | Como | Config |
|---|---|---|
| Abrir/fechar janela | `popin 80%` + curva `fox` (0.05, 0.9, 0.1, 1.05) | `animation = windows, 1, 7, fox` |
| Minimizar | Slide + fade para o workspace especial (não é genie) | `SUPER+M` para `movetoworkspacesilent special` |
| Troca de workspace | Slide horizontal | `animation = workspaces, 1, 6, fox, slide` |
| Mission Control-like | Visão de workspaces (atalho `SUPER+↑`) | `togglespecialworkspace magic` |
| Blur | Fundo translúcido da Waybar e de janelas | `decoration.blur` (size 8, 2 passes) |
| Cantos arredondados | 14 px | `decoration.rounding` |
| Dock | Magnificação ao passar o mouse | `nwg-dock-hyprland` |

## O que NÃO existe (não inventado)

- **Efeito genie de verdade:** o Hyprland não tem genie nativo. Na v0.1, minimizar usa
  slide+fade. Genie real exige plugin de compositor ou animação própria — fase 2.
- **Exposé com miniaturas ao vivo:** o atalho atual abre um workspace especial;
  miniaturas ao vivo dos apps são fase 2.

## Como ajustar

Edite `desktop/hyprland/hyprland.conf`, seção `animations`, recarregue com
`hyprctl reload`. Curvas: https://easings.net (a `fox` é próxima de `easeOutBack` suave).
