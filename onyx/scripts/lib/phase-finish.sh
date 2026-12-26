# shellcheck shell=bash
# Phase: hand ownership back to the target user (graphical installer runs as
# root) and print the summary.
#
# Reads: DRY_RUN, CONFIG_HOME, DATA_HOME, BIN_DIR, USER_HOME, BACKUP_DIR,
#        PROFILE, ONYX_TARGET_UID, ONYX_TARGET_GID
# Needs: lib/common.sh

phase_finish() {
    if ((DRY_RUN)); then
        info "Dry run complete."
        return 0
    fi
    if ((EUID == 0)) && [[ -n "${ONYX_TARGET_UID:-}" ]]; then
        chown -R "$ONYX_TARGET_UID:${ONYX_TARGET_GID:-$ONYX_TARGET_UID}" \
            "$CONFIG_HOME/onyx" "$CONFIG_HOME/hypr/onyx" "$CONFIG_HOME/quickshell/onyx" \
            "$DATA_HOME/onyx" "$BIN_DIR" "$USER_HOME/Pictures/onyx" 2>/dev/null || true
    fi
    info "Installation complete."
    if [[ -n "$PROFILE" ]]; then
        info "Profile: $PROFILE. Switch it any time with: onyx-core profile set <name>"
    fi
    info "Log out and start the ONYX Hyprland session, or reboot to use the greeter."
    info "Backups: $BACKUP_DIR"
    return 0
}
