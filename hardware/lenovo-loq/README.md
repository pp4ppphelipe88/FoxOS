# Lenovo LOQ — notas de hardware (FoxOS v0.2)

Modelos-alvo: **LOQ-E / Essential / Gaming 3i**, incluindo o **LOQ 15IAX9E**.

## LOQ 15IAX9E (referência do projeto)

| Componente | Detalhe | Status no Linux |
|---|---|---|
| CPU | Intel Core i5-12450HX (Alder Lake-HX, 8C/12T) | Suportado (kernel 6.8+) |
| GPU dGPU | NVIDIA RTX 3050 6 GB (device 0x25A2) | Driver proprietário 580 (módulos pré-compilados) + PRIME |
| GPU iGPU | Intel UHD (Alder Lake-S/HX) | `i915`, Wayland OK |
| RAM | 16 GB DDR5 | OK |
| SSD | 512 GB NVMe | OK |
| Wi-Fi | Realtek / MediaTek / Intel (varia por lote) | `linux-firmware` — ver `detect-loq.sh` |
| Touchpad | I2C HID | `hid-multitouch`; se falhar, ver udev rules |
| BIOS | Só **Híbrido** ou **Integrado** — **não há dGPU-only** | Gerenciar via `foxctl gpu` (prime-select) |

## BIOS recomendado

- Modo gráfico: **Híbrido** (padrão) — o FoxOS desliga a NVIDIA quando não precisa.
- **VMD: desligado** (com VMD ligado o Linux não enxerga o NVMe/GPU direito sem driver).
- Above 4G Decoding: ligado. CSM: desligado. Secure Boot: desligado (v0.1).

## LOQ Ryzen (15AHP9) — resumo

| Componente | Detalhe |
|---|---|
| CPU | Ryzen 5 8645HS / Ryzen 7 8845HS (Hawk Point) |
| GPU iGPU | Radeon 760M / 780M (`amdgpu`, em kernel) |
| GPU dGPU | RTX 3050 / 4050 / 4060 (varia por configuração) |
| Tela | FHD 144 Hz ou WQHD 165 Hz |
| Bateria | 60 Wh |

Detalhes completos, diferenças vs. Intel e o que o FoxOS faz em cada
plataforma: ver [`ryzen.md`](ryzen.md). **Nenhum LOQ Ryzen foi testado
com o FoxOS ainda.**

## Arquivos aqui

- `detect-loq.sh` — detecta modelo, GPUs, Wi-Fi e touchpad; imprime relatório
  e distingue a plataforma (Intel+NVIDIA, AMD+NVIDIA, AMD só, Intel só).
- `ryzen.md` — notas do LOQ Ryzen (15AHP9).
- Ventoinha: ver `docs/FAN.md` — leitura real via hwmon quando houver driver;
  sem curva EC manual no kernel padrão.
- `udev/99-loq-peripherals.rules` — permissões/quirks de touchpad e controle de energia USB.
- `modprobe/nvidia-foxos.conf` — opções do driver NVIDIA (modeset, PRIME).
