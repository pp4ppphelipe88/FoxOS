# Roadmap — FoxOS

## Fase 1 — v0.1 (scaffold, entregue)
- [x] Base Ubuntu 24.04 LTS, script de build da ISO
- [x] Hyprland + Waybar + dock + Launchpad
- [x] Animações documentadas e configuradas
- [x] `foxctl` (status, GPU, energia, brilho, bateria, drivers, doctor)
- [x] Detecção e notas do LOQ 15IAX9E

## Fase 2 — v0.2 (esta entrega)
- [x] Instalador gráfico (Calamares) + particionamento guiado — `installer/`
      (config pronta; **instalação completa ainda não testada** — ver `docs/TESTING-LOQ.md`)
- [x] Ventoinha real via hwmon — `foxctl fan status|probe` lê RPM/temperaturas
      reais quando um driver expuser; perfis quiet/balanced/performance via
      power-profiles-daemon (controle indireto). **Curva EC manual: não existe**
      no kernel padrão — pesquisa completa em `docs/FAN.md` (yogafan fora do
      kernel, ideapad_laptop sem ventoinha, LenovoLegionLinux não validado no LOQ)
- [x] PRIME offload por aplicativo — `foxctl run --gpu <app>` (e `--igpu`)
- [x] Efeito genie de minimizar — aproximação honesta no Hyprland
      (slidefade para o workspace especial; genie com deformação não existe
      no Hyprland — ver `docs/ANIMATIONS.md`)
- [x] Checklist de testes em hardware LOQ real — `docs/TESTING-LOQ.md`
      (Wi-Fi, touchpad, suspend/resume, HDMI, GPU, ventoinha, instalador, animações)
- [ ] Testes em hardware LOQ real (15IAX9E) executados — **pendente, precisa
      do notebook físico**; nenhum teste foi afirmado como feito
- [ ] Tema claro/escuro, papéis de parede, ícones próprios (raposa)

## Fase 3 — v0.3
- [ ] Fox Store (apps .deb/Flatpak)
- [ ] Centro de Controle gráfico (GTK) espelhando o `foxctl`
- [ ] Atualizações OTA + snapshots (btrfs/timeshift)
- [ ] Suporte LOQ Ryzen (Gaming 3i AMD) e mais telas (120/144 Hz)
- [ ] Benchmarks: bateria em uso leve, FPS em jogos, tempo de boot
- [ ] Genie com deformação real (plugin de compositor próprio — investigar)
- [ ] Curva de ventoinha manual, se o `yogafan` entrar no kernel ou o
      LenovoLegionLinux for validado no 15IAX9E
