# shellcheck shell=bash
# shellcheck disable=SC2034  # assigns shared state read by the other modules
# Phase: detect the machine, then choose and apply a profile.
#
# Detection comes from `onyx-core inspect --shell`, the same data the graphical
# installer reads as JSON, so the two installers cannot disagree about the
# machine. It needs a built onyx-core: on a first install from source there is
# none yet, so detection is skipped (silently) and the profile prompt defaults
# to balanced. The profile list is not kept here: it is read from
# onyx/config/profiles.tsv, the manifest that is also compiled into onyx-core.
#
# Reads: ONYX_ROOT, CONFIG_HOME, BIN_DIR, DRY_RUN, ASSUME_YES, PROFILE_REQUEST,
#        ONYX_CORE_BINARY (optional)
# Writes: DETECT_*, PROFILE, PROFILE_EXPLICIT, OPTIONAL_PACKAGES
# Needs: lib/common.sh, lib/backup.sh

DETECT_AVAILABLE=0
DETECT_DISPLAY_MANAGER=""
DETECT_MEMORY_MIB=""
DETECT_CORES=""
DETECT_HYPRLAND=""
DETECT_QUICKSHELL=""
DETECT_CURRENT_PROFILE=""
DETECT_RECOMMENDED_PROFILE=""
DETECT_RECOMMENDED_REASON=""

# --- profile manifest ---------------------------------------------------------

# Profiles offered at install time (install column "yes"), in manifest order.
profile_names() {
    awk -F'\t' '$0 !~ /^#/ && NF >= 5 && $2 == "yes" { print $1 }' \
        "$ONYX_ROOT/config/profiles.tsv"
}

# Optional packages profile $1 installs, one per line.
profile_packages() {
    awk -F'\t' -v name="$1" '
        $0 !~ /^#/ && NF >= 5 && $1 == name && $4 != "-" {
            n = split($4, parts, ",")
            for (i = 1; i <= n; i++) print parts[i]
        }' "$ONYX_ROOT/config/profiles.tsv"
}

# "balanced, visual, minimal" for messages, then ", or auto" is added by callers.
profile_choices() {
    profile_names | paste -sd, - | sed 's/,/, /g'
}

profile_summary() {
    awk -F'\t' -v name="$1" '$0 !~ /^#/ && NF >= 5 && $1 == name { print $5 }' \
        "$ONYX_ROOT/config/profiles.tsv"
}

profile_is_offered() {
    profile_names | grep -Fxq -- "$1"
}

# --- reading and writing settings.toml ---------------------------------------

# Print the `mode` of a settings.toml: the top-level key, or the key in a
# [general] table. Nothing is printed when there is none.
settings_mode() {
    awk '
        /^[[:space:]]*\[/ { table = $0; gsub(/[][[:space:]]/, "", table); next }
        (table == "" || table == "general") && /^[[:space:]]*mode[[:space:]]*=/ {
            value = $0
            sub(/^[^=]*=/, "", value)
            sub(/#.*/, "", value)
            gsub(/[[:space:]"]/, "", value)
            print value
            exit
        }' "$1"
}

# Rewrite the `mode` value of $1 to $2, keeping the rest of the file and any
# comment after the value. Fails when the file has no mode key to change.
settings_set_mode() {
    local file="$1" name="$2" tmp
    tmp="$(mktemp)"
    if ! awk -v name="$name" '
        /^[[:space:]]*\[/ { table = $0; gsub(/[][[:space:]]/, "", table) }
        !done && (table == "" || table == "general") && /^[[:space:]]*mode[[:space:]]*=/ {
            comment = ""
            if (match($0, /#.*/)) comment = "  " substr($0, RSTART)
            print "mode = \"" name "\"" comment
            done = 1
            next
        }
        { print }
        END { exit done ? 0 : 1 }' "$file" > "$tmp"; then
        rm -f "$tmp"
        return 1
    fi
    cat "$tmp" > "$file"
    rm -f "$tmp"
}

# --- detection --------------------------------------------------------------------

# Print the onyx-core to ask, or fail when there is none.
core_binary() {
    local candidate
    for candidate in "${ONYX_CORE_BINARY:-}" "$BIN_DIR/onyx-core" \
        "$ONYX_ROOT/rust-core/target/release/onyx-core"; do
        if [[ -n "$candidate" && -x "$candidate" ]]; then
            printf '%s\n' "$candidate"
            return 0
        fi
    done
    command -v onyx-core
}

phase_detect() {
    local core output line key value
    core="$(core_binary)" || return 0
    local -a limit=()
    need_cmd timeout && limit=(timeout 15)
    output="$("${limit[@]+"${limit[@]}"}" "$core" inspect --shell \
        --config-home "$CONFIG_HOME" --config-dir "$CONFIG_HOME/onyx" 2>/dev/null)" || return 0
    # Read line by line against a fixed list of keys; the output is never
    # evaluated. Control characters are dropped before anything is printed.
    while IFS= read -r line; do
        key="${line%%=*}"
        value="${line#*=}"
        value="${value//[^[:print:]]/}"
        case "$key" in
            display_manager) DETECT_DISPLAY_MANAGER="$value" ;;
            memory_total_mib) DETECT_MEMORY_MIB="$value" ;;
            logical_cores) DETECT_CORES="$value" ;;
            hyprland_version) DETECT_HYPRLAND="$value" ;;
            quickshell_version) DETECT_QUICKSHELL="$value" ;;
            current_profile) DETECT_CURRENT_PROFILE="$value" ;;
            recommended_profile) DETECT_RECOMMENDED_PROFILE="$value" ;;
            recommended_reason) DETECT_RECOMMENDED_REASON="$value" ;;
            hyprland_installed) [[ "$value" == yes && -z "$DETECT_HYPRLAND" ]] && DETECT_HYPRLAND="installed" ;;
            quickshell_installed) [[ "$value" == yes && -z "$DETECT_QUICKSHELL" ]] && DETECT_QUICKSHELL="installed" ;;
        esac
    done <<< "$output"
    # An onyx-core that predates detection prints nothing usable.
    profile_is_offered "$DETECT_RECOMMENDED_PROFILE" || return 0
    DETECT_AVAILABLE=1
    info "detected: login manager ${DETECT_DISPLAY_MANAGER:-none}; Hyprland ${DETECT_HYPRLAND:-not installed}; Quickshell ${DETECT_QUICKSHELL:-not installed}; ${DETECT_MEMORY_MIB:-?} MiB RAM, ${DETECT_CORES:-?} logical cores"
    return 0
}

