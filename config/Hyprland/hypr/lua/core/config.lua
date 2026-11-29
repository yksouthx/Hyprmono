-- Shared constants: profile, modifier, application commands, palette.
local M = {}

M.mod = "SUPER"

-- Profile is read once from ~/.config/hypr/profile ("performance" or "visual").
M.profile = "visual"
do
    local home = os.getenv("HOME") or ""
    local base = os.getenv("XDG_CONFIG_HOME") or (home .. "/.config")
    local f = io.open(base .. "/hypr/profile", "r")
    if f then
        local line = f:read("*l")
        f:close()
        if line == "performance" or line == "visual" then
            M.profile = line
        end
    end
end
M.performance = M.profile == "performance"

M.apps = {
    terminal = "kitty",
    files = "nautilus",
    browser = "zen-browser",
    editor = "kate",
}

-- Monochrome palette (spec section 11). Hyprland colours are rgba(RRGGBBAA).
M.colours = {
    bg = "rgba(000000ff)",
    bg2 = "rgba(111111ff)",
    surface = "rgba(1a1a1aff)",
    border = "rgba(444444ff)",
    text2 = "rgba(999999ff)",
    text = "rgba(ffffffff)",
    accent = "rgba(ccccccff)",
}

-- Named workspaces. Window classes MUST be confirmed with `hyprctl clients`
-- on the target machine; these are the usual values, not verified here.
M.workspaces = {
    music = { name = "Music", key = "M", classes = { "^[Ss]potify$", "^com\\.spotify\\.Client$" } },
    discord = { name = "Discord", key = "D", classes = { "^[Dd]iscord$", "^vesktop$", "^legcord$" } },
}

return M
