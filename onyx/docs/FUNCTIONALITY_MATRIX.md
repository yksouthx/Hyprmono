> **Erratum (2026-12-16).** The closing statement "No useful legacy desktop feature is left without an ONYX owner" is not accurate. Two behaviors present at `c904d03` have no replacement: named Music/Discord workspaces with class-based window assignment, and hiding desktop widgets while a workspace is occupied. See `onyx/docs/audit/REGRESSIONS.md`.

# Functionality matrix

The matrix compares the pre-ONYX implementation with the authoritative ONYX
implementation. "Coverage" means the current implementation provides the
feature; it does not claim a graphical runtime test in this container.

| Module | Legacy implementation | Authoritative ONYX implementation | Coverage | Disposition |
| --- | --- | --- | --- | --- |
| Compositor | Niri KDL, old Hybrid Lua | `onyx/config/hypr/` modules | Hyprland modules, workspaces, rules, animations, monitors, startup | Legacy removed |
| Top bar | Caffyne bar | `onyx/shell/bars/Bar.qml` and six layouts | All layouts share `ModuleHost` and the same module set | Legacy removed |
| Dynamic Island | Caffyne media/Dash applets | `bars/BarPill.qml`, `DynamicIsland.qml`, `IslandMenu.qml` | Media, profile, expanded menu and IPC target | Legacy removed |
| Launcher | Caffyne Dash, Fuzzel/Rofi fallback | `launcher/Launcher.qml`, `Emoji.js`, `Calculator.js` | Apps, calculations, commands, emoji, wallpapers, history/pins | Legacy removed; Fuzzel remains optional fallback only |
| Notification center | Caffyne/Noctalia or fnott | `Notifications.qml`, `notifications/` | Quickshell `NotificationServer`, popups and history | Legacy removed |
| Control center | Caffyne applets | `control-center/ControlCenter.qml` | Audio, brightness, profiles, Wi-Fi, Bluetooth, media, power | Legacy removed |
| Settings | Caffyne settings/CLI | `settings/SettingsWindow.qml` + 26 pages | Appearance, bar, island, audio, network, Bluetooth, displays, performance, gaming, startup, services, system updates, GRUB, profiles, transfer, backup, weather, launcher, advanced | Legacy removed |
| First-run setup | Legacy installer prompts | `setup/SetupWizard.qml` | Hardware inspection, appearance, bar, performance, optional services, GRUB, summary | Legacy removed |
| Installer | `scripts/install.sh` HyprMono | `onyx/scripts/install.sh`, `onyx/installer/shell.qml` | Dry-run, backups, dependency review, optional greetd/GRUB, graphical apply | Legacy removed |
| Uninstall/rollback | `scripts/uninstall.sh` | `onyx/scripts/uninstall.sh` | Ownership markers, dry-run, keep-config, restore manifest, system backup restore | Legacy removed |
| Legacy cleanup | `scripts/migrate.sh` | `onyx/scripts/onyx-purge-legacy`, installer `--purge-legacy` | List, dry-run, quarantine, restore, old-backup consolidation | Migrated |
| Wallpaper | Caffyne `awww`/CSS wallpaper | `Wallpaper.qml`, `rust-core/wallpaper.rs`, swww/hyprpaper fallback | Selection, rotation and persisted path | Default asset migrated; legacy manager removed |
| Desktop widgets | Caffyne widget canvas | `widgets/WidgetCanvas.qml`, `WidgetFrame.qml`, `builtins/` | 12 widget types, edit mode, layouts and persistence | Legacy removed |
| System monitoring | Caffyne RAM/CPU applets | `onyx-core` `system.rs`, `Backend.system` | CPU, RAM, disk, network, temperature, battery, uptime | Legacy removed; duplicate monitoring avoided |
| Media integration | Caffyne MPRIS applet | Quickshell MPRIS + `MediaModule`/`MediaWidget`/Dynamic Island | Now playing, transport, artwork | Legacy removed |
| Audio visualization | Caffyne CAVA | `Cava.qml`, optional CAVA profile | Optional visualizer; disabled by default | Legacy removed |
| Gaming mode | None in legacy ONYX path | `Onyx.gamingActive`, Settings gaming page, backend cadence | Fullscreen class detection, animation/popup/widget suppression, slower sampler | ONYX-only |
| Theme management | Caffyne CSS/Noctalia theme | `Theme.qml`, Settings themes/appearance, TOML/JSON persistence | Five palettes and shared visual primitives | Legacy removed |
| GRUB | Legacy theme files | `onyx/grub/`, `onyx-grub`, Settings GRUB page | Confirmation-gated theme, timeout, default, restore, regenerate | ONYX-only |
| Login/session | Niri/Caffyne session scripts | greetd + cage + Quickshell greeter, `onyx-session` | PAM through greetd, Hyprland session entry, restore behavior | Legacy removed |
| Hyprland integration | Old Lua IPC / Noctalia bridge | Quickshell `Hyprland` service, `onyx-core` Hyprland IPC, `hyprland.rs` | Workspaces, events, dispatch, state fallback | Legacy removed |
| Rust backend | None (Python/shell helpers) | `onyx/rust-core/` | Async Unix socket, sampling, config, wallpaper, weather, package updates, inspect, GRUB, setup | ONYX-only |
| System updates | None | `updates.rs`, update settings page, bar module | Asynchronous checks, explicit install confirmation, logs, disk-space guard | ONYX-only |
| Configuration | Lua modules and shell-specific files | `onyx/config/onyx/*.toml`, `shell.json`, Hyprland Lua modules | Separate backend, presentation and compositor ownership | Legacy removed |
| Quality/test | Legacy test suite for removed implementations | `tests/test-onyx.sh`, `tests/test-onyx-features.py` | Installer, shell structure, TOML, Rust, cleanup | Retained and extended |

## Missing legacy functionality

No useful legacy desktop feature is left without an ONYX owner. The old
application configs (Kitty, Fuzzel, Fastfetch, fnott, fontconfig) are
deliberately not installed by a desktop environment: users keep ownership of
their application configuration. The old `watch-quality.sh` developer utility
is replaced by the ONYX regression command and CI.

## Migration boundary

Only `assets/wall.webp` moves. User configuration is not migrated
automatically. Existing user wallpaper files, themes, profiles, GRUB entries
and Hyprland configuration remain untouched. `onyx-purge-legacy` is the
explicit, reversible user-machine cleanup path; repository cleanup does not
delete user data.
