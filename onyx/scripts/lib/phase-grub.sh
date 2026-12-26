# shellcheck shell=bash
# Phase: install the ONYX GRUB theme and update /etc/default/grub. Regenerating
# grub.cfg asks first. grub.cfg is never replaced by a hand-written file.
#
# Reads: INSTALL_GRUB, DRY_RUN, STAMP, ONYX_ROOT, LIB_DIR
# Needs: lib/common.sh, lib/grub-defaults.py
#
# Note: onyx-grub apply-theme (the helper installed to /usr/local/lib/onyx)
# edits some of the same /etc/default/grub keys with different values. The two
# are not unified yet; see ROADMAP.md.

phase_grub() {
    ((INSTALL_GRUB)) || return 0
    if ! need_cmd grub-mkconfig; then
        warn "grub-mkconfig not found; skipping GRUB setup."
        return 0
    fi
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
            sudo_run python3 "$LIB_DIR/grub-defaults.py" /etc/default/grub
        fi
    fi
    if confirm "Regenerate /boot/grub/grub.cfg now?"; then
        sudo_run grub-mkconfig -o /boot/grub/grub.cfg
    else
        warn "GRUB theme installed; run 'sudo grub-mkconfig -o /boot/grub/grub.cfg' when ready."
    fi
    return 0
}
