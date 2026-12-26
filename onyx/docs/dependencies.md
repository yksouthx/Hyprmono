# Dependencies

ONYX targets Arch Linux. The installer can install the official packages, but
Quickshell is currently distributed through the AUR.

The machine-readable list is `onyx/config/packages.tsv`. The installer installs
from it and `onyx-core inspect` reports on it; this page is the explanation and
is checked against it by `tests/test-installer.sh` (every package in the manifest
must be mentioned here).

## Required

| Package | Why |
| --- | --- |
| `hyprland` 0.57+ | Wayland compositor with native Lua configuration |
| `quickshell-git` (AUR) or a packaged `quickshell` | QML shell runtime (`qs`) |
| `greetd` | Login/session manager |
| `cage` | Minimal Wayland compositor for the graphical greeter |
| `kitty` | Default terminal |
| `thunar` | Default file manager |
| `firefox` | Default browser |
| `kate` | Default editor |
| `pipewire`, `wireplumber`, `pipewire-pulse` | Audio |
| `networkmanager` | Wi-Fi and wired networking |
| `bluez`, `bluez-utils` | Bluetooth |
| `upower` | Battery and power profiles |
| `power-profiles-daemon` | Power profile switching (Power Saver / Balanced / Performance) |
| `brightnessctl` | Backlight control |
| `playerctl` | Media keys |
| `wl-clipboard`, `grim`, `slurp` | Clipboard and screenshots |
| `polkit-gnome` | Authentication dialogs; provides the polkit agent used by `pkexec` for update installation |
| `noto-fonts`, `noto-fonts-emoji`, `ttf-jetbrains-mono-nerd` | UI text and Nerd Font glyphs |
| `adwaita-icon-theme` | Symbolic icon fallback |
| `xdg-desktop-portal-hyprland`, `xdg-desktop-portal-gtk` | Portals, screenshots and file pickers |
| `libnotify` | `notify-send` helper notifications |
| `xdg-utils` | `xdg-open` for settings pages and update logs |
| `pavucontrol` | Audio mixer launched from the audio widget |
| `python` | Installer GRUB configuration helper |
| `curl`, `jq` | Weather requests and diagnostics |
| `grub` | Bootloader theme and `grub-mkconfig` |
| `rust`/`cargo` (rustup recommended) | Building `onyx-core` |

## Recommended

| Package | Why |
| --- | --- |
| `swww` or `hyprpaper` | Wallpaper backend |
| `pacman-contrib` | `checkupdates` for unprivileged Arch update checks (fallback: `pacman -Qu`) |
| `matugen` (AUR) | Optional palette generation from wallpapers |
| `cava` | Optional audio visualizer widget |
| `hypridle` | Optional idle daemon (the shell also has an idle lock) |
| `fuzzel` | Fallback launcher if Quickshell is unavailable |

## Verify

```sh
onyx-doctor
```

The doctor prints every required command, the expected configuration paths,
and the backend's own capability report. `onyx-core doctor` also reports which
wallpaper, audio, network, and screenshot tools were detected.

## Development only

| Package | Why |
| --- | --- |
| `lua5.4` / `lua` | Syntax-check and exercise the Hyprland Lua modules in `tests/` |

Hyprland embeds its own Lua runtime, so `lua` is not required to start the
desktop session.

## Notes

- The greeter runs as the system `greeter` user. `greetd` normally creates this
  user when installed; if it is missing, create it with the distribution's
  documented procedure before enabling greetd.
- The greeter uses PAM through greetd. ONYX never stores passwords.
- If `quickshell-git` is unavailable, install Quickshell from its upstream
  instructions and make sure `qs` is in `PATH` before enabling greetd.