# --- choosing a profile ----------------------------------------------------------------

prompt_profile() {
    local default="$1" name answer marker
    printf 'Profiles:\n'
    while IFS= read -r name; do
        marker=""
        [[ "$name" == "$default" ]] && marker=" [default]"
        printf '  %-9s %s%s\n' "$name" "$(profile_summary "$name")" "$marker"
    done < <(profile_names)
    read -r -p "Profile [$default]: " answer || answer=""
    answer="${answer:-$default}"
    if profile_is_offered "$answer"; then
        PROFILE="$answer"
    else
        warn "Unknown profile '$answer'; using $default."
        PROFILE="$default"
    fi
}

# Decide PROFILE. It stays empty when the existing configuration should be left
# alone: an existing install keeps its profile unless --profile says otherwise.
choose_profile() {
    local default="balanced" request="$PROFILE_REQUEST" existing=""
    # --force-config replaces settings.toml, so nothing existing is kept.
    if ((FORCE_CONFIG == 0)) && [[ -f "$CONFIG_HOME/onyx/settings.toml" ]]; then
        existing="$(settings_mode "$CONFIG_HOME/onyx/settings.toml")"
    fi
    if ((DETECT_AVAILABLE)); then
        default="$DETECT_RECOMMENDED_PROFILE"
        info "suggested profile: $default ($DETECT_RECOMMENDED_REASON)"
    fi

    if [[ "$request" == auto ]]; then
        request="$default"
        ((DETECT_AVAILABLE)) || warn "No detection available (there is no usable onyx-core yet); --profile auto uses $default."
    fi
    if [[ -n "$request" ]]; then
        PROFILE="$request"
        PROFILE_EXPLICIT=1
    elif [[ -n "$existing" ]]; then
        info "keeping the existing profile ($existing); change it with --profile or onyx-core profile set"
        return 0
    elif [[ -t 0 ]] && ((ASSUME_YES == 0 && DRY_RUN == 0)); then
        prompt_profile "$default"
    else
        # Not asking (--yes, --dry-run or no terminal): the shipped default
        # stays, as before profiles existed. Say so when it differs from the
        # suggestion.
        if ((DRY_RUN && ASSUME_YES == 0)) && [[ -t 0 ]]; then
            info "a real run asks for a profile (default: $default); choose one now with --profile"
        elif [[ "$default" != balanced ]]; then
            info "not asking, so the shipped profile (balanced) stays; --profile auto would choose $default"
        fi
        return 0
    fi

    # What the profile brings: its optional packages join the installer's list.
    local package added=""
    while IFS= read -r package; do
        [[ -n "$package" ]] || continue
        case ",$OPTIONAL_PACKAGES," in
            *",$package,"*) ;;
            *)
                OPTIONAL_PACKAGES="${OPTIONAL_PACKAGES:+$OPTIONAL_PACKAGES,}$package"
                added="${added:+$added, }$package"
                ;;
        esac
    done < <(profile_packages "$PROFILE")
    info "profile: $PROFILE${added:+ (adds optional packages: $added)}"
}

# --- applying the profile -------------------------------------------------------------

# Called by phase_config after the configuration files are in place. $1 is 1
# when ONYX owns ~/.config/onyx; $2 is 1 when settings.toml is one the user
# already had, which is backed up before it is edited.
config_profile() {
    local config_owned="$1" settings_kept="$2" file="$CONFIG_HOME/onyx/settings.toml"
    [[ -n "$PROFILE" ]] || return 0
    if ((config_owned == 0)); then
        warn "$CONFIG_HOME/onyx is not managed by ONYX, so the profile was not changed. Run: onyx-core profile set $PROFILE"
        PROFILE=""
        return 0
    fi
    if ((DRY_RUN)); then
        printf '  + set mode = "%s" in %s\n' "$PROFILE" "$file"
        return 0
    fi
    if [[ ! -f "$file" ]]; then
        warn "$file not found; run onyx-core profile set $PROFILE after the first start."
        PROFILE=""
        return 0
    fi
    if [[ "$(settings_mode "$file")" == "$PROFILE" ]]; then
        return 0
    fi
    ((settings_kept)) && backup_path "$file" settings.toml
    if settings_set_mode "$file" "$PROFILE"; then
        info "profile set to $PROFILE in $file"
    else
        warn "No mode setting found in $file; run onyx-core profile set $PROFILE"
        PROFILE=""
    fi
}
