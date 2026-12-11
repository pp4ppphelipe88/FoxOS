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
import os
import shutil
import subprocess
import sys
import threading
from pathlib import Path

try:
    import gi
    gi.require_version("Gtk", "4.0")
    gi.require_version("Adw", "1")
    from gi.repository import Adw, GLib, Gtk
except Exception as exc:  # noqa: BLE001 - ambiente sem GTK
    print("Centro de Controle precisa de GTK4/libadwaita:")
    print("  sudo apt install python3-gi gir1.2-gtk-4.0 gir1.2-adw-1")
    print(f"  (erro: {exc})")
    print("Sem GUI, use no terminal: foxctl status | foxctl gpu status | foxctl fan status")
    sys.exit(1)


def is_root():
    return getattr(os, "geteuid", lambda: -1)() == 0


def _bin_or_repo(name, rel_path):
    found = shutil.which(name)
    if found:
        return found
    candidate = Path(__file__).resolve().parent.parent / rel_path
    return str(candidate) if candidate.exists() else name


FOXCTL = _bin_or_repo("foxctl", "foxctl/foxctl")
FOX_OTA = _bin_or_repo("fox-ota", "ota/fox-ota")


def run(cmd, timeout=20, env=None):
    try:
        merged_env = None
        if env:
            merged_env = os.environ.copy()
            merged_env.update(env)
        r = subprocess.run(cmd, capture_output=True, text=True, timeout=timeout, env=merged_env)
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


