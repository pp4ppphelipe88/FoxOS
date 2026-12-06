#!/usr/bin/env bash
# FoxOS v0.2 — "minimizar genie-like" no Hyprland.
#
# Genie de verdade (a janela se deformando ate virar o icone do dock, como
# no macOS) NAO existe no Hyprland: o compositor nao deforma janelas.
# O que este script faz e a aproximacao documentada em docs/ANIMATIONS.md:
# a janela ativa vai para o workspace especial `minimized` com a animacao
# `specialWorkspace ... slidefade` (desliza para baixo + encolhe + some),
# que e o movimento mais proximo de "afundar no dock" que o Hyprland permite.
# Restaurar: SUPER+SHIFT+M (ver hyprland.conf) ou pelo Launchpad.
set -euo pipefail
command -v hyprctl >/dev/null 2>&1 || { echo "hyprctl nao encontrado (fora do Hyprland?)"; exit 1; }
hyprctl dispatch movetoworkspacesilent special:minimized
