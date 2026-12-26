# Regression investigation: Dec 13 restructure

- Compared: `c904d03` (2026-11-29, last commit before the restructure) against `d7fc6b0` (2026-12-13, `master`)
- Method: read the removed and the current code and docs, and search the current tree for replacements. **No session was run.** Statements about on-screen behavior are inferred from code and marked as such
- Scope: the two regressions the owner asked about (R1, R2) plus one safety issue found on the way (R3)

Every old file named below is intact in git history. Inspect with `git show c904d03:<path>`.

## R1. Workspace specialization

### Before (`c904d03`)

| File | Role |
| --- | --- |
| `config/Hyprland/hypr/lua/core/config.lua` | `M.workspaces` table: `music` (key `M`, Spotify classes) and `discord` (key `D`, Discord/Vesktop/Legcord classes). Comment says the classes are "the usual values, not verified here" |
| `config/Hyprland/hypr/lua/workspaces.lua` | Per entry: `hl.workspace_rule({ workspace = "name:X", persistent = true })`, then one `hl.window_rule` per class pattern with `workspace = "name:X silent"` |
| `config/Hyprland/hypr/lua/keybindings/workspaces.lua` | `SUPER+M/D` switch to the workspace, `SUPER+SHIFT+M/D` move the focused window. Never launches an application |
| `docs/knowledge-base/hyprland/workspace-system.md` | Documents the above. Notes that exit moved from `SUPER+M` to `SUPER+SHIFT+Q` and lock from `SUPER+L` to `SUPER+ALT+L` to free the keys |

### Now (`d7fc6b0`)

- `onyx/config/hypr/onyx/workspaces.lua`: ten numeric workspaces, workspace 1 default. Nothing else
- No `name:` or `persistent` anywhere under `onyx/config/hypr/`
- No window rule assigns any application to a workspace. `custom/overrides.lua` holds one **commented-out** browser example
- No `M`/`D` workspace binds exist (see R3 for what `SUPER+M` does now)
- `onyx/docs/FUNCTIONALITY_MATRIX.md` lists the compositor row as covering "workspaces" and "Legacy removed". Numeric workspaces exist, but specialization does not

### Assessment

- The old behavior was a hardcoded two-entry subset of spec §8 (browsers, communication, music, development), and it silently moved windows by class. Spec §7.4 now requires user consent before applications are moved, so a straight restore would be wrong as well
- It was never verified on the target machine; the class regexes were unmeasured

### Recommended fix (Patch 9)

- Data-driven definitions in a user-owned file; no per-application Lua edits
- Ship the four category definitions (browser, communication, music, development) **disabled by default**. The installer's application discovery proposes assignments; the user enables them
- Persistent named workspaces and their switch/move binds are generated from the same data, and the generator avoids colliding with existing binds
- The Configurator can pick a class from currently running windows (`hyprctl clients`) instead of guessing regexes
- Acceptance: a Lua structural test for the generated rules, plus a runtime checklist: with the feature disabled no window is moved; after enabling, opening the app places it silently on its workspace

## R2. "Widgets only on an empty workspace"

### Before (`c904d03`)

- Rule: widgets are visible only if the focused monitor has no mapped, non-hidden window on its active workspace, its active special workspace, or pinned to it. Floating and fullscreen windows count
- `lua/widgets/visibility.lua`: pure occupancy logic that takes the `hl` API as an argument
- `lua/integrations/desktop_widgets.lua`: event-driven bridge (workspace, window open/close/move/pin/fullscreen/minimize, monitor, special-workspace, reload events). Called `noctalia msg desktop-widgets-show|hide` only when the decision flipped. No timers or polling
- `tests/test-widget-visibility.py`: 14 scenarios against a mocked API (needed the `lupa` Python package)
- Documented limits: not per monitor (the Noctalia IPC had no monitor argument), reset on a Noctalia-only restart, and **mock-tested only, never run in a real session**

### Now (`d7fc6b0`)

- `onyx/shell/widgets/WidgetCanvas.qml`: one `PanelWindow` per screen (`Variants` over `Quickshell.screens`)
- It is visible when `widgetsEnabled` is on, gaming mode is not active, and not (`widgetHideFullscreen` and a window is fullscreen). There is **no occupancy rule**
- Layer: `WlrLayer.Bottom`, or `Top` when `widgetOnTop` is set
- Fullscreen state comes from `Onyx.fullscreenActive`, derived from the *single focused window* (`Onyx.qml:22`). It is global, not per monitor, so a fullscreen window on monitor A hides the canvases on monitor B while it has focus
- `onyx-core` already streams `HyprlandState` (`clients`, `monitors`, `workspaces`, `active_workspace`) to the shell, so the data for an occupancy rule is present

### Assessment

Inferred, not observed. A Bottom-layer surface sits below application windows, so opaque tiled windows cover widgets. Widgets would still show through window gaps, through translucent windows (`windowrules.lua` sets kitty to 0.96/0.90 and VS Code to 0.98/0.92 opacity), and around floating windows smaller than the screen. The old rule hid widgets entirely whenever a workspace was occupied.

The old per-monitor limitation came from Noctalia's IPC. The current canvas is already per screen, so a correct per-monitor rule is now possible.

### Recommended fix (Patch 7)

- A pure JavaScript occupancy function with the **same semantics** as `visibility.lua`: a mapped, non-hidden window on the monitor's active workspace, its active special workspace, or pinned there counts; the closing window is excluded
- Evaluate it per screen from the streamed Hyprland state. Event-driven, no polling
- New setting `widgetVisibility`: `empty-workspace` or `always`. Recommended default `empty-workspace`, because it restores the owner's earlier explicit design
- Make the fullscreen rule per monitor
- Acceptance: port the 14 scenarios of the old mock test as unit vectors (empty workspace visible, no repeat call when unchanged, tiled/floating/pinned/special-workspace windows hide, other monitor ignored, closing window excluded) plus a runtime checklist for gaps, translucent windows and multi-monitor
- Open point to confirm against a real session: that the `clients` JSON carries `mapped`, `hidden`, `pinned`, `monitor` and `workspace.id` for every client

## R3. `SUPER+M` exits the session immediately

### Evidence

- `onyx/config/hypr/onyx/keybinds/applications.lua:11`: `hl.bind(mod .. " + M", hl.dsp.exit())`. One keystroke, no confirmation
- At `c904d03`, exit was `SUPER+SHIFT+Q`, ran `hyprshutdown` when installed (graceful shutdown), and `SUPER+M` was reserved for the Music workspace. The workspace-system doc records that exit was moved off `M` deliberately
- The control center and island menu already implement a confirm-on-second-click power flow, so a guarded path exists but this bind bypasses it

### Assessment

One slip ends the session and loses unsaved work in every open application. Not a defect in the exit code itself, but a hazard introduced by the restructure.

### Recommended fix (Patch 5)

Route exit through the shared `PowerMenu` (with its confirmation) and free `SUPER+M`. Not changed in Patch 1, which is a baseline patch and changes no behavior.

## Summary

| ID | Type | Verified before? | Planned in |
| --- | --- | --- | --- |
| R1 | Feature regression | No (static only) | Patch 9 |
| R2 | Feature regression | No (mock only) | Patch 7 |
| R3 | Safety hazard | n/a | Patch 5 |
