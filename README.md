# 🦊 FoxOS

**FoxOS é uma distribuição Linux inspirada no macOS, otimizada para notebooks Lenovo LOQ.**
Versão atual: **v0.1 — scaffold inicial** (projeto real e estruturado, ainda não é um SO completo pronto para uso diário).

> ⚠️ Honestidade de v0.1: isto é a fundação — base, build da ISO, desktop, animações e ferramentas de gerenciamento do LOQ. A ISO gerada pelo `build/build-iso.sh` é uma imagem live funcional em VM, mas o polimento (instalador gráfico, loja de apps, testes em hardware real) está no roadmap das fases 2 e 3.

## Visão

- **Visual macOS-like, sem ser macOS:** barra superior (menu bar), dock central com magnificação, Launchpad, Mission Control (visão de workspaces), cantos arredondados, blur e animações suaves — tudo sobre Wayland.
- **Foco LOQ:** Lenovo LOQ-E / Essential / Gaming 3i, incluindo o **LOQ 15IAX9E** (Intel Core i5-12450HX, RTX 3050 6 GB, 16 GB DDR5). O BIOS do LOQ só oferece modo **híbrido ou integrado** (sem dGPU-only) — o FoxOS gerencia isso em software.
- **Performance e bateria:** Wayland + Hyprland (leve), GPU híbrida por padrão, perfis de energia e ventoinha pensados para jogo e para uso no dia a dia.

## Base Linux — por que Ubuntu 24.04 LTS

| Critério | Decisão |
|---|---|
| Base | **Ubuntu 24.04 LTS** (`noble`) |
| Por quê | Suporte longo (até 2029), drivers NVIDIA proprietários empacotados e testados, firmware Wi-Fi/Bluetooth dos LOQ (Realtek/MediaTek/Intel) nos repositórios, `prime-select`/`ubuntu-drivers` para GPU híbrida, e base enorme de pacotes `.deb` |
| Kernel | Linux 6.8 (HWE disponível) — bom suporte a Alder Lake-HX (i5-12450HX) e RTX 3050 |
| Alternativas consideradas | Debian 13 (mais enxuto, mas NVIDIA/firmware dão mais trabalho); Arch (rolling, quebra mais fácil num notebook de uso diário) |
| Build da ISO | `debootstrap` + chroot + `mksquashfs` + `xorriso` (ver `build/build-iso.sh`) — sem ferramentas gráficas proprietárias |

## Requisitos de hardware (alvo)

| Item | Mínimo | Recomendado / testado |
|---|---|---|
| Notebook | Lenovo LOQ (qualquer linha LOQ-E / Essential / Gaming 3i) | **LOQ 15IAX9E** |
| CPU | Intel Core i5 12ª gen / Ryzen 5 7000 | i5-12450HX |
| GPU | Intel UHD / AMD integrada | RTX 3050 6 GB + iGPU Intel (híbrido) |
| RAM | 8 GB | 16 GB DDR5 |
| Armazenamento | 32 GB livres | SSD NVMe 512 GB |
| BIOS | UEFI, Secure Boot desligado na v0.1 | **VMD desligado**, modo gráfico **Híbrido** |
| Rede | Wi-Fi | Wi-Fi 6 (firmware em `hardware/lenovo-loq/`) |

## Estrutura do projeto

```
FoxOS/
├── build/                 # build da ISO (build-iso.sh, packages.txt, Makefile)
├── desktop/               # Hyprland + Waybar + dock + Launchpad + animações
│   ├── hyprland/          # hyprland.conf (animações, blur, workspaces)
│   ├── waybar/            # barra superior estilo macOS
│   ├── dock/              # dock estilo macOS (nwg-dock-hyprland)
│   └── launchpad/         # grade de apps estilo Launchpad
├── foxctl/                # CLI de gerenciamento do sistema/LOQ
├── hardware/lenovo-loq/   # detecção, udev rules, modprobe, notas de hardware
├── docs/                  # ROADMAP.md, ANIMATIONS.md, GPU.md
└── Makefile               # make build | make vm | make check | make clean
```

## Como compilar / testar em VM

Pré-requisitos (host Ubuntu/Debian): `debootstrap mksquashfs xorriso qemu-system-x86 curl git make`.

```bash
git clone https://github.com/pp4ppphelipe88/FoxOS.git
cd FoxOS
make check        # valida scripts (bash -n) e configs
make build        # gera out/foxos-0.1-amd64.iso  (demora; precisa de sudo/rede)
make vm           # boota a ISO no QEMU (8 GB RAM, KVM se disponível)
make clean
```

> O `make build` baixa pacotes do Ubuntu e monta a ISO. Na v0.1 o instalador é o
> instalador live padrão; o instalador gráfico próprio do FoxOS é fase 2.

Detalhes do build: ver [`build/README.md`](build/README.md).

## O que o v0.1 já tem (funcional vs. esqueleto)

| Área | Estado |
|---|---|
| Build da ISO (Ubuntu 24.04, live) | Funcional (script real, testar em VM) |
| Desktop Hyprland + Waybar + dock | Configs reais, prontas para instalar |
| Animações (abrir/fechar, minimizar, workspaces, blur) | Configuradas no Hyprland — ver `docs/ANIMATIONS.md` |
| `foxctl` (GPU, ventoinha, energia, brilho, bateria, drivers, update) | Esqueleto funcional: `status`/`battery`/`drivers` leem o hardware real; troca de GPU usa `prime-select` quando disponível |
| Detecção e udev do LOQ | Scripts e rules reais; testar no hardware |
| Instalador gráfico, Fox Store, contas | Fase 2 — não existe ainda |

## Roadmap

- **Fase 1 — v0.1 (esta):** base Ubuntu, ISO live, Hyprland + animações, `foxctl` básico, suporte LOQ 15IAX9E.
- **Fase 2 — v0.2:** instalador gráfico (Calamares), `foxctl` com perfis de ventoinha reais via ACPI Lenovo, NVIDIA PRIME offload por app, testes em hardware LOQ real, correções de Wi-Fi/touchpad.
- **Fase 3 — v0.3:** Fox Store, centro de controle gráfico, temas, atualizações OTA, suporte a mais modelos LOQ (Ryzen) e testes de bateria/jogos.

Ver [`docs/ROADMAP.md`](docs/ROADMAP.md).

## Contribuindo

PRs são bem-vindos. Rode `make check` antes de enviar. Não suba ISOs nem binários no repo.

## Licença

MIT — ver [`LICENSE`](LICENSE).
