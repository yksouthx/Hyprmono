# shellcheck shell=bash
# Phase: install dependencies with the system package manager (Arch/pacman).
#
# The package list is not kept here: it is read from onyx/config/packages.tsv,
# the same manifest that is compiled into `onyx-core inspect`, so what the
# installer installs and what inspect reports cannot drift apart.
#
# Reads: INSTALL_DEPS, OPTIONAL_PACKAGES, ONYX_ROOT
# Needs: lib/common.sh

# Print the package names in the manifest whose install column equals $1
# (default, optional or aur), in manifest order.
manifest_packages() {
    awk -F'\t' -v mode="$1" '$0 !~ /^#/ && NF >= 5 && $4 == mode { print $1 }' \
        "$ONYX_ROOT/config/packages.tsv"
}

phase_packages() {
    ((INSTALL_DEPS)) || return 0
    if ! need_cmd pacman; then
        warn "pacman not found; install dependencies manually (see onyx/docs/dependencies.md)."
        return 0
    fi
    if [[ ! -r "$ONYX_ROOT/config/packages.tsv" ]]; then
        warn "Package manifest $ONYX_ROOT/config/packages.tsv not found; skipping package installation."
        return 0
    fi
    local packages aur_packages
    mapfile -t packages < <(manifest_packages default)
    mapfile -t aur_packages < <(manifest_packages aur)
    if [[ -n "$OPTIONAL_PACKAGES" ]]; then
        local optional
        IFS=',' read -r -a optional <<< "$OPTIONAL_PACKAGES"
        packages+=("${optional[@]}")
    fi
    if confirm "Install missing Arch packages with pacman?"; then
        sudo_run pacman -S --needed --noconfirm "${packages[@]}"
    fi
    # Quickshell is the only AUR package in the manifest.
    if ! need_cmd qs; then
        warn "Quickshell (qs) is not installed."
        if need_cmd yay; then
            confirm "Install Quickshell from the AUR with yay?" && run yay -S --needed --noconfirm "${aur_packages[@]}"
        elif need_cmd paru; then
            confirm "Install Quickshell from the AUR with paru?" && run paru -S --needed --noconfirm "${aur_packages[@]}"
        else
            warn "Install Quickshell manually (AUR: ${aur_packages[*]}) before starting the shell."
        fi
    fi
    if ! need_cmd swww-daemon && ! need_cmd hyprpaper; then
        warn "Install swww or hyprpaper for wallpaper support."
    fi
    return 0
}
