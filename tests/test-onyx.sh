#!/usr/bin/env bash
set -Eeuo pipefail

REPO_ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
readonly REPO_ROOT
TEMP_DIR="$(mktemp -d)"
readonly TEMP_DIR
trap 'rm -rf -- "$TEMP_DIR"' EXIT

fail() {
    printf 'FAIL: %s\n' "$*" >&2
    exit 1
}

# Shell entry points must parse.
while IFS= read -r script; do
    bash -n "$script"
done < <(find "$REPO_ROOT/onyx/scripts" -maxdepth 1 -type f | sort; find "$REPO_ROOT/onyx/scripts/lib" -type f -name '*.sh' | sort)
python3 -m py_compile "$REPO_ROOT/onyx/scripts/lib/grub-defaults.py"
find "$REPO_ROOT/onyx/scripts/lib" -name __pycache__ -type d -prune -exec rm -rf {} +

# TOML configuration must parse.
python3 - "$REPO_ROOT" <<'PY'
import pathlib
import sys
import tomllib

root = pathlib.Path(sys.argv[1])
for path in sorted((root / "onyx/config/onyx").glob("*.toml")):
    with path.open("rb") as handle:
        tomllib.load(handle)
PY

# Hyprland Lua modules must parse and load against a recording stub.
if command -v lua >/dev/null 2>&1; then
    while IFS= read -r module; do
        lua -e 'local chunk, err = loadfile(); if not chunk then error(err) end' < "$module"
    done < <(find "$REPO_ROOT/onyx/config/hypr" -name '*.lua' -type f | sort)
    lua "$REPO_ROOT/tests/hypr-lua-check.lua" "$REPO_ROOT"
else
    printf 'SKIP: lua is not installed; Hyprland Lua checks were not run\n' >&2
fi

# The QML singletons must expose every property and function they use.
python3 - "$REPO_ROOT/onyx/shell" <<'PY'
import pathlib
import re
import sys

root = pathlib.Path(sys.argv[1])
files = sorted(root.rglob("*.qml"))
singletons = {
    "Settings": root / "Settings.qml",
    "Theme": root / "Theme.qml",
    "Onyx": root / "Onyx.qml",
    "Backend": root / "Backend.qml",
    "Wallpaper": root / "Wallpaper.qml",
    "Notifications": root / "Notifications.qml",
    "Widgets": root / "Widgets.qml",
}
for name, path in singletons.items():
    text = path.read_text()
    members = set(re.findall(r"property\s+(?:readonly\s+)?[\w<>]+\s+(\w+)", text))
    members |= set(re.findall(r"function\s+(\w+)", text))
    used = set()
    for file in files:
        used |= set(re.findall(r"\b" + re.escape(name) + r"\.(\w+)", file.read_text()))
    missing = sorted(used - members)
    if missing:
        raise SystemExit(f"{name} is missing: {', '.join(missing)}")

for file in files:
    text = file.read_text()
    if re.search(r"\broot\.", text) and not re.search(r"\bid:\s*root\b", text):
        raise SystemExit(f"{file} uses root without id: root")

    imports = {
        "Quickshell": "Quickshell",
        "IconImage": "Quickshell.Widgets",
        "WlrLayershell": "Quickshell.Wayland",
        "WlrLayer": "Quickshell.Wayland",
        "WlSessionLock": "Quickshell.Wayland",
        "Mpris": "Quickshell.Services.Mpris",
        "UPower": "Quickshell.Services.UPower",
        "Networking": "Quickshell.Networking",
        "SystemTray": "Quickshell.Services.SystemTray",
        "Pipewire": "Quickshell.Services.Pipewire",
        "Hyprland": "Quickshell.Hyprland",
        "NotificationServer": "Quickshell.Services.Notifications",
        "PamContext": "Quickshell.Services.Pam",
        "Greetd": "Quickshell.Services.Greetd",
    }
    for symbol, module in imports.items():
        if not re.search(r"\b" + symbol + r"\b\s*[.(]", text):
            continue
        if symbol == "Quickshell":
            if not re.search(r"^import Quickshell$", text, re.MULTILINE):
                raise SystemExit(f"{file} uses Quickshell without import Quickshell")
        elif module not in text:
            raise SystemExit(f"{file} uses {symbol} without import {module}")

PY

