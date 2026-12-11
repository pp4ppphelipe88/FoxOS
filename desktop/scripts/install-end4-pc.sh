#!/usr/bin/env bash
# FoxOS — instala a UI alternativa Material 3 (pctrade/end4-pC via Quickshell).
# Uso: ./desktop/scripts/install-end4-pc.sh [--dry-run]
# Clona em ~/.config/quickshell/end4-pC sem apagar a UI padrao macOS-like.
# Para trocar entre as duas: foxctl ui macos | foxctl ui end4-pc
set -euo pipefail

DRY_RUN=0
for a in "$@"; do
  [ "$a" = "--dry-run" ] && DRY_RUN=1
done

QS_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/quickshell"
TARGET="$QS_DIR/end4-pC"
REPO_URL="https://github.com/pctrade/end4-pC.git"

run() {
  if [ "$DRY_RUN" = 1 ]; then
    echo "[dry-run] $*"
    return 0
  fi
  "$@"
}

as_root() {
  if [ "$(id -u)" = 0 ]; then
    "$@"
  elif [ ! -t 0 ] && command -v pkexec >/dev/null 2>&1; then
    pkexec "$@"
  else
    sudo "$@"
  fi
}

echo "== FoxOS: instalar UI end4-pC (Quickshell) =="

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
    # Utilitarios opcionais usados por scripts do end4-pC (nao falha se algum faltar)
    as_root apt-get install -y jq wl-clipboard grim slurp bc imagemagick 2>/dev/null || true
  else
    echo "ERRO: 'qs' (Quickshell) nao instalado e apt-get indisponivel. Instale o Quickshell manualmente." >&2
    exit 1
  fi
else
  echo "OK: Quickshell ja instalado ($(command -v qs))."
fi

if [ "$DRY_RUN" = 1 ]; then
  echo "[dry-run] mkdir -p $QS_DIR"
  echo "[dry-run] git clone --depth 1 $REPO_URL $TARGET (ou git pull se ja existir)"
  echo "OK [dry-run]: para ativar depois, rode: foxctl ui end4-pc"
  exit 0
fi

mkdir -p "$QS_DIR"
if [ -d "$TARGET/.git" ]; then
  echo "Atualizando clone existente em $TARGET..."
  git -C "$TARGET" pull --ff-only || echo "AVISO: nao foi possivel atualizar; mantendo versao local."
elif [ -d "$TARGET" ]; then
  echo "AVISO: $TARGET ja existe (nao e repo git); mantendo diretorio atual."
else
  echo "Clonando $REPO_URL em $TARGET..."
  git clone --depth 1 "$REPO_URL" "$TARGET"
fi

[ -f "$TARGET/shell.qml" ] || { echo "ERRO: shell.qml nao encontrado em $TARGET." >&2; exit 1; }
echo "OK: end4-pC instalado em $TARGET."
echo "Para ativar: foxctl ui end4-pc"
echo "Para voltar ao padrao macOS-like: foxctl ui macos"