def last_line(text, default="concluido"):
    lines = [l.strip() for l in text.splitlines() if l.strip()]
    return lines[-1] if lines else default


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
        r = Adw.ActionRow(
            title=GLib.markup_escape_text(str(title), -1),
            subtitle=GLib.markup_escape_text(str(subtitle), -1) if subtitle else "",
        )
        group.add(r)
        return r

    @staticmethod
    def set_sub(row, text):
        row.set_subtitle(GLib.markup_escape_text(str(text), -1) if text else "")

    @staticmethod
    def button(row, label, callback, style=None):
        b = Gtk.Button(label=label)
        if style:
            b.add_css_class(style)
        b.connect("clicked", callback)
        row.add_suffix(b)
        return b

    def run_action(self, win, cmd, btn=None, on_done=None, timeout=20):
        if btn is not None:
            btn.set_sensitive(False)

        def worker():
            rc, out = run(cmd, timeout=timeout)
            GLib.idle_add(self._finish_action, win, btn, rc, out, on_done)

        threading.Thread(target=worker, daemon=True).start()

    @staticmethod
    def _finish_action(win, btn, rc, out, on_done):
        if btn is not None:
            btn.set_sensitive(True)
        if on_done is not None:
            on_done(rc, out)
        msg = last_line(out, "OK" if rc == 0 else "falhou")
        if rc != 0:
            msg = f"Erro: {msg}"
        win.add_toast(Adw.Toast.new(msg))
        return False

    # -- paginas --------------------------------------------------------
    def add_page_appearance(self, win):
        page = Adw.PreferencesPage(title="Aparência", icon_name="display-brightness-symbolic")
        win.add(page)
        g = self.group(page, "Tema claro/escuro (v0.4 — ver docs/THEMES.md)")
        _rc, out = run([FOXCTL, "theme", "status"])
        row = self.row(g, "Tema atual", first_line(out.splitlines(), "dark (padrao)"))

        def refresh_theme(_rc, _out):
            _, cur = run([FOXCTL, "theme", "status"])
            self.set_sub(row, first_line(cur.splitlines(), "dark (padrao)"))

        self.button(
            row, "Claro",
            lambda b: self.run_action(win, [FOXCTL, "theme", "light"], b, refresh_theme),
            style="suggested-action",
        )
        self.button(
            row, "Escuro",
            lambda b: self.run_action(win, [FOXCTL, "theme", "dark"], b, refresh_theme),
        )
        self.row(g, "O que muda", "Hyprland (bordas/sombra), Waybar, papel de parede (raposa FoxOS) e apps GTK. Persistido entre sessoes.")

        ug = self.group(page, "Interface / Shell do Desktop (macOS-like, end4-pC, SekaiPop, ArchEclipse)")
        _rc, ui_out = run([FOXCTL, "ui", "status"])
        ui_row = self.row(ug, "UI atual", first_line(ui_out.splitlines(), "macos"))

        def refresh_ui(_rc, _out):
            _, cur = run([FOXCTL, "ui", "status"])
            self.set_sub(ui_row, first_line(cur.splitlines(), "macos"))

        self.button(
            ui_row, "macOS-like",
            lambda b: self.run_action(win, [FOXCTL, "ui", "macos"], b, refresh_ui),
            style="suggested-action",
        )
        self.button(
            ui_row, "end4-pC",
            lambda b: self.run_action(win, [FOXCTL, "ui", "end4-pc"], b, refresh_ui),
        )
        self.button(
            ui_row, "SekaiPop",
            lambda b: self.run_action(win, [FOXCTL, "ui", "sekaipop"], b, refresh_ui),
        )
        self.button(
            ui_row, "ArchEclipse",
            lambda b: self.run_action(win, [FOXCTL, "ui", "archeclipse"], b, refresh_ui),
        )
        install_row = self.row(
            ug, "Instalar end4-pC (Quickshell)",
            "Baixa github.com/pctrade/end4-pC em ~/.config/quickshell/end4-pC e instala o Quickshell.",
        )
        self.button(
            install_row, "Instalar / Atualizar",
            lambda b: self.run_action(win, [FOXCTL, "ui", "install-end4"], b, refresh_ui, timeout=300),
        )
        sekai_row = self.row(
            ug, "Instalar SekaiPop (Quickshell — experimental)",
            "Baixa github.com/Blapples/SekaiPop em ~/.config/quickshell/sekaipop (mira Arch/Qt 6.7+).",
        )
        self.button(
            sekai_row, "Instalar / Atualizar",
            lambda b: self.run_action(win, [FOXCTL, "ui", "install-sekaipop"], b, refresh_ui, timeout=300),
        )
        ae_row = self.row(
            ug, "Instalar ArchEclipse (Quickshell — experimental)",
            "Baixa github.com/AymanLyesri/ArchEclipse em ~/.config/quickshell/archeclipse (mira Arch).",
        )
        self.button(
            ae_row, "Instalar / Atualizar",
            lambda b: self.run_action(win, [FOXCTL, "ui", "install-archeclipse"], b, refresh_ui, timeout=300),
        )

    def add_page_wifi(self, win):
        page = Adw.PreferencesPage(title="Wi-Fi", icon_name="network-wireless-symbolic")
        win.add(page)
        g = self.group(page, "Wi-Fi")

        def current_ssid():
            _rc, out = run(["nmcli", "-t", "-f", "ACTIVE,SSID", "dev", "wifi", "list"], env={"LC_ALL": "C"})
            return next(
                (l.split(":", 1)[1] for l in out.splitlines() if l.startswith(("yes:", "sim:"))),
                "",
            )

        row = self.row(g, "Rede atual", current_ssid() or "desconectado / sem Wi-Fi")

        def refresh_wifi(_rc, _out):
            self.set_sub(row, current_ssid() or "desconectado / sem Wi-Fi")

        self.button(row, "Ligar", lambda b: self.run_action(win, ["nmcli", "radio", "wifi", "on"], b, refresh_wifi))
        self.button(row, "Desligar", lambda b: self.run_action(win, ["nmcli", "radio", "wifi", "off"], b, refresh_wifi))
        _rc, saved = run(["nmcli", "-t", "-f", "NAME", "connection", "show"])
        for name in saved.splitlines()[:8]:
            if not name.strip():
                continue
            r = self.row(g, f"Rede salva: {name}")
            self.button(r, "Conectar", lambda b, n=name: self.run_action(win, ["nmcli", "connection", "up", n], b, refresh_wifi))
        self.row(g, "Nova rede com senha", "Use o terminal: nmcli dev wifi connect <SSID> password <senha>")

    def add_page_bluetooth(self, win):
        page = Adw.PreferencesPage(title="Bluetooth", icon_name="bluetooth-symbolic")
        win.add(page)
        g = self.group(page, "Bluetooth")

        def bt_state():
            _rc, out = run(["bluetoothctl", "show"])
            return "ligado" if "Powered: yes" in out else "desligado / ausente"

        row = self.row(g, "Bluetooth", bt_state())

        def refresh_bt(_rc, _out):
            self.set_sub(row, bt_state())

        self.button(row, "Ligar", lambda b: self.run_action(win, ["bluetoothctl", "power", "on"], b, refresh_bt))
        self.button(row, "Desligar", lambda b: self.run_action(win, ["bluetoothctl", "power", "off"], b, refresh_bt))
        _rc, paired = run(["bluetoothctl", "devices", "Paired"])
        for line in paired.splitlines()[:8]:
            parts = line.split(" ", 2)
            if len(parts) == 3:
                self.row(g, parts[2], parts[1])

    def add_page_display(self, win):
        page = Adw.PreferencesPage(title="Tela", icon_name="display-symbolic")
        win.add(page)
        g = self.group(page, "Brilho")

        def current_brightness():
            _rc, out = run(["brightnessctl", "info"])
            return first_line([l for l in out.splitlines() if "Current brightness" in l] or [""])

        row = self.row(g, "Brilho atual", current_brightness())

        def refresh_brightness(_rc, _out):
            row.set_subtitle(current_brightness())

        for pct in ("25", "50", "75", "100"):
            self.button(
                row, f"{pct}%",
                lambda b, p=pct: self.run_action(win, [FOXCTL, "brightness", p], b, refresh_brightness),
            )
        self.row(g, "Luz noturna", "Nao implementada no Hyprland — sem filtro de luz azul nativo.")

    def add_page_sound(self, win):
        page = Adw.PreferencesPage(title="Som", icon_name="audio-speakers-symbolic")
        win.add(page)
        g = self.group(page, "Volume")

        def current_volume():
            _rc, out = run(["pactl", "get-sink-volume", "@DEFAULT_SINK@"])
            _rc_m, mute = run(["pactl", "get-sink-mute", "@DEFAULT_SINK@"])
            if not out:
                return "PipeWire/pactl ausente"
            return f"{first_line(out)} ({mute})" if mute else first_line(out)

        row = self.row(g, "Saida padrao", current_volume())

        def refresh_sound(_rc, _out):
            row.set_subtitle(current_volume())

        self.button(
            row, "Mudo",
            lambda b: self.run_action(win, ["pactl", "set-sink-mute", "@DEFAULT_SINK@", "toggle"], b, refresh_sound),
        )

    def add_page_power(self, win):
        page = Adw.PreferencesPage(title="Energia", icon_name="battery-symbolic")
        win.add(page)
        g = self.group(page, "Bateria e perfil")
        _rc, out = run([FOXCTL, "battery"])
        self.row(g, "Bateria", first_line(out.splitlines(), "nao detectada"))
        _rc, prof = run(["powerprofilesctl", "get"])
        row = self.row(g, "Perfil de energia", prof or "power-profiles-daemon ausente")

        def refresh_power(_rc, _out):
            _, p = run(["powerprofilesctl", "get"])
            if p:
                row.set_subtitle(p)

        for mode in ("powersave", "balanced", "performance"):
            self.button(
                row, mode,
                lambda b, m=mode: self.run_action(win, [FOXCTL, "power", m], b, refresh_power),
            )

    def add_page_gpu(self, win):
        page = Adw.PreferencesPage(title="GPU", icon_name="video-display-symbolic")
        win.add(page)
        g = self.group(page, "GPU do LOQ (BIOS: hibrido ou integrado — sem dGPU-only)")
        _rc, out = run([FOXCTL, "gpu", "status"])
        row = self.row(g, "Modo atual", first_line(out.splitlines()))

        def refresh_gpu(_rc, _out):
            _, st = run([FOXCTL, "gpu", "status"])
            row.set_subtitle(first_line(st.splitlines()))

        for mode in ("hybrid", "integrated", "nvidia"):
            cmd = [FOXCTL, "gpu", mode] if is_root() else ["pkexec", FOXCTL, "gpu", mode]
            self.button(
                row, mode,
                lambda b, c=cmd: self.run_action(win, c, b, refresh_gpu, timeout=60),
                style="suggested-action" if mode == "hybrid" else None,
            )
        self.row(g, "Aviso", "Trocar o modo pede root e exige reiniciar a sessao. Ver docs/GPU.md.")

    def add_page_fan(self, win):
        page = Adw.PreferencesPage(title="Ventoinha", icon_name="fan-symbolic")
        win.add(page)
        g = self.group(page, "Ventoinha (leitura real via hwmon; controle indireto — docs/FAN.md)")
        _rc, out = run([FOXCTL, "fan", "status"])
        lines = [l for l in out.splitlines() if "RPM" in l or "sem leitura" in l]
        self.row(g, "RPM", first_line(lines, "sem leitura de RPM no kernel padrao"))
        _rc, prof = run(["powerprofilesctl", "get"])
        row = self.row(g, "Perfil termico", f"atual: {prof or '?'} (via power-profiles-daemon)")

        def refresh_fan(_rc, _out):
            _, p = run(["powerprofilesctl", "get"])
            if p:
                row.set_subtitle(f"atual: {p} (via power-profiles-daemon)")

        for mode in ("quiet", "balanced", "performance"):
            self.button(
                row, mode,
                lambda b, m=mode: self.run_action(win, [FOXCTL, "fan", m], b, refresh_fan),
            )
        self.row(g, "Curva manual", "Trancada/experimental na v0.4: foxctl fan curve (so com modulo de terceiros). Ver docs/FAN.md.")

    def add_page_updates(self, win):
        page = Adw.PreferencesPage(title="Atualizações", icon_name="software-update-available-symbolic")
        win.add(page)
        g = self.group(page, "Sistema e OTA")
        _rc, out = run([FOX_OTA, "status"])
        ota_row = self.row(g, "OTA", first_line(out.splitlines(), "fox-ota nao instalado"))
        row = self.row(g, "Atualizar o sistema", "Cria snapshot antes (timeshift) e depois atualiza via apt + flatpak.")

        def on_check(_rc, check_out):
            ota_row.set_subtitle(first_line(check_out.splitlines(), "verificado"))

        update_cmd = [FOX_OTA, "update"] if is_root() else ["pkexec", FOX_OTA, "update"]
        self.button(
            row, "Verificar",
            lambda b: self.run_action(win, [FOX_OTA, "check"], b, on_check, timeout=30),
            style="suggested-action",
        )
        self.button(
            row, "Atualizar agora",
            lambda b: self.run_action(win, update_cmd, b, on_check, timeout=300),
        )


def main():
    return ControlCenter().run(sys.argv)


if __name__ == "__main__":
    sys.exit(main())