# ONYX must not depend on the inherited Niri or SDDM implementations. Detecting
# which login manager is active is not a dependency on SDDM (the specification
# requires it), so the read-only detection module may name it. Nothing else may
# yet; SDDM support (Patch 4) will need to revisit this list.
if [[ ! -f "$REPO_ROOT/onyx/rust-core/src/detect.rs" ]]; then
    fail "the detection module is missing"
fi
if grep -n -E '\bniri\b' "$REPO_ROOT/onyx/rust-core/src/detect.rs"; then
    fail "ONYX still contains a Niri or SDDM dependency"
fi
if grep -R -n -E '\b(niri|sddm)\b' \
    --exclude='onyx-purge-legacy' \
    --exclude='detect.rs' \
    "$REPO_ROOT/onyx/config" \
    "$REPO_ROOT/onyx/scripts" \
    "$REPO_ROOT/onyx/greetd" \
    "$REPO_ROOT/onyx/sessions" \
    "$REPO_ROOT/onyx/greeter" \
    "$REPO_ROOT/onyx/shell" \
    "$REPO_ROOT/onyx/rust-core/src" 2>/dev/null; then
    fail "ONYX still contains a Niri or SDDM dependency"
fi

grep -q 'IpcHandler' "$REPO_ROOT/onyx/shell/shell.qml" || fail "shell IPC target is missing"
grep -q 'qs -c onyx' "$REPO_ROOT/onyx/config/hypr/onyx/autostart.lua" || fail "Hyprland does not start the ONYX shell"
test ! -e "$REPO_ROOT/onyx/config/hypr/conf" || fail "the old Hyprland conf tree is still present"
grep -q 'qs -p /usr/share/onyx/greeter/shell.qml' "$REPO_ROOT/onyx/greetd/config.toml" || fail "greeter command is missing"
grep -q 'ONYX' "$REPO_ROOT/onyx/grub/theme.txt" || fail "GRUB theme is missing"
test -f "$REPO_ROOT/onyx/assets/wall.webp" || fail "default wallpaper is missing"
test ! -e "$REPO_ROOT/onyx/systemd" || fail "uninstalled systemd alternative is still present"

# The abandoned desktop tree must not return alongside ONYX.
for legacy in assets config docs scripts test_install.sh; do
    [[ ! -e "$REPO_ROOT/$legacy" ]] || fail "legacy root path is still present: $legacy"
done
for legacy in test-caffyne-patch.sh test-cli.sh test-desktop-autostart.sh \
    test-desktop-configs.sh test-desktop-diagnostics.sh test-helper-scripts.sh \
    test-hyprland-lua-load.py test-idle-shell-selection.sh test-install-config.sh \
    test-installer-launch.sh test-migrate.sh test-niri-config.sh \
    test-performance.sh test-repo-hygiene.sh test-settings-command.sh \
    test-shell-launch.sh test-test-install.sh test-uninstall.sh \
    test-widget-visibility.py; do
    [[ ! -e "$REPO_ROOT/tests/$legacy" ]] || fail "legacy test is still present: $legacy"
done

if git -C "$REPO_ROOT" rev-parse --git-dir >/dev/null 2>&1; then
    while IFS= read -r script; do
        relative="${script#"$REPO_ROOT"/}"
        mode="$(git -C "$REPO_ROOT" ls-files -s -- "$relative" | awk '{print $1}')"
        [[ -z "$mode" || "$mode" == 100755 ]] || fail "script is not executable in git: $relative"
    done < <(find "$REPO_ROOT/onyx/scripts" -maxdepth 1 -type f; printf '%s\n' "$REPO_ROOT/install.sh" "$REPO_ROOT/uninstall.sh")
fi

# Dry-run must not write into the user's home.
home="$TEMP_DIR/home"
config="$TEMP_DIR/config"
data="$TEMP_DIR/data"
mkdir -p "$home" "$config" "$data"
HOME="$home" XDG_CONFIG_HOME="$config" XDG_DATA_HOME="$data" \
    "$REPO_ROOT/install.sh" --dry-run --no-deps --no-greetd --no-grub > "$TEMP_DIR/install.out"
grep -q 'quickshell/onyx' "$TEMP_DIR/install.out" || fail "dry run did not plan the shell install"
[[ ! -e "$config/quickshell" ]] || fail "dry run wrote shell files"

