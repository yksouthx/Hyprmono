# shellcheck shell=bash
# Backup and file-installation helpers. Every file the installer replaces is
# copied under $BACKUP_DIR first and recorded in $BACKUP_DIR/manifest.tsv, which
# is what uninstall.sh --restore reads.
#
# Reads: DRY_RUN, BACKUP_DIR, FORCE_CONFIG
# Needs: lib/common.sh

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

# Install a configuration file unless one exists (and --force-config is not set).
install_config() {
    local src="$1" dst="$2"
    if [[ -e "$dst" && $FORCE_CONFIG -eq 0 ]]; then
        info "keeping existing $dst"
        return 0
    fi
    backup_path "$dst" "$(basename "$dst")"
    install_file "$src" "$dst"
}
