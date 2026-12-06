# 🦊 FoxOS

**FoxOS é uma distribuição Linux inspirada no macOS, otimizada para notebooks Lenovo LOQ.**
Versão atual: **v0.3 — Fox Store, Centro de Controle gráfico e OTA com snapshots** (projeto real e estruturado, ainda não é um SO completo pronto para uso diário).

> ⚠️ Honestidade de v0.3: isto é a fundação — base, build da ISO, desktop, animações, loja, centro de controle e OTA. A ISO gerada pelo `build/build-iso.sh` é uma imagem live funcional em VM, com o instalador Calamares incluído — mas a instalação completa, a Fox Store, o Centro de Controle e o rollback OTA ainda não foram testados em VM nem em hardware real, e a ventoinha não tem curva manual (o kernel padrão não expõe controle EC do LOQ; ver `docs/FAN.md`). Testes em hardware real continuam pendentes.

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
├── installer/             # Calamares: settings, branding, módulos, install-calamares.sh
├── desktop/               # Hyprland + Waybar + dock + Launchpad + animações
│   ├── hyprland/          # hyprland.conf (animações, blur, workspaces, genie-like)
│   ├── waybar/            # barra superior estilo macOS
│   ├── dock/              # dock estilo macOS (nwg-dock-hyprland)
│   ├── launchpad/         # grade de apps estilo Launchpad
│   └── scripts/           # minimize.sh (genie-like), install-desktop.sh
├── foxctl/                # CLI de gerenciamento do sistema/LOQ
├── store/                 # Fox Store: catalog.json, foxstore (CLI), fox-store.py (GTK)
├── control-center/        # Centro de Controle gráfico (GTK/libadwaita)
├── ota/                   # fox-ota: atualização com snapshot (timeshift/snapper)
├── hardware/lenovo-loq/   # detecção, udev rules, modprobe, notas de hardware
├── docs/                  # ROADMAP.md, ANIMATIONS.md, GPU.md, FAN.md, TESTING-LOQ.md, STORE.md, CONTROL-CENTER.md, OTA.md
└── Makefile               # make build | make vm | make check | make clean
```

## Como compilar / testar em VM

Pré-requisitos (host Ubuntu/Debian): `debootstrap mksquashfs xorriso qemu-system-x86 curl git make`.

```bash
git clone https://github.com/pp4ppphelipe88/FoxOS.git
cd FoxOS
make check        # valida scripts (bash -n), YAML do Calamares e configs
make build        # gera out/foxos-0.3-amd64.iso  (demora; precisa de sudo/rede)
make vm           # boota a ISO no QEMU (8 GB RAM, KVM se disponível)
make clean
```

> O `make build` baixa pacotes do Ubuntu e monta a ISO. O instalador é o
> Calamares, já incluído na imagem — ver [`installer/README.md`](installer/README.md)
> para o particionamento recomendado e como testar a instalação em VM.

Detalhes do build: ver [`build/README.md`](build/README.md).

## O que o v0.2 já tem (funcional vs. esqueleto)

| Área | Estado |
|---|---|
| Build da ISO (Ubuntu 24.04, live) | Funcional (script real, testar em VM) |
| Instalador Calamares | Config real incluída na ISO; **instalação completa ainda não testada** — ver `installer/README.md` |
| Desktop Hyprland + Waybar + dock | Configs reais, prontas para instalar |
| Animações (abrir/fechar, minimizar genie-like, workspaces, blur) | Configuradas no Hyprland — ver `docs/ANIMATIONS.md` |
| `foxctl` (GPU, ventoinha, energia, brilho, bateria, drivers, update, run) | `status`/`battery`/`drivers` leem o hardware real; `fan status`/`probe` leem RPM/temperaturas reais via hwmon quando houver driver; `run --gpu` faz PRIME offload por app; perfis de ventoinha são indiretos (power-profiles-daemon) — ver `docs/FAN.md` |
| Detecção e udev do LOQ | Scripts e rules reais; testar no hardware |
| Testes em hardware LOQ real | Checklist documentado em `docs/TESTING-LOQ.md` — **nenhum teste executado ainda** |
| Fox Store (17 apps, apt/Flathub/web apps) | Funcional (CLI + GUI); **instalação real de apps ainda não testada** — ver `docs/STORE.md` |
| Centro de Controle gráfico | Páginas Wi-Fi/Bluetooth/Tela/Som/Energia/GPU/Ventoinha/Atualizações; **GUI ainda não testada** — ver `docs/CONTROL-CENTER.md` |
| OTA + snapshots | `fox-ota check/update/snapshot/list/rollback` funcionais em dry-run; **rollback nunca testado** — ver `docs/OTA.md` |

## Roadmap

- **Fase 1 — v0.1:** base Ubuntu, ISO live, Hyprland + animações, `foxctl` básico, suporte LOQ 15IAX9E.
- **Fase 2 — v0.2 (esta):** instalador Calamares, `foxctl fan` com leitura real via hwmon (+ `probe`), `foxctl run --gpu` (PRIME offload por app), minimizar genie-like no Hyprland, checklist de testes no LOQ real. Curva de ventoinha manual **não** existe no kernel padrão (ver `docs/FAN.md`); testes em hardware ainda não executados.
- **Fase 3 — v0.3 (esta):** Fox Store, centro de controle gráfico, OTA + snapshots (timeshift/snapper). Temas, suporte a mais modelos LOQ (Ryzen) e testes de bateria/jogos ficam para a fase 4.

Ver [`docs/ROADMAP.md`](docs/ROADMAP.md).

## Contribuindo

PRs são bem-vindos. Rode `make check` antes de enviar. Não suba ISOs nem binários no repo.

## Licença

MIT — ver [`LICENSE`](LICENSE).
