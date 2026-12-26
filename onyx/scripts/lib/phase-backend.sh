# shellcheck shell=bash
# Phase: build (or reuse) the onyx-core backend and install it into $BIN_DIR.
#
# Reads: SKIP_BUILD, ONYX_ROOT, BIN_DIR, ONYX_CORE_BINARY (optional)
# Needs: lib/common.sh, lib/backup.sh

phase_backend() {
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
    return 0
}
