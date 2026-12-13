# ONYX codebase audit

Audit date: 2026-12-13. Consolidated branch: `master`, based on commit `4e65d7d`. The clone is shallow (`git rev-parse
--is-shallow-repository` returned `true`), so historical archaeology is limited
to the checked-out history.

This document records the cleanup audit and the state after it was completed.
Numbers in the baseline inventory are historical; the final state is described
below.

## Source of truth

| Layer | Authoritative location |
| --- | --- |
| Hyprland compositor configuration | `onyx/config/hypr/` |
| Quickshell/QML shell | `onyx/shell/` |
| Rust system backend | `onyx/rust-core/` |
| Session and login | `onyx/scripts/`, `onyx/sessions/`, `onyx/greetd/`, `onyx/greeter/` |
| Installer | `onyx/installer/`, `onyx/scripts/install.sh`, `onyx/scripts/onyx-installer` |
| Boot theme | `onyx/grub/` |
| Documentation | `onyx/docs/` |
| End-to-end tests | `tests/test-onyx.sh`, `tests/test-onyx-features.py` |

The pre-ONYX tree that originally lived at the repository root has been
removed. ONYX is the only desktop implementation in the tree.

## Baseline inventory

`git ls-files` reported 282 tracked files before cleanup:

| Area | Files | Finding |
| --- | ---: | --- |
| `onyx/` | 170 | Current implementation. Every QML file is referenced by another ONYX file; every Rust module is declared by `lib.rs`; Cargo dependencies are used. |
| Root legacy tree | 102 | HyprMono/Niri/Noctalia/Caffyne/Calm experiment, app-config snapshots, old docs, old tests, and old assets. Not referenced by ONYX except one wallpaper. |
| Repository scaffolding | 10 | Root wrappers, README, license, contribution/security docs, CI, Dependabot, and `.gitignore`. Retained. |

The 102-file legacy tree was quarantined and removed after reference checks.
Its default wallpaper was migrated to `onyx/assets/wall.webp`.

### Runtime ownership map

```text
greetd -> cage -> Quickshell greeter
                    |
                    v
                 Hyprland
                 /      \
       onyx/config/hypr  onyx-session
                 \      /
              Quickshell shell (qs -c onyx)
                    |
                    v
              onyx-core (Unix socket)
```

The shell uses native Quickshell services for Hyprland, networking, Bluetooth,
PipeWire, UPower, MPRIS, system tray, notifications and PAM. `onyx-core` owns
sampling, configuration persistence, wallpaper/weather actions, package update
checks, inspection, GRUB reporting and system action dispatch. This prevents
duplicate monitoring and notification daemons.

## Findings

### Confirmed current

- `onyx/config/hypr/hyprland.lua` loads the ONYX module tree in
  `onyx/config/hypr/onyx/` with native Hyprland Lua APIs.
- The `onyx` IPC target is implemented in `onyx/shell/shell.qml`; Hyprland
  autostart launches `qs -c onyx`.
- All 26 settings page IDs in `SettingsWindow.qml` resolve to page files.
- All 12 widget types in `Widgets.qml` resolve to files in
  `onyx/shell/widgets/builtins/`.
- The Rust backend has 29 passing unit tests and is rustfmt- and
  clippy-clean with `-D warnings`.
- `tests/test-onyx.sh` passes, including a portable install and uninstall check.
- Update checks and installations are exercised against a simulated package
  manager; failures preserve a transaction log and a structured last operation.

### Resolved during cleanup

- The independent root Lua rice, Noctalia, Calm shell, Niri portal fragment,
  Caffyne assets, old installer/CLI tree and stale tests were removed.
- The uninstalled systemd unit and placeholder `onyx/reference/` directory were
  removed. Hyprland `exec-once` is the only supported backend supervisor.
- Root documentation that described Niri, Noctalia or the old Lua layout was
  replaced by ONYX documentation.
- `onyx/assets/wall.webp` is the only retained pre-ONYX asset with a live
  consumer.
- The legacy quarantine helper remains available for machines that still carry
  a pre-ONYX rice outside this repository.

### Unverified material

Binary assets were inventoried by path and references but not inspected
semantically. Rust build artifacts under `onyx/rust-core/target/` are ignored
generated files. No caches, VM images, secrets or user configuration were found
in tracked source.

## Validation

| Check | Result |
| --- | --- |
| `cargo fmt --check` | pass |
| `cargo test --quiet` | 29 passed |
| `cargo clippy --all-targets -- -D warnings` | pass |
| `bash tests/test-onyx.sh` | pass |
| `python3 tests/test-onyx-features.py` | pass, including `qmllint` |
| ShellCheck on ONYX scripts | pass at warning level |

A real Quickshell/Hyprland session is not available in this environment, so
runtime compositor, greeter, PAM, Wayland, GRUB installation and package
manager installation tests remain unexecuted. They are not reported as
successful.

## Conclusion

ONYX is coherent and internally referenced. Every deployed Hyprland, shell,
backend, greeter, GRUB and installer component has an ONYX owner. No abandoned
desktop tree remains in the repository, and no UNTESTED runtime behavior is
claimed as validated.
