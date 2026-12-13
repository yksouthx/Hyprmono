local cfg = require("onyx.core.config")
local mod = cfg.mod
local apps = cfg.apps

hl.bind(mod .. " + Return", hl.dsp.exec_cmd(apps.terminal))
hl.bind(mod .. " + Space", hl.dsp.exec_cmd(apps.menu))
hl.bind(mod .. " + E", hl.dsp.exec_cmd(apps.files))
hl.bind(mod .. " + B", hl.dsp.exec_cmd(apps.browser))

hl.bind(mod .. " + Q", hl.dsp.window.close())
hl.bind(mod .. " + M", hl.dsp.exit())
hl.bind(mod .. " + V", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mod .. " + P", hl.dsp.window.pseudo())
hl.bind(mod .. " + J", hl.dsp.layout("togglesplit"))
hl.bind(mod .. " + F", hl.dsp.window.fullscreen())
hl.bind(mod .. " + SHIFT + F", hl.dsp.window.fullscreen({ mode = "maximized" }))

-- Shell panels and configuration.
hl.bind(mod .. " + C", hl.dsp.exec_cmd("qs ipc call onyx control"))
hl.bind(mod .. " + N", hl.dsp.exec_cmd("qs ipc call onyx notifications"))
hl.bind(mod .. " + Tab", hl.dsp.exec_cmd("qs ipc call onyx dashboard"))
hl.bind(mod .. " + Escape", hl.dsp.exec_cmd("qs ipc call onyx close"))
hl.bind(mod .. " + R", hl.dsp.exec_cmd("qs ipc call onyx reload"))
hl.bind(mod .. " + SHIFT + R", hl.dsp.reload_config())
hl.bind(mod .. " + ALT + S", hl.dsp.exec_cmd("qs ipc call onyx settings general"))

-- Locks and screenshots.
hl.bind(mod .. " + L", hl.dsp.exec_cmd(apps.lock))
hl.bind(mod .. " + SHIFT + L", hl.dsp.exec_cmd("qs ipc call onyx lock"))
hl.bind("Print", hl.dsp.exec_cmd("onyx-screenshot full"))
hl.bind(mod .. " + SHIFT + P", hl.dsp.exec_cmd("onyx-screenshot region"))
