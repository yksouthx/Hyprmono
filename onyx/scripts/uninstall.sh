#!/usr/bin/env bash
# Remove ONYX-owned user files. Existing system backups are preserved.
set -Eeuo pipefail

CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
STATE_HOME="${XDG_STATE_HOME:-$HOME/.local/state}"
BIN_DIR="$HOME/.local/bin"
DRY_RUN=0
KEEP_CONFIG=0
RESTORE=0

while (($#)); do
    case "$1" in
        --dry-run) DRY_RUN=1 ;;
        --keep-config) KEEP_CONFIG=1 ;;
        --restore) RESTORE=1 ;;
        --help|-h) printf 'Usage: %s [--dry-run] [--keep-config] [--restore]\n' "$0"; exit 0 ;;
        *) printf 'unknown option: %s\n' "$1" >&2; exit 2 ;;
    esac
    shift
done

run() {
    if ((DRY_RUN)); then printf '  + %s\n' "$*"; else "$@"; fi
}
sudo_run() {
    if ((DRY_RUN)); then printf '  + sudo %s\n' "$*"; else sudo "$@"; fi
}

if ((RESTORE)); then
    latest_backup="$(find "$DATA_HOME/onyx/backups" -mindepth 1 -maxdepth 1 -type d 2>/dev/null | sort | tail -n1 || true)"
    if [[ -z "$latest_backup" || ! -f "$latest_backup/manifest.tsv" ]]; then
        printf 'No ONYX user backup with a manifest was found.\n' >&2
        exit 1
    fi
    while IFS=$'\t' read -r original backup; do
        [[ "$original" == /* && "$original" != "/" ]] || continue
        [[ -e "$backup" ]] || continue
        run mkdir -p "$(dirname "$original")"
        run rm -rf "$original"
        run cp -a "$backup" "$original"
    done < "$latest_backup/manifest.tsv"
    printf 'Restored user files from %s\n' "$latest_backup"
    printf 'System greetd/GRUB backups are restored by running without --restore when ONYX owns them.\n'
    exit 0
fi

if ((KEEP_CONFIG == 0)); then
    if [[ -f "$CONFIG_HOME/quickshell/onyx/.onyx" ]]; then
        run rm -rf "$CONFIG_HOME/quickshell/onyx"
    fi
    if [[ -f "$CONFIG_HOME/hypr/onyx/.onyx" ]]; then
        run rm -rf "$CONFIG_HOME/hypr/onyx"
    fi
    for entry in hyprland.lua hyprland.conf; do
        if [[ -f "$CONFIG_HOME/hypr/$entry" ]] && grep -q 'ONYX Hyprland entry point' "$CONFIG_HOME/hypr/$entry"; then
            run rm -f "$CONFIG_HOME/hypr/$entry"
        fi
    done
    if [[ -f "$CONFIG_HOME/onyx/.onyx" ]]; then
        run rm -rf "$CONFIG_HOME/onyx"
    fi
    if [[ -d "$STATE_HOME/onyx" ]]; then
        run rm -rf "$STATE_HOME/onyx"
    fi
fi
for script in onyx-launcher onyx-lock onyx-screenshot onyx-session onyx-doctor onyx-settings onyx-purge-legacy onyx-core; do
    run rm -f "$BIN_DIR/$script"
done
run rm -f "$HOME/Pictures/onyx/wallpapers/onyx-default.webp" "$HOME/Pictures/onyx/wallpapers/onyx-default.png"

if [[ -f /etc/greetd/config.toml ]] && grep -q 'ONYX greetd configuration' /etc/greetd/config.toml; then
    greetd_backup="$(find /etc/greetd -maxdepth 1 -name 'config.toml.bak-*' -type f 2>/dev/null | sort | tail -n1 || true)"
    if [[ -n "$greetd_backup" ]]; then
        sudo_run cp -a "$greetd_backup" /etc/greetd/config.toml
        printf 'Restored %s\n' "$greetd_backup"
    else
        if command -v systemctl >/dev/null 2>&1; then
            sudo_run systemctl disable greetd 2>/dev/null || true
        fi
        printf 'No previous greetd configuration was found; greetd was disabled.\n' >&2
    fi
fi
if [[ -e /usr/share/wayland-sessions/onyx.desktop ]]; then
    sudo_run rm -f /usr/share/wayland-sessions/onyx.desktop
fi
if [[ -f /usr/local/bin/onyx-session ]]; then
    sudo_run rm -f /usr/local/bin/onyx-session
fi
if [[ -f /usr/local/bin/onyx-grub ]]; then
    sudo_run rm -f /usr/local/bin/onyx-grub
fi
if [[ -d /usr/share/onyx/greeter ]]; then
    sudo_run rm -rf /usr/share/onyx/greeter
fi
if [[ -f /usr/local/lib/onyx/onyx-grub ]]; then
    sudo_run rm -f /usr/local/lib/onyx/onyx-grub
fi
if [[ -d /usr/share/onyx/grub ]]; then
    sudo_run rm -rf /usr/share/onyx/grub
fi
theme_backup="$(find /boot/grub/themes -maxdepth 1 -name 'onyx.bak-*' -type d 2>/dev/null | sort | tail -n1 || true)"
if [[ -n "$theme_backup" ]]; then
    sudo_run rm -rf /boot/grub/themes/onyx
    sudo_run cp -a "$theme_backup" /boot/grub/themes/onyx
    printf 'Restored %s\n' "$theme_backup"
elif [[ -e /boot/grub/themes/onyx ]]; then
    sudo_run rm -rf /boot/grub/themes/onyx
fi

if [[ -f /etc/default/grub ]] && grep -q '/boot/grub/themes/onyx' /etc/default/grub; then
    grub_backup="$(find /etc/default -maxdepth 1 -name 'grub.bak-*' -type f 2>/dev/null | sort | tail -n1 || true)"
    if [[ -n "$grub_backup" ]]; then
        sudo_run cp -a "$grub_backup" /etc/default/grub
        printf 'Restored %s\n' "$grub_backup"
    fi
    printf 'Run sudo grub-mkconfig -o /boot/grub/grub.cfg to regenerate the boot menu.\n'
fi

latest_backup="$(find "$DATA_HOME/onyx/backups" -mindepth 1 -maxdepth 1 -type d 2>/dev/null | sort | tail -n1 || true)"
if [[ -n "$latest_backup" ]]; then
    printf 'A backup is available at %s\n' "$latest_backup"
    printf 'Restore user files with: %s --restore\n' "$0"
fi
printf 'ONYX user files removed. System configuration backups were restored when available.\n'
