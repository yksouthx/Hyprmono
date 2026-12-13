-- ONYX Hyprland entry point.
-- Hyprland 0.57+ prefers hyprland.lua over hyprland.conf.
-- Keep this file tiny; the ONYX modules live in <config>/hypr/onyx/.
local home = os.getenv("HOME") or ""
local config_home = os.getenv("XDG_CONFIG_HOME") or (home .. "/.config")

package.path = config_home .. "/hypr/?.lua;" .. package.path
require("onyx.init")
