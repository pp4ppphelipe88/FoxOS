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

- Driver: NVIDIA proprietário **580**, módulos **pré-compilados**
  (`linux-modules-nvidia-580-generic`, para o kernel stock) + userspace
  580, `nvidia-drm modeset=1` (ver `hardware/lenovo-loq/modprobe/nvidia-foxos.conf`).
  O `nvidia-driver-550` não é mais usado: hoje ele é só transição para o
  580, que depende de DKMS — e DKMS dentro do chroot quebrou o build da
  ISO em 2026-12-06 (ver `docs/ISO-RELEASES.md`). Depois de instalar o
  FoxOS, `foxctl drivers` (`ubuntu-drivers autoinstall`) instala o driver
  completo no sistema já instalado, se for preciso.
- Offload por app (Wayland): `__NV_PRIME_RENDER_OFFLOAD=1 __GLX_VENDOR_LIBRARY_NAME=nvidia <app>`.
- `foxctl run --gpu <app>` (v0.2, implementado) faz o offload com um comando só
  e falha com erro claro se a NVIDIA não estiver detectada; `foxctl run --igpu <app>`
  roda na iGPU. Verificar com `nvidia-smi` durante a execução.

## Cuidados

- Com a NVIDIA em uso, o LOQ esquenta: use `foxctl fan performance` + `foxctl power performance`.
- Se a RTX "sumir" no Linux, cheque: VMD desligado no BIOS, `lspci | grep -i nvidia`,
  e `foxctl doctor`.

## LOQ Ryzen (15AHP9) — GPU AMD

A iGPU é a Radeon 760M/780M, driver **`amdgpu` em kernel** — não precisa
instalar driver (só `linux-firmware`). Detalhes em
`hardware/lenovo-loq/ryzen.md`.

- Com dGPU NVIDIA (RTX 3050/4050/4060): tudo acima vale igual —
  `prime-select` gerencia a NVIDIA, `foxctl run --gpu` faz o offload.
  A iGPU AMD é só o "display" (como a Intel no 15IAX9E).
- Sem dGPU NVIDIA: `foxctl gpu` avisa que `prime-select` não se aplica
  e não faz nada; `foxctl run --gpu` falha com erro claro. A Radeon
  integrada roda tudo — jogos pesados ficam limitados a ela (esperado).
- Offload AMD (só relevante com 2 GPUs AMD, raro no LOQ):
  `DRI_PRIME=1 <app>`.
- **VMD não existe em AMD** — é tecnologia Intel. Se o `detect-loq.sh`
  mostrar "VMD ausente" num Ryzen, está certo.
- NPU Ryzen AI: sem uso no FoxOS v0.4 (sem stack no Ubuntu 24.04).
