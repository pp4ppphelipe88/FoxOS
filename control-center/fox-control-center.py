#!/usr/bin/env python3
"""Centro de Controle do FoxOS (v0.3) — painel estilo macOS System Settings.

GTK4 + libadwaita. A janela e so a interface: cada acao chama ferramentas
que ja existem no sistema — `foxctl` (GPU, ventoinha, energia, brilho),
`nmcli` (Wi-Fi), `bluetoothctl` (Bluetooth), `pactl` (som), `upower`
(bateria) e `fox-ota` (atualizacoes). Nada aqui fala com hardware
diretamente, e nada inventa controle (ver docs/CONTROL-CENTER.md).

Requer: python3-gi, gir1.2-gtk-4.0, gir1.2-adw-1.
Sem esses pacotes, o script avisa e sai — use `foxctl` no terminal.
"""
import subprocess
import sys

try:
    import gi
    gi.require_version("Gtk", "4.0")
    gi.require_version("Adw", "1")
    from gi.repository import Adw, Gtk
except Exception as exc:  # noqa: BLE001 - ambiente sem GTK
    print("Centro de Controle precisa de GTK4/libadwaita:")
    print("  sudo apt install python3-gi gir1.2-gtk-4.0 gir1.2-adw-1")
    print(f"  (erro: {exc})")
    print("Sem GUI, use no terminal: foxctl status | foxctl gpu status | foxctl fan status")
    sys.exit(1)


def run(cmd, timeout=20):
    try:
        r = subprocess.run(cmd, capture_output=True, text=True, timeout=timeout)
        return r.returncode, (r.stdout + r.stderr).strip()
    except subprocess.TimeoutExpired:
        return 1, "tempo esgotado"
    except FileNotFoundError:
        return 1, f"comando nao encontrado: {cmd[0]}"


def first_line(text, default="—"):
    lines = text if isinstance(text, list) else text.splitlines()
    for line in lines:
        if line.strip():
            return line.strip()
    return default


