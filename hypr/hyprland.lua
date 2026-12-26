--------------------------------------------------------------------------------
-- 🌊 NamiConfig - Hyprland Lua Configuration (Hyprland 0.57+)
--
-- This file only loads the pieces, in order. Edit the piece you want:
--
--   conf/monitors.lua     monitors
--   conf/env.lua          environment variables
--   conf/autostart.lua    programs started at login
--   conf/appearance.lua   borders, rounding, shadows, THE one opacity + blur for all apps
--   conf/layouts.lua      dwindle / master / scrolling
--   conf/input.lua        keyboard, touchpad, mice, gestures
--   conf/system.lua       rendering, cursor, VRR, XWayland, misc
--   conf/animations.lua   curves and springs (smooth, no bounce)
--   conf/keybinds.lua     keybindings
--   conf/rules.lua        window and layer rules
--   conf/motion.lua       window blur rests as a workspace switch starts
--   conf/lib.lua          shared helpers (settings, theme colours)
--
-- Generated / shared files (keep these names, other tools use them):
--   ~/.config/atelier/settings.json  the Settings app's file, read via atelier-mode.lua (M.settings)
--   theme.lua             written by `atelier-theme apply <id>` (border/shadow colours)
--   atelier-mode.lua      Normal / Dev / Game modes + the animation set (used by the shell)
--------------------------------------------------------------------------------

local modules = {
    "monitors", "env", "autostart", "appearance", "layouts",
    "input", "system", "animations", "keybinds", "rules", "motion", "traditional",
}

-- A broken module is reported and skipped; the rest still load.
for _, name in ipairs(modules) do
    local ok, err = pcall(require, "conf." .. name)
    if not ok then
        hl.notification.create({ text = "hypr conf/" .. name .. ".lua: " .. tostring(err), timeout = 10000 })
    end
end

--------------------------------------------------------------------------------
-- Performance mode (last, so it wins): applies the animation set, and re-applies Game/Dev
-- mode if the shell has one on, so a config reload doesn't drop you back to Normal.
--------------------------------------------------------------------------------
local mode = require("conf.lib").mode
if mode then
    local ok, err = pcall(function()
        mode.animations("normal", 1)      -- always defined, even if a mode then turns them off
        mode.apply(mode.saved_mode())
    end)
    if not ok then
        hl.notification.create({ text = "atelier-mode.lua: " .. tostring(err), timeout = 8000 })
    end
end

--------------------------------------------------------------------------------
-- Machine-local overrides (optional, outside the repo): ~/.config/atelier/hyprland-local.lua
-- Plain hl.* calls for one machine only, e.g. a phone's rotated touchscreen or a GPU that
-- needs software cursors. Loaded last so it wins; a broken file is reported, not fatal.
--------------------------------------------------------------------------------
do
    local path = os.getenv("HOME") .. "/.config/atelier/hyprland-local.lua"
    local f = io.open(path, "r")
    if f then
        f:close()
        local ok, err = pcall(dofile, path)
        if not ok then
            hl.notification.create({ text = "hyprland-local.lua: " .. tostring(err), timeout = 10000 })
        end
    end
end
