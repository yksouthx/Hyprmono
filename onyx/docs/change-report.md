# ONYX change report

## Scope

This report covers the work that turned the existing HyprMono/Niri/Caffyne
tree into ONYX and the later consolidation that removed the abandoned tree.
ONYX is the only desktop implementation in the repository.

The implementation and cleanup commits are consolidated on `master`. The main
commits are:

- `bccdee6` — initial ONYX Hyprland/Quickshell/Rust environment.
- `c9a3b89` — backend setup, inspection, GRUB reporting and safe helper.
- `ba7ec04` — shell, settings, setup wizard, graphical installer, docs and tests.
- `4f94d71` — shared ONYX visual primitives and a full shell surface pass.
- `0210c6d` — greeter, graphical installer and GRUB palette alignment.
- Later fixes tighten Dynamic Island sizing, QML import validation, graphical
  first-run completion, greeter echo handling, and uninstall cleanup.

Run `git log --oneline` for the complete list.

## Delivered

### Update manager (engineering review)

- Added `updates.rs` to `onyx-core`: asynchronous checks for
  `pacman`/`checkupdates`, `apt-get` and `dnf`, with package data, download
  size where available, restart-component detection, disk-space preflight and
  timestamped logs under `$XDG_STATE_HOME/onyx/logs/`.
- Cached reports are loaded on startup and refreshed on a configurable
  interval (default six hours). Checks and installs cannot run concurrently.
- Installation is explicit: `update-install` requires `confirm = true` and the
  CLI requires `--confirm`. Unprivileged installs use `pkexec`; failed
  transactions keep their log path and error in the UI state.
- Added the `updates` bar module, a dedicated Settings page with a two-press
  install confirmation, a control-center entry, a services-page status row,
  an initial notification for new updates, and `onyx-core updates`,
  `update-check` and `update-install --confirm` commands.
- Added package-manager capabilities to `onyx-core doctor` and documented
  `pacman-contrib`, `xdg-utils` and the update policy.
- Shell settings now synchronize backend-owned general values (theme, mode,
  terminal, browser, file manager) so external TOML edits do not leave the UI
  showing stale values.
- Hardening from the final engineering review: request-aware CLI timeouts for
  long update/GRUB actions, comma-grouped download sizes, Debian conffile
  preservation, kernel/systemd restart hints, persisted failure state, and
  non-zero CLI exits for failed actions. The uninstaller now removes ONYX
  update state unless configuration is kept.

### Backend

- `onyx-core setup` persists first-run choices in `shell.json` and the TOML
  configuration.
- `onyx-core inspect` produces a read-only report used by the setup wizard and
  graphical installer.
- `onyx-core grub-info` reports bootloader, configuration, entries, kernels,
  partitions, EFI state and backups.
- GRUB actions are confirmation-gated and executed by `onyx-grub` through
  `pkexec`; the helper creates timestamped backups and never edits kernels.
- Protocol events for `inspect`, `grub` and `profiles` are wired into the shell
  backend.

### Shell and settings

- `pill` bar layout with compact side pills and a centered Dynamic Island.
- Dynamic Island media/profile states and a profile menu with power actions.
- First-run setup wizard with hardware inspection, appearance, bar,
  performance, optional services, GRUB inspection and summary. The graphical
  installer marks setup complete after persisting its appearance choices.
- Settings pages for every requested area: audio, network, Bluetooth,
  displays, performance, gaming, startup, services, GRUB, profiles,
  import/export, backup/restore, plus the existing appearance and widget pages.
- Standalone settings window through `onyx-settings`.
- Dynamic Island width is propagated through the bar module host so media
  content is not clipped; the island can expand up to its configured maximum.

### Visual system

- Added reusable `PanelSurface`, `IconButton`, `ActionButton`, `SectionHeader`
  and `KeyCap` QML primitives under `onyx/shell/components/`.
- Reworked the default palette into layered obsidian surfaces with a silver
  accent, three text levels, a hairline rim and a single accent edge.
- Applied the same surface treatment to all six bar layouts, the Dynamic
  Island and menu, launcher, control center, notification history, dashboard,
  settings window, lock screen and first-run wizard.
- Added mono eyebrow labels and tighter typographic rhythm to major panels.
- Aligned the greetd greeter, graphical installer and GRUB theme with the same
  palette. GRUB still uses generated kernel and recovery entries.