class ControlCenter(Adw.Application):
    def __init__(self):
        super().__init__(application_id="org.foxos.ControlCenter")

    def do_activate(self):
        win = Adw.PreferencesWindow(application=self, title="Centro de Controle")
        win.set_default_size(720, 600)
        self.add_page_appearance(win)
        self.add_page_wifi(win)
        self.add_page_bluetooth(win)
        self.add_page_display(win)
        self.add_page_sound(win)
        self.add_page_power(win)
        self.add_page_gpu(win)
        self.add_page_fan(win)
        self.add_page_updates(win)
        win.present()

    # -- helpers de UI -------------------------------------------------
    @staticmethod
    def group(page, title):
        g = Adw.PreferencesGroup(title=title)
        page.add(g)
        return g

    @staticmethod
    def row(group, title, subtitle=""):
        r = Adw.ActionRow(title=title, subtitle=subtitle)
        group.add(r)
        return r

    @staticmethod
    def button(row, label, callback, style=None):
        b = Gtk.Button(label=label)
        if style:
            b.add_css_class(style)
        b.connect("clicked", callback)
        row.add_suffix(b)
        return b

    # -- paginas --------------------------------------------------------
    def add_page_appearance(self, win):
        page = Adw.PreferencesPage(title="Aparência", icon_name="display-brightness-symbolic")
        win.add(page)
        g = self.group(page, "Tema claro/escuro (v0.4 — ver docs/THEMES.md)")
        _rc, out = run(["foxctl", "theme", "status"])
        row = self.row(g, "Tema atual", first_line(out.splitlines(), "dark (padrao)"))
        self.button(row, "Claro", lambda _b: run(["foxctl", "theme", "light"]), style="suggested-action")
        self.button(row, "Escuro", lambda _b: run(["foxctl", "theme", "dark"]))
        self.row(g, "O que muda", "Hyprland (bordas/sombra), Waybar, papel de parede (raposa FoxOS) e apps GTK. Persistido entre sessoes.")

    def add_page_wifi(self, win):
        page = Adw.PreferencesPage(title="Wi-Fi", icon_name="network-wireless-symbolic")
        win.add(page)
        g = self.group(page, "Wi-Fi")
        _rc, out = run(["nmcli", "-t", "-f", "ACTIVE,SSID", "dev", "wifi", "list", "ifname", "wlan0"])
        active = next((l.split(":", 1)[1] for l in out.splitlines() if l.startswith("sim:")), "")
        row = self.row(g, "Rede atual", active or "desconectado / sem Wi-Fi")
        self.button(row, "Ligar", lambda _b: run(["nmcli", "radio", "wifi", "on"]))
        self.button(row, "Desligar", lambda _b: run(["nmcli", "radio", "wifi", "off"]))
        _rc, saved = run(["nmcli", "-t", "-f", "NAME", "connection", "show"])
        for name in saved.splitlines()[:8]:
            if not name.strip():
                continue
            r = self.row(g, f"Rede salva: {name}")
            self.button(r, "Conectar", lambda _b, n=name: run(["nmcli", "connection", "up", n]))
        self.row(g, "Nova rede com senha", "Use o terminal: nmcli dev wifi connect <SSID> password <senha> (v0.3 nao pede senha na GUI)")

    def add_page_bluetooth(self, win):
        page = Adw.PreferencesPage(title="Bluetooth", icon_name="bluetooth-symbolic")
        win.add(page)
        g = self.group(page, "Bluetooth")
        _rc, out = run(["bluetoothctl", "show"])
        powered = "Powered: yes" in out
        row = self.row(g, "Bluetooth", "ligado" if powered else "desligado / ausente")
        self.button(row, "Ligar", lambda _b: run(["bluetoothctl", "power", "on"]))
        self.button(row, "Desligar", lambda _b: run(["bluetoothctl", "power", "off"]))
        _rc, paired = run(["bluetoothctl", "devices", "Paired"])
        for line in paired.splitlines()[:8]:
            parts = line.split(" ", 2)
            if len(parts) == 3:
                self.row(g, parts[2], parts[1])

    def add_page_display(self, win):
        page = Adw.PreferencesPage(title="Tela", icon_name="display-symbolic")
        win.add(page)
        g = self.group(page, "Brilho")
        _rc, out = run(["brightnessctl", "info"])
        cur = first_line([l for l in out.splitlines() if "Current brightness" in l] or [""])
        row = self.row(g, "Brilho atual", cur)
        for pct in ("25", "50", "75", "100"):
            self.button(row, f"{pct}%", lambda _b, p=pct: run(["foxctl", "brightness", p]))
        self.row(g, "Luz noturna", "Nao implementada no Hyprland (v0.3) — sem filtro de luz azul nativo.")

    def add_page_sound(self, win):
        page = Adw.PreferencesPage(title="Som", icon_name="audio-speakers-symbolic")
        win.add(page)
        g = self.group(page, "Volume")
        _rc, out = run(["pactl", "get-sink-volume", "@DEFAULT_SINK@"])
        row = self.row(g, "Saida padrao", out or "PipeWire/pactl ausente")
        self.button(row, "Mudo", lambda _b: run(["pactl", "set-sink-mute", "@DEFAULT_SINK@", "toggle"]))

    def add_page_power(self, win):
        page = Adw.PreferencesPage(title="Energia", icon_name="battery-symbolic")
        win.add(page)
        g = self.group(page, "Bateria e perfil")
        _rc, out = run(["foxctl", "battery"])
        self.row(g, "Bateria", first_line(out.splitlines(), "nao detectada"))
        _rc, prof = run(["powerprofilesctl", "get"])
        row = self.row(g, "Perfil de energia", prof or "power-profiles-daemon ausente")
        for mode in ("powersave", "balanced", "performance"):
            self.button(row, mode, lambda _b, m=mode: run(["foxctl", "power", m]))

    def add_page_gpu(self, win):
        page = Adw.PreferencesPage(title="GPU", icon_name="video-display-symbolic")
        win.add(page)
        g = self.group(page, "GPU do LOQ (BIOS: hibrido ou integrado — sem dGPU-only)")
        _rc, out = run(["foxctl", "gpu", "status"])
        row = self.row(g, "Modo atual", first_line(out.splitlines()))
        for mode in ("hybrid", "integrated", "nvidia"):
            self.button(
                row, mode,
                lambda _b, m=mode: run(["foxctl", "gpu", m]),
                style="suggested-action" if mode == "hybrid" else None,
            )
        self.row(g, "Aviso", "Trocar o modo pede root e exige reiniciar a sessao. Ver docs/GPU.md.")

    def add_page_fan(self, win):
        page = Adw.PreferencesPage(title="Ventoinha", icon_name="fan-symbolic")
        win.add(page)
        g = self.group(page, "Ventoinha (leitura real via hwmon; controle indireto — docs/FAN.md)")
        _rc, out = run(["foxctl", "fan", "status"])
        lines = [l for l in out.splitlines() if "RPM" in l or "sem leitura" in l]
        self.row(g, "RPM", first_line(lines, "sem leitura de RPM no kernel padrao"))
        row = self.row(g, "Perfil termico", "via power-profiles-daemon (firmware decide a ventoinha)")
        for mode in ("quiet", "balanced", "performance"):
            self.button(row, mode, lambda _b, m=mode: run(["foxctl", "fan", m]))
        self.row(g, "Curva manual", "Trancada/experimental na v0.4: foxctl fan curve (so com modulo de terceiros). Ver docs/FAN.md.")

    def add_page_updates(self, win):
        page = Adw.PreferencesPage(title="Atualizações", icon_name="software-update-available-symbolic")
        win.add(page)
        g = self.group(page, "Sistema e OTA")
        _rc, out = run(["fox-ota", "status"])
        self.row(g, "OTA", first_line(out.splitlines(), "fox-ota nao instalado"))
        row = self.row(g, "Atualizar o sistema", "Cria snapshot antes (timeshift) e depois atualiza via apt + flatpak.")
        self.button(row, "Verificar", lambda _b: run(["fox-ota", "check"]), style="suggested-action")
        self.button(row, "Atualizar agora", lambda _b: run(["pkexec", "fox-ota", "update"]))


def main():
    return ControlCenter().run(sys.argv)


if __name__ == "__main__":
    sys.exit(main())
