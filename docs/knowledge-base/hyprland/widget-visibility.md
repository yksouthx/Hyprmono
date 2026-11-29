# Widgets only on empty workspaces
Rule: widgets visible iff the focused monitor has no mapped, non-hidden window on its active workspace, its active special workspace, or pinned to it. Floating and fullscreen windows count.

Mechanism: `lua/integrations/desktop_widgets.lua` listens to `workspace.active, window.open, window.close, window.destroy, window.move_to_workspace, window.pin, window.fullscreen, window.minimize, window.update_state, monitor.focused/added/removed, workspace.special_active, config.reloaded, hyprland.start`. It recomputes occupancy and calls `noctalia msg desktop-widgets-show|hide` via `hl.exec_cmd` only when the decision changes. No timers, no polling. On `window.close`/`destroy` the closing window's address is excluded because it may still be listed.

## Known limits (do not hide these)
1. **Not per monitor.** Noctalia's `desktop-widgets-show/hide/toggle` take no monitor argument (docs, Surfaces page). The bridge follows the focused monitor. True independent per-monitor visibility needs an upstream change or a Noctalia plugin; neither is built.
2. Runtime show/hide resets when Noctalia restarts. The bridge re-applies on `config.reloaded` and `hyprland.start` but has **no** hook for a Noctalia-only restart yet.
3. `window.close` ordering relative to the workspace's window list is handled defensively (address excluded) but not observed live.
4. Tested only with a mocked `hl` API (`tests/test-widget-visibility.py`); never run in a real session.
