-- FoxOS — tema escuro (padrão). Aplicado por `foxctl theme dark`.
-- Carregado por último no hyprland.lua, então estas cores vencem os padrões.
hl.config({
    general = {
        col = {
            active_border = { colors = { "rgba(ff9f43ee)", "rgba(8a5cf6ee)" }, angle = 45 },
            inactive_border = "rgba(595959aa)",
        },
    },
    decoration = {
        shadow = {
            color = "rgba(1a1a1aee)",
        },
    },
})
