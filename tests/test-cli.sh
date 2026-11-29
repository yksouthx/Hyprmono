#!/usr/bin/env bash

set -Eeuo pipefail

REPO_ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
readonly REPO_ROOT
TEMP_DIR="$(mktemp -d)"
readonly TEMP_DIR
trap 'rm -rf -- "$TEMP_DIR"' EXIT

fake_repo="$TEMP_DIR/repo"
mkdir -p "$fake_repo/.git" "$fake_repo/scripts" "$fake_repo/config"
cat > "$fake_repo/scripts/install.sh" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$@" > "$CLI_ARGS"
EOF

CLI_ARGS="$TEMP_DIR/install-args" HYPRMONO_REPO="$fake_repo" \
    bash "$REPO_ROOT/scripts/hyprmono.sh" install --dry-run --no-cleanup
[[ "$(< "$TEMP_DIR/install-args")" == $'--dry-run\n--no-cleanup' ]]

isolated="$TEMP_DIR/isolated"
mkdir -p "$isolated/scripts"
cp "$REPO_ROOT/scripts/hyprmono.sh" "$isolated/scripts/hyprmono.sh"
if HOME="$TEMP_DIR/no-repo-home" \
    bash "$isolated/scripts/hyprmono.sh" update >"$TEMP_DIR/update-error.out" 2>&1; then
    echo "update must fail when no HyprMono repository is available" >&2
    exit 1
fi
grep -q 'Update failed: Not a git repository' "$TEMP_DIR/update-error.out"

mkdir -p "$TEMP_DIR/bin" "$TEMP_DIR/config/caffyne-shell"
for command_name in niri swayidle swaylock kitty yazi wpctl brightnessctl playerctl wl-copy fuzzel fnott; do
    printf '#!/usr/bin/env bash\nexit 0\n' > "$TEMP_DIR/bin/$command_name"
    chmod +x "$TEMP_DIR/bin/$command_name"
done
printf '#!/usr/bin/env bash\nexit 0\n' > "$TEMP_DIR/config/caffyne-shell/start.sh"
chmod +x "$TEMP_DIR/config/caffyne-shell/start.sh"
if HOME="$TEMP_DIR" XDG_CONFIG_HOME="$TEMP_DIR/config" PATH="$TEMP_DIR/bin" \
    bash "$REPO_ROOT/scripts/hyprmono.sh" audit >"$TEMP_DIR/audit-error.out" 2>&1; then
    echo "audit must detect a missing required Fastfetch binary" >&2
    exit 1
fi
grep -q 'fastfetch' "$TEMP_DIR/audit-error.out"

printf 'Management CLI checks passed.\n'
