-- Session services start once, in a deterministic order:
-- 1. export the Wayland environment to D-Bus/systemd user services
-- 2. start the ONYX Rust backend
-- 3. start one wallpaper daemon
-- 4. start the Quickshell shell
-- 5. start the authentication agent
hl.on("hyprland.start", function()
    hl.exec_cmd("dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP=Hyprland XDG_SESSION_TYPE=wayland")
    hl.exec_cmd("sh -c 'exec \"$HOME/.local/bin/onyx-core\" daemon'")
    hl.exec_cmd("sh -c 'if command -v swww-daemon >/dev/null 2>&1; then exec swww-daemon; elif command -v hyprpaper >/dev/null 2>&1; then exec hyprpaper; fi'")
    hl.exec_cmd("qs -c onyx")
    hl.exec_cmd("sh -c 'command -v polkit-gnome-authentication-agent-1 >/dev/null 2>&1 && exec polkit-gnome-authentication-agent-1'")
end)
