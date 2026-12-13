-- Shared ONYX compositor constants. Paths are derived at runtime so the
-- configuration remains portable across users and XDG layouts.
local M = {}

M.mod = "SUPER"
M.home = os.getenv("HOME") or ""
M.config_home = os.getenv("XDG_CONFIG_HOME") or (M.home .. "/.config")

M.apps = {
    terminal = "kitty",
    files = "thunar",
    browser = "firefox",
    menu = "onyx-launcher",
    lock = "onyx-lock",
}

-- Hyprland colours use rgba(RRGGBBAA) or 0xAARRGGBB numeric form.
M.colours = {
    bg = "rgba(0a0a0bfa)",
    surface = "rgba(141416fa)",
    border = "rgba(333333aa)",
    text = "rgba(f2f2f2ff)",
    muted = "rgba(999999ff)",
    accent = "rgba(d7d7d7ee)",
}

return M
