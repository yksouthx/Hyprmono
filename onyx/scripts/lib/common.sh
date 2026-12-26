# shellcheck shell=bash
# Shared helpers for the ONYX installer modules. Source only: defining
# functions is the only thing this file does.
#
# Reads: DRY_RUN, ASSUME_YES

info() { printf '\033[38;5;250m[onyx]\033[0m %s\n' "$*"; }
warn() { printf '\033[38;5;221m[onyx]\033[0m %s\n' "$*"; }

# Run a command, or only print it under --dry-run.
run() {
    if ((DRY_RUN)); then
        printf '  + %s\n' "$*"
    else
        "$@"
    fi
}

# Like run, but with root privileges.
sudo_run() {
    if ((DRY_RUN)); then
        printf '  + sudo %s\n' "$*"
    elif ((EUID == 0)); then
        "$@"
    else
        sudo "$@"
    fi
}

# Ask a yes/no question. Succeeds without asking under --yes or --dry-run.
confirm() {
    ((ASSUME_YES)) && return 0
    ((DRY_RUN)) && return 0
    local answer
    read -r -p "$1 [y/N] " answer || return 1
    [[ "$answer" =~ ^[Yy]$ ]]
}

need_cmd() { command -v "$1" >/dev/null 2>&1; }
