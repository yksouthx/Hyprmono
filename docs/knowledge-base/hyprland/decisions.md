# Decisions
1. Native Lua only, relative `require("./...")`: matches Hyprland's own tests; `.conf` is unsupported in 0.57.
2. Visibility via Noctalia runtime IPC, driven by Lua events, apply-on-change only. Rejected: polling and rewriting TOML (spec forbids; slow).
3. Focused-monitor policy because the IPC is global. Revisit if Noctalia adds a monitor argument.
4. Exit -> `SUPER+SHIFT+Q`, lock -> `SUPER+ALT+L`, vim-style focus keys kept (user decision, 2026-11-29).
5. Vim config removed (unused).
