-- HyprMono 2.0 — Hyprland native Lua configuration (Hyprland >= 0.57).
-- Entry point only: it loads modules in a fixed order. Personal changes go in
-- custom/overrides.lua, which is loaded last and is optional.
-- Reference: https://wiki.hypr.land/configuring/
-- Paths are relative to this file's directory (same form Hyprland's own tests use).

local cfg = require("./lua/core/config.lua")

require("./lua/environment.lua")
require("./lua/monitors.lua")
require("./lua/input.lua")
require("./lua/appearance.lua")
require("./lua/animations.lua")
require("./lua/workspaces.lua")

require("./lua/keybindings/applications.lua")
require("./lua/keybindings/windows.lua")
require("./lua/keybindings/navigation.lua")
require("./lua/keybindings/workspaces.lua")
require("./lua/keybindings/media.lua")
require("./lua/keybindings/system.lua")

require("./lua/startup.lua")
require("./lua/integrations/desktop_widgets.lua")

-- Optional user overrides. A missing file is fine; a broken one is reported.
local ok, err = pcall(require, "./custom/overrides.lua")
if not ok and not tostring(err):find("not found", 1, true) and not tostring(err):find("No such file", 1, true) then
    hl.notification.create({ text = "HyprMono: custom/overrides.lua failed: " .. tostring(err), timeout = 8000 })
end

return cfg
