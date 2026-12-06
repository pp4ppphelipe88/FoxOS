#!/usr/bin/env bash
# FoxOS v0.4 — instala o genie com deformacao (fork do hyprglass).
#
# Genie de verdade NAO vem no Hyprland nem no Ubuntu 24.04. O caminho
# real (pesquisado em 2026-12-06) e o fork do hyprglass usado pelo rice
# `nothing-liquid` (Hyprland 0.56), que tem src/Genie.cpp + genie.frag.
# Este script clona esse rice (o fork vem como submodulo `hyprglass`),
# compila o plugin e o carrega. Se qualquer passo falhar, ele aborta
# SEM mexer no desktop — a aproximacao slidefade da v0.2 continua valendo.
# Uso: ./desktop/hyprland/hyprglass/install-hyprglass.sh [--dry-run]
set -euo pipefail

DRY_RUN=0; [ "${1:-}" = "--dry-run" ] && DRY_RUN=1
SRC_DIR="${FOXOS_HYPRGLASS_SRC:-$HOME/src/nothing-liquid}"
PLUGIN_SO="$SRC_DIR/hyprglass/hyprglass.so"

echo "== FoxOS: instalar genie (fork hyprglass) =="
echo "ATENCAO: o fork do hyprglass com genie mira o Hyprland 0.56."
echo "Se a sua versao for outra, o plugin fica pausado (nao quebra nada),"
echo "mas o genie nao vai funcionar. Ver desktop/hyprland/hyprglass/README.md."
[ "$DRY_RUN" = 1 ] && { echo "[dry-run] clonaria nothing-liquid em $SRC_DIR, compilaria o submodulo hyprglass e carregaria $PLUGIN_SO. Nada foi feito."; exit 0; }
command -v hyprctl >/dev/null 2>&1 || { echo "ERRO: hyprctl nao encontrado (rode dentro do Hyprland)."; exit 1; }
echo "Hyprland: $(hyprctl version 2>/dev/null | head -1 || echo 'versao desconhecida')"

for t in git make g++ pkg-config; do
  command -v "$t" >/dev/null 2>&1 || { echo "ERRO: falta '$t' — instale as ferramentas de build do Hyprland primeiro."; exit 1; }
done

if [ ! -d "$SRC_DIR" ]; then
  echo "Clonando nothing-liquid (traz o fork hyprglass como submodulo)..."
  git clone --recurse-submodules https://github.com/shlok-shinde/nothing-liquid "$SRC_DIR"
else
  echo "Usando clone existente em $SRC_DIR"
  git -C "$SRC_DIR" submodule update --init --recursive || true
fi

[ -d "$SRC_DIR/hyprglass" ] || { echo "ERRO: submodulo 'hyprglass' nao encontrado em $SRC_DIR — o rice mudou de estrutura. Aborto."; exit 1; }
[ -f "$SRC_DIR/hyprglass/src/Genie.cpp" ] || echo "AVISO: src/Genie.cpp nao encontrado — este fork pode nao ter mais o genie. Continuo, mas confira o README."

echo "Compilando hyprglass..."
make -C "$SRC_DIR/hyprglass"
[ -f "$PLUGIN_SO" ] || { echo "ERRO: hyprglass.so nao foi gerado."; exit 1; }

echo "Carregando plugin..."
hyprctl plugin load "$PLUGIN_SO"
if hyprctl plugin list 2>/dev/null | grep -qi hyprglass; then
  echo "OK: hyprglass carregado. Teste com SUPER+M (genie) e SUPER+SHIFT+M (restaurar)."
  echo "Para carregar em todo login, adicione no hyprland.conf:"
  echo "  exec-once = hyprctl plugin load $PLUGIN_SO"
else
  echo "AVISO: plugin nao aparece em 'hyprctl plugin list' — confira a versao do Hyprland."
fi
