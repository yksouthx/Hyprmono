#!/usr/bin/env bash

set -Eeuo pipefail

REPO_ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
readonly REPO_ROOT
TEMP_DIR="$(mktemp -d)"
readonly TEMP_DIR
trap 'rm -rf -- "$TEMP_DIR"' EXIT

local_bin="$TEMP_DIR/home/.local/bin"
mkdir -p "$local_bin"

for helper in start-session-services.sh start-idle.sh; do
    cat > "$local_bin/$helper" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$(basename "$0")" >> "$CALLS"
EOF
    chmod +x "$local_bin/$helper"
done
cat > "$local_bin/start-shell.sh" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$(basename "$0")" >> "$CALLS"
exit "${SHELL_STATUS:-0}"
EOF
chmod +x "$local_bin/start-shell.sh"

if HOME="$TEMP_DIR/home" CALLS="$TEMP_DIR/calls" \
    bash "$REPO_ROOT/scripts/start-desktop.sh"; then
    :
else
    echo "desktop startup should succeed when all helpers succeed" >&2
    exit 1
fi

[[ "$(< "$TEMP_DIR/calls")" == $'start-session-services.sh\nstart-idle.sh\nstart-shell.sh' ]]

: > "$TEMP_DIR/calls"
status=0
HOME="$TEMP_DIR/home" CALLS="$TEMP_DIR/calls" SHELL_STATUS=7 \
    bash "$REPO_ROOT/scripts/start-desktop.sh" || status=$?
[[ "$status" -eq 7 ]]

grep -q 'start-desktop.sh' "$REPO_ROOT/config/Niri/niri/execs.kdl"
! grep -q 'start-shell.sh' "$REPO_ROOT/config/Niri/niri/execs.kdl"

printf 'Unified Niri desktop autostart checks passed.\n'
