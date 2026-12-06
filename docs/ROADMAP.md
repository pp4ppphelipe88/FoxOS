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

## Fase 4 — v0.4 (esta entrega)
- [x] Suporte LOQ Ryzen (15AHP9: Ryzen 5 8645HS / Ryzen 7 8845HS,
      Radeon 760M/780M, RTX 3050/4050/4060) — `hardware/lenovo-loq/ryzen.md`,
      `detect-loq.sh` distingue Intel+NVIDIA / AMD+NVIDIA / AMD só / Intel só,
      `foxctl` entende AMD. **Nenhum LOQ Ryzen foi testado ainda.**
- [x] Benchmarks — `benchmarks/fox-bench` (boot, bateria, FPS via
      MangoHud, compare) + `docs/BENCHMARKS.md`. **Nenhum resultado
      medido ainda** — os números só existem após rodar no hardware.
- [x] Tema claro/escuro completo — `foxctl theme light|dark` (Hyprland +
      Waybar + papel de parede + apps GTK), persistido; papéis de parede
      SVG próprios (raposa); página Aparência no Centro de Controle.
      Ver `docs/THEMES.md`.
- [x] Genie com deformação — investigado e documentado: existe no fork
      do hyprglass (nothing-liquid, Hyprland 0.56); `minimize.sh` usa o
      plugin quando carregado, senão cai na aproximação slidefade.
      Instalador em `desktop/hyprland/hyprglass/`. **Não testado.**
- [x] Curva de ventoinha manual — reavaliado em dez/2026: yogafan v12–v14
      (só monitoramento, fora do kernel 6.8); LenovoLegionLinux PR #525
      (fan unlock LOQ 83SC; curva EC3 é o próximo PR); LenovoLOQLinux
      (curva real só no 15IAX9, com risco de brick). `foxctl fan curve`
      implementado **trancado/experimental** (só via sysfs de módulo de
      terceiros + confirmação explícita). Ver `docs/FAN.md`.
- [ ] Testes em hardware LOQ real (15IAX9E e Ryzen) executados — **pendente,
      precisa do notebook físico**; nenhum teste foi afirmado como feito

## Fase 5 — v0.5 (próxima)
- [x] Build da ISO via GitHub Actions + publicação em Releases —
      `.github/workflows/build-iso.yml` (tag `v*` ou manual) +
      `docs/ISO-RELEASES.md`. **Primeira ISO real ainda não gerada**
      (precisa de uma tag `v*`); o `build-iso.sh` foi corrigido
      (grub-mkrescue no lugar do xorriso com imagens inexistentes) e a
      versão agora vem da tag/`VERSION`.
- [ ] Testes em hardware LOQ real (15IAX9E + 15AHP9) executados e anotados
- [ ] Ícones próprios (raposa) e tema de ícones completo
- [ ] Genie testado numa VM com Hyprland 0.56 + fork hyprglass
- [ ] Curva de ventoinha testada no 15IAX9E (se o dono aceitar o risco)
- [ ] Build da ISO v0.4 testada em VM UEFI
