-- Copy to ~/.config/atelier/host.lua and edit. Not tracked in git: it describes one machine.
-- Read by hypr/atelier-mode.lua (M.host). Every key is optional; a missing file is fine.
return {
    -- `hyprctl devices` name of the mouse that gets the custom acceleration curve
    -- (Settings → Keyboard & mouse → "Mouse curve"). Leave out to skip.
    mouse = "mosart-semi.-2.4g-keyboard-mouse-1",

    -- optional: your own curve instead of the default macOS-style one
    -- mouse_curve = "custom 0.25 0.0 0.18 0.417 0.686 0.975 1.278 1.59 1.909 2.233 2.562 2.893 3.227",
}
