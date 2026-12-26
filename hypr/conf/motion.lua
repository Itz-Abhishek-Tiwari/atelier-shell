-- Window blur rests for the first moment of a keyboard workspace switch.
--
-- On this iGPU a switch dropped 1-2 frames right as it started, and only with window blur on
-- (setup/bench/motion.py, 2026-12-26; shadows, dimming, opacity and blur passes made little
-- difference). Resting the blur for just that start removes them, and it is back while the
-- workspaces are still sliding, so you never see still windows without it.
--
-- keybinds.lua calls atelier_rest_blur() itself. Don't hook it to "workspace.active": a touchpad
-- swipe can report that when it ends, so the blur visibly dropped out as the windows came to rest.
--
-- The rule only touches windows: the shell's bar and drawers keep their blur, and the modes,
-- Settings and the wallpaper transition go on owning `decoration.blur.enabled`.
local REST_MS = 120
local SEE_THROUGH = 0.8       -- windows more see-through than this would visibly pop: leave them alone

local rule = hl.window_rule({ name = "motion-no-blur", match = { class = ".*" }, no_blur = true })
rule:set_enabled(false)

local timer
function atelier_rest_blur()
    if not hl.get_config("decoration.blur.enabled") or not hl.get_config("animations.enabled") then return end
    if (tonumber(hl.get_config("decoration.active_opacity")) or 1) < SEE_THROUGH
        or (tonumber(hl.get_config("decoration.inactive_opacity")) or 1) < SEE_THROUGH then return end
    if timer then timer:set_enabled(false) else rule:set_enabled(true) end
    timer = hl.timer(function()
        timer = nil
        rule:set_enabled(false)
    end, { timeout = REST_MS, type = "oneshot" })
end
function atelier_blur_resting() return timer ~= nil end   -- for checking: hyprctl eval 'error(tostring(atelier_blur_resting()))'
