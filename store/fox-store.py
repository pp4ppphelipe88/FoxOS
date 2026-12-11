#!/usr/bin/env python3
"""Fox Store — loja grafica do FoxOS (v0.3).

GTK4 + libadwaita. A janela e so a interface: toda instalacao/remocao
passa pelo backend `foxstore` (CLI), que por sua vez usa apt/Flathub ou
cria web apps. Sem repositorio proprio de pacotes (ver docs/STORE.md).

Requer: python3-gi, gir1.2-gtk-4.0, gir1.2-adw-1 (pacotes na ISO).
Sem esses pacotes, o script avisa e sai — use `foxstore` no terminal.
"""
import json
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
    print("Fox Store precisa de GTK4/libadwaita:")
    print("  sudo apt install python3-gi gir1.2-gtk-4.0 gir1.2-adw-1")
    print(f"  (erro: {exc})")
    print("Sem GUI, use no terminal: foxstore list | foxstore install <id>")
    sys.exit(1)

ROOT = Path(__file__).resolve().parent
_INSTALLED_DIR = Path("/usr/share/foxos/store")
CATALOG = ROOT / "catalog.json" if (ROOT / "catalog.json").exists() else _INSTALLED_DIR / "catalog.json"
FOXSTORE = (
    ROOT / "foxstore"
    if (ROOT / "foxstore").exists()
    else Path(shutil.which("foxstore") or "/usr/local/bin/foxstore")
)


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
        self.installed_map = {}
        self.busy_ids = set()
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
        self.status_label = Gtk.Label(label="", xalign=0, margin_start=12, margin_end=12, margin_top=6, margin_bottom=6)
        box.append(self.status_label)
        self.reload_installed()
        self.refresh()
        win.present()

    def reload_installed(self):
        rc, out = foxstore("list", "--json")
        if rc == 0 and out:
            try:
                rows = json.loads(out)
                self.installed_map = {r["id"]: ", ".join(r.get("installed", [])) for r in rows}
                return
            except json.JSONDecodeError:
                pass
        self.installed_map = {}

    def installed_via(self, app):
        return self.installed_map.get(app["id"], "")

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
        row = Adw.ActionRow(
            title=GLib.markup_escape_text(app["name"], -1),
            subtitle=GLib.markup_escape_text(app["description"], -1),
        )
        installed = self.installed_via(app)
        busy = app["id"] in self.busy_ids
        if busy:
            label = "Removendo..." if installed else "Instalando..."
        else:
            label = "Remover" if installed else "Instalar"
        btn = Gtk.Button(
            label=label,
            css_classes=["suggested-action"] if not installed else ["destructive-action"],
            sensitive=not busy,
        )
        btn.connect("clicked", self.on_toggle, app, btn)
        row.add_suffix(btn)
        if installed:
            row.add_suffix(Gtk.Label(label=f"instalado ({installed})"))
        return row

    def on_toggle(self, _btn, app, btn):
        app_id = app["id"]
        if app_id in self.busy_ids:
            return
        installed = bool(self.installed_via(app))
        action = "remove" if installed else "install"
        self.busy_ids.add(app_id)
        btn.set_sensitive(False)
        btn.set_label("Removendo..." if installed else "Instalando...")
        self.status_label.set_text(f"{'Removendo' if installed else 'Instalando'} {app['name']}...")

        def worker():
            rc, out = foxstore(action, app_id)
            GLib.idle_add(self._on_toggle_done, app, rc, out)

        threading.Thread(target=worker, daemon=True).start()

    def _on_toggle_done(self, app, rc, out):
        self.busy_ids.discard(app["id"])
        self.reload_installed()
        self.refresh()
        last = out.splitlines()[-1] if out else ""
        self.status_label.set_text(("OK: " if rc == 0 else "Falhou: ") + last)
        return False


def main():
    app = FoxStoreApp()
    return app.run(sys.argv)


if __name__ == "__main__":
    sys.exit(main())
