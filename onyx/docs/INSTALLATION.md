# Install, update, and roll back

## Preview

```sh
./install.sh --dry-run
```

The dry run prints every path that would be changed. Nothing is written.

## Graphical install

```sh
./onyx/scripts/onyx-installer
```

The graphical installer inspects the machine, shows required and optional
packages, lets you choose theme, bar layout, profile and wallpaper, and only
then runs the reviewed plan. It still uses the same installer and backup rules.
See [Desktop experience](desktop-experience.md).

## Clean up an old rice

If the machine still carries an older desktop collection, old configuration
can survive beside ONYX and make the session ambiguous. `--purge-legacy` runs the quarantine step before ONYX is installed:

```sh
./install.sh --dry-run --purge-legacy
./install.sh --purge-legacy --yes
```

The quarantine script is also available directly:

```sh
./onyx/scripts/onyx-purge-legacy --list
./onyx/scripts/onyx-purge-legacy --dry-run
./onyx/scripts/onyx-purge-legacy
```

By default it moves detected legacy paths to
`~/.local/share/onyx/backups/legacy-<timestamp>/` and records every move in
`manifest.tsv`. It never removes ONYX-owned paths such as
`~/.config/hypr/onyx`, `~/.config/quickshell/onyx` or an ONYX-marked
`~/.config/hypr/hyprland.lua` / `hyprland.conf` entry point.

Detected user-level targets include:

- `~/.config/niri`, `~/.config/caffyne-shell`, `~/.config/calm-shell`,
  `~/.config/Noctalia` and the Niri portal override;
- legacy children of `~/.config/hypr` and `~/.config/quickshell` other than
  ONYX;
- legacy helper commands in `~/.local/bin`;
- legacy user services, autostart entries, caches and cloned runtime
  directories;
- `~/.config-backup-*` directories only when `--purge-old-backups` is passed.

Standalone runs are conservative and keep old application configs. Use
`--include-app-configs` to also quarantine old `fastfetch`, `fuzzel`, `fnott`,
`kitty` and `fontconfig` configuration. The installer's `--purge-legacy` flag
passes `--include-app-configs` automatically so a migration cleanup is
complete. Use `--no-backup --yes` only when the old files are known to be
disposable.

Restore a quarantine with:

```sh
./onyx/scripts/onyx-purge-legacy --restore ~/.local/share/onyx/backups/legacy-<timestamp>
```

The graphical installer exposes the same action as **Quarantine legacy rices**
on the install review page.

## Terminal install

```sh
./install.sh
```

The installer:

1. optionally quarantines legacy rice state with `--purge-legacy`;
2. offers to install the official Arch packages;
3. backs up existing ONYX/Hyprland files under
   `~/.local/share/onyx/backups/<timestamp>/`;
4. installs the modular Hyprland configuration;
5. installs the Quickshell shell to `~/.config/quickshell/onyx/`;
6. builds `onyx-core` and installs it to `~/.local/bin/`;
7. installs helper commands (`onyx-launcher`, `onyx-lock`,
   `onyx-screenshot`, `onyx-session`, `onyx-doctor`, `onyx-settings`,
   `onyx-purge-legacy`);
8. optionally configures greetd and the graphical greeter;
9. optionally installs the GRUB theme and regenerates `grub.cfg`.

Useful flags:

```text
--no-deps       skip package installation
--no-greetd     do not touch the login manager
--no-grub       do not touch the bootloader
--force-config  replace existing ONYX/Hyprland config
--purge-legacy  quarantine the previous pre-ONYX desktop state
--skip-build    use an existing onyx-core binary
--optional LIST comma-separated optional packages (cava,matugen,hypridle,fuzzel)
--profile NAME  balanced, visual, minimal, or auto (the suggestion for this machine)
--yes           accept prompts
```

### Profiles

