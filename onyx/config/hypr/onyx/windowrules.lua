local function floating(name, match, width, height)
    hl.window_rule({
        name = name,
        match = match,
        float = true,
        size = tostring(width) .. " " .. tostring(height),
        center = true,
    })
end

floating("utility-pavucontrol", { class = "^(pavucontrol)$" }, 900, 620)
floating("utility-nm-connections", { class = "^(nm-connection-editor)$" }, 900, 640)
floating("utility-blueman", { class = "^(blueman-manager)$" }, 900, 640)
floating("dialog-open-file", { title = "^(Open File)(.*)$" }, 980, 700)
floating("dialog-save-file", { title = "^(Save File)(.*)$" }, 980, 700)

hl.window_rule({
    name = "dialog-choose-files",
    match = { title = "^(Choose Files)(.*)$" },
    float = true,
})

-- Ignore maximise requests from clients that do not need them.
hl.window_rule({
    name = "suppress-maximize",
    match = { class = ".*" },
    suppress_event = "maximize",
})

-- Menus and other unmanaged surfaces can report empty identities.
hl.window_rule({
    name = "ignore-empty-window",
    match = { class = "^$", title = "^$" },
    no_focus = true,
})

hl.window_rule({
    name = "steam-stay-focused",
    match = { class = "^(steam_app_.*)$" },
    stay_focused = true,
})

hl.window_rule({
    name = "steam-idle-inhibit",
    match = { class = "^(steam_app_.*)$" },
    idle_inhibit = "fullscreen",
})

hl.window_rule({
    name = "kitty-opacity",
    match = { class = "^(kitty)$" },
    opacity = "0.96 0.90",
})

hl.window_rule({
    name = "vscode-opacity",
    match = { class = "^(code)$" },
    opacity = "0.98 0.92",
})

-- Quickshell panels are layer-shell surfaces and must never take focus as
-- ordinary windows.
hl.window_rule({
    name = "quickshell-no-initial-focus",
    match = { class = "^(qs)$" },
    no_initial_focus = true,
})
