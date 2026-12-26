# Performance notes

ONYX is designed for an Intel Core i3-8130U, Intel UHD 620, 8 GB RAM, and an
NVMe SSD.

## Budgets

| Component | Target |
| --- | --- |
| Idle shell | one `qs` process, one `onyx-core` process |
| Backend sampling | 1 s balanced, 2 s minimal, 3 s gaming, 500 ms visual (see [Profiles](#profiles)) |
| Hyprland refresh | event-driven, 2 s fallback |
| Blur | 4 px, 2 passes, no xray |
| Animations | 120–380 ms, disabled in gaming mode |
| Widgets | no per-widget polling processes |

## Profiles

The profile is the `mode` value in `settings.toml`. The list of profiles is
[`onyx/config/profiles.tsv`](../config/profiles.tsv), read by the installer and
compiled into `onyx-core`. This table says what each profile does in the code
today, and nothing beyond that.

| Profile | In the specification | Background sampling | Hyprland animations and blur | Audio visualizer | Installs |
| --- | --- | --- | --- | --- | --- |
| `balanced` | Default | `sample_interval_ms` (1 s) | As set in Settings | As set in Settings, needs `cava` | Nothing extra |
| `visual` | Full Visual | At most 500 ms | As set in Settings | As set in Settings, needs `cava` | `cava` |
| `minimal` | Minimal / Performance | Twice `sample_interval_ms`, kept between 1 s and 10 s | Off | Off | Nothing extra |
| `gaming` | (runtime mode) | Three times `sample_interval_ms`, kept between 1 s and 10 s | Off while a game is focused | See [Gaming mode](#gaming-mode) | Nothing extra |

`balanced` and `visual` behave exactly as before `minimal` existed; a unit test
pins their sampling intervals. Shell motion (`Theme.motion`) follows the same
reduced-motion switch as gaming mode.

**What `minimal` does not do yet.** It does not lazy-load shell components,
stop services, hide desktop widgets or change the notification settings; the
spec's "lazy-loaded components" and "minimal unnecessary services" are not
met. Lazy loading arrives with the widget engine (Patch 7). **What `visual`
does not do yet:** apart from faster sampling and installing `cava`, Full
Visual is not richer than `balanced` today; extra widgets and visualizer styles
arrive with Patches 6 and 7.

**Not measured.** No number on this page says what a profile costs in memory,
CPU or startup time; the configured intervals above are settings, not
measurements. The benchmark harness is Patch 11. Until then, to compare
profiles on your machine:

```sh
onyx-core profile set minimal        # then balanced, visual
ps -o pid,rss,pcpu,comm -C qs -C onyx-core
```

**Choosing.** `onyx-core profile recommend` and the installers suggest
`minimal` when the machine reports 4096 MiB of RAM or less, or two or fewer
logical cores, and `balanced` otherwise. The thresholds are a guess, not a
measurement. Full Visual is never suggested; it is a choice. `minimal` is also
the name of a bar layout (Settings, Bar); the two settings are unrelated, as are
the saved *named profiles* of the Profiles settings page.

**Switching.** No reinstall is needed:

```sh
onyx-core profile list
onyx-core profile set minimal   # live if the shell is running, otherwise at next start
```

The island menu, Settings (Appearance, Performance) and the setup wizard offer
the same choice. Choosing `visual` after installing does not install `cava`;
install it yourself (`sudo pacman -S cava`).

### Checking the shell side on a running desktop

The shell changes for `minimal` are validated statically (all QML files parse);
they have not been run, because the development sandbox has neither Hyprland nor
Quickshell. To verify them:

1. `onyx-core profile set minimal`, then `hyprctl getoption animations:enabled`
   and `hyprctl getoption decoration:blur:enabled` both report `int: 0`.
2. `onyx-core profile set balanced`: both return to what Settings says.
3. With `cava` installed and the visualizer showing, `pgrep -x cava` finds a
   process under `balanced` and none under `minimal`.
4. The island menu shows four profile buttons with readable labels; Settings
   and the setup wizard show Minimal selected after step 1.
5. `onyx-core profile show` reports a 2000 ms sampling interval under `minimal`
   with the default configuration.
6. In the graphical installer, the Performance profile row shows three buttons
   with the suggested one selected and a reason underneath.

## What to avoid

- Do not add a second system monitor; use `Backend.system`.
- Do not poll `/proc` from QML; the backend samples once and broadcasts.
- Do not start a wallpaper daemon twice; `autostart.lua` starts `swww-daemon`
  when available and otherwise falls back to `hyprpaper`. The backend detects
  `hyprpaper`, `swww`, or `awww` when it changes a wallpaper.
- Do not use large blur sizes or many shadow passes on UHD 620.
- Do not enable `dim_inactive` on low-end GPUs.
- Do not start a second backend daemon; Hyprland `exec-once` is the only
  supported supervisor for `onyx-core daemon`.

## Gaming mode

Gaming mode is triggered when the active fullscreen window matches a class in
`gamingClasses`. It:

- increases the backend sample interval;
- disables shell animations;
- suppresses notification popups;
- hides desktop widgets unless edit mode is active.

Change the class patterns in **Settings → General → Gaming classes**. The shell
stores them in `shell.json` and sends a `gaming-active` action to the backend so
sampling slows down while a game is focused.

## Measuring

```sh
ps -o pid,rss,pcpu,comm -C qs -C onyx-core
onyx-core status
onyx-core doctor
```

If memory grows, check the widget canvas and notification history limits first.
The notification history is capped by `notificationsMaxHistory`; popups are
capped at four.
