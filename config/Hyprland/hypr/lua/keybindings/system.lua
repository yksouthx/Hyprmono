local m = require("./lua/core/config.lua").mod
-- Exit moved from SUPER+M (now Music) to SUPER+SHIFT+Q.
hl.bind(m .. " + SHIFT + Q", hl.dsp.exec_cmd("command -v hyprshutdown >/dev/null 2>&1 && hyprshutdown || hyprctl dispatch 'hl.dsp.exit()'"))
hl.bind(m .. " + ALT + L", hl.dsp.exec_cmd("noctalia msg session lock"))
hl.bind(m .. " + SHIFT + R", hl.dsp.reload_config())
