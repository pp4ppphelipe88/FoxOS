# Benchmarks — FoxOS v0.4

Ferramenta `fox-bench` (bash) para medir o LOQ de forma comparável.
Ver metodologia e interpretação em [`docs/BENCHMARKS.md`](../docs/BENCHMARKS.md).

## Comandos

```bash
fox-bench boot                          # tempo de boot (systemd-analyze)
fox-bench battery --minutes 10          # dreno de bateria por 10 min (padrão: 5)
fox-bench fps glxgears                  # FPS de um app sob mangohud
fox-bench fps steam steam://rungameid/… # FPS de um jogo (feche-o p/ encerrar)
fox-bench all --minutes 5               # boot + bateria + smoke test de FPS
fox-bench compare a.json b.json         # compara dois resultados JSON
```

Resultados JSON vão para `benchmarks/results/` (não versionar — está no
`.gitignore`? Se não estiver, não suba a pasta `results/` no repo).

## Pré-requisitos

| Teste | Ferramenta | Pacote |
|---|---|---|
| boot | `systemd-analyze` | systemd (base) |
| battery | `upower` | upower (base) |
| fps | `mangohud` | mangohud (em `build/packages.txt`) |
| fps smoke | `glxgears` | mesa-utils (em `build/packages.txt`) |

Sem a ferramenta, o `fox-bench` falha com erro claro — nunca inventa número.

## Instalação

```bash
make install-bench   # copia fox-bench para /usr/local/bin/fox-bench
```
