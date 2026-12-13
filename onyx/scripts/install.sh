#!/usr/bin/env bash
# ONYX installer. Safe by default: existing configuration is backed up before
# anything is replaced. Run with --dry-run to inspect the plan first.
set -Eeuo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd -- "$SCRIPT_DIR/../.." && pwd)"
ONYX_ROOT="$REPO_ROOT/onyx"
USER_HOME="${ONYX_TARGET_HOME:-$HOME}"
CONFIG_HOME="${XDG_CONFIG_HOME:-$USER_HOME/.config}"
DATA_HOME="${XDG_DATA_HOME:-$USER_HOME/.local/share}"
BIN_DIR="$USER_HOME/.local/bin"
STAMP="$(date +%Y%m%d-%H%M%S)"
BACKUP_DIR="$DATA_HOME/onyx/backups/$STAMP"

DRY_RUN=0
ASSUME_YES=0
INSTALL_DEPS=1
INSTALL_GREETD=1
INSTALL_GRUB=1
FORCE_CONFIG=0
SKIP_BUILD=0
PURGE_LEGACY=0
OPTIONAL_PACKAGES=""

usage() {
    cat <<'USAGE'
Usage: onyx/scripts/install.sh [options]

Options:
  --dry-run         Print actions without changing the system
  --yes             Do not prompt
  --no-deps         Do not install packages
  --no-greetd       Do not configure greetd
  --no-grub         Do not configure GRUB
  --force-config    Replace existing ONYX/Hyprland configuration
  --purge-legacy    Quarantine the previous pre-ONYX desktop rice
                    state before installing ONYX (reversible backup)
  --skip-build      Use an existing onyx-core binary
  --optional LIST   Comma-separated optional packages (cava,matugen,hypridle,fuzzel)
  --help            Show this help
USAGE
}

while (($#)); do
    case "$1" in
        --dry-run) DRY_RUN=1 ;;
        --yes) ASSUME_YES=1 ;;
        --no-deps) INSTALL_DEPS=0 ;;
        --no-greetd) INSTALL_GREETD=0 ;;
        --no-grub) INSTALL_GRUB=0 ;;
        --force-config) FORCE_CONFIG=1 ;;
        --purge-legacy) PURGE_LEGACY=1 ;;
        --skip-build) SKIP_BUILD=1 ;;
        --optional) OPTIONAL_PACKAGES="${2:-}"; shift ;;
        --help|-h) usage; exit 0 ;;
        *) printf 'unknown option: %s\n' "$1" >&2; usage >&2; exit 2 ;;
    esac
    shift
done

info() { printf '\033[38;5;250m[onyx]\033[0m %s\n' "$*"; }
warn() { printf '\033[38;5;221m[onyx]\033[0m %s\n' "$*"; }
run() {
    if ((DRY_RUN)); then
        printf '  + %s\n' "$*"
    else
        "$@"
    fi
}
sudo_run() {
    if ((DRY_RUN)); then
        printf '  + sudo %s\n' "$*"
    elif ((EUID == 0)); then
        "$@"
    else
        sudo "$@"
    fi
}
confirm() {
    ((ASSUME_YES)) && return 0
    ((DRY_RUN)) && return 0
    local answer
    read -r -p "$1 [y/N] " answer || return 1
    [[ "$answer" =~ ^[Yy]$ ]]
}
backup_path() {
    local path="$1" target
    [[ -e "$path" ]] || return 0
    if ((DRY_RUN)); then
        printf '  + backup %s\n' "$path"
        return 0
    fi
    mkdir -p "$BACKUP_DIR/files$(dirname "$path")"
    target="$BACKUP_DIR/files$path"
    cp -a "$path" "$target"
    printf '%s\t%s\n' "$path" "$target" >> "$BACKUP_DIR/manifest.tsv"
}
install_file() {
    local src="$1" dst="$2" mode="${3:-644}"
    run install -Dm"$mode" "$src" "$dst"
}
install_config() {
    local src="$1" dst="$2"
    if [[ -e "$dst" && $FORCE_CONFIG -eq 0 ]]; then
        info "keeping existing $dst"
        return 0
    fi
    backup_path "$dst" "$(basename "$dst")"
    install_file "$src" "$dst"
}
need_cmd() { command -v "$1" >/dev/null 2>&1; }

if [[ ! -f /etc/arch-release ]]; then
    warn "This installer targets Arch Linux; continuing in portable mode."
fi

info "ONYX installer - repository: $REPO_ROOT"
if ((DRY_RUN == 0)); then
    mkdir -p "$BACKUP_DIR"
fi
if ((DRY_RUN)); then
    info "dry run: no files will be changed"
