-- FoxOS — Hyprland (Wayland), visual inspirado no macOS
-- Migrado de hyprland.conf (hyprlang) para a API Lua do Hyprland 0.57+:
-- hl.monitor / hl.config / hl.curve / hl.animation / hl.bind / hl.on.
-- O hyprland.conf continua no repo para Hyprland antigo (< 0.55).
-- Animações: docs/ANIMATIONS.md · Temas: docs/THEMES.md

-- Monitor: equivalente ao antigo `monitor=,preferred,auto,1`
hl.monitor({
    output = "",
    mode = "preferred",
    position = "auto",
    scale = "auto",
})

-- UI ativa: `foxctl ui macos|end4-pc|sekaipop|archeclipse` escreve ~/.config/foxos/ui (padrao: macos)
local foxos_ui = "macos"
local ui_path = (os.getenv("HOME") or "") .. "/.config/foxos/ui"
local ui_file = io.open(ui_path, "r")
if ui_file then
    local val = ui_file:read("*l")
    ui_file:close()
    if val and val:match("%S+") then
        foxos_ui = val:match("%S+")
    end
end

-- Autostart (antigos exec-once)
hl.on("hyprland.start", function()
    if foxos_ui == "end4-pc" then
        hl.exec_cmd("qs -c end4-pC")
    elseif foxos_ui == "sekaipop" then
        hl.exec_cmd("qs -c sekaipop")
    elseif foxos_ui == "archeclipse" then
        hl.exec_cmd("qs -c archeclipse")
    else
        hl.exec_cmd("waybar")
        hl.exec_cmd("hyprpaper")
        hl.exec_cmd("nwg-dock-hyprland -d -i 48 -x")
        hl.exec_cmd("swaync")
    end
    hl.exec_cmd("/usr/lib/policykit-1-gnome/polkit-gnome-authentication-agent-1")
end)

hl.config({
    general = {
        gaps_in = 6,
        gaps_out = 12,
        border_size = 1,
        col = {
            active_border = { colors = { "rgba(ff9f43ee)", "rgba(8a5cf6ee)" }, angle = 45 },
            inactive_border = "rgba(595959aa)",
        },
        resize_on_border = true,
        allow_tearing = false,
        layout = "dwindle",
    },
    decoration = {
        rounding = 14,
        active_opacity = 1.0,
        inactive_opacity = 0.96,
        shadow = {
            enabled = true,
            range = 6,
            render_power = 3,
            color = "rgba(1a1a1aee)",
        },
        blur = {
            enabled = true,
            size = 8,
            passes = 2,
            new_optimizations = true,
            ignore_opacity = true,
            xray = false,
        },
    },
    animations = {
        enabled = true,
    },
    dwindle = {
        -- pseudotile REMOVIDO no Hyprland 0.55 (nao fazia nada; virou
        -- estado por janela, ver o atalho SUPER+P abaixo).
        preserve_split = true,
    },
    master = {
        new_status = "master",
    },
    misc = {
        force_default_wallpaper = 0,
        disable_hyprland_logo = true,
        disable_splash_rendering = true,
    },
    input = {
        kb_layout = "br",
        follow_mouse = 1,
        sensitivity = 0,
        touchpad = {
            natural_scroll = true,
            tap_to_click = true,
            disable_while_typing = true,
        },
    },
})

-- Curvas (antigos `bezier = ...`). "fox" é a curva suave tipo macOS.
hl.curve("fox", { type = "bezier", points = { { 0.05, 0.9 }, { 0.1, 1.05 } } })
hl.curve("foxFast", { type = "bezier", points = { { 0.2, 0.9 }, { 0.25, 1.0 } } })
hl.curve("genie", { type = "bezier", points = { { 0.05, 0.9 }, { 0.1, 1.0 } } })

-- Animações (antigos `animation = ...`).
-- GENIE de verdade não existe no Hyprland (ver hyprland.conf / ANIMATIONS.md):
-- SUPER+M roda minimize.sh e a specialWorkspace desliza/encolhe (slidefade).
hl.animation({ leaf = "windows", enabled = true, speed = 7, bezier = "fox" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 7, bezier = "foxFast", style = "popin 80%" })
hl.animation({ leaf = "windowsIn", enabled = true, speed = 7, bezier = "fox", style = "popin 80%" })
hl.animation({ leaf = "windowsMove", enabled = true, speed = 7, bezier = "genie" })
hl.animation({ leaf = "border", enabled = true, speed = 10, bezier = "default" })
hl.animation({ leaf = "fade", enabled = true, speed = 7, bezier = "default" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 6, bezier = "fox", style = "slide" })
hl.animation({ leaf = "workspacesIn", enabled = true, speed = 6, bezier = "fox", style = "slide" })
hl.animation({ leaf = "workspacesOut", enabled = true, speed = 6, bezier = "fox", style = "slide" })
hl.animation({ leaf = "specialWorkspace", enabled = true, speed = 8, bezier = "genie", style = "slidefade" })

