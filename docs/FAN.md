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

## Fontes

- Série de patches `hwmon: (yogafan)` — LKML, 2026 (v9–v12): driver de
  monitoramento via ACPI EC para Yoga/Legion/IdeaPad/LOQ; LOQ 15/16 16-bit,
  `FANS`/`FA2S`, offsets 0xFE/0xFF; LOQ 15IAX9 citado na v12.
- LenovoLegionLinux (johnfanv2) — drivers/ferramentas para Legion no Linux,
  com curva de ventoinha; foco Legion, LOQ não validado por nós.
- `ideapad_laptop` — `drivers/platform/x86/lenovo/ideapad-laptop.c` (kernel):
  sem interface de ventoinha.
