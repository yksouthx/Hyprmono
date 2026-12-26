# Troubleshooting

Everything here is based on the scripts and documents in this repository.
Nothing was reproduced on a live desktop by the authors of this page; if a step
does not match your system, report it as described in [CONTRIBUTING.md](../../CONTRIBUTING.md), including the output
of `onyx-doctor`.

## First: run the doctor

```sh
onyx-doctor
```

It prints `ok` or `missing` for each command the desktop uses (Hyprland, `qs`,
`onyx-core`, greetd, cage, grim, slurp, wpctl, nmcli, brightnessctl, playerctl,
the wallpaper daemons, cava, notify-send, matugen, curl, jq, grub-mkconfig),
the expected configuration paths and the backend socket path, then runs
`onyx-core doctor` for the backend's own capability report.

## Where things are

| What | Path |
| --- | --- |
| Shell settings | `~/.config/onyx/shell.json` |
| Backend configuration | `~/.config/onyx/*.toml` |
| Hyprland config | `~/.config/hypr/hyprland.lua` and `~/.config/hypr/onyx/` |
| Installed shell | `~/.config/quickshell/onyx/` |
| Backend socket | `$ONYX_SOCKET`, else `$XDG_RUNTIME_DIR/onyx/backend.sock`, else `/tmp/onyx-<uid>/backend.sock` |
| Installer backups | `~/.local/share/onyx/backups/<timestamp>/` |
| Legacy-cleanup backups | `~/.local/share/onyx/backups/legacy-<timestamp>/` |

`XDG_CONFIG_HOME` replaces `~/.config` where set.

## The shell does not appear, or parts are blank

The Hyprland startup module launches `onyx-core daemon` and `qs -c onyx`. Run
the shell in a terminal to see its errors:

```sh
qs -c onyx
```

If the bar shows but data is missing (CPU, weather, updates), the backend is
probably not running or not reachable. Check that `onyx-core` is installed and
that the socket path from `onyx-doctor` exists while the session is running.
Controls that use Quickshell services directly (audio, battery, media,
networking) do not depend on the backend.

## Settings will not open

```sh
onyx-settings
```

This asks the running shell to open Settings and falls back to a standalone
window. It needs `qs`. Without it, edit `~/.config/onyx/shell.json` by hand.
`qs ipc call onyx settings general` is what the `SUPER + ALT + S` bind runs.

## Preview or undo an install

Preview anything before running it:

```sh
./install.sh --dry-run
```

The installer backs up files before replacing them. To restore the latest
backup and see what else to remove:

```sh
./uninstall.sh --restore
```

Other uninstall options: `--dry-run`, `--keep-config`. Details, including legacy
cleanup (`onyx-purge-legacy --restore <backup-directory>`) and system files, are
in [INSTALLATION.md](INSTALLATION.md).

Useful installer flags when something goes wrong: `--no-greetd` (leave the
login manager alone), `--no-grub` (leave the bootloader alone), `--no-deps`
(skip package installation), `--skip-build` (skip building `onyx-core`),
`--force-config` (overwrite existing configuration).

## Cannot log in graphically

greetd is the only login manager supported today. By default the installer
configures it, and asks before enabling it ("Enable greetd now? This changes the
login manager", default no, unless `--yes` is given). If it can see that another
login manager is active (it needs a built `onyx-core`), it configures greetd but
does not enable it: `--yes` never replaces a login manager, and an interactive
run asks first. To switch later run `sudo systemctl enable --force greetd`. If
graphical login fails, switch to a text console
(`Ctrl+Alt+F3` on most systems), log in, and run `./uninstall.sh --restore`
from the repository. Alternatively, install with `--no-greetd` to keep an
existing login manager and select the ONYX Hyprland session from it. Support
for SDDM is planned ([ROADMAP.md](ROADMAP.md), Patch 4) and does not exist yet.

## Boot or GRUB problems

By default the installer installs the GRUB theme and updates
`/etc/default/grub` (`--no-grub` skips this), asks before regenerating
`/boot/grub/grub.cfg` (default no, unless `--yes`), and never replaces
`grub.cfg` with a hand-written file, so generated kernel and recovery entries
remain. To inspect without changing
anything:

```sh
onyx-core grub-info
```

Recovery steps and the helper commands (including `restore-theme`) are in
[grub.md](grub.md).

## A profile was not applied

- **`--profile` printed "not managed by ONYX".** `~/.config/onyx` exists but has
  no `.onyx` marker, so the installer left your `settings.toml` alone. Run
  `onyx-core profile set NAME`.
- **`onyx-core profile set` says it applies at next start.** The shell is not
  running (or its daemon is not), so the change was written to `settings.toml`
  only. Start the session, or re-run it with the daemon up for a live switch.
- **No profile suggestion was printed.** Detection needs a built `onyx-core`;
  see [INSTALLATION.md](INSTALLATION.md#detection).

## Known issues that look like bugs

- **`SUPER + M` ends the session immediately.** This is how it is bound today
  (no confirmation). Planned fix in Patch 5; see
  [audit/REGRESSIONS.md](audit/REGRESSIONS.md) (R3).
- **Widgets show through window gaps or transparent windows.** Widgets are
  drawn on the Bottom layer whenever enabled; they no longer hide on occupied
  workspaces. Turn them off in Settings, Widgets, or enable "hide on
  fullscreen". Planned fix in Patch 7 (R2).
- **No Music/Discord workspaces.** Removed in the Dec 13 restructure (R1).
- **Settings is not a normal window.** It is a layer-shell overlay, so tiling
  and window rules do not apply to it ([SETTINGS.md](SETTINGS.md)).
