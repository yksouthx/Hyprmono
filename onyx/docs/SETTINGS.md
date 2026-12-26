# Settings

This document describes the Settings application as implemented at `d7fc6b0`.
Planned changes (splitting composition pages into a separate Configurator,
floating windows) are in [ROADMAP.md](ROADMAP.md) and are **not** implemented.

Status: **implemented, validated statically only**. Not run in a Quickshell
session by the authors of this document.

## Opening Settings

| Way | What it does |
| --- | --- |
| `SUPER + ALT + S` | Runs `qs ipc call onyx settings general` |
| `qs ipc call onyx settings <page-id>` | Opens a specific page (ids below) |
| `onyx-settings` | Opens Settings in the running shell, or starts a standalone window (`settings/Standalone.qml`) if the call fails. Needs `qs` |
| Control center | `settings` tile |

If `qs` is not installed, `onyx-settings` prints that and points to
`~/.config/onyx/shell.json`, which can be edited by hand.

## What kind of window it is

Settings is a Quickshell `PanelWindow` on the **Overlay layer-shell layer** with
exclusive keyboard focus, namespace `onyx-settings`. It is not a floating
Hyprland window: Hyprland window rules and window-manager resizing do not apply
to it. It is not sized to a fixed aspect ratio. The standalone variant uses the
same window.

## Pages

26 pages, defined in `onyx/shell/settings/SettingsWindow.qml`, one QML file each
in `onyx/shell/settings/pages/`.

| Id | Page | Id | Page |
| --- | --- | --- | --- |
| `general` | General | `performance` | Performance |
| `appearance` | Appearance | `gaming` | Gaming Mode |
| `themes` | Themes | `startup` | Startup |
| `wallpaper` | Wallpapers | `services` | Services |
| `bar` | Top bar | `updates` | System updates |
| `dynamic-island` | Dynamic Island | `grub` | GRUB |
| `widgets` | Widgets | `system` | System information |
| `notifications` | Notifications | `profiles` | Profiles |
| `control-center` | Control Center | `transfer` | Import & export |
| `audio` | Audio | `backup` | Backup & restore |
| `network` | Network | `weather` | Weather |
| `bluetooth` | Bluetooth | `launcher` | Launcher |
| `displays` | Displays | `advanced` | Advanced |

The pages mix two kinds of setting: runtime preferences (audio, network,
performance, notifications) and desktop composition (top bar, Dynamic Island,
widgets, wallpapers, themes, launcher). The specification asks for these to be
separate applications; today they are not.

## How settings are stored

- Presentation settings live in `~/.config/onyx/shell.json` (or
  `$XDG_CONFIG_HOME/onyx/shell.json`), managed by `onyx/shell/Settings.qml`
  through a Quickshell `FileView` and a typed JSON adapter.
- `Settings.set(key, value)` assigns the value to the typed property and
  schedules a debounced save. It does not range-check values.
- A few keys are also forwarded to the `onyx-core` backend because it owns
  them: `terminal`, `browser`, `fileManager`, `gamingAuto`,
  `wallpaperScheduleMinutes`, `sampleIntervalMs`. Backend configuration is TOML
  under `~/.config/onyx/` (see [CONFIGURATION.md](CONFIGURATION.md)).
- `Settings.reset()` restores the defaults defined in `Settings.qml` and tells
  the backend to match.
- Named profiles are stored under `~/.config/onyx/profiles/` (see the Profiles
  page).
- Runtime modes are `balanced`, `visual`, `minimal` and `gaming`
  (`Settings.setMode`; `onyx-core profile set NAME` from a terminal). The Performance page describes their effect; see
  [PERFORMANCE.md](PERFORMANCE.md) for what has and has not been measured.

## Known gaps

- No dedicated Configurator; composition and preferences share one window.
- Not a floating window; not ~2:3.
- Values are applied live where the shell binds to them, but there is no
  schema validation layer for `shell.json` beyond the adapter's property types.
