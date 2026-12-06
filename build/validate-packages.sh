#!/usr/bin/env bash
# FoxOS — valida o passo [2/5] do build da ISO sem gerar a ISO.
# Faz exatamente o que o build-iso.sh faz no chroot (debootstrap minbase
# + sources com os 4 componentes + PPA cppiber/hyprland + apt update) e
# roda `apt-get install --simulate` nas duas listas de pacotes.
# Uso: sudo ./build/validate-packages.sh
# Requer root + rede; demora alguns minutos (debootstrap + apt update).
# Se algum pacote nao existir, o apt imprime "Unable to locate package"
# ou "no installation candidate" com o nome — e o script falha.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
CODENAME="noble"
TMP="$(mktemp -d /tmp/foxos-validate.XXXXXX)"
CHROOT="$TMP/chroot"
trap 'rm -rf "$TMP"' EXIT

[ "$(id -u)" = 0 ] || { echo "Rode com sudo."; exit 1; }
command -v debootstrap >/dev/null 2>&1 || { echo "FALTA: debootstrap (apt install debootstrap)"; exit 1; }

echo "== FoxOS validate-packages (noble) =="
echo "[1/3] debootstrap $CODENAME (minbase) em $CHROOT ..."
debootstrap --variant=minbase "$CODENAME" "$CHROOT" http://archive.ubuntu.com/ubuntu/ >/dev/null
echo "[2/3] sources com main/restricted/universe/multiverse + PPA Hyprland ..."
cat > "$CHROOT/etc/apt/sources.list.d/ubuntu.sources" <<SOURCES
Types: deb
URIs: http://archive.ubuntu.com/ubuntu/
Suites: noble noble-updates noble-security
Components: main restricted universe multiverse
Signed-By: /usr/share/keyrings/ubuntu-archive-keyring.gpg
SOURCES
rm -f "$CHROOT/etc/apt/sources.list"
chroot "$CHROOT" apt-get update
chroot "$CHROOT" apt-get install -y --no-install-recommends software-properties-common gnupg
chroot "$CHROOT" add-apt-repository -y ppa:cppiber/hyprland
chroot "$CHROOT" apt-get update
echo "[3/3] simulando instalacao das listas de pacotes ..."
cp "$ROOT/build/packages.txt" "$CHROOT/tmp/packages.txt"
cp "$ROOT/build/packages-ppa.txt" "$CHROOT/tmp/packages-ppa.txt"
# shellcheck disable=SC2046
chroot "$CHROOT" apt-get install -s --no-install-recommends $(grep -v '^#' "$CHROOT/tmp/packages.txt" | grep -v '^$') | tail -5
# shellcheck disable=SC2046
chroot "$CHROOT" apt-get install -s --no-install-recommends $(grep -v '^#' "$CHROOT/tmp/packages-ppa.txt" | grep -v '^$') | tail -5
echo "OK: todos os pacotes de packages.txt e packages-ppa.txt existem para noble."
echo "Proximo passo: sudo ./build/build-iso.sh (gera a ISO completa)."
