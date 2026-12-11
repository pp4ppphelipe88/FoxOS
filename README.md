# 🦊 FoxOS

**FoxOS é uma distribuição Linux inspirada no macOS, otimizada para notebooks Lenovo LOQ.**
Versão atual: **v0.4 — LOQ Ryzen, benchmarks, temas claro/escuro, genie com deformação (experimental) e curva de ventoinha trancada** (projeto real e estruturado, ainda não é um SO completo pronto para uso diário).

> ⚠️ Honestidade de v0.4: isto é a fundação — base, build da ISO, desktop, animações, loja, centro de controle, OTA, temas e benchmarks. A ISO gerada pelo `build/build-iso.sh` é uma imagem live funcional em VM, com o instalador Calamares incluído — mas a instalação completa, a Fox Store, o Centro de Controle, o rollback OTA, os temas no hardware, os benchmarks e o genie ainda não foram testados em VM nem em hardware real, e a curva de ventoinha manual continua trancada/experimental (ver `docs/FAN.md`). Testes em hardware real continuam pendentes.

## Visão

- **Visual macOS-like, sem ser macOS:** barra superior (menu bar), dock central com magnificação, Launchpad, Mission Control (visão de workspaces), cantos arredondados, blur e animações suaves — tudo sobre Wayland.
- **Foco LOQ:** Lenovo LOQ-E / Essential / Gaming 3i, incluindo o **LOQ 15IAX9E** (Intel Core i5-12450HX, RTX 3050 6 GB, 16 GB DDR5) e o **LOQ 15AHP9** (Ryzen 7 8845HS, Radeon 780M, RTX 4050). O BIOS do LOQ só oferece modo **híbrido ou integrado** (sem dGPU-only) — o FoxOS gerencia isso em software.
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
| Notebook | Lenovo LOQ (qualquer linha LOQ-E / Essential / Gaming 3i) | **LOQ 15IAX9E** / **LOQ 15AHP9** |
| CPU | Intel Core i5 12ª gen / Ryzen 5 7000 | i5-12450HX / Ryzen 7 8845HS |
| GPU | Intel UHD / AMD integrada | RTX 3050 6 GB + iGPU Intel (híbrido) / Radeon 780M + RTX 4050 |
| RAM | 8 GB | 16 GB DDR5 |
| Armazenamento | 32 GB livres | SSD NVMe 512 GB |
| BIOS | UEFI, Secure Boot desligado na v0.1 | **VMD desligado**, modo gráfico **Híbrido** |
| Rede | Wi-Fi | Wi-Fi 6 (firmware em `hardware/lenovo-loq/`) |

## Estrutura do projeto

```
FoxOS/
├── build/                 # build da ISO (build-iso.sh, packages.txt, Makefile)
├── installer/             # Calamares: settings, branding, módulos, install-calamares.sh
├── desktop/               # Hyprland + Waybar + dock + Launchpad + animações + troca de UI
│   ├── hyprland/          # hyprland.lua (Hyprland 0.57+) e hyprland.conf legado
│   ├── waybar/            # barra superior estilo macOS
│   ├── dock/              # dock estilo macOS (nwg-dock-hyprland)
│   ├── launchpad/         # grade de apps estilo Launchpad
│   └── scripts/           # minimize.sh, install-desktop.sh, install-{end4-pc,sekaipop,archeclipse}.sh
├── foxctl/                # CLI de gerenciamento do sistema/LOQ
├── store/                 # Fox Store: catalog.json, foxstore (CLI), fox-store.py (GTK)
├── control-center/        # Centro de Controle gráfico (GTK/libadwaita)
├── ota/                   # fox-ota: atualização com snapshot (timeshift/snapper)
├── benchmarks/            # fox-bench: boot, bateria, FPS (v0.4)
├── hardware/lenovo-loq/   # detecção, udev rules, modprobe, notas Intel + Ryzen
├── desktop/themes/        # temas claro/escuro do Hyprland (v0.4)
├── desktop/wallpapers/    # papéis de parede SVG próprios (v0.4)
├── docs/                  # ROADMAP.md, ANIMATIONS.md, GPU.md, FAN.md, TESTING-LOQ.md, STORE.md, CONTROL-CENTER.md, OTA.md, THEMES.md, BENCHMARKS.md, ISO-RELEASES.md
├── .github/workflows/      # check.yml (make check) + build-iso.yml (ISO em Releases)
└── Makefile               # make build | make vm | make check | make clean
```

