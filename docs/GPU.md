# GPU no LOQ — FoxOS v0.2

## O problema do LOQ

O BIOS do Lenovo LOQ só oferece **Híbrido** ou **Integrado**. Não existe modo
"dGPU-only". Ou seja: a tela interna sempre passa pela iGPU Intel; a RTX 3050
só entra quando um app pede (PRIME offload) ou quando o `prime-select` coloca
tudo na NVIDIA (com custo de bateria).

## Como o FoxOS gerencia

```
foxctl gpu status       # mostra o modo atual (prime-select) + GPUs detectadas
foxctl gpu hybrid       # padrão: iGPU no desktop, NVIDIA sob demanda
foxctl gpu integrated   # só iGPU (máxima bateria)
foxctl gpu nvidia       # tudo na NVIDIA (jogos; gasta mais bateria)
```

- Driver: NVIDIA proprietário 550 (`nvidia-driver-550`), `nvidia-drm modeset=1`
  (ver `hardware/lenovo-loq/modprobe/nvidia-foxos.conf`).
- Offload por app (Wayland): `__NV_PRIME_RENDER_OFFLOAD=1 __GLX_VENDOR_LIBRARY_NAME=nvidia <app>`.
- `foxctl run --gpu <app>` (v0.2, implementado) faz o offload com um comando só
  e falha com erro claro se a NVIDIA não estiver detectada; `foxctl run --igpu <app>`
  roda na iGPU. Verificar com `nvidia-smi` durante a execução.

## Cuidados

- Com a NVIDIA em uso, o LOQ esquenta: use `foxctl fan performance` + `foxctl power performance`.
- Se a RTX "sumir" no Linux, cheque: VMD desligado no BIOS, `lspci | grep -i nvidia`,
  e `foxctl doctor`.