# Legacy quarantine must remove old rice state, preserve ONYX state and restore.
legacy_home="$TEMP_DIR/legacy-home"
legacy_config="$TEMP_DIR/legacy-config"
legacy_data="$TEMP_DIR/legacy-data"
mkdir -p "$legacy_home" "$legacy_config/niri" "$legacy_config/caffyne-shell" \
    "$legacy_config/hypr/onyx" "$legacy_config/quickshell/onyx" "$legacy_data"
printf 'niri\n' > "$legacy_config/niri/config.kdl"
printf 'caffyne\n' > "$legacy_config/caffyne-shell/main.py"
printf 'old hypr\n' > "$legacy_config/hypr/old.conf"
printf -- '-- ONYX Hyprland entry point.\nrequire("onyx.init")\n' > "$legacy_config/hypr/hyprland.lua"
printf 'onyx\n' > "$legacy_config/hypr/onyx/.onyx"
printf 'onyx\n' > "$legacy_config/quickshell/onyx/.onyx"

HOME="$legacy_home" XDG_CONFIG_HOME="$legacy_config" XDG_DATA_HOME="$legacy_data" \
    "$REPO_ROOT/onyx/scripts/onyx-purge-legacy" --dry-run --list > "$TEMP_DIR/purge-list.out"
grep -Fq "$legacy_config/niri" "$TEMP_DIR/purge-list.out" || fail "purge did not list Niri state"
[[ -e "$legacy_config/niri/config.kdl" ]] || fail "purge dry run removed Niri state"

HOME="$legacy_home" XDG_CONFIG_HOME="$legacy_config" XDG_DATA_HOME="$legacy_data" \
    "$REPO_ROOT/onyx/scripts/onyx-purge-legacy" --yes > "$TEMP_DIR/purge.out"
[[ ! -e "$legacy_config/niri" ]] || fail "purge did not remove Niri state"
[[ ! -e "$legacy_config/caffyne-shell" ]] || fail "purge did not remove Caffyne state"
[[ ! -e "$legacy_config/hypr/old.conf" ]] || fail "purge did not remove legacy Hyprland state"
test -f "$legacy_config/hypr/onyx/.onyx" || fail "purge removed ONYX Hyprland state"
test -f "$legacy_config/quickshell/onyx/.onyx" || fail "purge removed ONYX shell state"
test -f "$legacy_config/hypr/hyprland.lua" || fail "purge removed the ONYX Lua entry point"
purge_backup="$(find "$legacy_data/onyx/backups" -mindepth 1 -maxdepth 1 -type d -name 'legacy-*' | sort | tail -n1)"
[[ -n "$purge_backup" && -f "$purge_backup/manifest.tsv" ]] || fail "purge did not write a restore manifest"

HOME="$legacy_home" XDG_CONFIG_HOME="$legacy_config" XDG_DATA_HOME="$legacy_data" \
    "$REPO_ROOT/onyx/scripts/onyx-purge-legacy" --restore "$purge_backup" > "$TEMP_DIR/purge-restore.out"
test -f "$legacy_config/niri/config.kdl" || fail "purge restore did not restore Niri state"
test -f "$legacy_config/hypr/old.conf" || fail "purge restore did not restore legacy Hyprland state"

# Portable install must place the shell where Quickshell looks for `-c onyx`.
HOME="$home" XDG_CONFIG_HOME="$config" XDG_DATA_HOME="$data" \
    "$REPO_ROOT/install.sh" --no-deps --no-greetd --no-grub --skip-build > "$TEMP_DIR/install.out"
test -f "$config/quickshell/onyx/shell.qml" || fail "installed shell.qml is missing"
test -f "$config/hypr/onyx/init.lua" || fail "installed Hyprland Lua modules are missing"
test -f "$config/hypr/onyx/autostart.lua" || fail "installed Hyprland autostart module is missing"
test -f "$config/hypr/hyprland.lua" || fail "installed Hyprland Lua entry point is missing"
test -f "$config/quickshell/onyx/.onyx" || fail "installed shell ownership marker is missing"
test -f "$config/hypr/onyx/.onyx" || fail "installed Hyprland ownership marker is missing"
test -f "$config/onyx/.onyx" || fail "installed config ownership marker is missing"
test -f "$home/Pictures/onyx/wallpapers/onyx-default.webp" || fail "default wallpaper was not installed"

