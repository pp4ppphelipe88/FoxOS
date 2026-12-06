.PHONY: build vm check clean install-desktop install-foxctl

ISO ?= out/foxos-0.1-amd64.iso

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

check:
	@echo "== bash -n =="
	@for f in build/build-iso.sh foxctl/foxctl desktop/scripts/*.sh hardware/lenovo-loq/*.sh; do \
		[ -f "$$f" ] && bash -n "$$f" && echo "OK $$f"; done
	@echo "== waybar config JSON =="
	@python3 -c "import re,json; s=open('desktop/waybar/config.json').read(); json.loads(re.sub(r'//.*','',s)); print('OK waybar config')"
	@command -v shellcheck >/dev/null && shellcheck build/build-iso.sh foxctl/foxctl || echo "(shellcheck nao instalado — pulado)"

clean:
	rm -rf out build/chroot build/work
