-- Session services. Noctalia provides bar, launcher, notifications, lock and
-- desktop widgets, so no second shell or notification daemon is started here.
hl.on("hyprland.start", function()
    hl.exec_cmd("noctalia")
end)
