#!/usr/bin/env bash
# FoxOS — launcher do Calamares em sessao Wayland/Hyprland (via XWayland).
# Apps graficos rodando como root via sudo nao conseguem acessar o socket
# Wayland do usuario; liberar XWayland para root via xhost e usar xcb resolve.
set -euo pipefail

if command -v xhost >/dev/null 2>&1 && [ -n "${DISPLAY:-}" ]; then
  xhost +SI:localuser:root >/dev/null 2>&1 || true
fi

if [ "$(id -u)" = 0 ]; then
  exec env QT_QPA_PLATFORM="${QT_QPA_PLATFORM:-xcb}" calamares "$@"
else
  exec sudo -E env QT_QPA_PLATFORM="${QT_QPA_PLATFORM:-xcb}" calamares "$@"
fi
