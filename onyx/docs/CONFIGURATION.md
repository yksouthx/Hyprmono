# Configuration

## Hyprland

ONYX uses Hyprland's native Lua configuration (Hyprland 0.57 or newer). The
entry point is `~/.config/hypr/hyprland.lua`; it loads the ONYX module tree:

| File | Purpose |
| --- | --- |
| `onyx/init.lua` | Load order and optional user overrides |
| `onyx/core/config.lua` | `mod`, runtime paths, application commands, colours |
| `onyx/environment.lua` | Wayland/Electron/Qt environment defaults |
| `onyx/general.lua` | gaps, borders, layout, misc, binds, cursor, XWayland |
| `onyx/decoration.lua` | rounding, opacity, blur, shadows |
| `onyx/animations.lua` | curves and short animation timings |
| `onyx/input.lua` | keyboard, pointer, touchpad, gestures |
| `onyx/monitors.lua` | monitor rules (wildcard by default) |
| `onyx/workspaces.lua` | ten workspace defaults |
| `onyx/windowrules.lua` | floating dialogs, opacity, game focus rules |
| `onyx/keybinds/*.lua` | applications, navigation, workspaces, media, system |
| `onyx/autostart.lua` | backend, shell, wallpaper daemon, polkit |
| `onyx/custom/overrides.lua` | personal rules loaded after every managed module |

Edit one concern at a time. Reload with `Super+Shift+R` (`hyprctl reload`).
Put personal changes in `onyx/custom/overrides.lua`; `--force-config` only
replaces the managed tree, and the installer backs up the previous copy.

Hyprland embeds Lua, so no separate Lua runtime is needed for the session. The
`lua5.4` package is only a development dependency for the repository test
harness.

## Shell settings

Open the shell settings from the bar, the launcher, or:

```sh
qs ipc call onyx settings general
```

Pages cover general, appearance, themes, wallpaper, top bar, Dynamic Island,
launcher, notifications, control center, audio, network, Bluetooth, displays,
performance, gaming, startup, services, system updates, GRUB, system
information, profiles, import/export, backup/restore, widgets, weather, and
advanced options. Values
are stored in `~/.config/onyx/shell.json` with a debounced write. Use
`onyx-settings` to open the standalone window when the shell is not running.

## Backend settings

`~/.config/onyx/*.toml` is owned by `onyx-core`:

- `settings.toml`: mode (`balanced`, `visual`, `minimal` or `gaming`; see
  [PERFORMANCE.md](PERFORMANCE.md#profiles)), theme, accent, wallpaper, terminal/browser/editor,
  and backend-side gaming metadata.
- `shell.toml`: backend-side shell defaults.
- `widgets.toml`: weather coordinates, CAVA, and layout metadata.
- `theme.toml`: semantic color/font defaults.
- `backend.toml`: socket, sample interval, Hyprland events, wallpaper backend,
  wallpaper rotation interval, update checks and the check interval.

After editing, reload the backend:

```sh
onyx-core reload
```

or use the shell action `qs ipc call onyx reload`.

If you change `backend.toml`'s `socket` path, export the same path as
`ONYX_SOCKET` for the shell session so the QML client connects to it. The
default is `$XDG_RUNTIME_DIR/onyx/backend.sock`.

## System updates

`onyx-core` performs update checks asynchronously and caches the result in
`$XDG_STATE_HOME/onyx/updates.json` (normally
`~/.local/state/onyx/updates.json`). It detects the system package manager
(`pacman`/`checkupdates`, `apt-get`, or `dnf`) without modifying repository
configuration.

- **Settings → System updates** shows packages, installed/available versions,
  download size, restart requirements, and the last operation.
- The bar module and control center show the cached count. Clicking opens the
  update page.
- Checking never installs anything. Installing requires an explicit
  confirmation in the UI (or `onyx-core update-install --confirm`).
- Installation goes through `pkexec` when the backend is not root. The package
  manager runs non-interactively; failures are written to
  `$XDG_STATE_HOME/onyx/logs/update-<timestamp>.log` and shown in the UI.
- Checks are enabled by default every six hours. Change this in the update
  page or in `backend.toml`:

```toml
update_check_enabled = true
update_check_interval_hours = 6
```

- No package is installed automatically. ONYX never edits repository
  configuration. The detected package manager applies its normal transaction;
  on Debian/Ubuntu, configuration-file prompts are resolved by keeping the
  existing file. Review the package list and the transaction log before
  rebooting.
- Query the cached state manually with `onyx-core updates`. Force a check with
  `onyx-core update-check`.

## Weather

Set a location name in **Settings → Weather**, or set coordinates directly.
The backend uses Open-Meteo over `curl`; it does not require an API key. Weather
refreshes on demand and every 15 minutes when configured.

## Dynamic Island

The `pill` bar layout places the island in the center zone. Its shell keys are
`islandEnabled`, `islandShowMedia`, `islandShowProfile`, and `islandWidth`.
When media is playing, the island holds CAVA only if `cavaEnabled` is true;
otherwise it stays media-free. Profile state is event-driven and displays the
active ONYX mode plus CPU/RAM samples from the backend.

## Themes

The shell ships five palettes: `obsidian`, `ruby`, `purple`, `cream`, and
`titanium`. Choose one in **Settings → Appearance**; the accent can be
overridden with a hex color. The backend's `theme.toml` and `settings.toml`
carry the same semantic defaults for non-QML consumers.

## Widgets

The desktop widget canvas supports drag, resize, add, and remove in edit mode.
Widgets are declared in `shell/Widgets.qml`; implementations live in
`shell/widgets/builtins/`. A widget definition includes its type, label,
description, default size, and whether it is heavy or game-safe.

## Key bindings

Defaults use `SUPER`:

| Binding | Action |
| --- | --- |
| `Super+Return` | terminal |
| `Super+Space` | launcher |
| `Super+E` | file manager |
| `Super+B` | browser |
| `Super+C` | control center |
| `Super+N` | notifications |
| `Super+Tab` | dashboard |
| `Super+Alt+S` | settings |
| `Super+L` | lock |
| `Super+1..0` | workspaces |
| `Super+Shift+1..0` | move window to workspace |
| `Super+Shift+P` | region screenshot |
| `Print` | full screenshot |
| `Super+Shift+R` | reload Hyprland |

Edit `onyx/keybinds/*.lua` for shared defaults, or
`onyx/custom/overrides.lua` for personal bindings.
