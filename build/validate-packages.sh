#!/usr/bin/env bash
# FoxOS — valida o passo [2/5] do build da ISO sem gerar a ISO.
# Faz exatamente o que o build-iso.sh faz no chroot (debootstrap minbase
# + sources com os 4 componentes + PPA cppiber/hyprland + apt update) e
# roda `apt-get install --simulate` nas tres listas de pacotes
# (Ubuntu, NVIDIA pre-compilada e PPA).
#
# LIMITE HONESTO: a simulacao so prova RESOLUCAO (o pacote existe e
# as dependencias fecham). Ela NAO roda postinsts — por isso a falha
# do DKMS da NVIDIA em 2026-12-06 passou por aqui antes. A protecao
# real contra aquilo e nao instalar DKMS: o script falha se
# `nvidia-dkms` aparecer no conjunto a instalar (ver abaixo).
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
cp "$ROOT/build/packages-nvidia.txt" "$CHROOT/tmp/packages-nvidia.txt"
cp "$ROOT/build/packages-ppa.txt" "$CHROOT/tmp/packages-ppa.txt"
# shellcheck disable=SC2046
chroot "$CHROOT" apt-get install -s --no-install-recommends $(grep -v '^#' "$CHROOT/tmp/packages.txt" | grep -v '^$') > "$TMP/sim-ubuntu.txt"
tail -5 "$TMP/sim-ubuntu.txt"
# A NVIDIA pre-compilada NAO pode puxar DKMS: se nvidia-dkms aparecer
# no conjunto a instalar, o build vai quebrar no chroot igual em
# 2026-12-06 (ver docs/ISO-RELEASES.md, "Falha 2026-12-06 (2)").
# shellcheck disable=SC2046
chroot "$CHROOT" apt-get install -s --no-install-recommends $(grep -v '^#' "$CHROOT/tmp/packages-nvidia.txt" | grep -v '^$') > "$TMP/sim-nvidia.txt"
tail -5 "$TMP/sim-nvidia.txt"
if grep -q '^Inst nvidia-dkms' "$TMP/sim-ubuntu.txt" "$TMP/sim-nvidia.txt"; then
  echo "ERRO: nvidia-dkms no conjunto a instalar — o build vai quebrar no chroot."
  echo "Ver docs/ISO-RELEASES.md (Falha 2026-12-06 (2))."
  exit 1
fi
# shellcheck disable=SC2046
chroot "$CHROOT" apt-get install -s --no-install-recommends $(grep -v '^#' "$CHROOT/tmp/packages-ppa.txt" | grep -v '^$') | tail -5
echo "OK: todos os pacotes de packages.txt, packages-nvidia.txt e packages-ppa.txt existem para noble."
echo "OK: nenhum nvidia-dkms no conjunto a instalar."
echo "Proximo passo: sudo ./build/build-iso.sh (gera a ISO completa)."
