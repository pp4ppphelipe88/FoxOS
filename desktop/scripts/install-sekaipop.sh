#!/usr/bin/env bash
# FoxOS — instala a UI alternativa SekaiPop (Blapples/SekaiPop via Quickshell).
# Uso: ./desktop/scripts/install-sekaipop.sh [--dry-run]
# Clona em ~/.local/share/foxos/sekaipop-src e instala a pasta sekaipop/ em
# ~/.config/quickshell/sekaipop sem sobrescrever o hyprland.lua do FoxOS.
# Nota: o repo upstream mira Arch Linux + Qt 6.7+; no Ubuntu 24.04 pode exigir
# Qt6 recente do PPA do Quickshell e e experimental.
# Para trocar entre UIs: foxctl ui macos | foxctl ui end4-pc | foxctl ui sekaipop
set -euo pipefail

DRY_RUN=0
for a in "$@"; do
  [ "$a" = "--dry-run" ] && DRY_RUN=1
done

QS_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/quickshell"
TARGET="$QS_DIR/sekaipop"
SRC_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/foxos/sekaipop-src"
REPO_URL="https://github.com/Blapples/SekaiPop.git"

as_root() {
  if [ "$(id -u)" = 0 ]; then
    "$@"
  elif [ ! -t 0 ] && command -v pkexec >/dev/null 2>&1; then
    pkexec "$@"
  else
    sudo "$@"
  fi
}

echo "== FoxOS: instalar UI SekaiPop (Quickshell) =="
echo "AVISO: SekaiPop mira Arch + Qt 6.7+; no Ubuntu 24.04 e experimental."

if ! command -v git >/dev/null 2>&1; then
  echo "ERRO: 'git' nao encontrado (instale: sudo apt install git)" >&2
  exit 1
fi

if ! command -v qs >/dev/null 2>&1; then
  echo "Quickshell ('qs') nao encontrado — instalando via ppa:avengemedia/danklinux..."
  if [ "$DRY_RUN" = 1 ]; then
    echo "[dry-run] as_root add-apt-repository -y ppa:avengemedia/danklinux"
    echo "[dry-run] as_root apt-get update"
    echo "[dry-run] as_root apt-get install -y quickshell"
  elif command -v apt-get >/dev/null 2>&1; then
    as_root add-apt-repository -y ppa:avengemedia/danklinux
    as_root apt-get update
    as_root apt-get install -y quickshell
  else
    echo "ERRO: 'qs' (Quickshell) nao instalado e apt-get indisponivel. Instale o Quickshell manualmente." >&2
    exit 1
  fi
else
  echo "OK: Quickshell ja instalado ($(command -v qs))."
fi

if [ "$DRY_RUN" = 1 ]; then
  echo "[dry-run] instalaria dependencias opcionais Ubuntu (python3-numpy jq wl-clipboard grim slurp imagemagick bc playerctl cava ...)"
  echo "[dry-run] mkdir -p $(dirname "$SRC_DIR") $QS_DIR"
  echo "[dry-run] git clone --depth 1 $REPO_URL $SRC_DIR (ou git pull se ja existir)"
  echo "[dry-run] ln -sfn $SRC_DIR/sekaipop $TARGET"
  echo "OK [dry-run]: para ativar depois, rode: foxctl ui sekaipop"
  exit 0
fi

if command -v apt-get >/dev/null 2>&1; then
  # Dependencias de runtime/QML disponiveis no Ubuntu (opcionais, nao falham se uma faltar)
  as_root apt-get install -y python3-numpy jq wl-clipboard grim slurp imagemagick bc playerctl cava 2>/dev/null || true
fi

mkdir -p "$(dirname "$SRC_DIR")" "$QS_DIR"
if [ -d "$SRC_DIR/.git" ]; then
  echo "Atualizando clone existente em $SRC_DIR..."
  git -C "$SRC_DIR" pull --ff-only || echo "AVISO: nao foi possivel atualizar; mantendo versao local."
elif [ -d "$SRC_DIR" ]; then
  echo "AVISO: $SRC_DIR ja existe (nao e repo git); mantendo diretorio atual."
else
  echo "Clonando $REPO_URL em $SRC_DIR..."
  git clone --depth 1 "$REPO_URL" "$SRC_DIR"
fi

[ -f "$SRC_DIR/sekaipop/shell.qml" ] || { echo "ERRO: sekaipop/shell.qml nao encontrado em $SRC_DIR." >&2; exit 1; }
ln -sfn "$SRC_DIR/sekaipop" "$TARGET"
[ -f "$TARGET/shell.qml" ] || { echo "ERRO: falha ao vincular $TARGET." >&2; exit 1; }

echo "OK: SekaiPop instalado em $TARGET."
echo "Para ativar: foxctl ui sekaipop"
echo "Para voltar ao padrao macOS-like: foxctl ui macos"