## Como compilar / testar em VM

Pré-requisitos (host Ubuntu/Debian): `debootstrap mksquashfs xorriso qemu-system-x86 curl git make`.

```bash
git clone https://github.com/pp4ppphelipe88/FoxOS.git
cd FoxOS
make check        # valida scripts (bash -n), YAML do Calamares e configs
make build        # gera out/foxos-0.4-amd64.iso  (demora; precisa de sudo/rede)
make vm           # boota a ISO no QEMU (8 GB RAM, KVM se disponível)
make clean
```

> O `make build` baixa pacotes do Ubuntu e monta a ISO. O instalador é o
> Calamares, já incluído na imagem — ver [`installer/README.md`](installer/README.md)
> para o particionamento recomendado e como testar a instalação em VM.

Detalhes do build: ver [`build/README.md`](build/README.md).

## Baixar a ISO (Releases)

A ISO é gerada automaticamente pelo GitHub Actions e publicada na
página de **Releases** — não precisa compilar no seu notebook:

1. Crie e envie uma tag, ex.: `git tag v0.4.1 && git push origin v0.4.1`
   (ou dispare manualmente em Actions → build-iso).
2. Acompanhe em **Actions** e baixe a ISO em
   [Releases](https://github.com/pp4ppphelipe88/FoxOS/releases)
   (`foxos-<versao>-amd64.iso` + `SHA256SUMS`).

Passo a passo, limites (tempo, disco, ISO < 2 GiB) e o que fazer se o
workflow falhar: ver [`docs/ISO-RELEASES.md`](docs/ISO-RELEASES.md).

## Interfaces / Shells do Desktop (`foxctl ui`)

A ISO traz a interface **macOS-like** por padrão (para manter a imagem leve e abaixo de 2 GiB), e permite instalar e alternar sob demanda para shells baseados em **Quickshell**:

| UI | Origem | Instalação | Ativação | Observação |
|---|---|---|---|---|
| **macOS-like** (`macos`) | Padrão FoxOS (Waybar + `nwg-dock-hyprland` + `swaync` + `hyprpaper`) | Já incluída na ISO | `foxctl ui macos` | Padrão no boot |
| **end4-pC** (`end4-pc`) | [`pctrade/end4-pC`](https://github.com/pctrade/end4-pC) | `foxctl ui install-end4` | `foxctl ui end4-pc` | Material 3 via Quickshell (`ppa:avengemedia/danklinux`) |
| **SekaiPop** (`sekaipop`) | [`Blapples/SekaiPop`](https://github.com/Blapples/SekaiPop) | `foxctl ui install-sekaipop` | `foxctl ui sekaipop` | **Experimental** no Ubuntu 24.04 (upstream mira Arch + Qt 6.7+) |
| **ArchEclipse** (`archeclipse`) | [`AymanLyesri/ArchEclipse`](https://github.com/AymanLyesri/ArchEclipse) | `foxctl ui install-archeclipse` | `foxctl ui archeclipse` | **Experimental** no Ubuntu 24.04 (upstream mira Arch) |

Também dá para instalar e trocar entre elas pelo **Centro de Controle → Aparência** ou consultar com `foxctl ui status`. A escolha fica salva em `~/.config/foxos/ui` e é carregada automaticamente no login pelo [`hyprland.lua`](desktop/hyprland/hyprland.lua).

## O que o projeto já tem (funcional vs. esqueleto)

| Área | Estado |
|---|---|
| Build da ISO (Ubuntu 24.04, live) | Funcional (script real, testar em VM) |
| Instalador Calamares | Config real incluída na ISO; **instalação completa ainda não testada** — ver `installer/README.md` |
| Desktop Hyprland + Waybar + dock | Configs reais, prontas para instalar |
| Animações (abrir/fechar, minimizar genie-like, workspaces, blur) | Configuradas no Hyprland — ver `docs/ANIMATIONS.md` |
| `foxctl` (GPU, ventoinha, energia, brilho, bateria, drivers, update, theme, ui, run) | `status`/`battery`/`drivers` leem o hardware real; `fan status`/`probe` leem RPM/temperaturas reais via hwmon quando houver driver; `run --gpu` faz PRIME offload por app; perfis de ventoinha são indiretos (power-profiles-daemon) — ver `docs/FAN.md` |
| Detecção e udev do LOQ | Scripts e rules reais; testar no hardware |
| Testes em hardware LOQ real | Checklist documentado em `docs/TESTING-LOQ.md` — **nenhum teste executado ainda** |
| Fox Store (17 apps, apt/Flathub/web apps) | Funcional (CLI + GUI com atualização assíncrona); **instalação real de apps ainda não testada** — ver `docs/STORE.md` |
| Centro de Controle gráfico | Páginas Aparência/Wi-Fi/Bluetooth/Tela/Som/Energia/GPU/Ventoinha/Atualizações (ações assíncronas + `pkexec`); **GUI ainda não testada** — ver `docs/CONTROL-CENTER.md` |
| OTA + snapshots | `fox-ota check/update/snapshot/list/rollback` funcionais em dry-run; **rollback nunca testado** — ver `docs/OTA.md` |
| Temas claro/escuro | `foxctl theme light\|dark` (Hyprland Lua + `.conf`, Waybar, papel de parede e GTK); **não testado no desktop real** — ver `docs/THEMES.md` |
| Troca de UI (macOS-like / end4-pC / SekaiPop / ArchEclipse) | `foxctl ui` + instaladores sob demanda + Centro de Controle; **não testado no desktop Ubuntu real** |
| LOQ Ryzen (15AHP9) | Detecção e notas (`hardware/lenovo-loq/ryzen.md`); **nenhum LOQ Ryzen testado** |
| Benchmarks | `fox-bench boot\|battery\|fps\|compare`; **nenhum resultado medido** — ver `docs/BENCHMARKS.md` |
| Genie com deformação | Caminho real via fork hyprglass (experimental, Hyprland 0.56); **não testado** — ver `docs/ANIMATIONS.md` |
| Curva de ventoinha manual | Trancada/experimental (`foxctl fan curve`, só com módulo de terceiros) — ver `docs/FAN.md` |

## Roadmap

- **Fase 1 — v0.1:** base Ubuntu, ISO live, Hyprland + animações, `foxctl` básico, suporte LOQ 15IAX9E.
- **Fase 2 — v0.2:** instalador Calamares, `foxctl fan` com leitura real via hwmon (+ `probe`), `foxctl run --gpu` (PRIME offload por app), minimizar genie-like no Hyprland, checklist de testes no LOQ real.
- **Fase 3 — v0.3:** Fox Store, centro de controle gráfico, OTA + snapshots (timeshift/snapper).
- **Fase 4 — v0.4 (esta):** suporte LOQ Ryzen, `fox-bench`, temas claro/escuro com papéis de parede próprios, genie com deformação (caminho via fork hyprglass, experimental) e curva de ventoinha reavaliada/trancada. Testes em hardware real continuam pendentes.

Ver [`docs/ROADMAP.md`](docs/ROADMAP.md).

## Contribuindo

PRs são bem-vindos. Rode `make check` antes de enviar. Não suba ISOs nem binários no repo.

## Licença

MIT — ver [`LICENSE`](LICENSE).
