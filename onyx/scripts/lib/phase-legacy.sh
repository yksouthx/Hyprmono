# shellcheck shell=bash
# Phase: quarantine the pre-ONYX desktop rice (--purge-legacy).
#
# Reads: PURGE_LEGACY, DRY_RUN, ASSUME_YES, ONYX_ROOT
# Needs: lib/common.sh

phase_legacy() {
    ((PURGE_LEGACY)) || return 0
    local purge_args=(--include-app-configs)
    ((DRY_RUN)) && purge_args+=(--dry-run)
    ((ASSUME_YES)) && purge_args+=(--yes)
    info "Quarantining legacy rice configuration"
    run bash "$ONYX_ROOT/scripts/onyx-purge-legacy" "${purge_args[@]}"
    return 0
}
