#!/usr/bin/env python3
"""Loads config/Hyprland/hypr/hyprland.lua against a recording mock of the hl API.
Checks: every require resolves, no accidental globals, no duplicate keybinds,
Music/Discord binds and rules exist. Does NOT validate hl.* argument shapes
against a real Hyprland; run `hyprctl configerrors` for that."""
import sys
from pathlib import Path
from lupa import LuaRuntime

root = Path(__file__).resolve().parent.parent / "config/Hyprland/hypr"
lua = LuaRuntime(unpack_returned_tuples=True)
lua.execute(f'ROOT = "{root}"')
lua.execute(r'''
local before = {}
for k in pairs(_G) do before[k] = true end
BEFORE = before
rec = { binds = {}, rules = {}, ws_rules = {}, events = {}, requires = {} }
local function noop() return {} end
local dsp_mt = { __index = function(t, k) return function(...) return {dsp = k} end end }
hl = setmetatable({}, { __index = function(t, k)
  return function(...) return {} end end })
hl.dsp = setmetatable({ window = setmetatable({}, dsp_mt), workspace = setmetatable({}, dsp_mt) }, dsp_mt)
hl.notification = { create = noop }
hl.bind = function(keys, d, o) rec.binds[#rec.binds+1] = keys end
hl.on = function(ev, f) rec.events[#rec.events+1] = ev end
hl.window_rule = function(s) rec.rules[#rec.rules+1] = s; return {} end
hl.workspace_rule = function(s) rec.ws_rules[#rec.ws_rules+1] = s; return {} end
hl.get_active_monitor = function() return nil end
hl.get_windows = function() return {} end
hl.exec_cmd = function() end
local real_require, loaded = require, {}
function require(p)
  if p:sub(1,2) == "./" then
    rec.requires[#rec.requires+1] = p
    if not loaded[p] then loaded[p] = { real_require and dofile(ROOT .. "/" .. p:sub(3)) } end
    return loaded[p][1]
  end
  return real_require(p)
end
dofile(ROOT .. "/hyprland.lua")
''')
G = lua.globals()
rec = G.rec
binds = [rec.binds[i] for i in range(1, len(rec.binds) + 1)]
dups = {b for b in binds if binds.count(b) > 1}
leaked = lua.eval('(function() local t = {} for k in pairs(_G) do if not BEFORE[k] and k ~= "rec" and k ~= "BEFORE" and k ~= "hl" and k ~= "ROOT" then t[#t+1]=k end end return table.concat(t, ",") end)()')
def check(n, c):
    print(("PASS " if c else "FAIL ") + n)
    if not c: sys.exit(1)
check("all requires resolved (%d)" % len(rec.requires), len(rec.requires) >= 14)
check("no accidental globals" + (f" (found: {leaked})" if leaked else ""), leaked == "")
check("no duplicate keybinds" + (f" (dups: {sorted(dups)})" if dups else ""), not dups)
KNOWN = {"hyprland.start","hyprland.shutdown","config.props_refreshed","config.reloaded","config.unload",
 "monitor.added","monitor.focused","monitor.layout_changed","monitor.removed","window.active","window.bell",
 "window.class","window.close","window.destroy","window.fullscreen","window.kill","window.minimize",
 "window.move_to_workspace","window.open","window.open_early","window.pin","window.title","window.update_rules",
 "window.update_state","window.urgent","workspace.active","workspace.created","workspace.created_early",
 "workspace.move_to_monitor","workspace.removed","workspace.special_active","layer.opened","layer.closed"}
events = {rec.events[i] for i in range(1, len(rec.events) + 1)}
check("event names exist in Hyprland v0.57.1 source" + (f" (unknown: {sorted(events-KNOWN)})" if events-KNOWN else ""), events <= KNOWN)
check("SUPER + M bound", "SUPER + M" in binds)
check("SUPER + D bound", "SUPER + D" in binds)
check("exit moved off SUPER + M", "SUPER + SHIFT + Q" in binds)
check("two persistent named workspace rules", len(rec.ws_rules) == 2)
check("window assignment rules present", len(rec.rules) >= 4)
print("config load checks passed (mock only; %d binds)" % len(binds))
