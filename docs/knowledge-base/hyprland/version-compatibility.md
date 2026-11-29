# Versions
- Hyprland **0.57.1** (released 2026-11-13): `.conf` no longer supported; Lua only. 0.57 added events `window.minimize`, `window.update_state`, `config.unload`, and `hl.reload_config()`, `hl.get_devices()`.
- Hyprland 0.55 removed `dwindle:pseudotile`; `hl.dsp.window.pseudo` is not bound.
- Noctalia **5.6.0** (2026-11-20): rewritten shell with `noctalia msg` IPC and TOML config; not Quickshell-based. Plugin API 56.
- API ground truth on a machine: `/usr/share/hypr/stubs/hl.meta.lua` (per the hyprlang2lua project README). It was not available here; stubs were generated from the v0.57.1 source with `meta/generateLuaStubs.py`.
