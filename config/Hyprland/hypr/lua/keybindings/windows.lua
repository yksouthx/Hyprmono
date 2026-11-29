local m = require("./lua/core/config.lua").mod
hl.bind(m .. " + Q", hl.dsp.window.close())
hl.bind("ALT + F4", hl.dsp.window.close())
hl.bind(m .. " + V", hl.dsp.window.float({ action = "toggle" }))
hl.bind(m .. " + F", hl.dsp.window.fullscreen())
hl.bind(m .. " + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind(m .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })
