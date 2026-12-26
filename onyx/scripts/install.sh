#!/usr/bin/env bash
# ONYX installer. Safe by default: existing configuration is backed up before
# anything is replaced. Run with --dry-run to inspect the plan first.
#
# This file only sets the shared state, parses arguments and runs the phases in
# order. The work lives in lib/ (see onyx/docs/INSTALLATION.md, "Installer
# structure"): common helpers, backup, CLI parsing, and one module per phase.

# The variables below are shared state that the modules in lib/ read; shellcheck
# cannot see across the source boundary.
# shellcheck disable=SC2034
set -Eeuo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
LIB_DIR="$SCRIPT_DIR/lib"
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
PROFILE_REQUEST=""
PROFILE=""
PROFILE_EXPLICIT=0

# shellcheck source=lib/common.sh
source "$LIB_DIR/common.sh"
# shellcheck source=lib/backup.sh
source "$LIB_DIR/backup.sh"
# shellcheck source=lib/cli.sh
source "$LIB_DIR/cli.sh"
# shellcheck source=lib/phase-profile.sh
source "$LIB_DIR/phase-profile.sh"
# shellcheck source=lib/phase-legacy.sh
source "$LIB_DIR/phase-legacy.sh"
# shellcheck source=lib/phase-packages.sh
source "$LIB_DIR/phase-packages.sh"
# shellcheck source=lib/phase-config.sh
source "$LIB_DIR/phase-config.sh"
# shellcheck source=lib/phase-backend.sh
source "$LIB_DIR/phase-backend.sh"
# shellcheck source=lib/phase-greetd.sh
source "$LIB_DIR/phase-greetd.sh"
# shellcheck source=lib/phase-grub.sh
source "$LIB_DIR/phase-grub.sh"
# shellcheck source=lib/phase-finish.sh
source "$LIB_DIR/phase-finish.sh"

main() {
    parse_args "$@"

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

    phase_detect
    choose_profile
    phase_legacy
    phase_packages
    phase_config
    phase_backend
    phase_greetd
    phase_grub
    phase_finish
}

main "$@"
