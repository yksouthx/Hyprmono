# Changelog

Notable changes are documented here. The project is Hyprmono; its shell,
backend and installer are named ONYX in code and paths. The pre-ONYX desktop
history is not part of the current codebase.

## Unreleased

### Hyprmono rebuild, Patch 3: profiles and detection

- New `minimal` profile beside `balanced` and `visual`: no compositor
  animations or blur, no audio visualizer, background sampling half as often.
  Switch any time with `onyx-core profile set NAME` or from the shell.
- `install.sh --profile balanced|visual|minimal|auto`; new interactive installs
  ask. Existing installs keep their profile. `visual` installs `cava`.
- `onyx-core inspect` also reports the login manager, Hyprland and Quickshell,
  services, existing configuration and installed applications by role.
- **Behavior change:** when another login manager is active and detected, the
  installer configures greetd but does not enable it unless you agree; `--yes`
  never replaces a login manager.
- **Behavior change:** the graphical installer no longer offers Gaming as an
  install-time profile (it switches on by itself for fullscreen games, and it
  remains selectable in the shell). It offers Minimal, preselects your current
  profile or else the suggested one, and installs what the profile needs.
- The dry-run plan prints the real package command instead of `sudo_run`.
- The test guard that banned any mention of SDDM now allows the read-only
  detection module to name it; SDDM itself is still not supported.

### Hyprmono rebuild, Patch 2: installer architecture

- `onyx/scripts/install.sh` is now a short orchestrator; the work lives in
  modules under `onyx/scripts/lib/` (one per phase). Installer behavior is
  unchanged, pinned by new characterization tests (`tests/test-installer.sh`).
- The embedded GRUB-editing Python program is a standalone, tested helper
  (`grub-defaults.py`).
- `onyx/config/packages.tsv` is the single package list. The installer installs
  from it and `onyx-core inspect` reports on it. This fixes a drift: inspect did
  not know `pacman-contrib` and `xdg-utils`, which the installer always
  installed; both now appear in the inspect report.

### Hyprmono rebuild, Patch 1: baseline

- Added a repository audit and a regression report for the Dec 13 restructure
  (`onyx/docs/audit/`). Added an erratum to the functionality matrix.
- Fixed `cargo clippy -D warnings` on current stable by boxing the `Settings`
  variant of `ServerEvent`; the JSON wire format is unchanged and now tested.
- Replaced the qmllint exit-code check with `tests/qml-gate.py`, which separates
  QML source failures from missing Qt/Quickshell modules and checks its own
  toolchain with canary fixtures. Added `tests/test-qml-gate.py`.
- CI: pinned Rust toolchains, `--locked` builds, a minimum-supported-version job,
  and a hard failure when the QML tools are missing.
- Documentation: renamed the existing docs to `ARCHITECTURE`, `CONFIGURATION`,
  `INSTALLATION`, `PERFORMANCE` and `DEVELOPMENT`; added `SETTINGS`, `WIDGETS`,
  `TROUBLESHOOTING`, `ROADMAP`, `AI_USAGE` and `THIRD_PARTY_NOTICES`; added a
  repository tree to the README and a Markdown link check.
- No behavior of the desktop changed in this patch.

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
