local mod = require("onyx.core.config").mod

hl.bind(mod .. " + X", hl.dsp.exec_cmd("qs ipc call onyx lock"))
hl.bind(mod .. " + SHIFT + X", hl.dsp.exec_cmd("systemctl suspend"), { locked = true })
