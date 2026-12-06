#!/usr/bin/env bash
# FoxOS v0.4 — instala o desktop no sistema atual (Ubuntu 24.04)
set -euo pipefail
sudo apt-get update
sudo apt-get install -y hyprland waybar wofi nwg-dock-hyprland swaync hyprlock \
  hyprpaper kitty brightnessctl upower xdg-desktop-portal-hyprland polkit-kde-agent-1
mkdir -p ~/.config/hypr ~/.config/waybar
cp desktop/hyprland/hyprland.conf ~/.config/hypr/hyprland.conf
cp desktop/waybar/config.json ~/.config/waybar/config.json
cp desktop/waybar/style.css ~/.config/waybar/style.css
mkdir -p ~/.config/foxos
cp desktop/launchpad/launchpad.sh ~/.config/foxos/launchpad.sh
cp desktop/scripts/minimize.sh ~/.config/foxos/minimize.sh
chmod +x ~/.config/foxos/launchpad.sh ~/.config/foxos/minimize.sh
# Temas claro/escuro + papeis de parede (v0.4) — padrao: escuro
mkdir -p ~/.config/foxos/themes /usr/share/foxos/wallpapers 2>/dev/null || mkdir -p ~/.local/share/foxos/wallpapers
cp desktop/themes/theme-dark.conf desktop/themes/theme-light.conf ~/.config/foxos/themes/ 2>/dev/null || true
cp desktop/themes/theme-dark.conf ~/.config/foxos/theme.conf
cp desktop/waybar/style-light.css ~/.config/foxos/style-light.css 2>/dev/null || true
echo "dark" > ~/.config/foxos/theme
# Papel de parede: tenta /usr/share (precisa de sudo), senao ~/.local/share
if sudo cp desktop/wallpapers/fox-dark.svg desktop/wallpapers/fox-light.svg /usr/share/foxos/wallpapers/ 2>/dev/null; then
  WALL_DIR=/usr/share/foxos/wallpapers
else
  cp desktop/wallpapers/fox-dark.svg desktop/wallpapers/fox-light.svg ~/.local/share/foxos/wallpapers/
  WALL_DIR="$HOME/.local/share/foxos/wallpapers"
fi
cat > ~/.config/hypr/hyprpaper.conf <<EOF
preload = $WALL_DIR/fox-dark.svg
wallpaper = , $WALL_DIR/fox-dark.svg
EOF
echo "Desktop FoxOS instalado (tema escuro padrao). Escolha Hyprland na tela de login."
echo "Trocar tema: foxctl theme light | foxctl theme dark"
