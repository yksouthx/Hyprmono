# Dependency audit

## Runtime packages installed by ONYX

The authoritative package list is in `onyx/scripts/install.sh`; the rationale
is in `onyx/docs/dependencies.md`.

| Group | Packages | Used by |
| --- | --- | --- |
| Session/compositor | `hyprland`, `greetd`, `cage` | Hyprland, greetd, greeter |
| Shell | `quickshell-git` (AUR), `qt6` runtime supplied by the package | `qs -c onyx`, greeter, installer |
| Core applications | `kitty`, `thunar`, `firefox`, `kate` | Default terminal/browser/file manager/editor |
| Audio | `pipewire`, `wireplumber`, `pipewire-pulse`, `pavucontrol` | Quickshell Pipewire and audio settings |
| Network/Bluetooth | `networkmanager`, `bluez`, `bluez-utils` | Quickshell Networking/Bluetooth |
| Power/display | `upower`, `power-profiles-daemon`, `brightnessctl` | Battery widget, control center, settings |
| Media/capture | `playerctl`, `wl-clipboard`, `grim`, `slurp`, `libnotify` | Media keys, clipboard, screenshots, notifications |
| Portal/security | `polkit-gnome`, `xdg-desktop-portal-hyprland`, `xdg-desktop-portal-gtk` | Authentication and desktop portals |
| Fonts/icons | `noto-fonts`, `noto-fonts-emoji`, `ttf-jetbrains-mono-nerd`, `adwaita-icon-theme` | ONYX typography and symbolic icons |
| Boot/config | `grub`, `python`, `curl`, `jq` | GRUB helper/inspection, installer, weather/diagnostics |
| Build | `rust`/`cargo` | `onyx-core` |

Optional packages remain explicit and opt-in: `swww` or `hyprpaper`,
`matugen`, `cava`, `hypridle`, `fuzzel`. They are not required for the shell to
start and do not replace authoritative ONYX modules.

## Removed dependency families

The following were dependencies of the retired implementations and have no
remaining reference in ONYX source, installer, tests or CI:

| Legacy dependency | Reason |
| --- | --- |
| Niri and Niri portal packages | Replaced by Hyprland and `xdg-desktop-portal-hyprland`. |
| Noctalia | Replaced by Quickshell. |
| Caffyne Shell, Fabric IPC and its Python/GTK stack | Replaced by the ONYX Quickshell shell. |
| Calm Shell | Abandoned shell experiment; no ONYX consumer. |
| `fnott`, `mako`, `dunst` notification daemons | ONYX owns notifications through Quickshell `NotificationServer`. |
| `waybar`, `rofi`, `wofi`, Wlogout/SwayNC configurations | Unused bar/launcher/session-panel experiments. |
| `swayidle`, `swaylock`, Caffyne lock | Replaced by shell idle handling and Quickshell lock. |
| `awww`/Caffyne wallpaper service | Replaced by `Wallpaper.qml` plus swww/hyprpaper fallback. |
| Custom NType82/Ndot57 fonts and `emoji-data.txt` | Unreferenced legacy assets; ONYX uses system fonts and `Emoji.js`. |
| Legacy third-party Hyprland Lua rice modules | Replaced by ONYX-owned modules under `onyx/config/hypr/onyx/`; Hyprland embeds the Lua runtime. |

No package was removed merely because a legacy file mentioned it. Each family
was checked against the retained ONYX tree, installer and tests. Optional
fallbacks that ONYX genuinely uses (`swww`/`hyprpaper`, `fuzzel`, `cava`,
`hypridle`, `matugen`) remain documented as optional.

## Rust crates

`onyx/rust-core/Cargo.toml` declares:

| Crate | Evidence of use |
| --- | --- |
| `anyhow` | error propagation in backend, setup, config, inspect and helpers |
| `libc` | `statvfs` and effective-UID checks in `inspect.rs`, `system.rs`, `server.rs` |
| `serde` | derived protocol/config/data structures |
| `serde_json` | Unix-socket protocol and JSON persistence |
| `tokio` | async runtime, sockets, process commands, signals and timers |
| `toml` | TOML read/write |
| `toml_edit` | preserving comments/formatting when updating TOML values |

No unused Rust dependency was found. `Cargo.lock` remains committed because
`onyx-core` is a non-published binary shipped by the installer.

## Build and CI dependency audit

- `.github/workflows/ci.yml` installs `shellcheck`, Python, Lua and stable Rust
  with rustfmt. It runs `tests/test-onyx.sh`, which also runs Cargo tests, Lua
  config validation and the structural feature checks.
- No Git submodules are present (`.gitmodules` absent).
- No package manifests from the legacy Python/GTK shell remain after cleanup.
- Generated `onyx/rust-core/target/` is ignored by `.gitignore`.

## Remaining verification

The container cannot install or launch Arch packages, greetd or Quickshell.
Package names were checked against the upstream Arch package conventions used
by the existing ONYX code; a real Arch VM must still validate availability and
the Quickshell AUR package. This is a runtime limitation, not an unverified
source dependency.
