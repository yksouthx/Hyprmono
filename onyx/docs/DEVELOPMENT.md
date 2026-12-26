# Development: build and test

How to build the backend, run the checks and read their results. Contribution
rules and code style are in [CONTRIBUTING.md](../../CONTRIBUTING.md); the design
is in [ARCHITECTURE.md](ARCHITECTURE.md). Pull requests and patches are expected
to run the validation below and to say which checks could not be run.


## Rust backend

```sh
cd onyx/rust-core
cargo fmt --check
cargo clippy --all-targets -- -D warnings
cargo test
cargo build --release
```

The crate has unit tests for configuration persistence, protocol parsing,
sampling, byte formatting, wallpaper listing, weather code mapping, package
update parsing, and server snapshots. The backend is asynchronous and uses
Tokio.

Useful runtime checks:

```sh
onyx-core doctor
onyx-core status
onyx-core snapshot
onyx-core get capabilities
```

## Configuration

Validate TOML and JSON:

```sh
python3 - <<'PY'
import glob, json, tomllib
for path in glob.glob('onyx/config/onyx/*.toml'):
    tomllib.load(open(path, 'rb'))
for path in glob.glob('onyx/config/**/*.json', recursive=True):
    json.load(open(path))
print('configuration parses')
PY
```

Validate shell syntax:

```sh
bash -n install.sh
bash -n uninstall.sh
for script in onyx/scripts/*; do bash -n "$script"; done
```

Hyprland Lua configuration is syntax-checked and executed against a recording
stub. This needs `lua5.4`, not a compositor:

```sh
find onyx/config/hypr -name '*.lua' -print0 |
  xargs -0 -n1 lua -e 'local f, e = loadfile(arg[1]); if not f then error(e) end'
lua tests/hypr-lua-check.lua "$PWD"
```

The harness checks module loading, config sections, monitor/workspace/window
rules, keybind uniqueness, dispatcher wiring and autostart commands. It also
compares every `hl.config` key against
`tests/fixtures/hyprland-0.57-config-keys.txt`, which is generated from
Hyprland v0.57.0 `src/config/values/ConfigValues.cpp` with `:` mapped to `.`
and `-` mapped to `_`, matching Hyprland's Lua key normalization.

Regenerate the fixture when moving to another Hyprland release:

```sh
python3 - <<'PY'
import pathlib, re
src = pathlib.Path("Hyprland-0.57.0/src/config/values/ConfigValues.cpp").read_text()
keys = {
    m.group(1).replace(":", ".").replace("-", "_")
    for m in re.finditer(r'"([a-z][a-z0-9_]*(?::[A-Za-z0-9_.-]+)+)"', src)
}
pathlib.Path("tests/fixtures/hyprland-0.57-config-keys.txt").write_text(
    "# Hyprland v0.57.0 Lua config keys.\n" + "\n".join(sorted(keys)) + "\n"
)
PY
```

The main suite skips the Lua checks with a warning when `lua` is unavailable.

Hyprland has a built-in config check when available:

```sh
hyprctl reload
```

A failed reload leaves the running configuration intact; inspect the journal
and `hyprctl configerrors`. ONYX targets Hyprland 0.57+, where
`~/.config/hypr/hyprland.lua` takes precedence over `hyprland.conf`.

## Quickshell

The shell requires the Quickshell runtime (`qs`). Validate QML with the runtime
installed:

```sh
qs -c onyx
```

If `qmllint` is available, syntax-check every QML file. Quickshell's import
modules are runtime-provided, so plain `qmllint` reports unresolved
`Quickshell.*`/`qs` imports; treat only parser, syntax, and malformed-literal
diagnostics as failures:

```sh
qmllint $(find onyx -name '*.qml')
python3 tests/qml-gate.py            # syntax gate
python3 tests/qml-gate.py --strict   # also fail on semantic qmllint diagnostics
python3 tests/test-qml-gate.py       # tests of the gate itself
python3 tests/test-profiles.py       # profiles.tsv against every list that repeats it
```

On a Debian development host the command-line validator and QtQuick modules can
be installed with:

```sh
sudo apt-get install qt6-declarative-dev-tools \
  qml6-module-qtquick qml6-module-qtquick-window \
  qml6-module-qtquick-controls qml6-module-qtquick-layouts \
  qml6-module-qtqml-workerscript
```

