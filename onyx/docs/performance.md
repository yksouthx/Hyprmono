# Performance notes

ONYX is designed for an Intel Core i3-8130U, Intel UHD 620, 8 GB RAM, and an
NVMe SSD.

## Budgets

| Component | Target |
| --- | --- |
| Idle shell | one `qs` process, one `onyx-core` process |
| Backend sampling | 1 s balanced, 3 s gaming, 500 ms visual |
| Hyprland refresh | event-driven, 2 s fallback |
| Blur | 4 px, 2 passes, no xray |
| Animations | 120–380 ms, disabled in gaming mode |
| Widgets | no per-widget polling processes |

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
