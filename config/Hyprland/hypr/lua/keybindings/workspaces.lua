-- Music and Discord workspaces. Pressing the key only switches; it never
-- launches an application. SHIFT variant moves the focused window there.
local cfg = require("./lua/core/config.lua")
for _, ws in pairs(cfg.workspaces) do
    local target = "name:" .. ws.name
    hl.bind(cfg.mod .. " + " .. ws.key, hl.dsp.focus({ workspace = target }), { desc = "Go to " .. ws.name })
    hl.bind(cfg.mod .. " + SHIFT + " .. ws.key, hl.dsp.window.move({ workspace = target }), { desc = "Move window to " .. ws.name })
end