A profile (`balanced`, `visual` or `minimal`; see
[PERFORMANCE.md](PERFORMANCE.md#profiles)) is chosen once at install time and
can be switched later without reinstalling.

- A new interactive install asks, with the profile suggested for the hardware as
  the default.
- `--profile NAME` skips the question. `--profile visual` also installs `cava`
  for the audio visualizer. `--profile auto` takes the suggestion.
- A non-interactive run without `--profile` keeps the shipped default
  (`balanced`), as before profiles existed.
- An existing install keeps its profile. `--profile NAME` changes it: only the
  `mode` line of `~/.config/onyx/settings.toml` is rewritten (other settings and
  the comment after the value stay), and the previous file is backed up and
  listed for `uninstall.sh --restore`. A configuration directory that ONYX does
  not own is never edited; the installer prints `onyx-core profile set NAME`
  instead.

Switch later with `onyx-core profile set NAME`, from the island menu, or in
Settings.

### Detection

When an `onyx-core` binary is available (a previous install, `--skip-build` with
`ONYX_CORE_BINARY`, or one on `PATH`), the terminal installer asks it for
`onyx-core inspect --shell` and prints what it found: the active login manager,
Hyprland and Quickshell versions, memory and cores. On a first install from
source there is no binary before the build phase, so detection is skipped
silently and the profile question defaults to `balanced`; the graphical
installer builds `onyx-core` first and always has the data. It preselects your
current profile, or else the suggested one, and passes your choice to
`install.sh --profile`.

What the installer does with it today:

- suggests a profile (a heuristic, not a measurement);
- if a login manager other than greetd is active, greetd is still configured but
  **not enabled**: `--yes` never replaces a login manager, and an interactive
  run asks by name. To switch later: `sudo systemctl enable --force greetd`.

Detected applications (browsers, music players, and so on) are reported by
`onyx-core inspect` (JSON, `applications`) and used for nothing yet; no
application is ever moved or configured automatically. SDDM support is Patch 4.

## Installer structure

The installer is a thin orchestrator plus one module per phase, not a single
script. `onyx/scripts/install.sh` sets the shared state, parses arguments and
runs the phases in order. Everything else is in `onyx/scripts/lib/`:

| Module | Contents |
| --- | --- |
| `common.sh` | `info`, `warn`, `run`, `sudo_run`, `confirm`, `need_cmd`. `run` and `sudo_run` only print under `--dry-run` |
| `backup.sh` | `backup_path`, `install_file`, `install_config`. Every replaced file is copied under the backup directory and listed in `manifest.tsv` |
| `cli.sh` | `usage` and `parse_args` |
| `phase-profile.sh` | `phase_detect` (read `onyx-core inspect --shell`), `choose_profile`, `config_profile`, and the readers of `profiles.tsv` and `settings.toml` |
| `phase-legacy.sh` | `phase_legacy`: quarantine the old rice (`--purge-legacy`) |
| `phase-packages.sh` | `phase_packages`: pacman dependencies and Quickshell from the AUR, both read from `onyx/config/packages.tsv` |
| `phase-config.sh` | `phase_config`: user configuration, Hyprland modules, shell, helper commands, default wallpaper |
| `phase-backend.sh` | `phase_backend`: build or reuse `onyx-core` |
| `phase-greetd.sh` | `phase_greetd`: greetd and the greeter |
| `phase-grub.sh` | `phase_grub`: GRUB theme and `/etc/default/grub` |
| `phase-finish.sh` | `phase_finish`: ownership hand-back and summary |
| `grub-defaults.py` | Sets the ONYX keys in a GRUB defaults file; called by `phase_grub` |

Order of phases: detect and choose a profile, legacy, packages, config (which
applies the profile), backend, greetd, GRUB, finish.

### Profile manifest

`onyx/config/profiles.tsv` lists the profiles the same way: one row per profile
with its name, whether it can be chosen at install time, its name in the
specification, the optional packages it installs, and a one-line summary. The
installer reads it with `awk`; `onyx-core` compiles it in and a unit test
checks it against the modes the code accepts and against `packages.tsv`.
`tests/test-profiles.py` checks the hand-written QML selectors against it.

### Package manifest

`onyx/config/packages.tsv` is the single list of packages. Each row has a
package, the command whose presence also counts as installed, whether the
desktop requires it, and how it is installed (`default`, `optional` with
`--optional`, or `aur`). The installer builds its package list from it, and it
is compiled into `onyx-core`, so `onyx-core inspect` (and the graphical
installer's review page) reports on exactly what the installer installs. Edit
the manifest only; the Rust parser and the installer's reader both reject or
test malformed rows.

Module contract:

- A module only defines functions; sourcing it has no effect. It documents the
  shared variables it reads and the modules it needs in its header.
- Shared state lives in `install.sh` as plain variables (`DRY_RUN`, `ASSUME_YES`,
  `FORCE_CONFIG`, `CONFIG_HOME`, `BACKUP_DIR`, ...). Modules read it and do not
  parse arguments or exit.
- A phase function returns 0 when it has nothing to do, and never depends on the
  exit status of its last command.
- Anything that changes the system goes through `run` or `sudo_run`, and anything
  that replaces a user file goes through `backup_path` first.
- The graphical installer (`onyx-installer`) does not duplicate any of this. It
  runs `onyx-core inspect` for a read-only report, then calls `install.sh` with
  the flags the user chose (`--yes`, `--skip-build`, ...) and the
  `ONYX_TARGET_*` environment.

The structure is pinned by `tests/test-installer.sh` (see
[DEVELOPMENT.md](DEVELOPMENT.md)): the split changed no observable behavior. Not
yet unified: `onyx-grub apply-theme` and `grub-defaults.py` edit overlapping
keys of `/etc/default/grub` with different values (`GRUB_TIMEOUT_STYLE` versus
`GRUB_TIMEOUT` and `GRUB_DISABLE_RECOVERY`); see [ROADMAP.md](ROADMAP.md).

## Start the session

After installation, either reboot to use the ONYX greeter or log out and select
the `ONYX` Hyprland session from another display manager.

The first ONYX shell start opens the first-run setup wizard. Complete it, or
press Skip optional on the optional steps; finishing writes shell.json and
marks setup complete.

Inside Hyprland, the startup module launches:

```text
onyx-core daemon
qs -c onyx
```

If Quickshell is already running, `qs ipc call onyx ...` controls panels.

## System package updates

ONYX checks for package updates asynchronously and caches the result. Open
Settings → System updates, or run:

```sh
onyx-core updates         # cached report
onyx-core update-check    # check now
```

Installing is separate and always explicit:

```sh
onyx-core update-install --confirm
```

The same action is available in Settings with a two-press confirmation. ONYX
uses the detected package manager through `pkexec`; the transaction log is kept
under `~/.local/state/onyx/logs/`. It never edits repository configuration or
installs updates automatically.

## Update ONYX itself

```sh
git pull
./install.sh --force-config
```

`--force-config` replaces the installed Hyprland and shell files after backing
them up. Without it, existing files are kept. Rebuild the backend explicitly if
you skipped the installer:

```sh
cargo build --release --manifest-path onyx/rust-core/Cargo.toml
install -Dm755 onyx/rust-core/target/release/onyx-core ~/.local/bin/onyx-core
```

## Roll back

The installer creates a timestamped backup before replacing user files. Each
backup contains a `manifest.tsv` and a `files/` tree that mirrors the original
absolute paths:

```sh
ls ~/.local/share/onyx/backups/
cat ~/.local/share/onyx/backups/<timestamp>/manifest.tsv
```

Restore the latest user backup with:

```sh
./uninstall.sh --restore
```

The restore path uses the manifest, so it does not depend on the current
working directory. Legacy quarantine backups use a separate manifest and are
restored with `onyx-purge-legacy --restore`, as shown above. System files are
backed up next to their originals:

- `/etc/greetd/config.toml.bak-<timestamp>`
- `/etc/default/grub.bak-<timestamp>`
- `/boot/grub/themes/onyx.bak-<timestamp>`

Restore them with `sudo cp` and regenerate GRUB if needed:

```sh
sudo cp -a /etc/default/grub.bak-<timestamp> /etc/default/grub
sudo rm -rf /boot/grub/themes/onyx
sudo cp -a /boot/grub/themes/onyx.bak-<timestamp> /boot/grub/themes/onyx
sudo grub-mkconfig -o /boot/grub/grub.cfg
```

## Uninstall

```sh
./uninstall.sh
```

This removes ONYX-owned user files, helper commands, the greeter files, and the
GRUB theme. It also removes `~/.local/state/onyx/` (update cache and logs). It
does not delete your backups. Add `--keep-config` to preserve `~/.config/onyx/`,
the Hyprland files, and the ONYX state directory.

`--restore` is the rollback path: it copies the latest manifested user backup
back into place and exits. Run it instead of a normal uninstall when you want
your previous configuration restored, then remove ONYX files manually if
needed.
