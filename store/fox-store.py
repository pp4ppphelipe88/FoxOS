#!/usr/bin/env python3
"""Fox Store — loja grafica do FoxOS (v0.3).

GTK4 + libadwaita. A janela e so a interface: toda instalacao/remocao
passa pelo backend `foxstore` (CLI), que por sua vez usa apt/Flathub ou
cria web apps. Sem repositorio proprio de pacotes (ver docs/STORE.md).

Requer: python3-gi, gir1.2-gtk-4.0, gir1.2-adw-1 (pacotes na ISO).
Sem esses pacotes, o script avisa e sai — use `foxstore` no terminal.
"""
import json
import subprocess
import sys
from pathlib import Path

try:
    import gi
    gi.require_version("Gtk", "4.0")
    gi.require_version("Adw", "1")
    from gi.repository import Adw, Gio, Gtk
except Exception as exc:  # noqa: BLE001 - ambiente sem GTK
    print("Fox Store precisa de GTK4/libadwaita:")
    print("  sudo apt install python3-gi gir1.2-gtk-4.0 gir1.2-adw-1")
    print(f"  (erro: {exc})")
    print("Sem GUI, use no terminal: foxstore list | foxstore install <id>")
    sys.exit(1)

ROOT = Path(__file__).resolve().parent
CATALOG = ROOT / "catalog.json"
FOXSTORE = ROOT / "foxstore"


def load_catalog():
    return json.loads(CATALOG.read_text(encoding="utf-8"))["apps"]


def foxstore(*args):
    try:
        r = subprocess.run(
            [sys.executable, str(FOXSTORE), *args],
            capture_output=True, text=True, timeout=300,
        )
        return r.returncode, (r.stdout + r.stderr).strip()
    except subprocess.TimeoutExpired:
        return 1, "tempo esgotado"
    except FileNotFoundError:
        return 1, "backend foxstore nao encontrado"


class FoxStoreApp(Adw.Application):
    def __init__(self):
        super().__init__(application_id="org.foxos.Store")
        self.apps = load_catalog()
        self.query = ""
        self.category = "Todas"

    def do_activate(self):
        win = Adw.ApplicationWindow(application=self, title="Fox Store")
        win.set_default_size(760, 560)
        box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL)
        win.set_content(box)

        header = Adw.HeaderBar()
        box.append(header)
        self.search = Gtk.SearchEntry(placeholder_text="Buscar apps…")
        self.search.connect("search-changed", self.on_filter)
        header.set_title_widget(self.search)

        cats = ["Todas"] + sorted({a["category"] for a in self.apps})
        self.combo = Gtk.DropDown.new_from_strings(cats)
        self.combo.connect("notify::selected", self.on_filter)
        header.pack_end(self.combo)

        self.list = Gtk.ListBox()
        self.list.set_selection_mode(Gtk.SelectionMode.NONE)
        self.list.add_css_class("boxed-list")
        scroll = Gtk.ScrolledWindow(child=self.list, vexpand=True)
        box.append(scroll)
        self.status_label = Gtk.Label(label="", xalign=0)
        box.append(self.status_label)
        self.refresh()
        win.present()

    def installed_via(self, app):
        _rc, out = foxstore("info", app["id"])
        for line in out.splitlines():
            if line.startswith("  instalado via:"):
                txt = line.split(":", 1)[1].strip()
                return txt if txt != "nao instalado" else ""
        return ""

    def on_filter(self, *_args):
        self.query = self.search.get_text().lower()
        model = self.combo.get_selected_item()
        self.category = model.get_string() if model else "Todas"
        self.refresh()

    def refresh(self):
        while (row := self.list.get_first_child()) is not None:
            self.list.remove(row)
        shown = 0
        for app in self.apps:
            if self.category != "Todas" and app["category"] != self.category:
                continue
            hay = f"{app['id']} {app['name']} {app['description']}".lower()
            if self.query and self.query not in hay:
                continue
            shown += 1
            self.list.append(self.app_row(app))
        self.status_label.set_text(
            f"{shown} app(s) — fontes: apt do Ubuntu, Flathub e web apps. "
            "Sem repositorio proprio do FoxOS."
        )

    def app_row(self, app):
        row = Adw.ActionRow(title=app["name"], subtitle=app["description"])
        installed = self.installed_via(app)
        btn = Gtk.Button(
            label="Remover" if installed else "Instalar",
            css_classes=["suggested-action"] if not installed else ["destructive-action"],
        )
        btn.connect("clicked", self.on_toggle, app, btn)
        row.add_suffix(btn)
        if installed:
            row.add_suffix(Gtk.Label(label=f"instalado ({installed})"))
        return row

    def on_toggle(self, _btn, app, btn):
        installed = self.installed_via(app)
        if installed:
            rc, out = foxstore("remove", app["id"])
        else:
            rc, out = foxstore("install", app["id"])
        self.status_label.set_text(
            ("OK: " if rc == 0 else "Falhou: ") + (out.splitlines()[-1] if out else "")
        )
        if rc == 0:
            btn.set_label("Remover" if not installed else "Instalar")
        self.refresh()


def main():
    app = FoxStoreApp()
    return app.run(sys.argv)


if __name__ == "__main__":
    sys.exit(main())
