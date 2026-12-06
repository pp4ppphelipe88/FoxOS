# Temas claro/escuro — FoxOS v0.4

Tema completo (Hyprland + Waybar + papel de parede + apps GTK), trocado
com um comando e persistido entre sessões.

## Como trocar

```bash
foxctl theme dark    # padrão
foxctl theme light
foxctl theme status  # mostra o tema atual
```

Também dá para trocar no **Centro de Controle → Aparência**.

## O que cada tema muda

| Área | Escuro | Claro |
|---|---|---|
| Hyprland (bordas/sombra) | `desktop/themes/theme-dark.conf` (laranja/roxo) | `desktop/themes/theme-light.conf` |
| Waybar | `desktop/waybar/style.css` | `desktop/waybar/style-light.css` |
| Papel de parede | `desktop/wallpapers/fox-dark.svg` | `desktop/wallpapers/fox-light.svg` |
| Apps GTK (Store, Centro de Controle) | `color-scheme: prefer-dark` via gsettings | `color-scheme: prefer-light` via gsettings |
| Dock (nwg-dock-hyprland) | segue o tema do sistema (GTK) | idem |

## Como funciona (implementação)

- A escolha fica em `~/.config/foxos/theme` (`dark` ou `light`).
- `foxctl theme` escreve `~/.config/foxos/theme.conf` a partir do
  template do tema, copia o CSS certo da Waybar, escreve
  `~/.config/hypr/hyprpaper.conf` com o papel de parede do tema,
  ajusta o `gsettings` (GNOME `color-scheme` + `gtk-theme`) e
  recarrega o Hyprland (`hyprctl reload`) e a Waybar.
- O `hyprland.conf` carrega o tema por último (`source =
  ~/.config/foxos/theme.conf`), então as cores do tema vencem os padrões.
- Os papéis de parede são **SVG próprios do FoxOS** (arte geométrica da
  raposa, v0.4) — vetoriais, leves, sem binário no repo. Não são fotos
  nem arte gerada por IA: são formas simples desenhadas à mão no SVG.

## Limites honestos

- O `nwg-dock-hyprland` não tem tema claro/escuro próprio: ele segue
  o tema GTK do sistema, então muda junto, mas não é idêntico ao resto.
- Apps que não usam libadwaita/GTK4 podem ignorar o `color-scheme`.
- O Hyprland 0.57 removeu o formato `hyprland.conf` (só Lua) — ver
  `docs/ANIMATIONS.md`. No Ubuntu 24.04 (Hyprland antigo) o tema
  funciona como descrito; numa atualização para 0.57+, o `source =`
  precisará migrar para Lua.
