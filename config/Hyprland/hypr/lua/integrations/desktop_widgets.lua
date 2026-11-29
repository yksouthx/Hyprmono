-- Event-driven bridge: Hyprland occupancy -> Noctalia desktop widgets.
-- No timers and no polling. One short-lived `noctalia msg` process is spawned
-- only when the decision actually flips. Runtime show/hide is documented at
-- https://docs.noctalia.dev/noctalia/ipc/surfaces/ (desktop-widgets-show/hide).
local visibility = require("./lua/widgets/visibility.lua")

local ctl = visibility.new(hl, function(visible)
    hl.exec_cmd("noctalia msg " .. (visible and "desktop-widgets-show" or "desktop-widgets-hide"))
end)

local function on_change() ctl.evaluate() end

hl.on("workspace.active", on_change)
hl.on("window.open", on_change)
hl.on("window.move_to_workspace", on_change)
hl.on("window.pin", on_change)
hl.on("window.fullscreen", on_change)
hl.on("window.minimize", on_change)
hl.on("window.update_state", on_change)
hl.on("monitor.focused", on_change)
hl.on("monitor.added", on_change)
hl.on("monitor.removed", on_change)
hl.on("workspace.special_active", on_change)
-- The closing window may still be listed when this fires, so exclude it.
hl.on("window.close", function(w) ctl.evaluate(w and w.address) end)
hl.on("window.destroy", function(w) ctl.evaluate(w and w.address) end)

-- Initial reconciliation, and again after reloads or a Noctalia (re)start.
hl.on("hyprland.start", function() ctl.invalidate() ctl.evaluate() end)
hl.on("config.reloaded", function() ctl.invalidate() ctl.evaluate() end)
ctl.evaluate()
