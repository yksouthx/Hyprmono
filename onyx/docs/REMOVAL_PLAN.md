# Removal plan

This plan was produced after the reference analysis in `LEGACY_COMPONENTS.md`.
Repository removal is not the same as user-data removal: no tracked path here
is a user configuration file, wallpaper, theme or bootloader entry.

## Preconditions

- Work only on `master`.
- `git status` must be understood before staging; no reset or history rewrite.
- Keep `assets/wall.webp` until it has been copied to `onyx/assets/` and the
  installer reference has been updated.
- Keep the root `install.sh` and `uninstall.sh` wrappers.
- Keep `tests/test-onyx.sh` and `tests/test-onyx-features.py`.
- Do not touch `/etc/default/grub`, `/boot/grub`, greetd configuration or any
  user configuration on the host.

## Phase 1: migrate before deleting

1. `git mv assets/wall.webp onyx/assets/wall.webp`.
2. Change `onyx/scripts/install.sh` to read `$ONYX_ROOT/assets/wall.webp`.
3. Update `onyx/assets/README.md`.
4. Keep the GRUB background fallback for installations without the wallpaper.
5. Run the installer dry-run and portable install checks before any removal.

## Phase 2: remove abandoned desktop tree

Remove only after Phase 1 passes:

```text
assets/caffyne-shell/
assets/emoji-data.txt
assets/fonts/
config/
docs/
scripts/
test_install.sh
```

These paths have no remaining ONYX runtime reference. `assets/` is removed
after the wallpaper move; the root wrappers remain.

## Phase 3: remove stale tests

Remove:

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

They test removed Lua, Niri, Caffyne, Calm and old installer paths. Stale tests
must not survive the architecture they describe.

## Phase 4: remove uninstalled ONYX alternatives

Remove:

```text
onyx/systemd/user/onyx-core.service
onyx/systemd/user/README.md
onyx/reference/README.md
```

Then remove the systemd-specific Services page actions and the performance
guide's optional-unit note. The authoritative backend launcher remains
`onyx/config/hypr/onyx/autostart.lua` (`onyx-core daemon`).

## Phase 5: reference and documentation repair

Search again for every removed top-level path:

```sh
grep -RInE 'config/(Hyprland|Noctalia|calm-shell|fastfetch|fnott|fontconfig|fuzzel|kitty|xdg-desktop-portal)|assets/(caffyne-shell|fonts|emoji-data)|docs/knowledge-base|scripts/(hyprmono|install-caffyne|install-calm|migrate|start-shell|start-idle|start-session|performance|reinstall|launch-menu|lock-screen)|test_install\.sh' \
  . --exclude-dir=.git --exclude-dir=target
```

Expected remaining matches are limited to:

- `onyx/scripts/onyx-purge-legacy`, which must retain legacy target names to
  clean real user machines;
- explicit migration/audit documentation;
- a historical changelog statement if retained.

Update README, CONTRIBUTING, SECURITY, CHANGELOG, architecture and docs index so
they describe only the current implementation.

## Phase 6: verification gate

Run:

```sh
cargo fmt --check --manifest-path onyx/rust-core/Cargo.toml
cargo test --manifest-path onyx/rust-core/Cargo.toml
cargo clippy --manifest-path onyx/rust-core/Cargo.toml --all-targets -- -D warnings
bash tests/test-onyx.sh
python3 tests/test-onyx-features.py
./install.sh --dry-run --no-deps --no-greetd --no-grub --skip-build
```

Also verify that every QML import is structurally valid, every settings page ID
resolves, every widget type resolves, and no removed file is referenced.

## Rollback

All changes are in Git. If a removal is wrong, use `git restore`/`git checkout`
from the audit commit; never use destructive reset on another agent's work.
User-level rollback for installed machines is handled by
`onyx-purge-legacy --restore` and `uninstall.sh --restore`, not by this
repository cleanup.
