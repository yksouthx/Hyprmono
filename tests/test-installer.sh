#!/usr/bin/env bash
# Characterization tests for onyx/scripts/install.sh.
#
# Each scenario runs the installer in a throwaway HOME with stubbed system
# commands (sudo, pacman, systemctl, ...) and compares the normalized output,
# the resulting file tree and the backup manifest with golden files in
# tests/golden/installer/. The goldens pin what the installer does today, so a
# refactor that changes behavior fails here and an intended change is a visible
# diff in review.
#
#   tests/test-installer.sh                  compare against the goldens
#   tests/test-installer.sh --update-golden  rewrite the goldens (then review them)
#
# Nothing outside a temporary directory is modified: system phases (greetd,
# GRUB, packages) only run with --dry-run, and every system command is a stub.
set -Eeuo pipefail

REPO_ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
INSTALL="${ONYX_INSTALL_SCRIPT:-$REPO_ROOT/onyx/scripts/install.sh}"
GOLDEN_DIR="$REPO_ROOT/tests/golden/installer"
UPDATE=0
[[ "${1:-}" == "--update-golden" ]] && UPDATE=1

umask 022
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
STUBS="$WORK/stubs"
STUB_LOG="$WORK/commands.log"
STAMP_FILE="$WORK/stamp"
mkdir -p "$STUBS" "$GOLDEN_DIR"
: > "$STUB_LOG"
failures=0
checked=0

REAL_ID="$(command -v id)"
REAL_DATE="$(command -v date)"

# Host state the dry-run output depends on. The scenarios that show greetd and
# GRUB steps are skipped on a machine where those files already exist.
host_has_system_files() {
    [[ -e /etc/greetd/config.toml || -e /etc/default/grub || -e /boot/grub/themes/onyx ]]
}

make_stub() {
    local name="$1"
    shift
    printf '#!/usr/bin/env bash\n%s\n' "$*" > "$STUBS/$name"
    chmod +x "$STUBS/$name"
}

for name in sudo pacman systemctl grub-mkconfig yay paru; do
    make_stub "$name" "printf '$name %s\\n' \"\$*\" >> '$STUB_LOG'"
done
for name in greetd cage qs swww-daemon cargo onyx-core; do
    make_stub "$name" "exit 0"
done
make_stub id "[ \"\${1:-}\" = greeter ] && exit 1; exec '$REAL_ID' \"\$@\""
make_stub date "if [ \"\$*\" = '+%Y%m%d-%H%M%S' ]; then cat '$STAMP_FILE'; else exec '$REAL_DATE' \"\$@\"; fi"
printf '#!/usr/bin/env bash\nexit 0\n' > "$WORK/onyx-core-fake"
chmod +x "$WORK/onyx-core-fake"

normalize() {
    sed -E \
        -e 's/\x1b\[[0-9;]*m//g' \
        -e "s#$WORK#@WORK@#g" \
        -e "s#$REPO_ROOT#@REPO@#g" \
        -e '/targets Arch Linux; continuing in portable mode/d' \
        -e '/^cp: warning: behavior of -n/d'
}

# run_installer <home> <stamp> <args...>: prints normalized output and exit code.
run_installer() {
    local home="$1" stamp="$2"
    shift 2
    printf '%s\n' "$stamp" > "$STAMP_FILE"
    local rc=0 output
    output="$(
        env -u XDG_CONFIG_HOME -u XDG_DATA_HOME -u ONYX_TARGET_UID -u ONYX_TARGET_GID \
            HOME="$home" ONYX_TARGET_HOME="$home" ONYX_CORE_BINARY="${TEST_CORE:-$WORK/onyx-core-fake}" \
            PATH="$STUBS:$PATH" \
            bash "$INSTALL" "$@" 2>&1 < /dev/null
    )" || rc=$?
    printf '%s\n' "$output" | normalize
    printf 'exit: %s\n' "$rc"
}

