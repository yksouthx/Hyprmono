# Legacy component classification

Classification uses the five categories from the audit brief:

- **KEEP**: required by the current architecture.
- **MIGRATE**: useful functionality moved into ONYX.
- **REPLACE**: superseded by an ONYX module; remove after migration.
- **REMOVE**: obsolete, unreferenced or incompatible with ONYX.
- **INVESTIGATE**: insufficient evidence; never remove automatically.

No component remains in **INVESTIGATE** after the reference checks below. The
only live legacy asset was the default wallpaper.

## KEEP

| Paths | Reason |
| --- | --- |
| `onyx/config/**`, `onyx/shell/**`, `onyx/rust-core/**`, `onyx/greetd/**`, `onyx/greeter/**`, `onyx/installer/**`, `onyx/grub/**`, `onyx/scripts/**`, `onyx/sessions/**`, `onyx/assets/**` | Authoritative ONYX runtime. |
| `install.sh`, `uninstall.sh` | Stable root entry points that delegate to `onyx/scripts/`. |
| `tests/test-onyx.sh`, `tests/test-onyx-features.py` | Current ONYX integration and structural checks. |
| `.github/`, `.gitignore`, `LICENSE`, `README.md`, `CHANGELOG.md`, `CONTRIBUTING.md`, `SECURITY.md` | Repository scaffolding and current project documentation. |

## MIGRATE

| Path | Destination | Reason |
| --- | --- | --- |
| `assets/wall.webp` | `onyx/assets/wall.webp` | The only legacy asset referenced by the installer. Moving it makes ONYX self-contained. Installer fallback to `onyx/grub/background.png` remains. |

## REPLACE / REMOVE: legacy desktop implementation

All paths below were checked for references from `onyx/`, `.github/` and the
two retained tests. The only matches were historical prose in documentation,
the intentional legacy cleanup script, and old files referring to each other.

### Old Hyprland Lua configuration: REMOVE

```text
config/Hyprland/hypr/hyprland.lua
config/Hyprland/hypr/lua/animations.lua
config/Hyprland/hypr/lua/appearance.lua
config/Hyprland/hypr/lua/core/config.lua
config/Hyprland/hypr/lua/environment.lua
config/Hyprland/hypr/lua/input.lua
config/Hyprland/hypr/lua/integrations/desktop_widgets.lua
config/Hyprland/hypr/lua/keybindings/applications.lua
config/Hyprland/hypr/lua/keybindings/media.lua
config/Hyprland/hypr/lua/keybindings/navigation.lua
config/Hyprland/hypr/lua/keybindings/system.lua
config/Hyprland/hypr/lua/keybindings/windows.lua
config/Hyprland/hypr/lua/keybindings/workspaces.lua
config/Hyprland/hypr/lua/monitors.lua
config/Hyprland/hypr/lua/startup.lua
config/Hyprland/hypr/lua/widgets/visibility.lua
config/Hyprland/hypr/lua/workspaces.lua
```

This is a complete older compositor implementation. It is not loaded by
`onyx/config/hypr/hyprland.lua`, uses Noctalia IPC, and is incompatible with
the current ONYX Lua module tree.

### Old shell, theme and app configuration: REPLACE / REMOVE

```text
config/Noctalia/desktop-widgets.toml
config/calm-shell/aliases.calm
config/calm-shell/config.calm
config/calm-shell/directory.calm
config/calm-shell/environment.calm
config/calm-shell/functions.calm
config/calm-shell/history.calm
config/calm-shell/keyboard.calm
config/calm-shell/terminal.calm
config/calm-shell/themes/hyprmono.calm
config/fastfetch/config.jsonc
config/fastfetch/logo/logo.icon
config/fnott/fnott.ini
config/fontconfig/fonts.conf
config/fuzzel/fuzzel.ini
config/kitty/appearance.conf
config/kitty/font.conf
config/kitty/keybinds.conf
config/kitty/kitty-colours.conf
config/kitty/kitty.conf
config/kitty/theme.conf
config/xdg-desktop-portal/niri-portals.conf
assets/caffyne-shell/cava.conf
assets/caffyne-shell/config.json
assets/caffyne-shell/hyprmono.css
assets/caffyne-shell/media.py
assets/caffyne-shell/patch_shell.py
assets/caffyne-shell/ram.py
assets/emoji-data.txt
assets/fonts/NType82Mono-Regular.otf
assets/fonts/Ndot57-Regular.otf
```

