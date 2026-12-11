.PHONY: build vm check clean validate-packages install-desktop install-foxctl install-installer install-store install-control-center install-ota install-theme install-bench

VERSION := $(shell cat VERSION 2>/dev/null || echo 0.4.0)
ISO ?= out/foxos-$(VERSION)-amd64.iso

build:
	./build/build-iso.sh

validate-packages:
	./build/validate-packages.sh

vm: $(ISO)
	qemu-system-x86_64 -enable-kvm -m 8192 -smp 4 -cdrom $(ISO) -boot d \
		-vga virtio -display gtk,gl=on -net nic -net user 2>/dev/null || \
	qemu-system-x86_64 -m 4096 -smp 2 -cdrom $(ISO) -boot d -vga std -net nic -net user

# Instala desktop + foxctl no sistema atual (Ubuntu 24.04). Cuidado: altera o sistema.
install-desktop:
	./desktop/scripts/install-desktop.sh

install-foxctl:
	install -m 0755 foxctl/foxctl /usr/local/bin/foxctl
	mkdir -p /usr/share/foxos/desktop/scripts
	install -m 0755 desktop/scripts/install-end4-pc.sh /usr/share/foxos/desktop/scripts/install-end4-pc.sh
	install -m 0755 desktop/scripts/install-sekaipop.sh /usr/share/foxos/desktop/scripts/install-sekaipop.sh
	install -m 0755 desktop/scripts/install-archeclipse.sh /usr/share/foxos/desktop/scripts/install-archeclipse.sh
	foxctl doctor || true

install-installer:
	./installer/install-calamares.sh

check:
	@echo "== bash -n =="
	@for f in build/build-iso.sh build/validate-packages.sh foxctl/foxctl desktop/scripts/*.sh desktop/launchpad/*.sh desktop/hyprland/hyprglass/*.sh hardware/lenovo-loq/*.sh installer/*.sh ota/fox-ota benchmarks/fox-bench; do \
		[ -f "$$f" ] && bash -n "$$f" && echo "OK $$f"; done
	@echo "== python -m py_compile =="
	@python3 -m py_compile store/foxstore store/fox-store.py control-center/fox-control-center.py && echo "OK python"
	@echo "== SVG dos papeis de parede =="
	@python3 -c "import xml.etree.ElementTree as ET; [ET.parse(f) for f in ('desktop/wallpapers/fox-dark.svg','desktop/wallpapers/fox-light.svg')]; print('OK wallpapers SVG')"
	@echo "== catalogo JSON da Fox Store =="
	@python3 -c "import json; c=json.load(open('store/catalog.json')); print(f\"OK catalogo: {len(c['apps'])} apps\")"
	@echo "== dock config JSON =="
	@python3 -c "import json; d=json.load(open('desktop/dock/dock.json')); print(f\"OK dock: {len(d['pinned'])} pinned\")"
	@echo "== calamares & workflows YAML =="
	@if python3 -c "import yaml" 2>/dev/null; then \
		python3 -c "import yaml,glob; [yaml.safe_load(open(f,encoding='utf-8')) for f in sorted(glob.glob('installer/calamares/**/*.conf',recursive=True)+glob.glob('installer/calamares/**/*.desc',recursive=True)+glob.glob('.github/workflows/*.yml'))]; print('OK YAML (calamares + workflows)')"; \
	else \
		echo "(pyyaml ausente — validacao YAML pulada)"; \
	fi
	@echo "== waybar config JSON =="
	@python3 -c "import re,json; s=open('desktop/waybar/config.json').read(); json.loads(re.sub(r'//.*','',s)); print('OK waybar config')"
	@echo "== listas de pacotes =="
	@python3 -c "import pathlib; pkgs=[]; [pkgs.extend(l.split('#')[0].split()) for f in ('build/packages.txt','build/packages-nvidia.txt','build/packages-ppa.txt') for l in pathlib.Path(f).read_text(encoding='utf-8').splitlines()]; bad=[p for p in pkgs if 'nvidia-dkms' in p or p=='tlp']; dups=sorted({p for p in pkgs if pkgs.count(p)>1}); assert not bad, f'pacotes proibidos: {bad}'; assert not dups, f'pacotes duplicados: {dups}'; print(f'OK {len(pkgs)} pacotes (sem conflitos/duplicados)')"
	@if command -v luac5.4 >/dev/null 2>&1; then \
		echo "== Lua syntax (Hyprland) =="; \
		for f in desktop/hyprland/hyprland.lua desktop/themes/*.lua; do luac5.4 -p "$$f" && echo "OK $$f"; done; \
	fi
	@if command -v desktop-file-validate >/dev/null 2>&1; then \
		echo "== .desktop files =="; \
		for f in store/fox-store.desktop control-center/fox-control-center.desktop installer/foxos-installer.desktop; do desktop-file-validate "$$f" && echo "OK $$f"; done; \
	fi
	@if command -v shellcheck >/dev/null 2>&1; then \
		echo "== shellcheck (erros) =="; \
		shellcheck -S error build/build-iso.sh build/validate-packages.sh foxctl/foxctl desktop/scripts/*.sh desktop/launchpad/*.sh desktop/hyprland/hyprglass/*.sh hardware/lenovo-loq/*.sh installer/*.sh ota/fox-ota benchmarks/fox-bench && echo "OK shellcheck"; \
	else \
		echo "(shellcheck nao instalado — pulado)"; \
	fi

clean:
	rm -rf out build/chroot build/work

install-store:
	install -m 0755 store/foxstore /usr/local/bin/foxstore
	mkdir -p /usr/share/foxos/store
	cp store/catalog.json store/fox-store.py /usr/share/foxos/store/
	install -m 0644 store/fox-store.desktop /usr/share/applications/fox-store.desktop
	foxstore status || true

install-control-center:
	mkdir -p /usr/share/foxos/control-center
	cp control-center/fox-control-center.py /usr/share/foxos/control-center/
	install -m 0644 control-center/fox-control-center.desktop /usr/share/applications/fox-control-center.desktop
	python3 -m py_compile control-center/fox-control-center.py && echo "OK control-center"

install-ota:
	install -m 0755 ota/fox-ota /usr/local/bin/fox-ota
	mkdir -p /usr/share/foxos
	cp VERSION /usr/share/foxos/VERSION
	fox-ota version

install-theme:
	mkdir -p /usr/share/foxos/desktop/themes /usr/share/foxos/desktop/waybar /usr/share/foxos/wallpapers
	cp desktop/themes/theme-dark.conf desktop/themes/theme-light.conf desktop/themes/theme-dark.lua desktop/themes/theme-light.lua /usr/share/foxos/desktop/themes/
	cp desktop/waybar/style.css desktop/waybar/style-light.css /usr/share/foxos/desktop/waybar/
	cp desktop/wallpapers/fox-dark.svg desktop/wallpapers/fox-light.svg /usr/share/foxos/wallpapers/
	@echo "Temas instalados. Ativar: foxctl theme light | foxctl theme dark"

install-bench:
	install -m 0755 benchmarks/fox-bench /usr/local/bin/fox-bench
	fox-bench help | head -3