# Upgrading an ONYX-owned .conf tree must back it up and install the Lua tree.
upgrade_home="$TEMP_DIR/upgrade-home"
upgrade_config="$TEMP_DIR/upgrade-config"
upgrade_data="$TEMP_DIR/upgrade-data"
mkdir -p "$upgrade_home" "$upgrade_config/hypr/onyx" "$upgrade_data"
printf 'exec-once = qs -c onyx\n' > "$upgrade_config/hypr/onyx/autostart.conf"
HOME="$upgrade_home" XDG_CONFIG_HOME="$upgrade_config" XDG_DATA_HOME="$upgrade_data" \
    "$REPO_ROOT/install.sh" --no-deps --no-greetd --no-grub --skip-build > "$TEMP_DIR/upgrade.out"
test -f "$upgrade_config/hypr/onyx/init.lua" || fail "upgrade did not install Lua modules"
test -f "$upgrade_config/hypr/onyx/.onyx" || fail "upgrade did not claim the migrated Hyprland tree"
test -f "$upgrade_config/hypr/hyprland.lua" || fail "upgrade did not install the Lua entry point"
find "$upgrade_data/onyx/backups" -name autostart.conf -print -quit | grep -q . \
    || fail "upgrade did not back up the old Hyprland tree"

mkdir -p "$home/.local/state/onyx"
HOME="$home" XDG_CONFIG_HOME="$config" XDG_DATA_HOME="$data" XDG_STATE_HOME="$home/.local/state" \
    "$REPO_ROOT/uninstall.sh" --dry-run > "$TEMP_DIR/uninstall.out"
grep -Fq "rm -rf $config/quickshell/onyx" "$TEMP_DIR/uninstall.out" || fail "uninstall did not plan to remove the ONYX shell"
grep -Fq "rm -rf $home/.local/state/onyx" "$TEMP_DIR/uninstall.out" || fail "uninstall did not plan to remove ONYX update state"
grep -Fq "rm -rf $config/hypr/onyx" "$TEMP_DIR/uninstall.out" || fail "uninstall did not plan to remove the ONYX Hyprland modules"
grep -Fq "rm -f $config/hypr/hyprland.lua" "$TEMP_DIR/uninstall.out" || fail "uninstall did not plan to remove the ONYX Lua entry point"

foreign="$TEMP_DIR/foreign"
mkdir -p "$foreign/quickshell/onyx" "$foreign/hypr/onyx" "$foreign/onyx"
printf 'foreign\n' > "$foreign/quickshell/onyx/keep"
HOME="$TEMP_DIR/foreign-home" XDG_CONFIG_HOME="$foreign" XDG_DATA_HOME="$TEMP_DIR/foreign-data" \
    "$REPO_ROOT/uninstall.sh" --dry-run > "$TEMP_DIR/foreign-uninstall.out"
if grep -Fq "rm -rf $foreign/quickshell/onyx" "$TEMP_DIR/foreign-uninstall.out" \
    || grep -Fq "rm -rf $foreign/hypr/onyx" "$TEMP_DIR/foreign-uninstall.out" \
    || grep -Fq "rm -rf $foreign/onyx" "$TEMP_DIR/foreign-uninstall.out"; then
    fail "uninstall would remove configuration it does not own"
fi

if command -v shellcheck >/dev/null 2>&1; then
    shell_files=(
        "$REPO_ROOT/install.sh"
        "$REPO_ROOT/uninstall.sh"
        "$REPO_ROOT/tests/test-onyx.sh"
        "$REPO_ROOT/tests/test-installer.sh"
    )
    while IFS= read -r file; do
        shell_files+=("$file")
    done < <(find "$REPO_ROOT/onyx/scripts" -maxdepth 1 -type f | sort; find "$REPO_ROOT/onyx/scripts/lib" -type f -name '*.sh' | sort)
    shellcheck -S warning "${shell_files[@]}"
fi

if command -v cargo >/dev/null 2>&1; then
    (
        cd "$REPO_ROOT/onyx/rust-core"
        cargo fmt --check
        cargo test --locked --quiet
    )
fi

python3 "$REPO_ROOT/tests/test-onyx-features.py"
python3 "$REPO_ROOT/tests/test-profiles.py"
bash "$REPO_ROOT/tests/test-installer.sh"
python3 "$REPO_ROOT/tests/test-qml-gate.py"
python3 "$REPO_ROOT/tests/check-doc-links.py"

printf 'ONYX structure, configuration, installer, UI and backend checks passed.\n'
