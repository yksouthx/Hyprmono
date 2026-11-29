# Checks on a live session
- `hyprctl configerrors`: Lua errors and wrong argument shapes.
- `hyprctl clients | grep -iE "class|title"`: real window classes for the Music/Discord rules.
- `hyprctl workspaces`: `Music` and `Discord` should exist while empty (persistent).
- `noctalia msg desktop-widgets-hide` / `...-show` by hand: confirms the IPC works.
- `pgrep -a noctalia`: exactly one shell; the bridge spawns only short `noctalia msg` processes on state flips.
- `hyprctl layers`: find the widget layer-surface namespace if a Noctalia-restart resync is added.
