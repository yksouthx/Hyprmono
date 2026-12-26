# shellcheck shell=bash
# Phase: configure greetd and the ONYX greeter, and offer to enable greetd.
# greetd is currently the only supported login manager.
#
# Reads: INSTALL_GREETD, DRY_RUN, ASSUME_YES, STAMP, ONYX_ROOT, DETECT_DISPLAY_MANAGER
# Needs: lib/common.sh

phase_greetd() {
    ((INSTALL_GREETD)) || return 0
    if ! { need_cmd greetd && need_cmd cage && need_cmd qs; }; then
        warn "greetd, cage, or qs is missing; skipping login manager setup."
        return 0
    fi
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
    # Another login manager is already enabled. systemd normally refuses to
    # enable a second one, which would abort the rest of the install, so greetd
    # stays disabled unless a person explicitly agrees to replace the other one.
    case "${DETECT_DISPLAY_MANAGER:-none}" in
        none | greetd) ;;
        *)
            warn "$DETECT_DISPLAY_MANAGER is the active login manager; greetd is configured but not enabled."
            if ((ASSUME_YES)); then
                warn "To switch later: sudo systemctl enable --force greetd (this replaces $DETECT_DISPLAY_MANAGER)."
            elif confirm "Replace $DETECT_DISPLAY_MANAGER with greetd as the login manager?"; then
                sudo_run systemctl enable --force greetd
            fi
            return 0
            ;;
    esac
    if confirm "Enable greetd now? This changes the login manager."; then
        sudo_run systemctl enable greetd
    fi
    return 0
}