tree_summary() {
    local home="$1"
    (
        cd "$home"
        # Copied directories are compared against the repository separately;
        # listing their contents here would make the golden churn with the repo.
        find . \( -path './.config/quickshell/onyx/*' -o -path './.config/hypr/onyx/*' \) -prune \
            -o -printf '%P\t%y\t%m\n' | grep -v '^[[:space:]]' | sort
    ) | normalize
}

manifest_summary() {
    local home="$1" manifest
    for manifest in "$home"/.local/share/onyx/backups/*/manifest.tsv; do
        [[ -f "$manifest" ]] || continue
        printf '# %s\n' "$(basename "$(dirname "$manifest")")"
        sort "$manifest"
    done | normalize
}

compare_golden() {
    local name="$1" actual="$2" golden="$GOLDEN_DIR/$1"
    checked=$((checked + 1))
    if ((UPDATE)); then
        cp "$actual" "$golden"
        printf 'updated %s\n' "$name"
        return
    fi
    if [[ ! -f "$golden" ]]; then
        printf 'FAIL %s: golden file is missing (run with --update-golden)\n' "$name"
        failures=$((failures + 1))
    elif diff -u "$golden" "$actual" > "$WORK/diff.txt"; then
        printf 'PASS %s\n' "$name"
    else
        printf 'FAIL %s\n' "$name"
        sed 's/^/    /' "$WORK/diff.txt" | head -40
        failures=$((failures + 1))
    fi
}

assert() {
    local description="$1"
    shift
    checked=$((checked + 1))
    if "$@" > /dev/null 2>&1; then
        printf 'PASS %s\n' "$description"
    else
        printf 'FAIL %s\n' "$description"
        failures=$((failures + 1))
    fi
}

new_home() {
    local home="$WORK/home-$1"
    rm -rf "$home"
    mkdir -p "$home"
    printf '%s' "$home"
}

# --- help and argument errors ---------------------------------------------
run_installer "$(new_home args)" 20260101-000001 --help > "$WORK/help.out"
compare_golden help.out "$WORK/help.out"
run_installer "$(new_home args)" 20260101-000001 --no-such-option > "$WORK/bad-option.out"
compare_golden bad-option.out "$WORK/bad-option.out"

# --- dry runs ---------------------------------------------------------------
home="$(new_home dry-minimal)"
run_installer "$home" 20260101-000001 --dry-run --no-deps --no-greetd --no-grub --skip-build \
    > "$WORK/dry-minimal.out"
compare_golden dry-minimal.out "$WORK/dry-minimal.out"
assert "dry run creates no files" test -z "$(find "$home" -mindepth 1 -print -quit)"

if host_has_system_files; then
    printf 'SKIP dry-run-full: this machine already has greetd/GRUB files that change the output\n'
else
    : > "$STUB_LOG"
    home="$(new_home dry-full)"
    run_installer "$home" 20260101-000001 --dry-run --optional cava,matugen > "$WORK/dry-full.out"
    compare_golden dry-full.out "$WORK/dry-full.out"
    assert "dry run executes no system command" test ! -s "$STUB_LOG"

    run_installer "$home" 20260101-000001 --dry-run --yes --no-deps --skip-build > "$WORK/dry-system.out"
    compare_golden dry-system.out "$WORK/dry-system.out"
    run_installer "$home" 20260101-000001 --dry-run > "$WORK/dry-build.out"
    compare_golden dry-build.out "$WORK/dry-build.out"
fi

# --- fresh install, re-run, forced replacement ---------------------------------
home="$(new_home fresh)"
flags=(--no-deps --no-greetd --no-grub --skip-build)
run_installer "$home" 20260101-000001 "${flags[@]}" > "$WORK/install-fresh.out"
compare_golden install-fresh.out "$WORK/install-fresh.out"
tree_summary "$home" > "$WORK/install-fresh.tree"
compare_golden install-fresh.tree "$WORK/install-fresh.tree"

assert "shell tree equals the repository" diff -r --exclude=.onyx "$REPO_ROOT/onyx/shell" "$home/.config/quickshell/onyx"
assert "hyprland modules equal the repository" diff -r --exclude=.onyx "$REPO_ROOT/onyx/config/hypr/onyx" "$home/.config/hypr/onyx"
assert "hyprland entry point equals the repository" cmp "$REPO_ROOT/onyx/config/hypr/hyprland.lua" "$home/.config/hypr/hyprland.lua"
for file in "$REPO_ROOT"/onyx/config/onyx/*.toml; do
    assert "config $(basename "$file") equals the repository" cmp "$file" "$home/.config/onyx/$(basename "$file")"
done
for script in onyx-launcher onyx-lock onyx-screenshot onyx-session onyx-doctor onyx-settings onyx-purge-legacy; do
    assert "installed $script equals the repository" cmp "$REPO_ROOT/onyx/scripts/$script" "$home/.local/bin/$script"
done
assert "ownership markers are written" test -f "$home/.config/onyx/.onyx" -a -f "$home/.config/hypr/onyx/.onyx" -a -f "$home/.config/quickshell/onyx/.onyx"

printf 'user edit\n' >> "$home/.config/onyx/shell.toml"
run_installer "$home" 20260101-000002 "${flags[@]}" > "$WORK/install-rerun.out"
compare_golden install-rerun.out "$WORK/install-rerun.out"
tree_summary "$home" > "$WORK/install-rerun.tree"
compare_golden install-rerun.tree "$WORK/install-rerun.tree"
assert "re-run keeps a user-edited config" grep -q '^user edit$' "$home/.config/onyx/shell.toml"

run_installer "$home" 20260101-000003 "${flags[@]}" --force-config > "$WORK/install-force.out"
compare_golden install-force.out "$WORK/install-force.out"
manifest_summary "$home" > "$WORK/install-force.manifest"
compare_golden install-force.manifest "$WORK/install-force.manifest"
assert "--force-config replaces the edited config" cmp "$REPO_ROOT/onyx/config/onyx/shell.toml" "$home/.config/onyx/shell.toml"
assert "--force-config left the previous config in a backup" grep -rq '^user edit$' "$home/.local/share/onyx/backups/20260101-000003/files"

# --- existing user configuration ---------------------------------------------------
home="$(new_home foreign)"
mkdir -p "$home/.config/onyx" "$home/.config/hypr" "$home/.config/quickshell/onyx"
printf 'foreign\n' > "$home/.config/onyx/shell.toml"
printf -- '-- my own config\n' > "$home/.config/hypr/hyprland.lua"
printf 'monitor=,preferred,auto,1\n' > "$home/.config/hypr/hyprland.conf"
run_installer "$home" 20260101-000001 "${flags[@]}" > "$WORK/install-foreign.out"
compare_golden install-foreign.out "$WORK/install-foreign.out"
tree_summary "$home" > "$WORK/install-foreign.tree"
compare_golden install-foreign.tree "$WORK/install-foreign.tree"
assert "existing user config is not overwritten" grep -q '^foreign$' "$home/.config/onyx/shell.toml"
assert "existing hyprland.lua is not overwritten" grep -q 'my own config' "$home/.config/hypr/hyprland.lua"
assert "unowned config directory gets no marker" test ! -f "$home/.config/onyx/.onyx"

home="$(new_home migrate)"
mkdir -p "$home/.config/hypr/onyx"
printf 'old\n' > "$home/.config/hypr/onyx/legacy.conf"
run_installer "$home" 20260101-000001 "${flags[@]}" > "$WORK/install-migrate.out"
compare_golden install-migrate.out "$WORK/install-migrate.out"
assert "old .conf modules are replaced by the Lua modules" test -f "$home/.config/hypr/onyx/init.lua" -a ! -e "$home/.config/hypr/onyx/legacy.conf"
assert "the replaced modules were backed up" test -f "$home/.local/share/onyx/backups/20260101-000001/files$home/.config/hypr/onyx/legacy.conf"

# --- package manifest ------------------------------------------------------------------
# The installer and `onyx-core inspect` share onyx/config/packages.tsv. Exercise
# the reader directly: the AUR branch and the missing-manifest guard cannot be
# reached through the stubbed end-to-end runs above.
manifest_probe() {
    ( # shellcheck disable=SC1091
      source "$REPO_ROOT/onyx/scripts/lib/common.sh"
      source "$REPO_ROOT/onyx/scripts/lib/phase-packages.sh"
      "$@" )
}
export REPO_ROOT
check_manifest() {
    ONYX_ROOT="$REPO_ROOT/onyx" manifest_probe manifest_packages "$1"
}
assert "manifest: the only AUR package is quickshell-git" test "$(check_manifest aur)" = "quickshell-git"
assert "manifest: optional packages are cava fuzzel hypridle matugen" \
    test "$(check_manifest optional | sort | tr '\n' ' ')" = "cava fuzzel hypridle matugen "
assert "manifest: default packages include the ones inspect never knew about" \
    bash -c "$(declare -f check_manifest manifest_probe); export REPO_ROOT='$REPO_ROOT'; check_manifest default | grep -qx pacman-contrib && check_manifest default | grep -qx xdg-utils"
assert "manifest: every row has five tab-separated fields" \
    test -z "$(awk -F'\t' '$0 !~ /^#/ && NF > 0 && NF != 5 { print NR }' "$REPO_ROOT/onyx/config/packages.tsv")"

undocumented=""
while IFS= read -r package; do
    grep -qF "\`$package\`" "$REPO_ROOT/onyx/docs/dependencies.md" || undocumented+="$package "
done < <(awk -F'\t' '$0 !~ /^#/ && NF == 5 { print $1 }' "$REPO_ROOT/onyx/config/packages.tsv")
assert "dependencies.md mentions every manifest package (missing: ${undocumented:-none})" test -z "$undocumented"

empty_root="$WORK/empty-root"
mkdir -p "$empty_root/config"
guard_output="$(
    ONYX_ROOT="$empty_root" DRY_RUN=1 ASSUME_YES=0 INSTALL_DEPS=1 OPTIONAL_PACKAGES="" PATH="$STUBS:$PATH" \
        manifest_probe phase_packages 2>&1
)"
checked=$((checked + 1))
if grep -q 'Package manifest .* not found; skipping package installation' <<< "$guard_output" \
    && ! grep -q 'pacman -S' <<< "$guard_output"; then
    printf 'PASS a missing manifest skips package installation with a warning\n'
else
    printf 'FAIL a missing manifest skips package installation with a warning\n'
    failures=$((failures + 1))
fi

# --- profiles and detection ------------------------------------------------------------
# onyx/config/profiles.tsv lists the profiles; `onyx-core inspect --shell` reports
# the machine. Neither needs the real binary here: a stand-in core answers
# `inspect --shell` with canned lines, and the installer must treat those lines
# as data.
make_detect_core() {
    local name="$1" core="$WORK/core-$1"
    shift
    {
        printf '#!/usr/bin/env bash\n'
        printf 'if [[ "${1:-}" == inspect ]]; then\ncat <<'"'"'LINES'"'"'\n'
        printf '%s\n' "$@"
        printf 'LINES\nfi\nexit 0\n'
    } > "$core"
    chmod +x "$core"
    printf '%s' "$core"
}
core_balanced="$(make_detect_core balanced display_manager=greetd memory_total_mib=7800 logical_cores=4 hyprland_version=0.54.0 quickshell_version=0.2.1 recommended_profile=balanced 'recommended_reason=7800 MiB of RAM and 4 logical cores are above the low-resource thresholds')"
core_sddm="$(make_detect_core sddm display_manager=sddm memory_total_mib=7800 logical_cores=4 hyprland_installed=yes quickshell_installed=no recommended_profile=balanced 'recommended_reason=above the thresholds')"
core_lowmem="$(make_detect_core lowmem display_manager=none memory_total_mib=3000 logical_cores=4 recommended_profile=minimal 'recommended_reason=3000 MiB of RAM is at or below the 4096 MiB threshold')"
core_junk="$(make_detect_core junk 'this is not key=value output' recommended_profile=turbo)"

run_installer "$(new_home args)" 20260101-000001 --profile bogus > "$WORK/bad-profile.out"
compare_golden bad-profile.out "$WORK/bad-profile.out"
run_installer "$(new_home args)" 20260101-000001 --profile > "$WORK/profile-missing.out"
compare_golden profile-missing.out "$WORK/profile-missing.out"
assert "gaming cannot be chosen at install time" \
    bash -c "! bash '$INSTALL' --dry-run --profile gaming >/dev/null 2>&1"

home="$(new_home profile-dry)"
run_installer "$home" 20260101-000001 --dry-run --no-greetd --no-grub --skip-build --profile visual > "$WORK/dry-profile-visual.out"
compare_golden dry-profile-visual.out "$WORK/dry-profile-visual.out"
assert "dry-run --profile visual adds cava to the package list" grep -q 'pacman -S .*cava' "$WORK/dry-profile-visual.out"
assert "dry-run --profile creates no files" test -z "$(find "$home" -mindepth 1 -print -quit)"
run_installer "$home" 20260101-000001 --dry-run --no-greetd --no-grub --skip-build --no-deps --profile minimal > "$WORK/dry-profile-minimal.out"
compare_golden dry-profile-minimal.out "$WORK/dry-profile-minimal.out"
assert "minimal installs no extra package" bash -c "! grep -q 'adds optional packages' '$WORK/dry-profile-minimal.out'"

# A fresh install with --profile writes exactly one line differently.
home="$(new_home profile-minimal)"
run_installer "$home" 20260101-000001 "${flags[@]}" --profile minimal > "$WORK/install-profile-minimal.out"
compare_golden install-profile-minimal.out "$WORK/install-profile-minimal.out"
assert "--profile minimal sets the mode" grep -q '^mode = "minimal"' "$home/.config/onyx/settings.toml"
assert "the comment after the mode survives" grep -q '^mode = "minimal" *# balanced | visual | minimal | gaming$' "$home/.config/onyx/settings.toml"
assert "only the mode line differs from the shipped settings.toml" \
    test "$(diff "$REPO_ROOT/onyx/config/onyx/settings.toml" "$home/.config/onyx/settings.toml" | grep -c '^[<>]')" = 2
assert "a fresh install has nothing to back up for settings.toml" \
    test ! -e "$home/.local/share/onyx/backups/20260101-000001/manifest.tsv"
assert "the profile is reported to the user" grep -q 'Profile: minimal' "$WORK/install-profile-minimal.out"

# An existing, edited settings.toml: --profile changes the mode and nothing else.
printf 'custom_key = 42\n' >> "$home/.config/onyx/settings.toml"
run_installer "$home" 20260101-000002 "${flags[@]}" --profile visual > "$WORK/install-profile-existing.out"
compare_golden install-profile-existing.out "$WORK/install-profile-existing.out"
assert "--profile on an existing config changes the mode" grep -q '^mode = "visual"' "$home/.config/onyx/settings.toml"
assert "--profile keeps the user's other settings" grep -q '^custom_key = 42$' "$home/.config/onyx/settings.toml"
assert "the previous settings.toml was backed up" grep -q '^mode = "minimal"' "$home/.local/share/onyx/backups/20260101-000002/files$home/.config/onyx/settings.toml"
assert "the backup is listed for --restore" grep -q 'settings.toml' "$home/.local/share/onyx/backups/20260101-000002/manifest.tsv"

run_installer "$home" 20260101-000003 "${flags[@]}" > "$WORK/install-profile-keep.out"
compare_golden install-profile-keep.out "$WORK/install-profile-keep.out"
assert "a re-run without --profile keeps the profile" grep -q '^mode = "visual"' "$home/.config/onyx/settings.toml"
run_installer "$home" 20260101-000004 "${flags[@]}" --profile visual > "$WORK/install-profile-same.out"
assert "choosing the current profile again does not touch settings.toml" \
    bash -c "! grep -q settings.toml '$home/.local/share/onyx/backups/20260101-000004/manifest.tsv'"

# A config directory ONYX does not own is never edited.
home="$(new_home profile-foreign)"
mkdir -p "$home/.config/onyx"
printf 'mode = "gaming"\n' > "$home/.config/onyx/settings.toml"
run_installer "$home" 20260101-000001 "${flags[@]}" --profile minimal > "$WORK/install-profile-foreign.out"
compare_golden install-profile-foreign.out "$WORK/install-profile-foreign.out"
assert "an unowned settings.toml keeps its mode" grep -q '^mode = "gaming"$' "$home/.config/onyx/settings.toml"

# Without --profile, a run that cannot ask keeps the shipped default and says so.
home="$(new_home profile-yes)"
TEST_CORE="$core_lowmem" run_installer "$home" 20260101-000001 "${flags[@]}" --yes > "$WORK/install-profile-yes.out"
assert "--yes without --profile keeps the shipped default" grep -q '^mode = "balanced"' "$home/.config/onyx/settings.toml"
assert "--yes says which profile auto would have chosen" grep -q 'auto would choose minimal' "$WORK/install-profile-yes.out"
assert "--yes does not claim that a real run asks" bash -c "! grep -q 'a real run asks' '$WORK/install-profile-yes.out'"

# --profile auto follows the suggestion, or says why it cannot.
home="$(new_home profile-auto)"
TEST_CORE="$core_lowmem" run_installer "$home" 20260101-000001 --dry-run --no-deps --no-greetd --no-grub --skip-build --profile auto > "$WORK/dry-profile-auto.out"
compare_golden dry-profile-auto.out "$WORK/dry-profile-auto.out"
run_installer "$home" 20260101-000001 --dry-run --no-deps --no-greetd --no-grub --skip-build --profile auto > "$WORK/dry-profile-auto-blind.out"
compare_golden dry-profile-auto-blind.out "$WORK/dry-profile-auto-blind.out"

# Interactive: the prompt needs a terminal, so run the installer under a pty.
run_installer_tty() {
    local home="$1" stamp="$2" answer="$3"
    shift 3
    printf '%s\n' "$stamp" > "$STAMP_FILE"
    env -u XDG_CONFIG_HOME -u XDG_DATA_HOME -u ONYX_TARGET_UID -u ONYX_TARGET_GID \
        HOME="$home" ONYX_TARGET_HOME="$home" ONYX_CORE_BINARY="${TEST_CORE:-$WORK/onyx-core-fake}" \
        PATH="$STUBS:$PATH" \
        timeout 60 python3 - "$answer" bash "$INSTALL" "$@" <<'PY' 2>&1 | normalize
import os, pty, sys
answer, command = sys.argv[1], sys.argv[2:]
pid, fd = pty.fork()
if pid == 0:
    os.execvp(command[0], command)
seen, sent = b"", False
while True:
    try:
        chunk = os.read(fd, 4096)
    except OSError:
        break
    if not chunk:
        break
    seen += chunk
    if not sent and b"Profile [" in seen:
        os.write(fd, (answer + "\n").encode())
        sent = True
_, status = os.waitpid(pid, 0)
sys.stdout.write(seen.decode(errors="replace").replace("\r\n", "\n"))
sys.exit(os.waitstatus_to_exitcode(status))
PY
}
home="$(new_home prompt-typed)"
run_installer_tty "$home" 20260101-000001 minimal "${flags[@]}" > "$WORK/prompt-typed.out" || true
assert "the prompt lists every install-time profile" bash -c "grep -q '^Profiles:' '$WORK/prompt-typed.out' && grep -q '^  minimal ' '$WORK/prompt-typed.out' && ! grep -q '^  gaming ' '$WORK/prompt-typed.out'"
assert "a typed answer is applied" grep -q '^mode = "minimal"' "$home/.config/onyx/settings.toml"
home="$(new_home prompt-default)"
TEST_CORE="$core_lowmem" run_installer_tty "$home" 20260101-000001 "" "${flags[@]}" > "$WORK/prompt-default.out" || true
assert "Enter takes the suggested profile" grep -q '^mode = "minimal"' "$home/.config/onyx/settings.toml"
assert "the suggestion is marked as the default" grep -q '^  minimal .*\[default\]$' "$WORK/prompt-default.out"
home="$(new_home prompt-bogus)"
run_installer_tty "$home" 20260101-000001 turbo "${flags[@]}" > "$WORK/prompt-bogus.out" || true
assert "an unknown answer falls back to the default" grep -q '^mode = "balanced"' "$home/.config/onyx/settings.toml"
assert "an unknown answer is reported" grep -q "Unknown profile 'turbo'" "$WORK/prompt-bogus.out"
home="$(new_home prompt-existing)"
run_installer "$home" 20260101-000001 "${flags[@]}" > /dev/null
run_installer_tty "$home" 20260101-000002 minimal "${flags[@]}" > "$WORK/prompt-existing.out" || true
assert "an existing install is not asked again" bash -c "! grep -q 'Profile \[' '$WORK/prompt-existing.out'"
assert "an existing install keeps its profile" grep -q '^mode = "balanced"' "$home/.config/onyx/settings.toml"

# Detection drives the greetd step. greetd is only ever enabled by this script
# when nothing else is, or when a person agrees to replace the other manager.
if host_has_system_files; then
    printf 'SKIP detection-greetd: this machine already has greetd/GRUB files that change the output\n'
else
    home="$(new_home detect-sddm)"
    TEST_CORE="$core_sddm" run_installer "$home" 20260101-000001 --dry-run --yes --no-deps --no-grub --skip-build > "$WORK/dry-detect-sddm.out"
    compare_golden dry-detect-sddm.out "$WORK/dry-detect-sddm.out"
    assert "sddm active: greetd is configured but not enabled under --yes" \
        bash -c "! grep -q '+ sudo systemctl enable' '$WORK/dry-detect-sddm.out' && grep -q 'greetd is configured but not enabled' '$WORK/dry-detect-sddm.out'"
    TEST_CORE="$core_balanced" run_installer "$home" 20260101-000001 --dry-run --yes --no-deps --no-grub --skip-build > "$WORK/dry-detect-greetd.out"
    compare_golden dry-detect-greetd.out "$WORK/dry-detect-greetd.out"
    assert "greetd already active: it is enabled as before" grep -q 'systemctl enable greetd' "$WORK/dry-detect-greetd.out"
    TEST_CORE="$core_lowmem" run_installer "$home" 20260101-000001 --dry-run --yes --no-deps --no-grub --skip-build > "$WORK/dry-detect-none.out"
    assert "no login manager active: it is enabled as before" grep -q 'systemctl enable greetd' "$WORK/dry-detect-none.out"
fi

# Detection output is data. A core that predates detection, or one that prints
# hostile lines, must neither stop the install nor be executed.
TEST_CORE="$core_junk" run_installer "$(new_home detect-junk)" 20260101-000001 --dry-run --no-deps --no-greetd --no-grub --skip-build > "$WORK/dry-detect-junk.out"
assert "an unusable detection report is ignored" bash -c "! grep -q 'detected:' '$WORK/dry-detect-junk.out' && grep -q '^exit: 0$' '$WORK/dry-detect-junk.out'"
core_hostile="$(make_detect_core hostile "display_manager=\$(touch $WORK/pwned)" 'memory_total_mib=1;touch /tmp/onyx-pwned' 'unknown_key=value' recommended_profile=balanced 'recommended_reason=ok')"
TEST_CORE="$core_hostile" run_installer "$(new_home detect-hostile)" 20260101-000001 --dry-run --no-deps --no-greetd --no-grub --skip-build > "$WORK/dry-detect-hostile.out"
assert "detection output is never executed" test ! -e "$WORK/pwned" -a ! -e /tmp/onyx-pwned
assert "hostile values are shown literally" grep -qF 'login manager $(touch' "$WORK/dry-detect-hostile.out"
control_probe() {
    ( # shellcheck disable=SC1091
      source "$REPO_ROOT/onyx/scripts/lib/common.sh"
      source "$REPO_ROOT/onyx/scripts/lib/phase-profile.sh"
      ONYX_ROOT="$REPO_ROOT/onyx" CONFIG_HOME="$WORK/none" BIN_DIR="$WORK/none" \
          ONYX_CORE_BINARY="$1" phase_detect >/dev/null 2>&1
      printf '%s' "$DETECT_DISPLAY_MANAGER" )
}
core_escape="$(make_detect_core escape "$(printf 'display_manager=sd\033[31mdm\a')" recommended_profile=balanced 'recommended_reason=ok')"
assert "control characters are removed from detected values" \
    bash -c "$(declare -f control_probe); REPO_ROOT='$REPO_ROOT'; WORK='$WORK'; v=\"\$(control_probe '$core_escape')\"; [[ \"\$v\" == 'sd[31mdm' ]]"

# settings.toml reading and rewriting.
settings_probe() {
    ( # shellcheck disable=SC1091
      source "$REPO_ROOT/onyx/scripts/lib/common.sh"
      source "$REPO_ROOT/onyx/scripts/lib/phase-profile.sh"
      "$@" )
}
toml="$WORK/settings-probe.toml"
printf 'theme = "x"\nmode = "balanced"   # keep me\n[other]\nmode = "not-this-one"\n' > "$toml"
assert "settings_mode reads the top-level key" test "$(settings_probe settings_mode "$toml")" = balanced
settings_probe settings_set_mode "$toml" minimal
assert "settings_set_mode changes the top-level key and keeps its comment" grep -q '^mode = "minimal"  # keep me$' "$toml"
assert "settings_set_mode leaves other tables alone" grep -q '^mode = "not-this-one"$' "$toml"
printf '[general]\nmode = "visual"\n[shell]\nmode = "x"\n' > "$toml"
assert "settings_mode reads a [general] table" test "$(settings_probe settings_mode "$toml")" = visual
settings_probe settings_set_mode "$toml" minimal
assert "settings_set_mode edits [general] only" test "$(grep -c '"minimal"' "$toml")" = 1
printf '[shell]\nmode = "x"\n' > "$toml"
assert "settings_mode finds nothing outside the right tables" test -z "$(settings_probe settings_mode "$toml")"
checked=$((checked + 1))
if settings_probe settings_set_mode "$toml" minimal 2>/dev/null; then
    printf 'FAIL settings_set_mode refuses a file without a mode key\n'
    failures=$((failures + 1))
else
    printf 'PASS settings_set_mode refuses a file without a mode key\n'
fi
assert "the manifest offers the profiles the usage text names" \
    bash -c "for n in \$(awk -F'\t' '\$0 !~ /^#/ && \$2 == \"yes\" { print \$1 }' '$REPO_ROOT/onyx/config/profiles.tsv'); do grep -q \"\$n\" <<< \"\$(bash '$INSTALL' --help)\" || exit 1; done"

# --- GRUB defaults editor ----------------------------------------------------------
# The installer edits /etc/default/grub through lib/grub-defaults.py. It cannot
# run against the real file in a test, so check it on a sample.
grub_sample="$WORK/grub-sample"
printf 'GRUB_DEFAULT=0\nGRUB_TIMEOUT=3\n#GRUB_THEME="/old"\nGRUB_CMDLINE_LINUX_DEFAULT="quiet splash"\nGRUB_TERMINAL_OUTPUT=console\n' > "$grub_sample"
python3 "$REPO_ROOT/onyx/scripts/lib/grub-defaults.py" "$grub_sample"
cp "$grub_sample" "$WORK/grub-defaults.out"
compare_golden grub-defaults.out "$WORK/grub-defaults.out"
cp "$grub_sample" "$WORK/grub-sample-once"
python3 "$REPO_ROOT/onyx/scripts/lib/grub-defaults.py" "$grub_sample"
assert "GRUB defaults editor is idempotent" cmp "$WORK/grub-sample-once" "$grub_sample"
assert "GRUB defaults editor keeps unrelated lines" grep -q '^GRUB_CMDLINE_LINUX_DEFAULT="quiet splash"$' "$grub_sample"

if ((UPDATE)); then
    printf 'golden files updated in %s; review them before committing\n' "${GOLDEN_DIR#"$REPO_ROOT"/}"
    exit 0
fi
if ((failures)); then
    printf '%d of %d installer checks failed\n' "$failures" "$checked" >&2
    exit 1
fi
printf 'installer characterization checks passed (%d)\n' "$checked"