fi

# ---------------------------------------------------------------------------
# Legacy rice cleanup
# ---------------------------------------------------------------------------
if ((PURGE_LEGACY)); then
    purge_args=(--include-app-configs)
    ((DRY_RUN)) && purge_args+=(--dry-run)
    ((ASSUME_YES)) && purge_args+=(--yes)
    info "Quarantining legacy rice configuration"
    run bash "$ONYX_ROOT/scripts/onyx-purge-legacy" "${purge_args[@]}"
fi

# ---------------------------------------------------------------------------
# Dependencies
# ---------------------------------------------------------------------------
if ((INSTALL_DEPS)); then
    if need_cmd pacman; then
        packages=(
            hyprland greetd cage kitty thunar firefox kate rust
            pipewire wireplumber pipewire-pulse networkmanager bluez bluez-utils
            upower power-profiles-daemon brightnessctl playerctl wl-clipboard grim slurp swww
            polkit-gnome noto-fonts noto-fonts-emoji ttf-jetbrains-mono-nerd
            adwaita-icon-theme xdg-desktop-portal-hyprland xdg-desktop-portal-gtk
            libnotify pavucontrol python curl jq grub xdg-utils pacman-contrib
        )
        if [[ -n "$OPTIONAL_PACKAGES" ]]; then
            IFS=',' read -r -a optional <<< "$OPTIONAL_PACKAGES"
            packages+=("${optional[@]}")
        fi
        if confirm "Install missing Arch packages with pacman?"; then
            run sudo_run pacman -S --needed --noconfirm "${packages[@]}"
        fi
        if ! need_cmd qs; then
            warn "Quickshell (qs) is not installed."
            if need_cmd yay; then
                confirm "Install Quickshell from the AUR with yay?" && run yay -S --needed --noconfirm quickshell-git
            elif need_cmd paru; then
                confirm "Install Quickshell from the AUR with paru?" && run paru -S --needed --noconfirm quickshell-git
            else
                warn "Install Quickshell manually (AUR: quickshell-git) before starting the shell."
            fi
        fi
        if ! need_cmd swww-daemon && ! need_cmd hyprpaper; then
            warn "Install swww or hyprpaper for wallpaper support."
        fi
    else
        warn "pacman not found; install dependencies manually (see onyx/docs/dependencies.md)."
    fi
fi

# ---------------------------------------------------------------------------
# User configuration
# ---------------------------------------------------------------------------
info "Installing user configuration"
config_owned=0
if [[ -f "$CONFIG_HOME/onyx/.onyx" || ! -d "$CONFIG_HOME/onyx" ]]; then
    config_owned=1
fi
run mkdir -p "$CONFIG_HOME/onyx" "$CONFIG_HOME/hypr" "$CONFIG_HOME/quickshell" "$BIN_DIR"

