# Ventoinha no LOQ — FoxOS v0.2

Como o FoxOS controla (e o que ele **não** controla) a ventoinha do Lenovo LOQ.
Tudo aqui foi verificado por pesquisa em 2026-12-06; nada de registro EC ou
curva foi inventado — quando não há suporte comprovado, está escrito.

## Resumo em uma tabela

| Mecanismo | No LOQ com Ubuntu 24.04 (kernel 6.8) | O que o `foxctl fan` faz |
|---|---|---|
| Leitura de RPM via hwmon (`fan*_input`) | **Não existe por padrão.** O EC do LOQ não expõe tacômetro por chip hwmon padrão. | `foxctl fan status` procura `fan*_input` em `/sys/class/hwmon/` e mostra o RPM **se** algum driver expuser; se não houver, diz isso claramente. |
| `thinkpad_acpi` | **Não serve.** É só para ThinkPad. | Não usado. |
| `ideapad_laptop` | Carrega no LOQ, mas **não expõe controle nem leitura de ventoinha** (teclas Fn, modo de conservação de bateria, etc.). | Só detectado em `foxctl fan status` / `doctor`; não é usado para ventoinha. |
| `yogafan` (hwmon, via ACPI EC) | **Fora do kernel.** Série de patches (v9–v12, 2026) para o driver `yogafan`, ainda não integrada ao kernel principal. Cobre LOQ 15/16 (DMI 82XV/83DV) e o LOQ 15IAX9 (citado na v12): arquitetura 16-bit, RPM bruto direto, caminhos ACPI `\_SB.PCI0.LPC0.EC0.FANS` / `FA2S`, offsets EC 0xFE/0xFF. **Só monitoramento** (leitura de RPM), não controle de velocidade. | Quando o driver estiver carregado, o `foxctl fan status` lê o RPM dele automaticamente. O FoxOS **não** inclui o driver na ISO v0.2 (não está no kernel 6.8 nem nos repositórios do Ubuntu). |
| LenovoLegionLinux (driver DKMS fora da árvore) | Projeto comunitário (johnfanv2/LenovoLegionLinux) com curva de ventoinha, modo de energia etc. — focado em **Legion**; suporte a LOQ **não comprovado** no 15IAX9E e não testado por nós. | **Não instalado nem recomendado como padrão.** Documentado aqui como caminho experimental para quem quiser testar por conta própria, com o aviso de que é engenharia reversa do EC e pode não funcionar no seu modelo. |
| `ec_sys` (acesso bruto ao EC) | Existe no kernel, mas **não há mapa de registros EC documentado e verificado para o LOQ 15IAX9E** neste projeto. Escrever no EC errado pode travar/estragar o controle térmico. | **Não usado. Nunca escrevemos em registros EC.** |
| `fancontrol` / `pwmconfig` | Só funciona se houver `pwm*` em hwmon — não há no LOQ padrão. | Não configurado; `foxctl fan` avisa quando não há controle PWM. |
| `power-profiles-daemon` | **Funciona.** Trocar o perfil de energia (performance/balanced/power-saver) muda o comportamento térmico do firmware — o EC do LOQ decide a ventoinha a partir disso. É controle **indireto**, não uma curva. | É o que `foxctl fan quiet|balanced|performance` faz de verdade: `quiet` → power-saver, `balanced` → balanced, `performance` → performance. |
| Fn+Q (atalho do LOQ) | Alterna o modo térmico no firmware (Quiet/Balance/Performance) no Windows; no Linux depende do `ideapad_laptop` entregar a tecla — comportamento **não testado** no 15IAX9E. | Não dependemos dele; use `foxctl fan` / `foxctl power`. |

## O que `foxctl fan` faz na v0.2 (real)

