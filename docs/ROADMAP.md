# Roadmap — FoxOS

## Fase 1 — v0.1 (scaffold atual)
- [x] Base Ubuntu 24.04 LTS, script de build da ISO
- [x] Hyprland + Waybar + dock + Launchpad
- [x] Animações documentadas e configuradas
- [x] `foxctl` (status, GPU, energia, brilho, bateria, drivers, doctor)
- [x] Detecção e notas do LOQ 15IAX9E

## Fase 2 — v0.2 (próxima)
- [ ] Instalador gráfico (Calamares) + particionamento guiado
- [ ] Testes em hardware LOQ real (15IAX9E): Wi-Fi, touchpad, suspend/resume, HDMI
- [ ] Ventoinha real via ACPI Lenovo (investigar `ideapad-laptop` / EC; perfis quiet/balanced/performance)
- [ ] PRIME offload por aplicativo (ex.: `foxctl run --gpu jogo`)
- [ ] Efeito genie de minimizar (plugin Hyprland ou animação própria)
- [ ] Tema claro/escuro, papéis de parede, ícones próprios (raposa)

## Fase 3 — v0.3
- [ ] Fox Store (apps .deb/Flatpak)
- [ ] Centro de Controle gráfico (GTK) espelhando o `foxctl`
- [ ] Atualizações OTA + snapshots (btrfs/timeshift)
- [ ] Suporte LOQ Ryzen (Gaming 3i AMD) e mais telas (120/144 Hz)
- [ ] Benchmarks: bateria em uso leve, FPS em jogos, tempo de boot
