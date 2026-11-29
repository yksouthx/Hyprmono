# Music and Discord workspaces
| Workspace | Id | Switch | Move window |
|---|---|---|---|
| Music | `name:Music` | `SUPER+M` | `SUPER+SHIFT+M` |
| Discord | `name:Discord` | `SUPER+D` | `SUPER+SHIFT+D` |

Both are regular named workspaces declared with `hl.workspace_rule({ workspace = "name:X", persistent = true })`, so they survive reloads while empty. Pressing the key only switches; no application is launched.
Assignment uses `hl.window_rule` with `workspace = "name:X silent"` on a class regex. **The classes in `core/config.lua` are the common values, not measured on your machine**: run `hyprctl clients | grep -i class` with the app open and edit them.
Changed bindings: exit moved from `SUPER+M` to `SUPER+SHIFT+Q`; lock moved from `SUPER+L` to `SUPER+ALT+L` (`SUPER+L` is focus-right). `SUPER+D` was unused.
Open: multi-monitor placement of the named workspaces follows Hyprland's default monitor choice; no `monitor` pin is set.
