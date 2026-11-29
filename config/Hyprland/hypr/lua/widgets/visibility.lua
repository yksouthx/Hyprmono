-- Pure occupancy logic for "desktop widgets only on an empty workspace".
-- It takes the hl API table as an argument so it can be tested without Hyprland.
--
-- Occupied means: the monitor's active workspace, its active special workspace
-- (overlay) or a pinned window on that monitor holds at least one mapped,
-- non-hidden window. Floating and fullscreen windows count like any other.
local M = {}

local function same_ws(a, b)
    return a ~= nil and b ~= nil and a.id == b.id
end

-- ignore: address of a window that is closing and must not be counted.
function M.monitor_occupied(api, mon, ignore)
    local ws = mon.active_workspace
    local special = mon.active_special_workspace
    for _, w in ipairs(api.get_windows({ mapped = true })) do
        if w.address ~= ignore and w.mapped and not w.hidden and w.monitor and w.monitor.id == mon.id then
            if w.pinned or same_ws(w.workspace, ws) or same_ws(w.workspace, special) then
                return true
            end
        end
    end
    return false
end

-- Controller: apply(visible:boolean) is only called when the decision flips.
-- Policy "focused": widgets follow the focused monitor's active workspace,
-- because Noctalia's runtime show/hide IPC has no per-monitor argument.
function M.new(api, apply)
    local self = { state = nil }

    function self.evaluate(ignore)
        local mon = api.get_active_monitor()
        if not mon then
            return
        end
        local visible = not M.monitor_occupied(api, mon, ignore)
        if visible ~= self.state then
            self.state = visible
            apply(visible)
        end
    end

    -- Force the next evaluate() to re-apply (shell restarted, config reloaded).
    function self.invalidate()
        self.state = nil
    end

    return self
end

return M
