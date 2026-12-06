# Lenovo LOQ com Ryzen — notas de hardware (FoxOS v0.4)

Suporte a LOQ AMD, pesquisado em 2026-12-06 a partir de especificações
públicas (PSREF Lenovo e revendas). **Nada aqui foi testado em hardware
real** — nenhum LOQ Ryzen passou pelo FoxOS ainda. IDs de dispositivo
PCI não foram inventados: a detecção é por texto do `lspci` + módulo
do kernel, não por ID fixo.

## Modelo de referência: LOQ 15AHP9

| Componente | Detalhe | Status no Linux |
|---|---|---|
| CPU | AMD Ryzen 5 8645HS (6C/12T) ou Ryzen 7 8845HS (8C/16T, até 5,1 GHz) — Hawk Point, 4 nm | Suportado (kernel 6.8+); `amd_pstate` recomendado |
| GPU iGPU | Radeon 760M (8645HS) / Radeon 780M (8845HS) | `amdgpu`, em kernel — Wayland OK |
| GPU dGPU | RTX 3050 6 GB, RTX 4050 6 GB ou RTX 4060 8 GB (varia por configuração) | Driver proprietário NVIDIA 550 + PRIME, igual ao Intel |
| RAM | 8/16/32 GB DDR5-5600 (2 slots SO-DIMM, até 32 GB) | OK |
| SSD | 512 GB / 1 TB NVMe PCIe 4.0 (2x M.2) | OK |
| Tela | 15,6" IPS FHD 144 Hz ou WQHD 165 Hz, 100% sRGB (varia) | OK; 120/144/165 Hz via Wayland |
| Wi-Fi | Wi-Fi 6 (802.11ax 2x2) + BT 5.2 | `linux-firmware` |
| Áudio | Realtek ALC3287 | `snd_hda_intel` / SOF |
| Bateria | 60 Wh integrada | `upower` |
| Chip extra | LA1 (Lenovo AI Engine+) | **Sem suporte no Linux** — ignorado pelo FoxOS |
| NPU | AMD Ryzen AI (16 TOPS, no 8845HS) | **Sem uso no FoxOS v0.4** — sem stack de NPU no Ubuntu 24.04 |

## Diferenças vs. LOQ Intel (15IAX9E)

| Ponto | Intel 15IAX9E | Ryzen 15AHP9 |
|---|---|---|
| iGPU | Intel UHD (`i915`) | AMD Radeon 760M/780M (`amdgpu`) |
| Driver de CPU/freq. | `intel_pstate` | `amd_pstate` (ativo por padrão no kernel 6.8 em Zen 4) |
| Gerenciar GPU | `prime-select` (NVIDIA) | `prime-select` **só se houver dGPU NVIDIA**; sem dGPU, não se aplica |
| Offload por app | `__NV_PRIME_RENDER_OFFLOAD=1` (NVIDIA) | NVIDIA: igual; iGPU AMD: `DRI_PRIME=1` (só faz sentido com 2 GPUs AMD, raro) |
| `foxctl gpu` | hybrid/integrated/nvidia | hybrid/integrated/nvidia **se houver NVIDIA**; sem NVIDIA, o comando avisa e não faz nada |
| `foxctl run --gpu` | PRIME offload NVIDIA | Idem quando há NVIDIA; sem NVIDIA, falha com erro claro |
| BIOS | Híbrido/Integrado, sem dGPU-only, VMD desligado | Híbrido/Integrado, sem dGPU-only; **VMD não existe em AMD** (é tecnologia Intel) — não há o que desligar |
| MUX / Advanced Optimus | Ausente no 15IAX9E | **Varia por configuração** — algumas têm, outras não; verificar no PSREF da máquina antes de contar com isso |

## O que o FoxOS faz no Ryzen (v0.4)

- `hardware/lenovo-loq/detect-loq.sh` distingue a plataforma: **Intel+NVIDIA**,
  **AMD+NVIDIA**, **AMD só** ou **Intel só** (por CPU vendor + `lspci` + módulos
  carregados) e mostra `amd_pstate`/`amdgpu` quando presentes.
- `foxctl status` mostra a GPU AMD (via `lspci` + `/sys/class/drm`) e o
  driver de frequência; `foxctl gpu status` mostra o modo e avisa quando
  `prime-select` não se aplica.
- `foxctl doctor` checa `amdgpu`/`amd_pstate` quando a plataforma é AMD.
- Sem dGPU NVIDIA, o FoxOS roda só com a Radeon integrada — funciona, mas
  jogos pesados ficam limitados à iGPU (é o esperado; não inventamos
  desempenho).

## Fontes

- Lenovo PSREF LOQ 15AHP9 (psref.lenovo.com) e especificações de revendas
  (Nanoreview, Newegg, Adorama) — CPU/GPU/RAM/tela/bateria acima.
- `amdgpu` e `amd_pstate`: drivers em kernel no Linux 6.8 (Ubuntu 24.04).
