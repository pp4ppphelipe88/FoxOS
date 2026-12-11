#!/usr/bin/env bash
# FoxOS v0.4 — instala o desktop no sistema atual (Ubuntu 24.04)
#
# ATENCAO: o apt sozinho nao basta — hyprland e o ecossistema NAO
# existem no Ubuntu 24.04 (so a partir do 24.10). Este script habilita
# o componente universe e adiciona o PPA cppiber/hyprland antes de
# instalar (mesma correcao do build-iso.sh, ver docs/ISO-RELEASES.md).
# O dock nwg-dock-hyprland nao tem pacote no Ubuntu: e compilado do
# fonte se o `go` existir; sem Go, o desktop instala sem dock.
set -euo pipefail
sudo add-apt-repository -y universe
sudo add-apt-repository -y ppa:cppiber/hyprland
sudo apt-get update
sudo apt-get install -y hyprland hyprlock hypridle hyprpaper \
  hyprpolkitagent xdg-desktop-portal-hyprland \
  waybar wofi sway-notification-center kitty brightnessctl upower policykit-1-gnome
# Dock (opcional): compila do fonte no host se o Go existir.
if command -v go >/dev/null 2>&1; then
  if ! command -v nwg-dock-hyprland >/dev/null 2>&1; then
    echo "Dock: compilando nwg-dock-hyprland do fonte ..."
    rm -rf /tmp/nwg-dock-hyprland
    git clone --depth 1 https://github.com/nwg-piotr/nwg-dock-hyprland.git /tmp/nwg-dock-hyprland 2>/dev/null || true
    (cd /tmp/nwg-dock-hyprland && make get >/dev/null 2>&1; make build) 2>/dev/null && \
      sudo install -m 0755 /tmp/nwg-dock-hyprland/nwg-dock-hyprland /usr/local/bin/nwg-dock-hyprland && \
      echo "Dock instalado." || echo "AVISO: build do dock falhou — desktop sem dock (Waybar continua funcionando)."
  fi
else
  echo "AVISO: 'go' nao encontrado — desktop sem o dock nwg-dock-hyprland."
fi
mkdir -p ~/.config/hypr ~/.config/waybar ~/.config/foxos/themes
cp desktop/hyprland/hyprland.conf desktop/hyprland/hyprland.lua ~/.config/hypr/
cp desktop/waybar/config.json desktop/waybar/style.css ~/.config/waybar/
cp desktop/launchpad/launchpad.sh ~/.config/foxos/launchpad.sh
cp desktop/scripts/minimize.sh ~/.config/foxos/minimize.sh
chmod +x ~/.config/foxos/launchpad.sh ~/.config/foxos/minimize.sh
# Temas claro/escuro + papeis de parede (v0.4) — padrao: escuro
cp desktop/themes/theme-dark.conf desktop/themes/theme-light.conf desktop/themes/theme-dark.lua desktop/themes/theme-light.lua ~/.config/foxos/themes/
cp desktop/themes/theme-dark.conf ~/.config/foxos/theme.conf
cp desktop/themes/theme-dark.lua ~/.config/foxos/theme.lua
cp desktop/waybar/style.css desktop/waybar/style-light.css ~/.config/foxos/
echo "dark" > ~/.config/foxos/theme
echo "macos" > ~/.config/foxos/ui
# Instala temas/waybar/wallpapers/scripts em /usr/share/foxos quando houver sudo; senao usa ~/.local/share
if sudo mkdir -p /usr/share/foxos/desktop/themes /usr/share/foxos/desktop/waybar /usr/share/foxos/desktop/scripts /usr/share/foxos/wallpapers 2>/dev/null; then
  sudo cp desktop/themes/theme-dark.conf desktop/themes/theme-light.conf desktop/themes/theme-dark.lua desktop/themes/theme-light.lua /usr/share/foxos/desktop/themes/
  sudo cp desktop/waybar/style.css desktop/waybar/style-light.css /usr/share/foxos/desktop/waybar/
  sudo install -m 0755 desktop/scripts/install-end4-pc.sh /usr/share/foxos/desktop/scripts/install-end4-pc.sh
  sudo install -m 0755 desktop/scripts/install-sekaipop.sh /usr/share/foxos/desktop/scripts/install-sekaipop.sh
  sudo install -m 0755 desktop/scripts/install-archeclipse.sh /usr/share/foxos/desktop/scripts/install-archeclipse.sh
  sudo cp desktop/wallpapers/fox-dark.svg desktop/wallpapers/fox-light.svg /usr/share/foxos/wallpapers/
  WALL_DIR=/usr/share/foxos/wallpapers
else
  mkdir -p ~/.local/share/foxos/wallpapers
  cp desktop/wallpapers/fox-dark.svg desktop/wallpapers/fox-light.svg ~/.local/share/foxos/wallpapers/
  WALL_DIR="$HOME/.local/share/foxos/wallpapers"
fi
cat > ~/.config/hypr/hyprpaper.conf <<EOF
preload = $WALL_DIR/fox-dark.svg
wallpaper = , $WALL_DIR/fox-dark.svg
EOF
echo "Desktop FoxOS instalado (tema escuro padrao). Escolha Hyprland na tela de login."
echo "Trocar tema: foxctl theme light | foxctl theme dark"
