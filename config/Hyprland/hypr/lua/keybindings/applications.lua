local cfg = require("./lua/core/config.lua")
local m, a = cfg.mod, cfg.apps
hl.bind(m .. " + RETURN", hl.dsp.exec_cmd(a.terminal))
hl.bind(m .. " + E", hl.dsp.exec_cmd(a.files))
hl.bind(m .. " + B", hl.dsp.exec_cmd(a.browser))
hl.bind(m .. " + T", hl.dsp.exec_cmd(a.editor))
-- Launcher moved from the old config's helper script to Noctalia's launcher.
hl.bind(m .. " + R", hl.dsp.exec_cmd("noctalia msg panel-toggle launcher"))
hl.bind(m .. " + SHIFT + E", hl.dsp.exec_cmd("$HOME/.local/bin/fuzzel-emojis.sh"))
hl.bind(m .. " + I", hl.dsp.exec_cmd("noctalia msg settings-toggle"))
hl.bind(m .. " + C", hl.dsp.exec_cmd("noctalia msg panel-toggle control-center"))
