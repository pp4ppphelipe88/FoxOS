#!/usr/bin/env bash
# FoxOS v0.4 — minimizar com genie.
#
# Se o plugin hyprglass (fork com Genie.cpp) estiver carregado, usa o
# genie de verdade: `hyprctl hyprglass minimize` deforma a janela ate
# o icone do dock. Ver desktop/hyprland/hyprglass/README.md.
# Sem o plugin, cai na aproximacao da v0.2: a janela vai para o
# workspace especial `minimized` com slidefade (desliza para baixo +
# encolhe + some), que e o mais proximo de "afundar no dock" que o
# Hyprland puro permite. Detalhes: docs/ANIMATIONS.md.
# Restaurar: SUPER+SHIFT+M ou `hyprctl hyprglass restore`.
set -euo pipefail
command -v hyprctl >/dev/null 2>&1 || { echo "hyprctl nao encontrado (fora do Hyprland?)"; exit 1; }

if hyprctl plugin list 2>/dev/null | grep -qi hyprglass; then
  addr="$(hyprctl activewindow -j 2>/dev/null | python3 -c 'import json,sys; print(json.load(sys.stdin).get("address",""))' 2>/dev/null || echo "")"
  if [ -n "$addr" ]; then
    # Sem retangulo de destino conhecido, o genie mira o centro inferior
    # (dock). Restaurar: SUPER+SHIFT+M.
    hyprctl hyprglass minimize "address:$addr" 2>/dev/null || hyprctl dispatch movetoworkspacesilent special:minimized
  else
    hyprctl dispatch movetoworkspacesilent special:minimized
  fi
else
  hyprctl dispatch movetoworkspacesilent special:minimized
fi