`PanelSurface`, `IconButton`, `ActionButton`, `SectionHeader` and `KeyCap`
were also smoke-tested with `qmltestrunner` and an offscreen Qt Quick runtime,
using a minimal `qs` stub. This verifies that the shared panel's default child
property and gradient/rim layers instantiate correctly. The full shell still
requires a real Quickshell runtime.

`tests/test-onyx-features.py` also checks that files using Quickshell service
symbols import the matching module and that QML brackets and strings balance.

Runtime smoke test:

1. Start Hyprland with the ONYX config.
2. Confirm the bar appears on each monitor.
3. Open the launcher with `Super+Space`.
4. Open the control center and toggle Wi-Fi/Bluetooth.
5. Open the dashboard and enter widget edit mode.
6. Open Settings → System updates and run a check; confirm that installing
   requires the second confirmation press.
7. Lock the session and unlock with PAM.
8. Reboot into the greeter and start the ONYX session.

## Installer characterization tests

`tests/test-installer.sh` pins what `onyx/scripts/install.sh` does. It runs the
installer in a throwaway `HOME` with stubbed system commands (`sudo`, `pacman`,
`systemctl`, `grub-mkconfig`, `date`, and so on) and compares three things with
golden files in `tests/golden/installer/`: the normalized output, the resulting
file tree and the backup manifest. It also asserts that installed files match
the repository, that existing user configuration is kept, and that
`--force-config` and the legacy `.conf` migration back files up first.

Scenarios: `--help` and an unknown option; dry runs (no packages/greetd/GRUB,
and the full plan including a build); a fresh install, a re-run after a user
edit, and `--force-config`; an existing foreign configuration; and a legacy
Hyprland module directory. Profiles and detection: `--profile` values and
errors, a fresh and an existing `settings.toml`, a configuration ONYX does not
own, `--profile auto` with and without detection, the interactive prompt (run
under a pseudo-terminal), the greetd step with sddm, greetd or no login manager
active, and detection output that is junk or hostile. These use stand-in
`onyx-core` scripts that print canned `inspect --shell` lines (`TEST_CORE`).

- Nothing outside a temporary directory is touched. System phases (packages,
  greetd, GRUB) only run with `--dry-run`, so they are covered as printed plans,
  not as executed changes.
- The dry-run scenarios that show greetd and GRUB steps are skipped on a machine
  that already has `/etc/greetd/config.toml`, `/etc/default/grub` or
  `/boot/grub/themes/onyx`, because those files change the output.
- A failing golden means installer behavior changed. If the change is
  intended, run `bash tests/test-installer.sh --update-golden`, then review the
  golden diff in the same commit as the code change.

## Desktop UI checks

```sh
python3 tests/test-onyx-features.py
bash tests/test-onyx.sh
```

These checks cover the install window, setup wizard, settings page registry,
Dynamic Island/bar integration, confirmation-gated GRUB actions, and installer
safety flags. QML bracket/string balance is checked without requiring a display;
a real runtime check still requires Quickshell.

The same suite enforces repository consolidation: the abandoned root
`assets/`, `config/`, `docs/`, `scripts/` and `test_install.sh` paths and the
legacy test files must not return. The current audit record is in
`CODEBASE_AUDIT.md` and `REMOVAL_PLAN.md`.

## Installer

```sh
./install.sh --dry-run --no-deps
./onyx/scripts/onyx-installer   # graphical review and apply
```

The dry run is safe and prints every intended path change. The installer backs
up existing files before replacement and records each original path in
`~/.local/share/onyx/backups/<timestamp>/manifest.tsv`.

The repository-level regression suite also exercises the installer's dry-run
and backup paths, the TOML parser, the QML structure checks, and the Rust tests:

```sh
bash tests/test-onyx.sh
```

## Legacy rice cleanup

The suite creates a temporary home with Niri, Caffyne, legacy Hyprland and
ONYX-marked paths, then checks that:

```sh
./onyx/scripts/onyx-purge-legacy --list
./onyx/scripts/onyx-purge-legacy --dry-run
```

change nothing, while a real run quarantines only non-ONYX paths and writes a
restore manifest. It then restores the quarantine and verifies the old files
return without touching `~/.config/hypr/onyx` or
`~/.config/quickshell/onyx`.

For an end-to-end check that the installer wires the cleanup before deployment:

```sh
./install.sh --dry-run --purge-legacy --yes --no-deps --no-greetd --no-grub
./install.sh --purge-legacy --yes --no-deps --no-greetd --no-grub
```
