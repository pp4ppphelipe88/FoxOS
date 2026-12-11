#!/usr/bin/env bash
# FoxOS — abre o terminal (kitty com fallback automatico para foot em VMs).
# Em VMs (VMware/VirtualBox/QEMU), ativa LIBGL_ALWAYS_SOFTWARE=1 para o OpenGL
# do kitty; se mesmo assim o kitty fechar logo ao abrir, cai para o `foot`
# (terminal Wayland puro, sem depender de OpenGL).
set -uo pipefail

if command -v systemd-detect-virt >/dev/null 2>&1 && systemd-detect-virt -q 2>/dev/null; then
  export LIBGL_ALWAYS_SOFTWARE=1
fi

if command -v kitty >/dev/null 2>&1; then
  kitty "$@" >/dev/null 2>&1 &
  pid=$!
  sleep 0.5
  if kill -0 "$pid" 2>/dev/null; then
    wait "$pid"
    exit $?
  fi
fi

if command -v foot >/dev/null 2>&1; then
  exec foot "$@"
fi

echo "foxos-terminal: nem kitty nem foot disponivel." >&2
exit 1