- Kept the visual layer cheap: no blur stack, shader effects or new polling.
  The shared treatment is gradient, border, rim and short colour transitions.

The full design rationale and customisation surface are in
`onyx/docs/visual-language.md`.

### Install experience

- Graphical review/apply window at `onyx/scripts/onyx-installer`.
- Terminal installer remains authoritative and supports dry-run, backups,
  optional packages, opt-out of greetd/GRUB, and target-user ownership.
- Added `onyx-purge-legacy` and installer `--purge-legacy`. The quarantine
  step runs before ONYX deployment and removes old HyprMono/Niri/Caffyne/Calm/
  Noctalia state from the active user profile.
- Quarantine is reversible: targets move to
  `~/.local/share/onyx/backups/legacy-<timestamp>/` with a `manifest.tsv`, and
  `--restore` moves them back. `--dry-run` and `--list` make the scope
  inspectable; `--no-backup` is gated behind `--yes`.
- ONYX-owned paths (`~/.config/hypr/onyx`, `~/.config/quickshell/onyx`, the
  ONYX entry point, ONYX backups) are explicitly preserved. Legacy helper
  scripts, old services, autostart entries, caches, cloned runtimes and the
  Niri portal override are included.
- Uninstall removes the new `onyx-settings` and `onyx-purge-legacy` helpers,
  system session launcher, legacy GRUB launcher, and theme source while
  preserving user backups.

### Repository consolidation

- Audited all 282 tracked files and classified the 102-file inherited tree.
- Moved the only live legacy asset, the default wallpaper, to
  `onyx/assets/wall.webp`.
- Removed the old third-party Lua Hyprland/shell rice, Caffyne/Calm/Noctalia
  configuration, app-config snapshots, old scripts, stale tests and
  contradictory docs.
- Rebuilt the ONYX compositor configuration on Hyprland 0.57+ native Lua. The
  entry point is now `hyprland.lua`; modules live under
  `onyx/config/hypr/onyx/`, and user changes belong in `custom/overrides.lua`.
- Removed the uninstalled systemd backend alternative and its Services-page
  actions; Hyprland `exec-once` is the single backend supervisor.
- Added `CODEBASE_AUDIT.md`, `LEGACY_COMPONENTS.md`, `FUNCTIONALITY_MATRIX.md`,
  `DEPENDENCY_AUDIT.md`, `MIGRATION_PLAN.md` and `REMOVAL_PLAN.md`.
- Updated README, CONTRIBUTING, SECURITY, CHANGELOG, architecture and the docs
  index to describe only the current ONYX implementation.

## Validation

Confirmed on the current cleanup host:

```text
cargo fmt --check --manifest-path onyx/rust-core/Cargo.toml
cargo clippy --manifest-path onyx/rust-core/Cargo.toml --all-targets -- -D warnings
cargo test --manifest-path onyx/rust-core/Cargo.toml   # 29 passed
cargo build --release --manifest-path onyx/rust-core/Cargo.toml
find onyx/config/hypr -name '*.lua' -print0 | xargs -0 -n1 luac -p
lua tests/hypr-lua-check.lua "$PWD"
bash tests/test-onyx.sh
python3 tests/test-onyx-features.py
shellcheck -S warning install.sh uninstall.sh onyx/scripts/* tests/test-onyx.sh
install.sh --dry-run --no-deps --no-greetd --no-grub --skip-build
```

The dry-run wrote no configuration files. The portable install/uninstall,
legacy quarantine/restore and repository-consolidation checks are part of
`tests/test-onyx.sh`.

`qmllint` parses every QML file in `onyx/` during the feature test. The test
container now has the Qt 6 declarative tools, so parser failures are caught in
CI. The full shell still requires a real Quickshell runtime; this report does
not claim a graphical launch test.

## Runtime validation remaining

The development container has no Quickshell runtime, Hyprland compositor, or
graphical Wayland session. QML was checked structurally and against the
existing Quickshell API usage, but a real launch still needs an Arch/Hyprland
machine or VM:

```sh
./onyx/scripts/install.sh --dry-run
./onyx/scripts/install.sh
qs -c onyx
```

After that, verify the greeter and GRUB entries in a VM before using them on a
primary machine. GRUB changes are intentionally opt-in and backed up.
