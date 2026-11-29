#!/usr/bin/env python3
"""Static logic test for lua/widgets/visibility.lua using a mocked hl API.
Does NOT exercise a real Hyprland or Noctalia session."""
import sys
from pathlib import Path
from lupa import LuaRuntime

root = Path(__file__).resolve().parent.parent / "config/Hyprland/hypr"
lua = LuaRuntime(unpack_returned_tuples=True)
lua.execute(f'package.path = "{root}/?.lua;" .. package.path')
vis = lua.execute(f'return dofile("{root}/lua/widgets/visibility.lua")')

# World model: windows {addr, mon, ws, pinned}; monitors {id, active ws, special ws}
world = lua.eval("""{
  monitors = { {id=0,name="A",active_workspace={id=1}}, {id=1,name="B",active_workspace={id=2}} },
  windows = {}, focused = 1 }""")
lua.execute("""
function build_api(world)
  local api = {}
  function api.get_active_monitor() return world.monitors[world.focused] end
  function api.get_windows() return world.windows end
  return api
end
function add(world, addr, mon, ws, extra)
  local w = {address=addr, mapped=true, hidden=false, monitor={id=mon}, workspace={id=ws}, pinned=false}
  for k,v in pairs(extra or {}) do w[k]=v end
  world.windows[#world.windows+1] = w
end
function remove(world, addr)
  for i,w in ipairs(world.windows) do if w.address==addr then table.remove(world.windows,i) return end end
end
""")
G = lua.globals()
api = G.build_api(world)
calls = []
ctl = vis.new(api, lua.eval("function(v) _G.__last = v; _G.__n = (_G.__n or 0) + 1 end"))
G.__n = 0

def check(name, cond):
    print(("PASS " if cond else "FAIL ") + name)
    if not cond:
        sys.exit(1)

ctl.evaluate();            check("empty workspace -> visible", G.__last is True and G.__n == 1)
ctl.evaluate();            check("no IPC when state unchanged", G.__n == 1)
G.add(world, "w1", 0, 1);  ctl.evaluate(); check("tiled window -> hidden", G.__last is False and G.__n == 2)
G.add(world, "w2", 0, 1, lua.eval("{floating=true}")); ctl.evaluate(); check("second window keeps hidden, no extra IPC", G.__n == 2)
G.remove(world, "w2");     ctl.evaluate(); check("one window left -> still hidden", G.__last is False)
ctl.evaluate("w1");        check("closing last window (still listed) -> visible", G.__last is True)
ctl.invalidate(); ctl.evaluate("w1"); check("invalidate forces re-apply", G.__n == 4)
G.remove(world, "w1")  # the window is now really gone
G.add(world, "w3", 1, 2);  ctl.evaluate(); check("window on other monitor does not hide focused monitor", G.__last is True)
world.focused = 2;         ctl.evaluate(); check("focus moves to occupied monitor -> hidden", G.__last is False)
world.focused = 1;         G.remove(world, "w3"); ctl.evaluate(); check("back on empty monitor -> visible", G.__last is True)
G.add(world, "p1", 0, 1, lua.eval("{pinned=true}")); ctl.evaluate(); check("pinned window on monitor hides widgets", G.__last is False)
G.remove(world, "p1"); ctl.evaluate(); check("pinned removed -> visible", G.__last is True)
world.monitors[1].active_special_workspace = lua.eval("{id=-99}")
G.add(world, "s1", 0, -99); ctl.evaluate(); check("special workspace overlay window hides widgets", G.__last is False)
print("all visibility logic checks passed (mock only)")