```bash
foxctl fan status        # RPM real se houver hwmon (ex.: yogafan), temperaturas,
                         # drivers carregados (yogafan/legion/ideapad) e perfil atual
foxctl fan probe         # despeja hwmon + thermal zones + modulos p/ diagnostico
foxctl fan quiet         # power-saver (ventoinha mais baixa, via firmware)
foxctl fan balanced      # balanced
foxctl fan performance   # performance (ventoinha mais agressiva, via firmware)
```

**O que continua sem existir:** curva de ventoinha manual (ex.: "a 70 °C, 3000 RPM").
Isso só será possível se (a) o `yogafan` entrar no kernel (só leitura, ainda
assim não dá controle) ou (b) o LenovoLegionLinux for validado no 15IAX9E —
ambos fora do escopo da v0.2 e sem teste em hardware real até aqui.

## Atualização v0.4 — reavaliação em 2026-12-06

| Caminho | Estado em dezembro/2026 |
|---|---|
| `yogafan` | Série de patches **v12 (ago/2026) → v14**: agora aparece na documentação do kernel `next` (docs.kernel.org/next/hwmon/yogafan.html) e cobre LOQ 15/16 (82XV/83DV) e LOQ 15IAX9 (v12). **Ainda é só monitoramento** (leitura de RPM) e **não está no kernel 6.8 do Ubuntu 24.04** — ou seja, no FoxOS v0.4 continua sem leitura de RPM por padrão. Quando entrar num kernel/HWE, o `foxctl fan status` vai ler o RPM automaticamente (já implementado desde a v0.2). |
| LenovoLegionLinux | **PR #525 (ago/2026)**: fan unlock para o LOQ 83SC (via WMI, teto de ~4400 → ~7100 RPM) e conservação de bateria. **Curva de ventoinha (EC3) é o PR seguinte (PR-3) — ainda não existe.** Ou seja: continua sem curva manual pronta e validada para o LOQ no projeto principal. |
| LenovoLOQLinux (tomalex04) | Projeto comunitário **específico para o LOQ 15IAX9 (83GS, BIOS NECN)**: módulo `legion-laptop` adaptado, com mapa de registros EC verificado no hardware real (curva de 10 pontos, base EC 0xC400/0xC43C) e modo de energia via EC. **É o único caminho conhecido com curva manual real no 15IAX9E — mas escreve direto no EC e o próprio projeto avisa que um offset errado pode brickar o notebook ou causar thermal runaway.** Não é padrão do FoxOS e nunca será instalado sozinho. |
| Curva manual no FoxOS v0.4 | **Existe, mas trancada.** `foxctl fan curve status` lê a curva se um módulo de terceiros já a expuser via sysfs; `foxctl fan curve set <arquivo> --experimental` (com `FOXOS_FAN_EXPERIMENTAL=1`) só escreve se o atributo sysfs existir, valida o arquivo (10 pontos `temp pwm`, temperaturas crescentes) e exige confirmação explícita. **O FoxOS nunca escreve em registro EC diretamente e não inclui nenhum offset EC no código.** Sem o módulo de terceiros instalado, o comando recusa. |

## Fontes

- Série de patches `hwmon: (yogafan)` — LKML, 2026 (v9–v14): driver de
  monitoramento via ACPI EC para Yoga/Legion/IdeaPad/LOQ; LOQ 15/16 16-bit,
  `FANS`/`FA2S`, offsets 0xFE/0xFF; LOQ 15IAX9 citado na v12; docs em
  kernel `next` (dez/2026).
- LenovoLegionLinux (johnfanv2) — PR #525 (ago/2026): fan unlock LOQ 83SC;
  curva EC3 como próximo PR, ainda não existente.
- LenovoLOQLinux (tomalex04) — fork para LOQ 15IAX9 (83GS, BIOS NECN),
  com mapa EC verificado e aviso de risco de brick; só para 15IAX9.
- `ideapad_laptop` — `drivers/platform/x86/lenovo/ideapad-laptop.c` (kernel):
  sem interface de ventoinha.
