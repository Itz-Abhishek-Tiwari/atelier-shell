-- Window blur rests while windows move.
--
-- Drawing blurred windows is what made Normal mode drop frames on this iGPU, and only while
-- something moves (measured with setup/bench/motion.py, 2026-12-26: about 1.5 dropped frames per
-- workspace switch; shadows, dimming, opacity and the number of blur passes made little
-- difference). So a rule turns blur off for windows for as long as the animation runs. Through a
-- 90 % opaque window that is a change of about 1 % in colour, in motion.
--
-- The rule only touches windows: the shell's bar and drawers keep their blur and never flicker, and
-- the modes, Settings and the wallpaper transition go on owning `decoration.blur.enabled`.
local lib = require("conf.lib")

local rule = hl.window_rule({ name = "motion-no-blur", match = { class = ".*" }, no_blur = true })
rule:set_enabled(false)

-- see-through windows would visibly pop when the blur comes back: leave those alone
local SEE_THROUGH = 0.8

local timer
local function pause()
    local ms = atelier_motion_ms or 0        -- the running mode's longest animation (atelier-mode.lua)
    if ms <= 0 or not hl.get_config("decoration.blur.enabled") or not hl.get_config("animations.enabled") then return end
    if (tonumber(hl.get_config("decoration.active_opacity")) or 1) < SEE_THROUGH
        or (tonumber(hl.get_config("decoration.inactive_opacity")) or 1) < SEE_THROUGH then return end
    if timer then timer:set_enabled(false) else rule:set_enabled(true) end
    timer = hl.timer(function()
        timer = nil
        rule:set_enabled(false)
    end, { timeout = ms + 50, type = "oneshot" })
end

if lib.mode then
    for _, event in ipairs({ "workspace.active", "workspace.special_active", "window.open", "window.close" }) do
        hl.on(event, pause)
    end
end
function atelier_blur_paused() return timer ~= nil end   -- for checking: hyprctl eval 'error(tostring(atelier_blur_paused()))'
