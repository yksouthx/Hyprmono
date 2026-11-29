-- Permanent named workspaces (not special/scratchpad) plus app assignment.
-- Docs: https://wiki.hypr.land/configuring/core/rules/workspace-rules/
local cfg = require("./lua/core/config.lua")

for key, ws in pairs(cfg.workspaces) do
    -- persistent = true keeps the workspace alive when empty and after reloads.
    hl.workspace_rule({ workspace = "name:" .. ws.name, persistent = true })

    -- One rule per class pattern. "silent" assigns without stealing focus.
    for i, class in ipairs(ws.classes) do
        hl.window_rule({
            name = "assign-" .. key .. "-" .. i,
            match = { class = class },
            workspace = "name:" .. ws.name .. " silent",
        })
    end
end
