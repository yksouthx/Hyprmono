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
--yes           accept prompts
```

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
