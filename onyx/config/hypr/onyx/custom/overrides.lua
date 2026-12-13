-- ONYX user overrides. This file is loaded after every managed module, so
-- settings here win. `hyprctl reload` applies changes without restarting the
-- session.
--
-- Examples:
--
-- hl.monitor({ output = "eDP-1", mode = "1920x1080@60", position = "0x0", scale = 1 })
-- hl.window_rule({ name = "browser-workspace", match = { class = "^(firefox)$" }, workspace = "2" })
-- hl.bind("SUPER + SHIFT + W", hl.dsp.exec_cmd("firefox --new-window"))
--
-- Keep personal changes here rather than editing the managed modules; the
-- installer can replace the managed tree with --force-config.

return {}
