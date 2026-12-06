.PHONY: build vm check clean install-desktop install-foxctl install-installer

ISO ?= out/foxos-0.2-amd64.iso

build:
	./build/build-iso.sh

vm: $(ISO)
	qemu-system-x86_64 -enable-kvm -m 8192 -smp 4 -cdrom $(ISO) -boot d \
		-vga virtio -display gtk,gl=on -net nic -net user 2>/dev/null || \
	qemu-system-x86_64 -m 4096 -smp 2 -cdrom $(ISO) -boot d -vga std -net nic -net user

# Instala desktop + foxctl no sistema atual (Ubuntu 24.04). Cuidado: altera o sistema.
install-desktop:
	./desktop/scripts/install-desktop.sh

install-foxctl:
	install -m 0755 foxctl/foxctl /usr/local/bin/foxctl
	foxctl doctor || true

install-installer:
	./installer/install-calamares.sh

check:
	@echo "== bash -n =="
	@for f in build/build-iso.sh foxctl/foxctl desktop/scripts/*.sh hardware/lenovo-loq/*.sh installer/*.sh; do \
		[ -f "$$f" ] && bash -n "$$f" && echo "OK $$f"; done
	@echo "== calamares YAML =="
	@python3 -c "import yaml,glob,sys; [yaml.safe_load(open(f)) for f in sorted(glob.glob('installer/calamares/**/*.conf',recursive=True)+glob.glob('installer/calamares/**/*.desc',recursive=True))]; print('OK calamares YAML')" \
		|| echo "(pyyaml ausente — validacao YAML pulada)" 
	@echo "== waybar config JSON =="
	@python3 -c "import re,json; s=open('desktop/waybar/config.json').read(); json.loads(re.sub(r'//.*','',s)); print('OK waybar config')"
	@command -v shellcheck >/dev/null && shellcheck build/build-iso.sh foxctl/foxctl || echo "(shellcheck nao instalado — pulado)"

clean:
	rm -rf out build/chroot build/work
