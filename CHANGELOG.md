# Changelog

Notable changes are documented here. The project is ONYX; the pre-ONYX
desktop history is not part of the current codebase.

## Unreleased

### ONYX desktop environment

- Added the ONYX system update manager: asynchronous package checks for
  pacman/checkupdates, apt-get and dnf, cached status, a bar indicator, a
  dedicated Settings page, restart hints, disk-space preflight and preserved
  logs. Installation requires explicit confirmation.
- Kept shell presentation settings synchronized with backend-owned values so
  an edited `onyx` TOML file and the Settings UI do not drift apart.

- Added the ONYX environment under `onyx/`: modular Hyprland configuration,
  Quickshell shell, Rust backend, greetd/cage graphical greeter, GRUB theme,
  installer, uninstaller, and documentation.
- Added weather data to the Rust backend and shell widgets.
- Added a configuration API for terminal/browser/file-manager changes and
  wallpaper rotation.
- Fixed TOML updates to persist flat ONYX configuration files.
- Made the desktop widget canvas click-through when edit mode is inactive.
- Added bar auto-hide and 12/24-hour clock support.
- Replaced the root installer with the ONYX installer; after the cleanup audit
  the inherited pre-ONYX files were quarantined and removed.
- Fixed lock and greeter password fields to clear after failed attempts.
- Fixed notification popup placement and made panels respect the bar edge.
- Allowed widget editing while desktop widgets are disabled.
- Added hyprpaper as an autostart fallback and ownership checks to the
  uninstaller test suite.
- Fixed missing Quickshell imports for icon and service types; the test suite
  now validates those imports.
- Installer ownership markers are only written for newly created config
  directories, so uninstall cannot claim an unrelated pre-existing directory.
- Added missing icon, portal, notification, audio-mixer and Python packages to
  the installer and dependency guide.
- The bar settings list now follows the configured module order.
- Removed the unbounded notification timestamp map.
- Fixed tray widget right-click menus to open at the pointer and restored
  middle-click activation.
- Weather refreshes now pass the shell's location and coordinates to the
  backend, so edits take effect without restarting the shell.
- Empty custom widget layouts no longer fall back to the default layout.
- Added the cava profile and power-profiles-daemon dependency.
- `onyx-core get` and `onyx-core ipc` now exit non-zero on backend errors,
  including failed actions returned with `ok: false`.
- Update checks parse grouped download sizes, preserve Debian configuration
  files during upgrades, keep failure logs, and use request-aware CLI timeouts
  for checks, installs and GRUB actions.
- Reduced protocol event size by boxing large snapshots; the Rust backend is
  clippy-clean with `-D warnings`.
- Added `onyx-purge-legacy` and installer `--purge-legacy` support. Legacy
  pre-ONYX state is quarantined with a restore manifest; ONYX-owned paths are
  preserved. The graphical installer exposes the same opt-in action.
- Completed the architecture audit and removed the abandoned root desktop
  tree, stale compositor tests, old app configuration snapshots and
  contradictory documentation.
- Moved the default wallpaper into `onyx/assets/`, removed the uninstalled
  systemd backend alternative, and made Hyprland `exec-once` the single
  documented backend supervisor.
- Added audit, legacy classification, functionality, dependency, migration and
  removal records under `onyx/docs/`.
- Rebuilt the Hyprland configuration on the native Lua API for Hyprland 0.57+.
  The entry point is now `hyprland.lua`, modules live in
  `onyx/config/hypr/onyx/`, personal changes go in
  `custom/overrides.lua`, and the installer migrates ONYX-owned `.conf` trees
  with a backup. Lua syntax, stub execution and option-name checks against a
  Hyprland v0.57.0 API snapshot are part of the test suite.
