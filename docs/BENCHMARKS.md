# Benchmarks — FoxOS v0.4

Como medir o LOQ com o `fox-bench` e como interpretar os números.
**Nenhum resultado é afirmado neste documento** — os números só existem
depois de rodar os testes no hardware real, e variam com brilho, Wi-Fi,
perfil de energia e temperatura ambiente.

## Metodologia

### Boot — `fox-bench boot`

Usa `systemd-analyze` (tempo de kernel + userspace) e lista os 10 serviços
mais lentos (`systemd-analyze blame`). Rode 3 vezes e anote a mediana —
o primeiro boot após instalar pacotes é sempre mais lento.

### Bateria — `fox-bench battery --minutes N`

Amostra a cada 30 s (padrão) via `upower`: porcentagem, taxa de dreno (W)
e estado. Condições para comparar dois resultados:

- Mesmo brilho (anote: ex. 50%), mesmo perfil (`foxctl power balanced`),
  mesma rede (Wi-Fi ligado/desligado), mesmos apps abertos.
- "Uso leve" = navegador com 2 abas + terminal, sem jogo nem vídeo.
- O dreno em % por minuto é a métrica comparável; a autonomia estimada
  (`60 Wh / taxa em W`) é aproximada e só vale para a bateria de 60 Wh
  do LOQ — em outro modelo, recalcule com a capacidade real (`upower`).

Exemplo de comparação honesta: bateria antes/depois de trocar o perfil
de energia, ou iGPU vs. NVIDIA ligada.

### FPS — `fox-bench fps <comando>`

Roda o app/jogo sob o **MangoHud** (`mangohud --dlsym`), que grava um CSV
com FPS por segundo; o `fox-bench` calcula média, mediana, mínimo 1% e
máximo. Para comparar:

- Mesmo jogo, mesma resolução, mesmos detalhes gráficos, mesmo perfil
  de energia/GPU (`foxctl run --gpu` vs. iGPU).
- Feche o jogo para encerrar a medição; o CSV fica em
  `benchmarks/results/mangohud-<data>.csv`.
- Sem MangoHud instalado, o comando falha com erro claro (não inventa FPS).

## Interpretar e comparar

```bash
fox-bench compare benchmarks/results/battery-20261206-120000.json \
                 benchmarks/results/battery-20261206-130000.json
```

Compare só resultados do **mesmo teste, nas mesmas condições**. Um número
isolado ("120 FPS") não diz nada sem o jogo, a resolução e o perfil.

## O que NÃO medir com o fox-bench

- Temperatura/ventoinha durante o teste: use `foxctl fan status` em
  paralelo (ver `docs/FAN.md`).
- Desempenho de CPU puro: use `stress-ng`/`geekbench` por fora — fora
  do escopo da v0.4.
