# Genie com deformação — plugin hyprglass (FoxOS v0.4, experimental)

## O que mudou na v0.4

Genie com deformação **existe agora como plugin de terceiros** — não no
Hyprland em si, e não no Hyprland da base Ubuntu 24.04. O caminho real,
pesquisado em 2026-12-06:

- O plugin **`hyprglass`** (hyprnux/hyprglass) faz vidro líquido
  (refração/blur) no Hyprland, com `hyprpm` (`hyprpm add
  https://github.com/hyprnux/hyprglass`).
- O efeito **genie (magic lamp) com deformação** vive num **fork** do
  hyprglass, usado pelo rice `nothing-liquid`
  (github.com/shlok-shinde/nothing-liquid, Hyprland 0.56): o fork tem
  `src/Genie.cpp` + `genie.frag` (um "window transformer" do Hyprland)
  e comandos `hyprctl hyprglass minimize [address] [x y w h] [ms]` /
  `restore`, com as janelas minimizadas esperando em `special:minimized`.
- O `hyprdrive` (Omarchy) **não** tem genie: é só voo com escala+blur.

## Como instalar (experimental, não testado no FoxOS)

```bash
./desktop/hyprland/hyprglass/install-hyprglass.sh
```

O script verifica a versão do Hyprland, clona o `nothing-liquid` (que
traz o fork do hyprglass como submódulo), compila o plugin e o carrega.
Depois disso, `SUPER+M` usa o genie de verdade (via
`desktop/scripts/minimize.sh`, que detecta o plugin); sem o plugin,
continua a aproximação slidefade da v0.2.

## Limites honestos — leia antes de instalar

- **Travado na versão:** plugin precisa ser compilado para a versão
  exata do Hyprland (0.56 no fork). Se a versão não bater, o plugin
  fica pausado em vez de quebrar o Hyprland.
- **Não está nos repositórios do Ubuntu 24.04** — é compilação a partir
  do código-fonte, com dependências de build do Hyprland.
- **Hyprland 0.57 removeu o `hyprland.conf`** (só Lua): quem atualizar
  para 0.57+ precisa migrar a config do FoxOS para Lua antes de usar
  o plugin. No Ubuntu 24.04 isso não afeta a v0.4.
- O clique no ícone do dock para restaurar continua dependendo do
  dock saber da janela minimizada — o `nwg-dock-hyprland` não sabe;
  restaurar continua sendo `SUPER+SHIFT+M`.
- **Nada disso foi testado** no FoxOS: o script e a detecção foram
  validados só por `bash -n` no sandbox. Teste numa VM antes do LOQ.

## Fontes

- hyprglass (upstream): https://github.com/hyprnux/hyprglass
- nothing-liquid (fork com Genie.cpp, Hyprland 0.56):
  https://github.com/shlok-shinde/nothing-liquid
- Hyprland 0.57 (wobble, Lua-only): anúncio de outubro/2026.
