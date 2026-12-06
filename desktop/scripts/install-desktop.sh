#!/usr/bin/env bash
# FoxOS v0.2 — instala o desktop no sistema atual (Ubuntu 24.04)
set -euo pipefail
sudo apt-get update
sudo apt-get install -y hyprland waybar wofi nwg-dock-hyprland swaync hyprlock \
  kitty brightnessctl upower xdg-desktop-portal-hyprland polkit-kde-agent-1
mkdir -p ~/.config/hypr ~/.config/waybar
cp desktop/hyprland/hyprland.conf ~/.config/hypr/hyprland.conf
cp desktop/waybar/config.json ~/.config/waybar/config.json
cp desktop/waybar/style.css ~/.config/waybar/style.css
mkdir -p ~/.config/foxos
cp desktop/launchpad/launchpad.sh ~/.config/foxos/launchpad.sh
cp desktop/scripts/minimize.sh ~/.config/foxos/minimize.sh
chmod +x ~/.config/foxos/launchpad.sh ~/.config/foxos/minimize.sh
echo "Desktop FoxOS instalado. Escolha Hyprland na tela de login."
