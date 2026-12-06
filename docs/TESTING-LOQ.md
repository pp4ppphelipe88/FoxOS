# Testes no LOQ 15IAX9E — FoxOS v0.2

Checklist de hardware real. **Nada aqui foi testado ainda** — esta é a lista
do que precisa ser validado no LOQ 15IAX9E (i5-12450HX, RTX 3050 6 GB,
16 GB DDR5) antes de declarar a v0.2 pronta. Marque `[x]` só depois de
executar o teste de verdade e anote o resultado.

## Pré-requisitos do teste

- [ ] BIOS: modo gráfico **Híbrido**, **VMD desligado**, Above 4G ligado, CSM desligado, Secure Boot desligado
- [ ] ISO v0.2 gerada (`make build`) e gravada num pendrive (Ventoy ou `dd`)
- [ ] Cabo HDMI + monitor/TV externo para o teste de HDMI

## Live (boot pelo pendrive)

- [ ] Boot UEFI pelo pendrive, Hyprland abre, Waybar + dock aparecem
- [ ] `foxctl doctor` — anotar o que está OK/FALTA
- [ ] `foxctl status` — CPU, temperaturas, GPU

## Wi-Fi

- [ ] Wi-Fi lista redes (`nmcli dev wifi list`) — anotar o chip (`lspci | grep -i network`)
- [ ] Conecta numa rede 5 GHz e navega
- [ ] Bluetooth: pareia um fone/dispositivo

## Touchpad

- [ ] Movimento, clique, tap-to-click, scroll com 2 dedos, clique direito
- [ ] `libinput list-devices` — anotar o modelo do touchpad
- [ ] Desabilitar enquanto digita funciona (`disable_while_typing`)

## Suspend / resume

- [ ] Fechar a tampa suspende; abrir retoma (tela, Wi-Fi e som voltam)
- [ ] `systemctl suspend` e retomar pela tecla power
- [ ] Após resume: `foxctl fan status` e Wi-Fi continuam funcionando

## HDMI / monitor externo

- [ ] HDMI: imagem no monitor externo (`hyprctl monitors`)
- [ ] Tela interna + externa ao mesmo tempo (espelhar/estender)
- [ ] Áudio pelo HDMI (se disponível no monitor)

## GPU / jogos

- [ ] `foxctl gpu status` mostra iGPU + RTX 3050
- [ ] `foxctl run --gpu glxgears` (ou jogo) usa a NVIDIA — conferir com `nvidia-smi`
- [ ] `foxctl run --gpu <jogo>` — anotar FPS e temperatura
- [ ] `foxctl gpu integrated` + reiniciar sessão: só iGPU, bateria maior

## Ventoinha / energia

- [ ] `foxctl fan status` — anotar se há leitura de RPM (esperado: **sem**
      RPM no kernel padrão — ver `docs/FAN.md`) e temperaturas
- [ ] `foxctl fan performance` em jogo: ventoinha sobe (ouvir/sentir), temperatura estabiliza
- [ ] `foxctl fan quiet` em uso leve: ventoinha baixa/silenciosa
- [ ] Bateria em uso leve (navegação): anotar estimativa do `upower`

## Instalador (Calamares)

- [ ] Instalação automática em VM UEFI (ver `installer/README.md`)
- [ ] Instalação manual em VM: EFI 512 MiB + `/` 60 GiB + swap 16 GiB + `/home`
- [ ] Instalação em disco real (backup antes!): boot pelo GRUB, login, Wi-Fi
- [ ] Após instalar: `foxctl doctor` no sistema instalado

## Animações (genie)

- [ ] `SUPER+M` minimiza com o slide+fade em direção ao dock (aproximação genie)
- [ ] `SUPER+SHIFT+M` restaura a janela minimizada
- [ ] Abrir/fechar janela, trocar de workspace, Mission Control (`SUPER+↑`)

## LOQ Ryzen (15AHP9) — v0.4

- [ ] `hardware/lenovo-loq/detect-loq.sh` mostra "AMD+NVIDIA" (ou "AMD só") e `amdgpu` carregado
- [ ] `foxctl status` mostra Radeon 780M + `amd_pstate`; `foxctl gpu status` mostra o modo
- [ ] `foxctl run --gpu glxgears` usa a NVIDIA (se houver dGPU) — conferir com `nvidia-smi`
- [ ] Sem dGPU: `foxctl gpu hybrid` recusa com erro claro (prime-select não se aplica)
- [ ] Tela 144/165 Hz disponível no Hyprland (`hyprctl monitors`)
- [ ] Wi-Fi 6, touchpad, suspend/resume e HDMI (mesmos testes acima)

## Temas (v0.4)

- [ ] `foxctl theme light` — Hyprland claro, Waybar clara, papel de parede claro, Store/Centro de Controle claros
- [ ] `foxctl theme dark` — volta tudo ao escuro; a escolha persiste após reiniciar a sessão
- [ ] Centro de Controle → Aparência troca o tema pelos botões

## Benchmarks (v0.4)

- [ ] `fox-bench boot` — anotar tempo (3 vezes, mediana)
- [ ] `fox-bench battery --minutes 10` em uso leve — anotar dreno e condições (brilho, perfil, Wi-Fi)
- [ ] `fox-bench fps <jogo>` — anotar jogo, resolução, detalhes, perfil de GPU e FPS médio/mediana/mín 1%

## Genie com deformação (v0.4, experimental)

- [ ] `desktop/hyprland/hyprglass/install-hyprglass.sh` numa VM com Hyprland 0.56 — anotar se compilou e carregou
- [ ] `SUPER+M` deforma a janela até o ícone do dock (genie real) e `SUPER+SHIFT+M` restaura

## Curva de ventoinha (v0.4, experimental — só se o dono aceitar o risco)

- [ ] `foxctl fan curve status` sem módulo de terceiros: recusa com explicação
- [ ] Com LenovoLOQLinux instalado no 15IAX9E: `foxctl fan curve set` só com `FOXOS_FAN_EXPERIMENTAL=1 --experimental`

## Resultados

| Data | Testador | Hardware | Resultado / observações |
|---|---|---|---|
| _—_ | _—_ | LOQ 15IAX9E | _nenhum teste executado ainda_ |
| _—_ | _—_ | LOQ 15AHP9 (Ryzen) | _nenhum teste executado ainda_ |
