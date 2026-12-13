hl.config({
    input = {
        kb_layout = "us",
        kb_variant = "",
        kb_model = "",
        kb_options = "",
        kb_rules = "",
        follow_mouse = 1,
        sensitivity = 0,
        accel_profile = "adaptive",
        repeat_rate = 35,
        repeat_delay = 250,
        numlock_by_default = true,
        natural_scroll = false,

        touchpad = {
            natural_scroll = true,
            tap_to_click = true,
            disable_while_typing = true,
            clickfinger_behavior = true,
            scroll_factor = 1.0,
            middle_button_emulation = true,
        },
    },

    gestures = {
        workspace_swipe_distance = 240,
        workspace_swipe_invert = true,
        workspace_swipe_forever = false,
    },
})

hl.gesture({
    fingers = 3,
    direction = "horizontal",
    action = "workspace",
})
