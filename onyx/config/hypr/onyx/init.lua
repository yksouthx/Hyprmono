-- Load order is intentional: constants and compositor state first, then rules,
-- keybinds and finally session services. User overrides load last.
local cfg = require("onyx.core.config")

require("onyx.environment")
require("onyx.monitors")
require("onyx.general")
require("onyx.decoration")
require("onyx.animations")
require("onyx.input")
require("onyx.workspaces")
require("onyx.windowrules")
require("onyx.keybinds.applications")
require("onyx.keybinds.navigation")
require("onyx.keybinds.workspaces")
require("onyx.keybinds.media")
require("onyx.keybinds.system")
require("onyx.autostart")

local ok, err = pcall(require, "onyx.custom.overrides")
if not ok and hl.notification and hl.notification.create then
    hl.notification.create({
        text = "ONYX: custom/overrides.lua failed: " .. tostring(err),
        timeout = 8000,
    })
end

return cfg
