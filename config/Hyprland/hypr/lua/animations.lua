local cfg = require("./lua/core/config.lua")
-- Subtle, short animations; fully off in the performance profile.
hl.config({ animations = { enabled = not cfg.performance } })
if not cfg.performance then
    hl.curve("hmDecel", { type = "bezier", points = { { 0.05, 0.70 }, { 0.10, 1.00 } } })
    hl.animation({ leaf = "windows", enabled = true, speed = 3, bezier = "hmDecel", style = "popin 90%" })
    hl.animation({ leaf = "fade", enabled = true, speed = 3, bezier = "hmDecel" })
    hl.animation({ leaf = "workspaces", enabled = true, speed = 3, bezier = "hmDecel", style = "fade" })
end
