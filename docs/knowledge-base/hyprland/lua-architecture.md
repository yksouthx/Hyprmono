# Lua architecture
Entry point `config/Hyprland/hypr/hyprland.lua` loads modules with relative
`require("./lua/...")` (the form Hyprland's own `hyprtester` uses) in this order:
core/config -> environment -> monitors -> input -> appearance -> animations ->
workspaces -> keybindings/* -> startup -> integrations/desktop_widgets ->
optional `custom/overrides.lua`.

- `lua/core/config.lua`: constants (modifier, apps, palette, profile, workspace table). Profile comes from `~/.config/hypr/profile` (`visual` or `performance`), read once at load.
- `lua/widgets/visibility.lua`: pure occupancy logic, takes the `hl` table as an argument so it is testable.
- `lua/integrations/desktop_widgets.lua`: registers events and calls Noctalia IPC.
- Deviations from the 2.0 brief: fewer files than the suggested tree (no empty modules, one file per concern). Layout, shadows and blur live in `appearance.lua`.
