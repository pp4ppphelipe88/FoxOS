#!/usr/bin/env bash
# FoxOS — detecta hardware Lenovo LOQ e imprime relatorio (v0.4)
# Distingue a plataforma: Intel+NVIDIA, AMD+NVIDIA, AMD so ou Intel so,
# por CPU vendor + lspci + modulos carregados. Nao usa IDs PCI fixos
# inventados: a deteccao e por texto do lspci e do kernel.
set -uo pipefail
echo "== FoxOS detect-loq =="
echo "Fabricante: $(cat /sys/class/dmi/id/sys_vendor 2>/dev/null || echo '?')"
echo "Modelo:     $(cat /sys/class/dmi/id/product_name 2>/dev/null || echo '?')"
echo "BIOS:       $(cat /sys/class/dmi/id/bios_version 2>/dev/null || echo '?')"
if ! grep -qi lenovo /sys/class/dmi/id/sys_vendor 2>/dev/null; then
  echo "AVISO: hardware nao-Lenovo — a 'plataforma' abaixo e so uma heuristica (CPU+GPU), nao um LOQ."
fi
echo

cpu_vendor="desconhecido"
grep -qi 'AuthenticAMD' /proc/cpuinfo 2>/dev/null && cpu_vendor="AMD"
grep -qi 'GenuineIntel' /proc/cpuinfo 2>/dev/null && cpu_vendor="Intel"
echo "CPU vendor: $cpu_vendor"
grep -m1 'model name' /proc/cpuinfo 2>/dev/null || true
echo

echo "-- GPUs --"
lspci -nn 2>/dev/null | grep -i -E 'vga|3d controller' || echo "lspci indisponivel"
has_nvidia=0; has_amd_gpu=0; has_intel_gpu=0
lspci -nn 2>/dev/null | grep -qi nvidia && has_nvidia=1
lspci -nn 2>/dev/null | grep -i -E 'vga|3d' | grep -qi amd && has_amd_gpu=1
lspci -nn 2>/dev/null | grep -i -E 'vga|3d' | grep -qi intel && has_intel_gpu=1
echo
echo "-- Plataforma detectada --"
if [ "$cpu_vendor" = AMD ] && [ "$has_nvidia" = 1 ]; then
  echo "AMD+NVIDIA (LOQ Ryzen com dGPU, ex.: 15AHP9 — ver hardware/lenovo-loq/ryzen.md)"
elif [ "$cpu_vendor" = AMD ]; then
  echo "AMD so (LOQ Ryzen sem dGPU — so Radeon integrada)"
elif [ "$cpu_vendor" = Intel ] && [ "$has_nvidia" = 1 ]; then
  echo "Intel+NVIDIA (LOQ Intel, ex.: 15IAX9E)"
else
  echo "Intel so (sem dGPU NVIDIA detectada)"
fi
echo "  amdgpu:  $(lsmod 2>/dev/null | grep -q '^amdgpu' && echo carregado || echo 'nao carregado')"
echo "  i915:    $(lsmod 2>/dev/null | grep -q '^i915' && echo carregado || echo 'nao carregado')"
echo "  nvidia:  $(lsmod 2>/dev/null | grep -q '^nvidia' && echo carregado || echo 'nao carregado')"
echo "  amd_pstate: $(grep -m1 . /sys/devices/system/cpu/cpufreq/policy0/scaling_driver 2>/dev/null || echo 'nao detectado')"
echo "  VMD (só Intel): $(lspci -nn 2>/dev/null | grep -qi 'VMD\|Volume Management' && echo 'presente — desligue no BIOS' || echo 'ausente')"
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
echo
echo "-- Ventoinha (ver docs/FAN.md) --"
lsmod 2>/dev/null | grep -i -E 'yogafan|legion|ideapad' || echo "nenhum modulo Lenovo de ventoinha carregado"
for hw in /sys/class/hwmon/hwmon*/fan*_input; do [ -r "$hw" ] && echo "  $hw: $(cat "$hw") RPM"; done