-- Atalhos estilo macOS (SUPER = Cmd)
local mainMod = "SUPER"
hl.bind(mainMod .. " + Q", hl.dsp.exec_cmd("foxos-terminal"))
hl.bind("CTRL + ALT + T", hl.dsp.exec_cmd("foxos-terminal"))
hl.bind(mainMod .. " + space", hl.dsp.exec_cmd("wofi --show drun"))
hl.bind(mainMod .. " + L", hl.dsp.exec_cmd("~/.config/foxos/launchpad.sh"))
hl.bind(mainMod .. " + TAB", hl.dsp.focus({ workspace = "m+1" }))
hl.bind(mainMod .. " + SHIFT + TAB", hl.dsp.focus({ workspace = "m-1" }))
hl.bind(mainMod .. " + C", hl.dsp.window.close())
hl.bind(mainMod .. " + M", hl.dsp.exec_cmd("~/.config/foxos/minimize.sh"))
hl.bind(mainMod .. " + SHIFT + M", hl.dsp.workspace.toggle_special("minimized"))
hl.bind(mainMod .. " + F", hl.dsp.window.fullscreen())
-- Pseudotile virou estado por janela no Hyprland 0.55+ (dispatcher `pseudo`).
hl.bind(mainMod .. " + P", hl.dsp.exec_cmd("hyprctl dispatch pseudo"))
for i = 1, 4 do
    hl.bind(mainMod .. " + " .. i, hl.dsp.focus({ workspace = i }))
end
hl.bind(mainMod .. " + UP", hl.dsp.workspace.toggle_special("magic"))
hl.bind(mainMod .. " + SHIFT + Q", hl.dsp.exit())
if foxos_ui == "end4-pc" then
    hl.bind(mainMod .. " + escape", hl.dsp.exec_cmd("hyprctl dispatch global quickshell:settingsToggle"))
elseif foxos_ui == "sekaipop" then
    hl.bind(mainMod .. " + A", hl.dsp.exec_cmd("qs -c sekaipop ipc call launcherphone toggle"))
    hl.bind(mainMod .. " + N", hl.dsp.exec_cmd("qs -c sekaipop ipc call quickpanel toggle"))
    hl.bind(mainMod .. " + I", hl.dsp.exec_cmd("qs -c sekaipop ipc call settings toggle"))
    hl.bind(mainMod .. " + slash", hl.dsp.exec_cmd("qs -c sekaipop ipc call cheatsheet toggle"))
    hl.bind(mainMod .. " + SHIFT + E", hl.dsp.exec_cmd("qs -c sekaipop ipc call desktopedit toggle"))
    hl.bind(mainMod .. " + escape", hl.dsp.exec_cmd("qs -c sekaipop ipc call phone go power"))
elseif foxos_ui == "archeclipse" then
    local function ae_bar(call)
        return hl.dsp.exec_cmd(
            "sh -c 'm=$(hyprctl monitors -j 2>/dev/null | python3 -c \"import json,sys; ms=json.load(sys.stdin); print(next((x[\\\"name\\\"] for x in ms if x.get(\\\"focused\\\")), ms[0][\\\"name\\\"] if ms else \\\"\\\"))\" 2>/dev/null); exec qs -c archeclipse ipc call bar "
            .. call .. " \"$m\"'"
        )
    end
    hl.bind(mainMod .. " + A", ae_bar("apps"))
    hl.bind(mainMod .. " + W", ae_bar("togglePanel wallpaper-switcher"))
    hl.bind(mainMod .. " + R", ae_bar("toggleRightPanel"))
    hl.bind(mainMod .. " + SHIFT + L", ae_bar("toggleLeftPanel"))
    hl.bind(mainMod .. " + F1", hl.dsp.exec_cmd("qs -c archeclipse ipc call welcome toggle"))
    hl.bind(mainMod .. " + ALT + BACKSPACE", ae_bar("toggleBar"))
end

-- Teclas de mídia/brilho (locked+repeating, como no .conf antigo com bind=)
hl.bind("XF86MonBrightnessUp", hl.dsp.exec_cmd("brightnessctl set +5%"), { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl set 5%-"), { locked = true, repeating = true })
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%+"), { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"), { locked = true, repeating = true })

-- Tema claro/escuro (v0.4): `foxctl theme light|dark` escreve
-- ~/.config/foxos/theme.lua a partir de desktop/themes/theme-{light,dark}.lua.
-- Carregado por último para as cores do tema vencerem os padrões acima.
-- Se o arquivo não existir (primeiro boot), valem os padrões (tema escuro).
local foxos_theme = (os.getenv("HOME") or "") .. "/.config/foxos/theme.lua"
local theme_file = io.open(foxos_theme, "r")
if theme_file then
    theme_file:close()
    dofile(foxos_theme)
end
