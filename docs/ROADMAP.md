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

## Fase 3 — v0.3 (esta entrega)
- [x] Fox Store — `store/` (catálogo de 17 apps, backend `foxstore` sobre
      apt/Flathub/web apps, GUI GTK4/libadwaita). **Sem repositório
      próprio de pacotes** — ver `docs/STORE.md`. Instalação real de apps
      **ainda não testada** (só listagem/busca/dry-run no sandbox).
- [x] Centro de Controle gráfico (GTK/libadwaita) espelhando o `foxctl` —
      `control-center/` (Wi-Fi, Bluetooth, Tela, Som, Energia, GPU,
      Ventoinha, Atualizações). GUI **ainda não testada** (sem GTK no
      sandbox; só `py_compile`). Ver `docs/CONTROL-CENTER.md`.
- [x] Atualizações OTA + snapshots — `ota/fox-ota` (check/update/snapshot/
      list/rollback/status; timeshift/rsync padrão, snapper em btrfs).
      Rollback via snapper **não automatizado**. Rollback **nunca testado**
      — testar numa VM antes do LOQ. Ver `docs/OTA.md`.
- [x] `foxctl` integrado: `foxctl store`, `foxctl control-center`,
      `foxctl ota`; `doctor` agora checa foxstore/fox-ota/flatpak/timeshift.
- [x] Build da ISO v0.3 inclui Store, Centro de Controle e OTA.

## Fase 4 — v0.4 (próxima)
- [ ] Suporte LOQ Ryzen (Gaming 3i AMD) e mais telas (120/144 Hz)
- [ ] Benchmarks: bateria em uso leve, FPS em jogos, tempo de boot
- [ ] Tema claro/escuro, papéis de parede, ícones próprios (raposa)
- [ ] Genie com deformação real (plugin de compositor próprio — investigar)
- [ ] Curva de ventoinha manual, se o `yogafan` entrar no kernel ou o
      LenovoLegionLinux for validado no 15IAX9E
- [ ] Testes em hardware LOQ real (15IAX9E) executados — **pendente, precisa
      do notebook físico**; nenhum teste foi afirmado como feito
