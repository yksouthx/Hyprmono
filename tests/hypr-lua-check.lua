-- Execute the Hyprland Lua config against a recording stub. This catches
-- syntax, module-loading and table-shape errors without requiring a compositor.
local root = arg[1] or "."
local calls = {
    config = {},
    curves = {},
    animations = {},
    workspace_rules = {},
    window_rules = {},
    binds = {},
    env = {},
    monitors = {},
    gestures = {},
    exec = {},
    events = {},
}

local function dispatcher(name, args)
    return { __dispatcher = name, args = args or {} }
end

local function add(list, value)
    list[#list + 1] = value
    return value
end

hl = {
    env = function(key, value) calls.env[key] = value end,
    monitor = function(value) add(calls.monitors, value) end,
    config = function(value) add(calls.config, value) end,
    curve = function(name, value) calls.curves[name] = value end,
    animation = function(value) add(calls.animations, value) end,
    workspace_rule = function(value) add(calls.workspace_rules, value) end,
    window_rule = function(value) add(calls.window_rules, value) end,
    bind = function(key, action, options)
        add(calls.binds, { key = key, action = action, options = options })
    end,
    gesture = function(value) add(calls.gestures, value) end,
    on = function(name, callback) calls.events[name] = callback end,
    exec_cmd = function(command) add(calls.exec, command) end,
    notification = { create = function() end },
    dsp = {
        exec_cmd = function(command) return dispatcher("exec_cmd", { command }) end,
        exit = function() return dispatcher("exit") end,
        reload_config = function() return dispatcher("reload_config") end,
        layout = function(message) return dispatcher("layout", { message }) end,
        focus = function(value) return dispatcher("focus", value) end,
        workspace = {
            toggle_special = function(name) return dispatcher("toggle_special", { name }) end,
        },
        window = {
            close = function() return dispatcher("window.close") end,
            float = function(value) return dispatcher("window.float", value) end,
            pseudo = function(value) return dispatcher("window.pseudo", value) end,
            fullscreen = function(value) return dispatcher("window.fullscreen", value) end,
            move = function(value) return dispatcher("window.move", value) end,
            resize = function(value) return dispatcher("window.resize", value) end,
            drag = function() return dispatcher("window.drag") end,
        },
    },
}

package.path = root .. "/onyx/config/hypr/?.lua;" .. package.path
dofile(root .. "/onyx/config/hypr/hyprland.lua")

local curve_count = 0
for _ in pairs(calls.curves) do
    curve_count = curve_count + 1
end

assert(#calls.monitors == 1, "expected one monitor rule")
assert(#calls.config >= 4, "expected the core Hyprland config sections")
assert(curve_count >= 3, "expected animation curves")
assert(#calls.animations >= 10, "expected animation definitions")
assert(#calls.workspace_rules == 10, "expected ten workspace rules")
assert(#calls.window_rules >= 10, "expected window rules")
assert(#calls.gestures == 1, "expected the workspace gesture")
assert(calls.env.PATH and calls.env.PATH:find("/.local/bin:", 1, true), "PATH must include ~/.local/bin")
assert(calls.events["hyprland.start"], "missing hyprland.start handler")

local sections = {}
for _, section in ipairs(calls.config) do
    for key in pairs(section) do
        sections[key] = true
    end
end
for _, key in ipairs({ "general", "decoration", "animations", "input", "gestures" }) do
    assert(sections[key], "missing config section: " .. key)
end

local known_options = {}
for line in io.lines(root .. "/tests/fixtures/hyprland-0.57-config-keys.txt") do
    if line ~= "" and line:sub(1, 1) ~= "#" then
        known_options[line] = true
    end
end
local function check_options(prefix, value)
    for key, nested in pairs(value) do
        local path = prefix == "" and key or (prefix .. "." .. key)
        if type(nested) == "table" then
            check_options(path, nested)
        else
            assert(known_options[path], "unknown Hyprland config key: " .. path)
        end
    end
end
for _, section in ipairs(calls.config) do
    check_options("", section)
end

local keys = {}
for _, bind in ipairs(calls.binds) do
    assert(bind.key and bind.key ~= "", "keybind has no key")
    assert(bind.action and bind.action.__dispatcher, "keybind has no dispatcher: " .. bind.key)
    assert(not keys[bind.key], "duplicate keybind: " .. bind.key)
    keys[bind.key] = true
end
assert(#calls.binds >= 60, "too few keybinds")

calls.events["hyprland.start"]()
local started_shell = false
local started_backend = false
for _, command in ipairs(calls.exec) do
    started_shell = started_shell or command:find("qs -c onyx", 1, true) ~= nil
    started_backend = started_backend or command:find("onyx-core", 1, true) ~= nil
end
assert(started_shell, "autostart must start qs -c onyx")
assert(started_backend, "autostart must start onyx-core")

print(string.format(
    "Hyprland Lua config checks passed (%d binds, %d window rules, %d workspace rules)",
    #calls.binds,
    #calls.window_rules,
    #calls.workspace_rules
))
