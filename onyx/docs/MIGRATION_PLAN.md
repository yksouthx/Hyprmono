# Migration plan

## Goal

Produce one authoritative ONYX implementation without losing useful
functionality or touching host user data.

## Migration decisions

### 1. Default wallpaper

`assets/wall.webp` moves to `onyx/assets/wall.webp`. The installer uses the
new path. The existing fallback to `onyx/grub/background.png` remains for
installations that do not ship the wallpaper. No user wallpaper is changed by
the move.

### 2. Legacy user cleanup

The repository cleanup does not migrate a user machine's old rice. That remains
the explicit, reversible `onyx-purge-legacy` path. It is already integrated
with `install.sh --purge-legacy` and the graphical installer, and it preserves
ONYX-owned paths. This separation prevents a source-tree deletion from being
mistaken for a user-data deletion.

### 3. Old desktop functions

No source migration is needed for the old Caffyne/Noctalia/Calm shell because
the active ONYX modules already cover the feature set:

- bar, six layouts and Dynamic Island;
- launcher, settings, setup wizard and notification history;
- widgets and widget editing;
- wallpaper, media, audio visualization, system monitoring and power actions;
- greetd session, lock, screenshots, GRUB and installer.

The matrix and per-module evidence are in `FUNCTIONALITY_MATRIX.md`.

### 4. Old application configs

Kitty, Fuzzel, Fastfetch, fnott and fontconfig are application-owned files, not
desktop-shell modules. ONYX's installer does not overwrite or deploy them. They
are removed from the repository, not migrated into ONYX.

### 5. Backend supervision

The only supported startup path is Hyprland `exec-once` for `onyx-core daemon`
plus `qs -c onyx` for the shell. The uninstalled systemd unit is removed, and
the Services settings page keeps connection state, reload and capability
inspection without advertising a service that the installer never created.

### 6. Documentation

The old `docs/knowledge-base` describes Lua Hyprland, Niri and Noctalia. It is
not authoritative for ONYX and is removed. Current operational knowledge is
kept in `onyx/docs/`:

- architecture and ownership;
- dependencies;
- install, rollback and cleanup;
- desktop experience and visual language;
- configuration;
- performance;
- GRUB;
- testing;
- this audit and removal record.

## Execution order

1. Commit the audit, classification, matrix, dependency, removal and migration
   documents.
2. Move the wallpaper and update the installer/docs; run portable tests.
3. Remove the legacy tree and stale tests.
4. Remove the uninstalled systemd unit and reference placeholder.
5. Repair documentation, README, contribution/security docs and CI.
6. Run full validation and record results.
7. Commit cleanup in logical stages, preserving all existing commits.

## Risks and controls

| Risk | Control |
| --- | --- |
| Removing a file still used by ONYX | Reference search from `onyx/`, root wrappers, CI and tests before each removal. |
| Losing the default wallpaper | Migrate with `git mv`, update installer, test portable install. |
| Deleting user data | Repository-only changes; no host config changes; purge remains user-invoked. |
| Breaking GRUB | No bootloader command is executed by cleanup. |
| Keeping contradictory docs | Audit docs state current ownership; old docs removed. |
| Losing useful functionality | Functionality matrix requires an ONYX owner for every retained feature. |
| Unverified claims | Runtime Wayland/greeter tests are explicitly reported as unexecuted. |
