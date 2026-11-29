#!/usr/bin/env bash
# Start HyprMono's session helpers and Caffyne Shell as one Niri autostart task.
set -Eeuo pipefail

local_bin="$HOME/.local/bin"
for helper in start-session-services.sh start-idle.sh start-shell.sh; do
    if [[ ! -x "$local_bin/$helper" ]]; then
        printf 'HyprMono startup helper is missing or not executable: %s\n' "$local_bin/$helper" >&2
        exit 1
    fi
done

bash "$local_bin/start-session-services.sh"
bash "$local_bin/start-idle.sh"
exec bash "$local_bin/start-shell.sh"