Noctalia, Calm, Caffyne, fnott, fuzzel, Fastfetch, Kitty, fontconfig and the
Niri portal file are not installed by ONYX. ONYX replaces their user-facing
roles with Quickshell, its launcher, notification center, widgets and
`onyx-core`; application configuration files are intentionally user-owned and
are not part of the desktop environment. `emoji-data.txt` is replaced by
`onyx/shell/Emoji.js`. The NType/Ndot fonts are unreferenced legacy binaries;
ONYX uses system font packages.

### Old documentation: REMOVE

```text
docs/knowledge-base/hyprland/README.md
docs/knowledge-base/hyprland/configuration-reference.md
docs/knowledge-base/hyprland/decisions.md
docs/knowledge-base/hyprland/lua-architecture.md
docs/knowledge-base/hyprland/troubleshooting.md
docs/knowledge-base/hyprland/version-compatibility.md
docs/knowledge-base/hyprland/widget-visibility.md
docs/knowledge-base/hyprland/wiki-index.md
docs/knowledge-base/hyprland/workspace-system.md
docs/media-bar.md
docs/requirements.md
```

These documents describe Niri, Noctalia, Caffyne, the Lua Hyprland API and
abandoned workspace rules. Keeping them beside ONYX would create contradictory
architecture guidance. Their general operational lessons are already reflected
in ONYX's `ARCHITECTURE.md`, `PERFORMANCE.md`, `DEVELOPMENT.md` and `grub.md`.

### Old scripts and installer: REPLACE / REMOVE

```text
scripts/desktop-diagnostics.sh
scripts/fuzzel-emojis.sh
scripts/hyprmono.sh
scripts/install-caffyne-shell.sh
scripts/install-calm-shell.sh
scripts/install.sh
scripts/launch-menu.sh
scripts/launch_first_available.sh
scripts/launch_terminal.sh
scripts/lock-screen.sh
scripts/migrate.sh
scripts/performance.sh
scripts/reinstall.sh
scripts/run-installer-terminal
scripts/start-desktop.sh
scripts/start-idle.sh
scripts/start-session-services.sh
scripts/start-shell.sh
scripts/uninstall.sh
scripts/watch-quality.sh
test_install.sh
```

ONYX replacements:

| Legacy responsibility | ONYX owner |
| --- | --- |
| Installer and reinstaller | `onyx/scripts/install.sh`, `onyx/installer/shell.qml`, `onyx-installer` |
| Uninstaller | `onyx/scripts/uninstall.sh` |
| Diagnostic CLI | `onyx/scripts/onyx-doctor`, `onyx-core doctor/status` |
| Lock/session startup | Quickshell lock, `onyx-session`, `autostart.lua` |
| Launcher/terminal fallback | Quickshell launcher, `onyx-launcher`, Kitty |
| Migration cleanup | `onyx-purge-legacy` and installer `--purge-legacy` |
| Performance sampler | `onyx-core` sampler and Settings |
| Quality watcher | `bash tests/test-onyx.sh` and CI |

### Old tests: REMOVE

```text
tests/test-caffyne-patch.sh
tests/test-cli.sh
tests/test-desktop-autostart.sh
tests/test-desktop-configs.sh
tests/test-desktop-diagnostics.sh
tests/test-helper-scripts.sh
tests/test-hyprland-lua-load.py
tests/test-idle-shell-selection.sh
tests/test-install-config.sh
tests/test-installer-launch.sh
tests/test-migrate.sh
tests/test-niri-config.sh
tests/test-performance.sh
tests/test-repo-hygiene.sh
tests/test-settings-command.sh
tests/test-shell-launch.sh
tests/test-test-install.sh
tests/test-uninstall.sh
tests/test-widget-visibility.py
```

These tests target root `config/`, `scripts/`, `assets/` and `test_install.sh`.
`tests/test-niri-config.sh` already points at a missing `config/Niri/niri/`
directory. The retained ONYX suite covers the current installer, shell, Rust
backend, configuration and UI.

## ONYX-local removals

| Path | Category | Reason |
| --- | --- | --- |
| `onyx/systemd/user/onyx-core.service`, `onyx/systemd/user/README.md` | REMOVE | Not installed; duplicates the authoritative `exec-once` backend launcher. The Services page's systemd actions are removed with it. |
| `onyx/reference/README.md` | REMOVE | Placeholder referring to the legacy root tree. No runtime or documentation dependency. |

## INVESTIGATE

None. Binary assets were classified by path, size and reference analysis. The
wallpaper had a live consumer and was migrated; the fonts and emoji data had no
remaining consumer. No unknown executable, service, submodule or generated
source file was found.
