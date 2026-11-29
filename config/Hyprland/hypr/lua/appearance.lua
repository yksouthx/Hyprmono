local cfg = require("./lua/core/config.lua")
local c = cfg.colours
local perf = cfg.performance

hl.config({
    general = {
        gaps_in = 4,
        gaps_out = 8,
        border_size = 1,
        col = { active_border = c.accent, inactive_border = c.border },
        resize_on_border = true,
        allow_tearing = false,
        layout = "dwindle",
    },
    decoration = {
        rounding = perf and 4 or 10,
        active_opacity = 1.0,
        inactive_opacity = perf and 1.0 or 0.95,
        blur = { enabled = not perf, size = 5, passes = 2, new_optimizations = true },
        shadow = { enabled = not perf, range = 12, render_power = 3, color = "rgba(00000040)" },
    },
    dwindle = { preserve_split = true },
    misc = {
        force_default_wallpaper = 0,
        disable_hyprland_logo = true,
        disable_splash_rendering = true,
    },
})
