#!/usr/bin/env bash
# FoxOS — detecta hardware Lenovo LOQ e imprime relatorio
set -uo pipefail
echo "== FoxOS detect-loq =="
echo "Fabricante: $(cat /sys/class/dmi/id/sys_vendor 2>/dev/null || echo '?')"
echo "Modelo:     $(cat /sys/class/dmi/id/product_name 2>/dev/null || echo '?')"
echo "BIOS:       $(cat /sys/class/dmi/id/bios_version 2>/dev/null || echo '?')"
echo
echo "-- GPUs --"
lspci -nn 2>/dev/null | grep -i -E 'vga|3d controller' || echo "lspci indisponivel"
echo
echo "-- Rede --"
lspci -nn 2>/dev/null | grep -i -E 'network|wireless' || echo "sem placa PCI de rede"
lsusb 2>/dev/null | grep -i -E 'wireless|bluetooth|realtek|mediatek' || true
echo
echo "-- Touchpad / HID --"
ls /sys/bus/i2c/devices/ 2>/dev/null | head -5 || true
grep -i -m2 touchpad /proc/bus/input/devices 2>/dev/null || echo "touchpad nao listado em /proc/bus/input/devices"
echo
echo "-- Bateria --"
upower -e 2>/dev/null | grep -i battery || echo "sem bateria (upower)"
