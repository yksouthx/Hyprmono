# shellcheck shell=bash
# Phase: install user configuration, the Hyprland modules, the Quickshell shell,
# helper commands and the default wallpaper.
#
# Existing files are never replaced silently: install_config keeps them unless
# --force-config is given, and directories are only replaced when ONYX owns them
# (marker file .onyx) or --force-config is set. Everything replaced is backed up.
#
# Reads: ONYX_ROOT, CONFIG_HOME, BIN_DIR, USER_HOME, FORCE_CONFIG, PROFILE
# Needs: lib/common.sh, lib/backup.sh, lib/phase-profile.sh

# Install the ONYX TOML files and cava.conf. $1 is 1 when ONYX owns the target
# directory, in which case the ownership marker is (re)written.
config_onyx_files() {
    local config_owned="$1" file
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
}

config_hyprland() {
    local hypr_entry="$CONFIG_HOME/hypr/hyprland.lua"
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

    local hypr_owned=0
    if [[ -f "$CONFIG_HOME/hypr/onyx/.onyx" || ! -d "$CONFIG_HOME/hypr/onyx" ]]; then
        hypr_owned=1
    fi
    # Modules from the pre-Lua layout (*.conf, or marked but without init.lua)
    # are replaced; anything else is kept unless --force-config is given.
    local hypr_migrate=0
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
}

config_quickshell() {
    local shell_owned=0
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
}

config_helper_scripts() {
    local script
    for script in onyx-launcher onyx-lock onyx-screenshot onyx-session onyx-doctor onyx-settings onyx-purge-legacy; do
        backup_path "$BIN_DIR/$script"
        install_file "$ONYX_ROOT/scripts/$script" "$BIN_DIR/$script" 755
    done
}

config_default_wallpaper() {
    run mkdir -p "$USER_HOME/Pictures/onyx/wallpapers"
    if [[ -f "$ONYX_ROOT/assets/wall.webp" ]]; then
        run cp -n "$ONYX_ROOT/assets/wall.webp" "$USER_HOME/Pictures/onyx/wallpapers/onyx-default.webp"
    elif [[ -f "$ONYX_ROOT/grub/background.png" ]]; then
        run cp -n "$ONYX_ROOT/grub/background.png" "$USER_HOME/Pictures/onyx/wallpapers/onyx-default.png"
    fi
}

phase_config() {
    info "Installing user configuration"
    # Ownership of ~/.config/onyx must be decided BEFORE the directory is
    # created below: afterwards it always exists and would look foreign.
    local config_owned=0
    if [[ -f "$CONFIG_HOME/onyx/.onyx" || ! -d "$CONFIG_HOME/onyx" ]]; then
        config_owned=1
    fi
    run mkdir -p "$CONFIG_HOME/onyx" "$CONFIG_HOME/hypr" "$CONFIG_HOME/quickshell" "$BIN_DIR"

    # A settings.toml the user already has (and --force-config does not
    # replace) is edited in place by --profile, so it needs a backup first.
    local settings_kept=0
    if [[ -f "$CONFIG_HOME/onyx/settings.toml" ]] && ((FORCE_CONFIG == 0)); then
        settings_kept=1
    fi
    config_onyx_files "$config_owned"
    config_profile "$config_owned" "$settings_kept"
    config_hyprland
    config_quickshell
    config_helper_scripts
    config_default_wallpaper
    return 0
}
