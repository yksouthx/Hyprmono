#!/usr/bin/env bash

set -Eeuo pipefail

if [[ $EUID -eq 0 ]]; then
    echo "SKIP: the installer scripts refuse to run as root; run this test as a normal user"
    exit 0
fi

REPO_ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
readonly REPO_ROOT
TEMP_DIR="$(mktemp -d)"
readonly TEMP_DIR
trap 'rm -rf -- "$TEMP_DIR"' EXIT

mkdir -p "$TEMP_DIR/bin" "$TEMP_DIR/home"
cat > "$TEMP_DIR/bin/pacman" <<'EOF'
#!/usr/bin/env bash
exit 1
EOF
chmod +x "$TEMP_DIR/bin/pacman"

for component in fish waybar rofi dunst wofi swaync wlogout swaylock kde-material-you-colors; do
    if [[ -d "$REPO_ROOT/config/$component" ]] &&
        [[ -n "$(find "$REPO_ROOT/config/$component" -type f -print -quit)" ]]; then
        printf 'Legacy component config remains: %s\n' "$component" >&2
        exit 1
    fi
done
[[ ! -e "$REPO_ROOT/config/Hyprland" ]]

HOME="$TEMP_DIR/home" \
    XDG_CONFIG_HOME="$TEMP_DIR/home/.config" \
    XDG_CACHE_HOME="$TEMP_DIR/home/.cache" \
    PATH="$TEMP_DIR/bin:$PATH" \
    TERM=xterm \
    "$REPO_ROOT/install.sh" \
    --dry-run --no-cleanup --no-migrate --yes \
    > "$TEMP_DIR/complete.out" 2>&1

grep -q 'Environment Tests' "$TEMP_DIR/complete.out"
grep -q 'Linux operating system' "$TEMP_DIR/complete.out"
grep -q 'Required repository files are present' "$TEMP_DIR/complete.out"
grep -q 'Home, configuration, and local-bin paths are writable' "$TEMP_DIR/complete.out"
grep -q 'All required environment tests passed' "$TEMP_DIR/complete.out"
grep -Eq 'Dry run: would install missing packages:.*cava' "$TEMP_DIR/complete.out"
grep -Eq 'Dry run: would install missing packages:.*niri' "$TEMP_DIR/complete.out"
grep -Eq 'Dry run: would install missing packages:.*fastfetch' "$TEMP_DIR/complete.out"
grep -Eq 'Dry run: would install missing packages:.*yazi' "$TEMP_DIR/complete.out"
grep -Eq 'Dry run: would install missing packages:.*fuzzel' "$TEMP_DIR/complete.out"
grep -Eq 'Dry run: would install missing packages:.*fnott' "$TEMP_DIR/complete.out"
grep -Eq 'Dry run: would install missing packages:.*network-manager-applet' "$TEMP_DIR/complete.out"
grep -q "Dry run: would deploy niri to $TEMP_DIR/home/.config/" "$TEMP_DIR/complete.out"
grep -q "Dry run: would deploy fastfetch to $TEMP_DIR/home/.config/" "$TEMP_DIR/complete.out"
grep -q "Dry run: would deploy fuzzel to $TEMP_DIR/home/.config/" "$TEMP_DIR/complete.out"
grep -q "Dry run: would deploy fnott to $TEMP_DIR/home/.config/" "$TEMP_DIR/complete.out"
! grep -Eq 'would (install missing packages|deploy).*(waybar|rofi|dunst|swaync|wlogout|wofi|hyprland)' "$TEMP_DIR/complete.out"

if HOME="$TEMP_DIR/home" \
    XDG_CONFIG_HOME="$TEMP_DIR/home/.config" \
    XDG_CACHE_HOME="$TEMP_DIR/home/.cache" \
    PATH="$TEMP_DIR/bin:$PATH" \
    TERM=xterm \
    "$REPO_ROOT/install.sh" \
    --dry-run --no-cleanup --no-migrate --yes --minimal \
    > "$TEMP_DIR/retired-profile.out" 2>&1; then
    printf 'Retired installation profile flag was accepted.\n' >&2
    exit 1
fi
grep -q 'Unknown option: --minimal' "$TEMP_DIR/retired-profile.out"

printf 'Complete installation configuration checks passed.\n'
