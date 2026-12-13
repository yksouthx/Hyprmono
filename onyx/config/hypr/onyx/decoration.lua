hl.config({
    decoration = {
        rounding = 12,
        active_opacity = 1.0,
        inactive_opacity = 0.94,
        fullscreen_opacity = 1.0,
        dim_inactive = false,
        dim_strength = 0.0,

        blur = {
            enabled = true,
            size = 4,
            passes = 2,
            ignore_opacity = true,
            new_optimizations = true,
            xray = false,
            noise = 0.02,
            contrast = 0.95,
            brightness = 0.85,
            vibrancy = 0.0,
        },

        shadow = {
            enabled = true,
            range = 8,
            render_power = 2,
            color = 0x66000000,
            color_inactive = 0x33000000,
        },
    },
})
