# shellcheck shell=bash
# shellcheck disable=SC2034  # assigns shared state read by the other modules
# Command-line parsing for the ONYX installer.
#
# Writes: DRY_RUN, ASSUME_YES, INSTALL_DEPS, INSTALL_GREETD, INSTALL_GRUB,
#         FORCE_CONFIG, SKIP_BUILD, PURGE_LEGACY, OPTIONAL_PACKAGES,
#         PROFILE_REQUEST
# The defaults are set by install.sh before parse_args runs.

usage() {
    cat <<'USAGE'
Usage: onyx/scripts/install.sh [options]

Options:
  --dry-run         Print actions without changing the system
  --yes             Do not prompt
  --no-deps         Do not install packages
  --no-greetd       Do not configure greetd
  --no-grub         Do not configure GRUB
  --force-config    Replace existing ONYX/Hyprland configuration
  --purge-legacy    Quarantine the previous pre-ONYX desktop rice
                    state before installing ONYX (reversible backup)
  --skip-build      Use an existing onyx-core binary
  --optional LIST   Comma-separated optional packages (cava,matugen,hypridle,fuzzel)
  --profile NAME    Profile to apply: balanced, visual, minimal, or auto for the
                    one suggested for this hardware. Without it a new install
                    asks and an existing install keeps its profile.
  --help            Show this help
USAGE
}

parse_args() {
    while (($#)); do
        case "$1" in
            --dry-run) DRY_RUN=1 ;;
            --yes) ASSUME_YES=1 ;;
            --no-deps) INSTALL_DEPS=0 ;;
            --no-greetd) INSTALL_GREETD=0 ;;
            --no-grub) INSTALL_GRUB=0 ;;
            --force-config) FORCE_CONFIG=1 ;;
            --purge-legacy) PURGE_LEGACY=1 ;;
            --skip-build) SKIP_BUILD=1 ;;
            --optional) OPTIONAL_PACKAGES="${2:-}"; shift ;;
            --profile)
                PROFILE_REQUEST="${2:-}"
                if [[ -z "$PROFILE_REQUEST" ]]; then
                    printf -- '--profile needs a value (%s, or auto)\n' "$(profile_choices)" >&2
                    exit 2
                fi
                shift
                ;;
            --help|-h) usage; exit 0 ;;
            *) printf 'unknown option: %s\n' "$1" >&2; usage >&2; exit 2 ;;
        esac
        shift
    done
    check_profile_request
}

# Reject a --profile value the profile manifest does not offer.
check_profile_request() {
    [[ -n "$PROFILE_REQUEST" && "$PROFILE_REQUEST" != auto ]] || return 0
    if ! profile_is_offered "$PROFILE_REQUEST"; then
        printf 'unknown profile: %s (choose one of: %s, or auto)\n' "$PROFILE_REQUEST" "$(profile_choices)" >&2
        exit 2
    fi
}
