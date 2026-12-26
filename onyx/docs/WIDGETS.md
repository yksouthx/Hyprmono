# Widgets

Desktop widgets are small panels drawn on the wallpaper layer, one canvas per
screen. This document describes what is implemented at `d7fc6b0`. Planned work
is in [ROADMAP.md](ROADMAP.md).

Status of everything below: **implemented, validated statically only** (the QML
parses, structure tests pass). Nothing here has been run in a Quickshell
session by the people who wrote this document; see
[DEVELOPMENT.md](DEVELOPMENT.md) for what the tests do and do not prove.

## Where the code is

| Path | Role |
| --- | --- |
| `onyx/shell/Widgets.qml` | Singleton: widget registry, default layout, layout editing functions, render rules |
| `onyx/shell/widgets/WidgetCanvas.qml` | One `PanelWindow` per screen; hosts the widgets and the edit-mode palette |
| `onyx/shell/widgets/WidgetFrame.qml` | Frame, drag/resize handles and a `Loader` for one widget |
| `onyx/shell/widgets/builtins/*.qml` | The 12 widget implementations |
| `onyx/shell/settings/pages/widgets.qml` | Settings page for widgets and layouts |

## Built-in widgets

| Type | Shows | Default size | Kept in gaming mode |
| --- | --- | --- | --- |
| `clock` | Time, date, day progress | 300 x 160 | yes |
| `calendar` | Month grid, today marked | 300 x 220 | no |
| `weather` | Conditions for the configured location | 300 x 150 | no |
| `system` | CPU, memory, temperature, uptime | 300 x 190 | yes |
| `audio` | Output volume and mute | 320 x 170 | yes |
| `network` | Wi-Fi and wired state | 300 x 150 | yes |
| `battery` | Charge and remaining time | 300 x 150 | yes |
| `media` | Now playing with transport controls | 320 x 190 | yes |
| `notes` | Small persistent scratchpad | 300 x 200 | no |
| `launcher` | Pinned applications | 300 x 200 | yes |
| `workspaces` | Hyprland workspace overview | 300 x 130 | yes |
| `tray` | Status notifier items | 300 x 140 | yes |

Data comes from Quickshell services (UPower, Mpris, SystemTray, Networking,
PipeWire, Hyprland) and from the `onyx-core` backend (system sampling, weather).

## Layouts

- The default layout places ten widgets: clock, system, media, calendar,
  launcher, battery, network, audio, workspaces and tray. `weather` and `notes`
  are available from the edit-mode palette but are not in the default layout.
- A layout is a list of entries `{ id, type, x, y, w, h, options, enabled? }`.
- Layouts are named. They are stored in `shell.json` (`~/.config/onyx/shell.json`)
  under `widgetLayouts`, the active one in `widgetActiveLayout`. Changes are
  saved after a short debounce. If the active name has no stored layout the
  default layout is used.
- Edit functions in `Widgets.qml`: `add`, `remove`, `toggle` (enable/disable
  without deleting), `move`, `resize`. Minimum size is 180 x 110. Positions are
  clamped to be non-negative.

## Edit mode

Edit mode shows drag and resize handles and a palette for adding widgets. It
is controlled by the `widgetEditMode` setting and `Onyx.editWidgets`; the
control center has a `widgets` tile and Settings has a Widgets page.

## When a widget is drawn

`Widgets.shouldRender` decides per widget, and widgets that fail it are not
instantiated (the canvas repeater only receives the filtered list). A widget is
drawn only if all of these hold:

- `widgetsEnabled` is on, or edit mode is active;
- the entry is not disabled (`enabled !== false`);
- it is not hidden by `widgetHideFullscreen` while a window is fullscreen
  (never hidden in edit mode);
- gaming mode is off, or the widget type is marked as kept in gaming mode;
- hardware-dependent widgets have something to show: `battery` needs a laptop
  battery, `media` needs at least one MPRIS player, `tray` needs at least one
  item, `network` needs at least one network device.

The canvas sits on the Bottom layer-shell layer, or Top when `widgetOnTop` is
set. Settings keys: `widgetsEnabled`, `widgetOnTop`, `widgetHideFullscreen`,
`widgetEditMode`, `widgetActiveLayout`, `widgetLayouts`.

## Limits and known gaps

- **No occupancy rule.** Widgets are drawn whenever the rules above allow it,
  including on occupied workspaces, so they can show through window gaps and
  translucent windows. The earlier "only on an empty workspace" behavior was
  removed in the Dec 13 restructure; see
  [audit/REGRESSIONS.md](audit/REGRESSIONS.md) (R2). Planned in Patch 7.
- **The fullscreen rule is global.** It follows the focused window, not the
  screen, so a fullscreen window on one monitor hides widgets on all monitors
  while it has focus.
- **The registry is a hardcoded list** in `Widgets.qml`. Adding a widget means
  editing that file and adding a QML file under `widgets/builtins/`. There is no
  discovery of third-party widgets.
- **Per-widget `options` and the registry's `heavy` flag are declared but
  unused.** No widget reads `options`, and nothing reads `heavy`. They are
  placeholders, not features.
- Widget data loads are not tied to visibility beyond the instantiation rule
  above; the measured cost of widgets has not been recorded
  ([PERFORMANCE.md](PERFORMANCE.md)).