for file in "$ONYX_ROOT"/config/onyx/*.toml; do
    install_config "$file" "$CONFIG_HOME/onyx/$(basename "$file")"
done
if [[ -f "$ONYX_ROOT/config/onyx/cava.conf" ]]; then
    install_config "$ONYX_ROOT/config/onyx/cava.conf" "$CONFIG_HOME/onyx/cava.conf"
fi
if ((config_owned)); then
    run touch "$CONFIG_HOME/onyx/.onyx"
else
    info "existing $CONFIG_HOME/onyx has no ONYX marker; leaving it unowned"
fi

hypr_entry="$CONFIG_HOME/hypr/hyprland.lua"
if [[ -e "$hypr_entry" && $FORCE_CONFIG -eq 0 ]]; then
    info "keeping existing $hypr_entry (use --force-config to replace it)"
    warn "Add 'require(\"onyx.init\")' to your Hyprland Lua entry point to use the ONYX modules."
else
    backup_path "$hypr_entry" hyprland.lua
    install_file "$ONYX_ROOT/config/hypr/hyprland.lua" "$hypr_entry"
fi
if [[ -e "$CONFIG_HOME/hypr/hyprland.conf" ]]; then
    warn "keeping existing $CONFIG_HOME/hypr/hyprland.conf; Hyprland 0.57+ prefers hyprland.lua."
fi

hypr_owned=0
if [[ -f "$CONFIG_HOME/hypr/onyx/.onyx" || ! -d "$CONFIG_HOME/hypr/onyx" ]]; then
    hypr_owned=1
fi
hypr_migrate=0
if [[ -d "$CONFIG_HOME/hypr/onyx" && ! -f "$CONFIG_HOME/hypr/onyx/init.lua" ]]; then
    if [[ -f "$CONFIG_HOME/hypr/onyx/.onyx" ]] || compgen -G "$CONFIG_HOME/hypr/onyx/*.conf" >/dev/null; then
        hypr_migrate=1
    fi
fi
if [[ -d "$CONFIG_HOME/hypr/onyx" ]]; then
    if ((FORCE_CONFIG || hypr_migrate)); then
        backup_path "$CONFIG_HOME/hypr/onyx" hypr-onyx
        run rm -rf "$CONFIG_HOME/hypr/onyx"
        run cp -a "$ONYX_ROOT/config/hypr/onyx" "$CONFIG_HOME/hypr/onyx"
        hypr_owned=1
    else
        info "keeping existing $CONFIG_HOME/hypr/onyx (use --force-config to replace it)"
    fi
else
    run cp -a "$ONYX_ROOT/config/hypr/onyx" "$CONFIG_HOME/hypr/onyx"
fi
if ((hypr_owned)); then
    run touch "$CONFIG_HOME/hypr/onyx/.onyx"
fi

shell_owned=0
if [[ -f "$CONFIG_HOME/quickshell/onyx/.onyx" || ! -d "$CONFIG_HOME/quickshell/onyx" ]]; then
    shell_owned=1
fi
if [[ -d "$CONFIG_HOME/quickshell/onyx" ]]; then
    if ((FORCE_CONFIG)); then
        backup_path "$CONFIG_HOME/quickshell/onyx" quickshell-onyx
        run rm -rf "$CONFIG_HOME/quickshell/onyx"
        run cp -a "$ONYX_ROOT/shell" "$CONFIG_HOME/quickshell/onyx"
        shell_owned=1
    else
        info "keeping existing $CONFIG_HOME/quickshell/onyx (use --force-config to replace it)"
    fi
else
    run cp -a "$ONYX_ROOT/shell" "$CONFIG_HOME/quickshell/onyx"
fi
if ((shell_owned)); then
    run touch "$CONFIG_HOME/quickshell/onyx/.onyx"
fi

for script in onyx-launcher onyx-lock onyx-screenshot onyx-session onyx-doctor onyx-settings onyx-purge-legacy; do
    backup_path "$BIN_DIR/$script"
    install_file "$ONYX_ROOT/scripts/$script" "$BIN_DIR/$script" 755
done

run mkdir -p "$USER_HOME/Pictures/onyx/wallpapers"
if [[ -f "$ONYX_ROOT/assets/wall.webp" ]]; then
    run cp -n "$ONYX_ROOT/assets/wall.webp" "$USER_HOME/Pictures/onyx/wallpapers/onyx-default.webp"
elif [[ -f "$ONYX_ROOT/grub/background.png" ]]; then
    run cp -n "$ONYX_ROOT/grub/background.png" "$USER_HOME/Pictures/onyx/wallpapers/onyx-default.png"
fi

# ---------------------------------------------------------------------------
# Rust backend
# ---------------------------------------------------------------------------
if ((SKIP_BUILD)); then
    info "Skipping build; looking for an existing onyx-core"
    if [[ -n "${ONYX_CORE_BINARY:-}" && -x "$ONYX_CORE_BINARY" ]]; then
        backup_path "$BIN_DIR/onyx-core"
        install_file "$ONYX_CORE_BINARY" "$BIN_DIR/onyx-core" 755
    fi
else
    if need_cmd cargo; then
        info "Building onyx-core"
        run cargo build --release --manifest-path "$ONYX_ROOT/rust-core/Cargo.toml"
        backup_path "$BIN_DIR/onyx-core"
        install_file "$ONYX_ROOT/rust-core/target/release/onyx-core" "$BIN_DIR/onyx-core" 755
    else
        warn "cargo not found; install rustup or build onyx-core manually."
    fi
fi
if [[ ! -x "$BIN_DIR/onyx-core" ]] && need_cmd onyx-core; then
    info "Installing existing onyx-core from PATH"
    backup_path "$BIN_DIR/onyx-core"
    install_file "$(command -v onyx-core)" "$BIN_DIR/onyx-core" 755
elif [[ ! -x "$BIN_DIR/onyx-core" ]]; then
    warn "onyx-core is not installed; the shell will run without live system data."
fi

# ---------------------------------------------------------------------------
# greetd + session
# ---------------------------------------------------------------------------
if ((INSTALL_GREETD)); then
    if need_cmd greetd && need_cmd cage && need_cmd qs; then
        info "Configuring greetd and the ONYX greeter"
        sudo_run mkdir -p /usr/share/onyx/greeter /etc/greetd
        sudo_run install -Dm644 "$ONYX_ROOT/greeter/shell.qml" /usr/share/onyx/greeter/shell.qml
        sudo_run install -Dm755 "$ONYX_ROOT/scripts/onyx-session" /usr/local/bin/onyx-session
        if [[ -f /etc/greetd/config.toml ]]; then
            if ((DRY_RUN)); then
                printf '  + backup /etc/greetd/config.toml\n'
            else
                sudo_run cp -a /etc/greetd/config.toml "/etc/greetd/config.toml.bak-$STAMP"
            fi
        fi
        sudo_run install -Dm644 "$ONYX_ROOT/greetd/config.toml" /etc/greetd/config.toml
        sudo_run install -Dm644 "$ONYX_ROOT/sessions/onyx.desktop" /usr/share/wayland-sessions/onyx.desktop
        if ! id greeter >/dev/null 2>&1; then
            warn "The 'greeter' system user is missing; greetd usually creates it during package installation."
        fi
        if confirm "Enable greetd now? This changes the login manager."; then
            sudo_run systemctl enable greetd
        fi
    else
        warn "greetd, cage, or qs is missing; skipping login manager setup."
    fi
fi

# ---------------------------------------------------------------------------
# GRUB theme
# ---------------------------------------------------------------------------
if ((INSTALL_GRUB)); then
    if need_cmd grub-mkconfig; then
        info "Installing ONYX GRUB theme"
        if [[ -d /boot/grub/themes/onyx ]]; then
            if ((DRY_RUN)); then
                printf '  + backup /boot/grub/themes/onyx\n'
            else
                sudo_run cp -a /boot/grub/themes/onyx "/boot/grub/themes/onyx.bak-$STAMP"
            fi
        fi
        sudo_run mkdir -p /boot/grub/themes/onyx
        sudo_run install -Dm644 "$ONYX_ROOT/grub/theme.txt" /boot/grub/themes/onyx/theme.txt
        sudo_run install -Dm644 "$ONYX_ROOT/grub/background.png" /boot/grub/themes/onyx/background.png
        sudo_run install -Dm644 "$ONYX_ROOT/grub/theme.txt" /usr/share/onyx/grub/theme.txt
        sudo_run install -Dm644 "$ONYX_ROOT/grub/background.png" /usr/share/onyx/grub/background.png
        sudo_run install -Dm755 "$ONYX_ROOT/scripts/onyx-grub" /usr/local/lib/onyx/onyx-grub
        if [[ -f /etc/default/grub ]]; then
            if ((DRY_RUN)); then
                printf '  + update /etc/default/grub (ONYX theme, timeout, gfxterm)\n'
            else
                sudo_run cp -a /etc/default/grub "/etc/default/grub.bak-$STAMP"
                sudo_run python3 - <<'PYGRUB'
from pathlib import Path
p = Path('/etc/default/grub')
lines = p.read_text().splitlines()
wanted = {
    'GRUB_THEME': '"/boot/grub/themes/onyx/theme.txt"',
    'GRUB_TIMEOUT': '5',
    'GRUB_GFXMODE': '1920x1080,auto',
    'GRUB_TERMINAL_OUTPUT': '"gfxterm"',
    'GRUB_DISABLE_RECOVERY': 'false',
}
seen = set()
out = []
for line in lines:
    key = line.split('=', 1)[0].strip() if '=' in line else ''
    if key in wanted:
        out.append(f'{key}={wanted[key]}')
        seen.add(key)
    else:
        out.append(line)
for key, value in wanted.items():
    if key not in seen:
        out.append(f'{key}={value}')
p.write_text('\n'.join(out) + '\n')
PYGRUB
            fi
        fi
        if confirm "Regenerate /boot/grub/grub.cfg now?"; then
            sudo_run grub-mkconfig -o /boot/grub/grub.cfg
        else
            warn "GRUB theme installed; run 'sudo grub-mkconfig -o /boot/grub/grub.cfg' when ready."
        fi
    else
        warn "grub-mkconfig not found; skipping GRUB setup."
    fi
fi

if ((DRY_RUN)); then
    info "Dry run complete."
else
    if ((EUID == 0)) && [[ -n "${ONYX_TARGET_UID:-}" ]]; then
        chown -R "$ONYX_TARGET_UID:${ONYX_TARGET_GID:-$ONYX_TARGET_UID}" \
            "$CONFIG_HOME/onyx" "$CONFIG_HOME/hypr/onyx" "$CONFIG_HOME/quickshell/onyx" \
            "$DATA_HOME/onyx" "$BIN_DIR" "$USER_HOME/Pictures/onyx" 2>/dev/null || true
    fi
    info "Installation complete."
    info "Log out and start the ONYX Hyprland session, or reboot to use the greeter."
    info "Backups: $BACKUP_DIR"
fi
