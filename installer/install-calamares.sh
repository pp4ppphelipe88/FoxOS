#!/usr/bin/env bash
# FoxOS v0.2 — instala o Calamares no sistema live e copia a config do FoxOS.
# Uso (dentro do live / no chroot do build): sudo ./installer/install-calamares.sh
# Nao executa o instalador; so prepara. Para testar: sudo calamares -d
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
CAL_DIR="/etc/calamares"

[ "$(id -u)" = 0 ] || { echo "Rode com sudo."; exit 1; }

echo "== instalando calamares =="
apt-get update
apt-get install -y calamares qtwayland5 xwayland x11-xserver-utils

echo "== copiando config FoxOS para $CAL_DIR =="
mkdir -p "$CAL_DIR/modules" "$CAL_DIR/branding/foxos"
cp "$ROOT/installer/calamares/settings.conf" "$CAL_DIR/settings.conf"
cp "$ROOT/installer/calamares/branding.desc" "$CAL_DIR/branding/foxos/branding.desc"
cp "$ROOT/installer/calamares/modules/"*.conf "$CAL_DIR/modules/"

echo "== validando YAML =="
python3 - "$CAL_DIR" <<'PY'
import sys, yaml, pathlib
d = pathlib.Path(sys.argv[1])
bad = []
for f in sorted(d.rglob("*.conf")) + sorted(d.rglob("*.desc")):
    try:
        yaml.safe_load(f.read_text())
    except Exception as e:
        bad.append(f"{f}: {e}")
for f in sorted(d.rglob("*.conf")) + sorted(d.rglob("*.desc")):
    print("OK", f)
if bad:
    print("YAML INVALIDO:"); print("\n".join(bad)); sys.exit(1)
PY

echo "== atalho na area de trabalho =="
mkdir -p /usr/share/applications /etc/skel/Desktop
install -m 0755 "$ROOT/installer/foxos-installer.sh" /usr/local/bin/foxos-installer
cp "$ROOT/installer/foxos-installer.desktop" /usr/share/applications/foxos-installer.desktop
cp "$ROOT/installer/foxos-installer.desktop" /etc/skel/Desktop/ 2>/dev/null || true

echo "OK. Teste com: foxos-installer -d"
