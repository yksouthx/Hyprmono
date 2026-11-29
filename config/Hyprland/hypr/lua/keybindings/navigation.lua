-- Focus: arrows and vim-style H/J/K/L. Move with SHIFT. Workspaces 1-9.
-- Lock is SUPER+ALT+L because SUPER+L is focus-right.
local m = require("./lua/core/config.lua").mod
local dirs = { left = "left", right = "right", up = "up", down = "down" }
local vim = { H = "left", L = "right", K = "up", J = "down" }

for key, d in pairs(dirs) do
    hl.bind(m .. " + " .. key, hl.dsp.focus({ direction = d }))
end
for key, d in pairs(vim) do
    hl.bind(m .. " + " .. key, hl.dsp.focus({ direction = d }))
end

for i = 1, 9 do
    hl.bind(m .. " + " .. i, hl.dsp.focus({ workspace = i }))
    hl.bind(m .. " + SHIFT + " .. i, hl.dsp.window.move({ workspace = i }))
end

hl.bind(m .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(m .. " + mouse_up", hl.dsp.focus({ workspace = "e-1" }))
hl.bind(m .. " + S", hl.dsp.workspace.toggle_special("magic"))
hl.bind(m .. " + SHIFT + S", hl.dsp.window.move({ workspace = "special:magic" }))
