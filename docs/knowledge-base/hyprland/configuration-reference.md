# API actually used (checked against v0.57.1 generated stubs / source)
`hl.config`, `hl.env`, `hl.monitor`, `hl.bind(keys, dispatcher, opts)`, `hl.on(event, fn)`,
`hl.workspace_rule({workspace, persistent})`, `hl.window_rule({name, match, workspace})`,
`hl.get_active_monitor`, `hl.get_windows({mapped})`, `hl.exec_cmd`, `hl.notification.create({text, timeout})`,
`hl.dsp.focus({workspace|direction})`, `hl.dsp.window.{move,close,float,fullscreen,drag,resize}`,
`hl.dsp.workspace.toggle_special`, `hl.dsp.reload_config`, `hl.dsp.exec_cmd`.

Window rule effect `workspace` accepts `"name:X silent"` (source: `Window.cpp`, the value is checked for `silent`).
`class` in `match` is a regular expression, not a Lua pattern.
Unverified argument shapes (confirm with `hyprctl configerrors`): `hl.dsp.window.fullscreen()` without arguments, `hl.dsp.window.float({action="toggle"})` (taken from the shipped example).
