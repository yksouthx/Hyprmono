# ONYX architecture

ONYX is an Arch Linux desktop environment assembled from four layers:

```
greetd ──► cage ──► Quickshell greeter ──► Hyprland
                                              │
                     ┌────────────────────────┴───────────────────────┐
                     │                                                │
              Quickshell shell                               onyx-core (Rust)
              ~/.config/quickshell/onyx                     ~/.config/onyx
                     │                                                │
                     └──────── Unix socket: $XDG_RUNTIME_DIR/onyx/backend.sock ────────┘
```

## Layers

| Layer | Path | Responsibility |
| --- | --- | --- |
| Hyprland | `onyx/config/hypr/` | Compositor, monitor/input configuration, keybinds, window rules, startup |
| Shell | `onyx/shell/` | Bars, launcher, panels, notifications, widgets, settings UI |
| Backend | `onyx/rust-core/` | Hyprland IPC, system sampling, audio/network commands, wallpaper, weather, package update checks, configuration persistence, read-only desktop detection (`detect.rs`) and the profile list (`profile.rs`) |
| Session | `onyx/scripts/`, `onyx/sessions/`, `onyx/greetd/` | Session wrapper, greetd integration, helper commands |
| Installer | `onyx/installer/`, `onyx/scripts/onyx-installer` | Quickshell review/apply window and shared safe installer |
| Boot | `onyx/grub/` | GRUB theme and safe `/etc/default/grub` updates |

## Shell modules

- `shell.qml` creates one bar per monitor, global overlays, the session lock,
  idle handling, and the `onyx` IPC target.
- `bars/` contains six layouts (`classic`, `segmented`, `islands`, `pill`,
  `notch`, `minimal`) and a shared module host. The `pill` layout hosts the
  Dynamic Island in the center zone. Layouts consume the same modules, so a
  module is never reimplemented per layout.
- `control-center/` owns audio, brightness, power profiles, Wi-Fi, Bluetooth,
  media, and power actions.
- `launcher/` searches desktop entries, calculates expressions, runs commands,
  searches emoji and wallpapers, and stores history/pins.
- `notifications/` wraps `NotificationServer` and provides popups plus history.
- `widgets/` contains the desktop canvas, edit mode, and the widget registry.
  Widget implementations live in `widgets/builtins/`.
- `settings/` is a single window with a scrollable page list and a standalone
  root (`settings/Standalone.qml`). Pages are declarative and share `PageShell`
  and the controls in `settings/controls/`.
- The system update page and bar module are backed by `onyx-core`; update
  checks are asynchronous and cached, and installation always requires an
  explicit confirmation.
- `setup/` is the first-run wizard. It writes only `shell.json` and never
  changes boot or system files.
- `installer/` is the graphical review/apply window. It runs `onyx-core
  inspect` first and delegates privileged work to the terminal installer.

## Backend protocol

The backend listens on a Unix socket with mode `0600` and exchanges
newline-delimited JSON. Requests:

```json
{"type":"get","target":"snapshot"}
{"type":"dispatch","command":"workspace 2"}
{"type":"action","action":"wallpaper","path":"/home/me/Pictures/a.png"}
{"type":"action","action":"weather-refresh","path":"Berlin","value":"52.52","name":"13.40"}
```

Events are tagged with `type`: `snapshot`, `system`, `settings`, `wallpapers`,
`weather`, `updates`, `capabilities`, `inspect`, `grub`, `profiles`,
`hyprland_state`, `hyprland`, `action`, `error`, `pong`.

## Configuration ownership

| File | Owner | Purpose |
| --- | --- | --- |
| `~/.config/onyx/*.toml` | `onyx-core` | System actions, backend cadence, weather coordinates, wallpaper backend, general application commands |
| `~/.config/onyx/shell.json` | Quickshell | Presentation: theme, bar, widgets, launcher, notifications, wallpaper gallery state |
| `~/.config/hypr/hyprland.lua` | Hyprland | Tiny Lua entry point; requires `onyx.init` |
| `~/.config/hypr/onyx/**/*.lua` | Hyprland | Modular compositor configuration and user overrides |

The split is deliberate: compositor and system behavior must work even if the
shell is reloading. UI-only values stay in `shell.json`; the backend never
parses presentation state. Values that affect both sides (terminal, browser,
file manager, mode, weather, wallpaper, schedule) are sent through explicit
backend actions.

## Performance choices

- One backend process, one shell process. No polling daemons beyond the
  backend's single sampler.
- The sampler uses `/proc` and a configurable interval; gaming mode multiplies
  the interval by three.
- Hyprland state is refreshed on IPC events, with a two-second fallback loop.
- The shell only renders widgets for the focused monitor where appropriate and
  avoids duplicate per-monitor panels for global overlays.
- Blur is small (`size=4`, `passes=2`) and animations use short durations.
- Widgets use `SystemClock` and shared `Quickshell.Services` singletons instead
  of spawning helper processes.

## Audit of the inherited repository

The original repository was a HyprMono/Niri/Caffyne collection. ONYX is the
only implementation in the tree. The audit and removal record is in
`CODEBASE_AUDIT.md`, `LEGACY_COMPONENTS.md`, `FUNCTIONALITY_MATRIX.md`,
`DEPENDENCY_AUDIT.md`, `MIGRATION_PLAN.md` and `REMOVAL_PLAN.md`.

The abandoned root Lua/Niri/Caffyne/Calm/Noctalia tree has been removed. The
only inherited asset retained was the default wallpaper, now at
`onyx/assets/wall.webp`. The installer writes the ONYX user configuration,
shell, helper scripts, backend, and optional greeter/GRUB files; it backs up
existing files before replacing them and never changes a user's bootloader
without a separate confirmation.
