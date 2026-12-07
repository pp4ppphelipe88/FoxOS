-- FoxOS — tema claro. Aplicado por `foxctl theme light`.
-- Carregado por último no hyprland.lua, então estas cores vencem os padrões.
hl.config({
    general = {
        col = {
            active_border = { colors = { "rgba(ff8c1aee)", "rgba(6f4bd8ee)" }, angle = 45 },
            inactive_border = "rgba(b0b0b0aa)",
        },
    },
    decoration = {
        shadow = {
            color = "rgba(88888888)",
        },
    },
})
