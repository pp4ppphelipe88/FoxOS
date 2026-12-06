# Centro de Controle — v0.3

Painel gráfico do FoxOS, estilo macOS System Settings, em
`control-center/fox-control-center.py` (GTK4/libadwaita).

## Princípio

A GUI **não fala com hardware diretamente**: cada ação chama uma
ferramenta que já existe — `foxctl`, `nmcli`, `bluetoothctl`, `pactl`,
`powerprofilesctl`, `brightnessctl`, `fox-ota`. O Centro de Controle é
a cara gráfica do `foxctl`, não um segundo backend.

## Páginas

| Página | O que faz | Backend |
|---|---|---|
| Wi-Fi | Liga/desliga, mostra rede ativa, conecta redes salvas | `nmcli` |
| Bluetooth | Liga/desliga, lista pareados | `bluetoothctl` |
| Tela | Brilho (25/50/75/100%) | `foxctl brightness` / `brightnessctl` |
| Som | Mudo na saída padrão | `pactl` |
| Energia | Bateria + perfil powersave/balanced/performance | `upower`, `foxctl power` |
| GPU | Modo hybrid/integrated/nvidia | `foxctl gpu` (ver `docs/GPU.md`) |
| Ventoinha | RPM real (hwmon) + perfil quiet/balanced/performance | `foxctl fan` (ver `docs/FAN.md`) |
| Atualizações | Status OTA, verificar, atualizar (com snapshot) | `fox-ota` (ver `docs/OTA.md`) |

## Uso

```bash
python3 control-center/fox-control-center.py   # ou "Centro de Controle" no Launchpad
foxctl control-center                          # atalho no CLI
```

Requer `python3-gi gir1.2-gtk-4.0 gir1.2-adw-1` (já em
`build/packages.txt`). Sem GTK, o script avisa e indica o `foxctl`.

## Limitações (honestas, v0.3)

- **Wi-Fi:** conectar numa rede nova com senha não está na GUI — use
  `nmcli dev wifi connect <SSID> password <senha>` (a GUI avisa isso).
- **Brilho:** botões fixos, sem slider contínuo.
- **Som:** só mudo; sem seletor de saída nem volume por app.
- **Luz noturna:** não implementada — o Hyprland não tem filtro nativo.
- **Atualizar:** usa `pkexec fox-ota update` (pede senha); sem pkexec,
  rode `sudo fox-ota update` no terminal.
- Chamadas são síncronas com timeout de 20 s; não há fila nem workers
  assíncronos ainda — uma ação lenta trava a janela até terminar.
