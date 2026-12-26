-- Atelier performance modes, applied live (no reload, so no cursor hitch):
--
--   hyprctl eval 'dofile(os.getenv("HOME") .. "/.config/hypr/atelier-mode.lua")("game")'
--
--   normal  your own look from Settings (~/.config/atelier/settings.json)
--   dev     programming: opaque windows (crisp text, no blur work behind them), 1-pass blur,
--           shorter, low-travel window animations (M.motion.dev), no dimming
--   game    maximum performance: no blur, no shadows, no animations, opaque windows,
--           tearing allowed for fullscreen games
--   saver   battery saver: the least the compositor can draw: no blur, no shadows, NO
--           animations at all, no dimming, opaque windows (nothing is blended). Kept across logins.
--
-- The shell's own part of each mode (shadows, widgets, DND, power profile) lives in
-- quickshell/services/Perf.qml, which calls this file.
--
-- This file is also the single home of two things hyprland.lua uses at load time:
--   M.settings()    settings.json, mapped to Hyprland's names (M.from_shell), over the defaults
--   M.saved_mode()  the mode the shell last set (so a config reload keeps it)

local HOME = os.getenv("HOME")
local M = {}

-- Defaults for anything settings.json doesn't set (before the shell's first run, or a partial file).
-- setup/check-settings.py checks they match the Settings app's own defaults (Settings.qml).
M.defaults = {
    gaps_in = 5, gaps_out = 10, rounding = 14, active_opacity = 0.95, inactive_opacity = 0.90,
    blur = true, blur_passes = 2, shadow = true, animations = true,
    -- Settings → Animations (Normal mode only): speed multiplier, window and workspace styles
    anim = { speed = 1, windows = "popin", workspaces = "slide" },
    -- blur look (Settings → Appearance → Windows)
    blur_size = 9, blur_vibrancy = 0.17, blur_noise = 0.012, blur_contrast = 0.95, blur_brightness = 0.90,
    blur_xray = true,            -- true: windows blur only the wallpaper (cheap); false: whatever is behind them
    blur_popups = true,          -- menus and tooltips blur too
    dim_inactive = true, dim_strength = 0.06,
    solid_apps = true,           -- video, image viewers, games, creative apps stay opaque (rules.lua)
    solid_fullscreen = true,     -- fullscreen windows stay opaque
    shell_blur = true,           -- blur behind the shell's bar and drawers (rules.lua)
    layout = "dwindle", dwindle_preserve_split = true, dwindle_smart_split = false,
    master_orientation = "left", master_mfact = 0.55, master_new_on_top = false,
    scroll_column_width = 0.5,
    shell_glass = 0.92,          -- Quickshell surface opacity (Settings → Appearance → Glass)
    reserved = 0,                -- screen edges under the shell frame (written by the shell once it runs)
    -- Settings → Keyboard & mouse (conf/input.lua): Hyprland `input` options, as hl.config takes them
    input = {
        kb_layout = "us", kb_variant = "", kb_options = "",
        repeat_rate = 25, repeat_delay = 600, numlock_by_default = false,
        sensitivity = 0, accel_profile = "adaptive", natural_scroll = false, left_handed = false,
        follow_mouse = 1, scroll_factor = 1.0,
        touchpad = {
            natural_scroll = true, scroll_factor = 0.45, tap_to_click = true,
            clickfinger_behavior = true, disable_while_typing = true, drag_lock = 0,
        },
    },
    mouse_curve = true,          -- macOS-style acceleration curve on the 2.4 GHz mouse
    shell_layout = "atelier",    -- Settings → Bar → Layout: "classic" = Traditional (conf/traditional.lua)
    titlebar_buttons = "right",  -- Traditional title bars: left | right
    -- Settings → Keyboard & mouse → Touchpad gestures (registered in conf/input.lua)
    gestures = {
        workspace = true, workspace_fingers = 3,   -- swipe sideways: previous / next workspace
        invert = false, create_new = true, distance = 300,
        overview = true,                           -- the other finger count, up opens / down closes
        launcher = true, pinch_fingers = 4,        -- pinch in opens, pinch out closes
    },
    -- Settings → Modes: what Programming and Game mode change (missing keys: these)
    modes = {
        dev  = { opaque = true, dim = false, blur = "light", shadows = true, animations = true, anim_speed = 0.6 },
        game = { opaque = true, blur = "off", shadows = false, animations = false, tearing = true },
        saver = { opaque = true, dim = false, blur = "off", shadows = false },
    },
    -- Settings → Displays (conf/monitors.lua): one hl.monitor spec per output
    monitors = {},
    -- Settings → Shortcuts (conf/keybinds.lua): new keys for built-in shortcuts ("" = off) + your own
    binds = { overrides = {}, custom = {} },
}

-- ── Settings → Hyprland ──────────────────────────────────────────────────────
-- The Settings app saves ~/.config/atelier/settings.json (camelCase, grouped by page). This is the
-- one place that turns it into the flat table the conf/ modules read (lib.win): Hyprland's names,
-- clamped and rounded. Keys missing from the file come from M.defaults.
local json = dofile(HOME .. "/.config/hypr/conf/json.lua")
M.SETTINGS_JSON = HOME .. "/.config/atelier/settings.json"

-- nil in, nil out: a key missing from settings.json must fall through to M.defaults, not become 0
local function round(x) x = tonumber(x); return x and math.floor(x + 0.5) end
local function clamp(x, lo, hi) x = tonumber(x); return x and math.max(lo, math.min(hi, x)) end
local function flag(b, yes, no) if b == nil then return nil elseif b then return yes else return no end end
local function trim(s) return (tostring(s or ""):gsub("^%s+", ""):gsub("%s+$", "")) end
-- defaults under values, recursively (so a partial `input` keeps the other input defaults)
local function fill(t, d)
    if type(d) ~= "table" then return t == nil and d or t end
    if type(t) ~= "table" then t = {} end
    for k, v in pairs(d) do t[k] = fill(t[k], v) end
    return t
end
M.fill = fill

-- Screen edges the shell frame covers (bar, frame, dock). Same rule as Atelier.inset* in the shell.
local function inset(a, dock, edge)
    local bar = ({ left = 1, right = 1, top = 1, bottom = 1 })[a.barPosition] and a.barPosition or "left"
    if edge == "bottom" and a.layout == "classic" and bar ~= "bottom" then return round((tonumber(dock.iconSize) or 40) + 14) end
    local barW = (a.layout == "classic" and bar == "top") and 32 or a.barWidth
    local fe = type(a.frameEdges) == "table" and a.frameEdges or {}
    if edge == bar then return round(barW) or 0 end
    if type(fe[edge]) == "number" then return round(math.max(0, fe[edge])) end
    return round(a.frame) or 0
end

local CAPS = { escape = "caps:escape", ctrl = "ctrl:nocaps", swapescape = "caps:swapescape", off = "caps:none" }

function M.from_shell(s)
    local w, a, i = s.windows, s.appearance, s.input
    local t = {}
    if w and a then
        local glass = a.glassMatchWindows and w.activeOpacity or a.glass
        t.gaps_in, t.gaps_out = round(w.gapsIn), round(w.gapsOut)
        -- linked: concentric with the shell frame (frame rounding − screen-edge gap)
        if a.linkRounding ~= false and a.rounding and w.gapsOut then
            t.rounding = math.max(0, round(a.rounding - w.gapsOut))
        else
            t.rounding = round(w.rounding)
        end
        t.active_opacity, t.inactive_opacity = w.activeOpacity, w.inactiveOpacity
        t.blur, t.blur_passes, t.blur_size = w.blur, round(w.blurPasses), round(w.blurSize)
        t.blur_vibrancy, t.blur_noise, t.blur_contrast, t.blur_brightness = w.blurVibrancy, w.blurNoise, w.blurContrast, w.blurBrightness
        t.blur_xray = flag(w.blurBehind, false, true)      -- blurBehind = blur real windows behind (xray off)
        t.blur_popups, t.dim_inactive, t.dim_strength = w.blurPopups, w.dimInactive, w.dimStrength
        t.solid_apps, t.solid_fullscreen, t.shell_blur = w.solidApps, w.solidFullscreen, a.shellBlur
        t.shadow, t.animations = w.shadow, w.animations
        t.anim = { speed = math.max(0.25, tonumber(w.animSpeed) or 1), windows = w.animWindows, workspaces = w.animWorkspaces }
        t.layout = w.layout
        t.dwindle_preserve_split, t.dwindle_smart_split = w.dwindlePreserveSplit, w.dwindleSmartSplit
        t.master_orientation, t.master_mfact, t.master_new_on_top = w.masterOrientation, w.masterFactor, w.masterNewOnTop
        t.scroll_column_width = w.scrollColumnWidth
        t.shell_layout = a.layout == "classic" and "classic" or "atelier"            -- conf/traditional.lua
        t.titlebar_buttons = a.titlebarButtons == "left" and "left" or "right"
        t.shell_glass = glass and math.min(1, glass)                                  -- blur threshold, conf/rules.lua
        local dock = s.dock or {}
        t.reserved = { top = inset(a, dock, "top"), right = inset(a, dock, "right"),
                       bottom = inset(a, dock, "bottom"), left = inset(a, dock, "left") }   -- conf/monitors.lua
    end
    local m = s.modes
    if m then   -- Settings → Modes: the compositor half of Programming / Game / Battery saver
        t.modes = {
            dev   = { opaque = m.devOpaque, blur = m.devBlur, shadows = m.devShadows, animations = m.devAnimations,
                      dim = m.devDim, anim_speed = m.devAnimSpeed },
            game  = { opaque = m.gameOpaque, blur = m.gameBlur, shadows = m.gameShadows, animations = m.gameAnimations,
                      tearing = m.gameTearing },
            saver = { opaque = m.saverOpaque, blur = m.saverBlur, shadows = m.saverShadows, animations = false, dim = m.saverDim },
        }
    end
    if i then   -- Settings → Keyboard & mouse (conf/input.lua)
        local opts = {}
        local function add(o) o = trim(o); if o ~= "" then opts[#opts + 1] = o end end
        add(CAPS[i.capsLock] or "")
        add(i.layoutSwitch or "")
        for o in tostring(i.kbOptions or ""):gmatch("[^,]+") do add(o) end
        local kb = trim(i.kbLayout)
        t.input = {
            kb_layout = kb ~= "" and kb or "us", kb_variant = trim(i.kbVariant), kb_options = table.concat(opts, ","),
            repeat_rate = round(i.repeatRate), repeat_delay = round(i.repeatDelay), numlock_by_default = i.numlock,
            sensitivity = clamp(i.sensitivity, -1, 1), accel_profile = i.accelProfile == "flat" and "flat" or "adaptive",
            natural_scroll = i.naturalScroll, scroll_factor = i.scrollFactor, left_handed = i.leftHanded,
            follow_mouse = flag(i.followMouse, 1, 0),
            touchpad = { natural_scroll = i.tpNatural, scroll_factor = i.tpScroll, tap_to_click = i.tpTap,
                         clickfinger_behavior = i.tpClickfinger, disable_while_typing = i.tpDwt, drag_lock = flag(i.tpDragLock, 1, 0) },
        }
        t.mouse_curve = i.mouseCurve
        local function fingers(n, d) return (n == 3 or n == 4) and n or d end
        t.gestures = {
            workspace = i.gestureWorkspace, workspace_fingers = fingers(i.gestureFingers, 3),
            overview = i.gestureOverview, launcher = i.gestureLauncher, pinch_fingers = fingers(i.pinchFingers, 4),
            invert = i.gestureInvert, create_new = i.gestureCreateNew, distance = round(clamp(i.gestureDistance, 100, 1000)),
        }
    end
    local mons = s.displays and s.displays.monitors
    if type(mons) == "table" then   -- Settings → Displays (conf/monitors.lua)
        t.monitors = {}
        for _, d in ipairs(mons) do
            if type(d) == "table" and type(d.output) == "string" and d.output ~= "" then
                local o = { output = d.output, mode = d.mode or "preferred", position = d.position or "auto",
                            scale = d.scale == nil and "auto" or d.scale, transform = round(d.transform or 0) }
                if d.vrr ~= nil then o.vrr = round(d.vrr) end
                if d.disabled then o.disabled = true end
                if d.mirror and d.mirror ~= "" then o.mirror = tostring(d.mirror) end
                t.monitors[#t.monitors + 1] = o
            end
        end
    end
    local k = s.keybinds
    if k then   -- Settings → Shortcuts (conf/keybinds.lua)
        local ov, custom = {}, {}
        for id, keys in pairs(type(k.overrides) == "table" and k.overrides or {}) do
            if type(keys) == "string" then ov[id] = keys end
        end
        for _, c in ipairs(type(k.custom) == "table" and k.custom or {}) do
            if type(c) == "table" and c.keys and c.cmd then
                custom[#custom + 1] = { keys = tostring(c.keys), cmd = tostring(c.cmd), label = tostring(c.label or "") }
            end
        end
        t.binds = { overrides = ov, custom = custom }
    end
    return t
end

-- The flat table, from settings.json over the defaults. Before the shell has ever run (no
-- settings.json yet), an old atelier-settings.lua from earlier versions still counts.
function M.settings()
    local s = json.read(M.SETTINGS_JSON)
    local t
    if type(s) == "table" then
        t = M.from_shell(s)
    else
        local ok, old = pcall(dofile, HOME .. "/.config/hypr/atelier-settings.lua")
        t = (ok and type(old) == "table") and old or {}
    end
    return fill(t, M.defaults)
end

-- The shell persists its mode to ~/.config/atelier/mode (see Perf.qml). Dev and Saver mode are
-- kept across logins; Game mode only within the Hyprland session that set it.
function M.saved_mode()
    local f = io.open(HOME .. "/.config/atelier/mode", "r")
    if not f then return "normal" end
    local raw = f:read("a") or ""
    f:close()
    local mode = raw:match('"mode"%s*:%s*"(%a+)"')
    if mode == "dev" or mode == "saver" then return mode end
    if mode == "game" and raw:match('"session"%s*:%s*"([^"]*)"') == os.getenv("HYPRLAND_INSTANCE_SIGNATURE") then
        return mode
    end
    return "normal"
end

-- Motion, one profile per mode. Curves and springs are defined in conf/animations.lua.
-- Each leaf is { speed, curve, style }; Hyprland "speed" is in 100 ms units (smaller = faster),
-- `false` turns that leaf off. Springs (glide, swift) are near-critically damped: no wobble.
--
--   normal  Caelestia / Material 3: windows decelerate in (emphasizedDecel), accelerate out
--           (emphasizedAccel), moves, fades and workspaces on the standard curve
--   dev     crisp: the same timing scaled by Settings → Modes → "Animation length", but with
--           less travel (windows barely scale, workspaces slide 5 %) and no soft tails, so
--           motion never pulls your eye off the code
--   game    still: only used when Game mode keeps animations on. Fades only, nothing moves or
--           scales (a moving window makes the compositor redraw the whole game every frame)
local springs = { glide = true, swift = true }
M.motion = {
    -- normal: Caelestia's Hyprland motion (Material 3), matched to the shell's Anim tokens.
    -- Layers fade rather than slide: the shell re-maps its own frame / drawer surfaces (glass
    -- changes), and a slide would make the bar visibly move on those re-maps.
    normal = {
        windowsIn        = { 5.0, "emphasizedDecel", "popin 92%" },
        windowsOut       = { 3.0, "emphasizedAccel", "popin 94%" },
        windowsMove      = { 6.0, "standard" },
        fadeIn           = { 6.0, "standard" },
        fadeOut          = { 6.0, "standard" },
        fadeSwitch       = { 6.0, "standard" },
        fadeShadow       = { 6.0, "standard" },
        fadeDim          = { 6.0, "standard" },
        border           = { 6.0, "standard" },
        layersIn         = { 5.0, "emphasizedDecel", "fade" },
        layersOut        = { 4.0, "emphasizedAccel", "fade" },
        fadeLayersIn     = { 5.0, "standard" },
        fadeLayersOut    = { 4.0, "standard" },
        workspaces       = { 5.0, "standard", "slide" },
        specialWorkspace = { 4.0, "specialWorkSwitch", "slidefadevert 15%" },
        zoomFactor       = { 5.0, "emphasizedDecel" },
    },
    dev = {
        windowsIn        = { 3.0, "swift",        "popin 97%" },
        windowsOut       = { 1.4, "easeInSoft",   "popin 98%" },
        windowsMove      = { 3.2, "swift" },
        fadeIn           = { 1.8, "almostLinear" },
        fadeOut          = { 1.2, "almostLinear" },
        fadeSwitch       = { 2.2, "quick" },
        fadeShadow       = { 2.2, "quick" },
        fadeDim          = { 2.5, "almostLinear" },
        border           = { 2.5, "quick" },
        layersIn         = { 2.4, "easeOutQuint", "fade" },
        layersOut        = { 1.2, "easeInSoft",   "fade" },
        fadeLayersIn     = { 1.6, "almostLinear" },
        fadeLayersOut    = { 1.0, "almostLinear" },
        workspaces       = { 3.4, "easeOutQuint", "slidefade 5%" },
        specialWorkspace = { 3.2, "easeOutQuint", "slidefadevert 5%" },
        zoomFactor       = { 3.0, "easeOutQuint" },
    },
    game = {
        windowsIn        = { 1.6, "almostLinear", "popin 100%" },
        windowsOut       = { 1.0, "almostLinear", "popin 100%" },
        windowsMove      = false,
        fadeIn           = { 1.6, "almostLinear" },
        fadeOut          = { 1.0, "almostLinear" },
        fadeSwitch       = false,
        fadeShadow       = false,
        fadeDim          = false,
        border           = false,
        layersIn         = { 1.4, "almostLinear", "fade" },
        layersOut        = { 1.0, "almostLinear", "fade" },
        fadeLayersIn     = { 1.4, "almostLinear" },
        fadeLayersOut    = { 1.0, "almostLinear" },
        workspaces       = { 1.6, "almostLinear", "fade" },
        specialWorkspace = { 1.6, "almostLinear", "fade" },
        zoomFactor       = false,
    },
}

-- Normal mode with the user's choices from Settings → Animations laid over it
local WINDOW_STYLES = {
    popin  = { "popin 92%", "popin 94%" },
    slide  = { "slide", "slide" },
    gnomed = { "gnomed", "gnomed" },
    fade   = false,                      -- no movement: windows only fade (fadeIn / fadeOut)
}
local WORKSPACE_STYLES = { slide = "slide", slidevert = "slidevert", slidefade = "slidefade 20%", fade = "fade", none = false }
function M.normal_motion(set, k)
    local a = (M.settings().anim) or M.defaults.anim
    local out = {}
    for leaf, v in pairs(set) do out[leaf] = v end
    local w = WINDOW_STYLES[a.windows]
    if w == false then
        out.windowsIn, out.windowsOut = false, false
    elseif w then
        out.windowsIn  = { set.windowsIn[1],  set.windowsIn[2],  w[1] }
        out.windowsOut = { set.windowsOut[1], set.windowsOut[2], w[2] }
    end
    local ws = WORKSPACE_STYLES[a.workspaces]
    if ws == false then out.workspaces = false
    elseif ws then out.workspaces = { set.workspaces[1], set.workspaces[2], ws } end
    local speed = tonumber(a.speed) or 1
    if speed < 0.25 then speed = 0.25 end
    return out, k / speed
end

-- Apply a mode's motion profile; `k` scales every duration (Programming mode's slider).
function M.animations(mode, k)
    if type(mode) == "number" then mode, k = "normal", mode end   -- old call style: M.animations(k)
    local set = M.motion[mode] or M.motion.normal
    k = k or 1
    if mode == "normal" then set, k = M.normal_motion(set, k) end
    for leaf, a in pairs(set) do
        if a == false then
            hl.animation({ leaf = leaf, enabled = false })
        else
            local spec = { leaf = leaf, enabled = true, speed = a[1] * k, style = a[3] }
            if springs[a[2]] then spec.spring = a[2] else spec.bezier = a[2] end
            hl.animation(spec)
        end
    end
    hl.animation({ leaf = "borderangle", enabled = false })   -- no looping gradient
    -- how long windows are in motion at most, in ms: conf/motion.lua rests their blur for that long
    local longest = 0
    for _, leaf in ipairs({ "windowsIn", "windowsOut", "windowsMove", "workspaces", "specialWorkspace" }) do
        if set[leaf] then longest = math.max(longest, set[leaf][1] * k * 100) end
    end
    atelier_motion_ms = math.floor(longest + 0.5)
end

-- one mode's settings from Settings → Modes, filled in from the defaults
local function mode_opts(t, name)
    local o, d = (t.modes or {})[name] or {}, M.defaults.modes[name]
    local r = {}
    for k, v in pairs(d) do r[k] = v end
    for k, v in pairs(o) do r[k] = v end
    return r
end

function M.apply(mode)
    local t = M.settings()
    atelier_mode = mode      -- global: Settings' live apply re-applies the current mode after it
    if mode == "game" or mode == "dev" or mode == "saver" then
        local o = mode_opts(t, mode)
        local blur = { enabled = o.blur ~= "off" and t.blur }
        if o.blur == "light" then blur.passes = 1 elseif o.blur == "normal" then blur.passes = t.blur_passes end
        hl.config({
            general    = { allow_tearing = mode == "game" and o.tearing == true },
            decoration = {
                active_opacity   = o.opaque and 1.0 or t.active_opacity,
                inactive_opacity = o.opaque and 1.0 or t.inactive_opacity,
                dim_inactive     = o.dim == true,
                blur = blur, shadow = { enabled = o.shadows and t.shadow },
            },
            animations = { enabled = mode ~= "saver" and o.animations and t.animations },   -- Saver never animates
        })
        if mode ~= "saver" and o.animations and t.animations then M.animations(mode, mode == "dev" and (o.anim_speed or 0.6) or 1) end
    else
        hl.config({
            general    = { allow_tearing = false },
            decoration = {
                active_opacity = t.active_opacity, inactive_opacity = t.inactive_opacity, dim_inactive = t.dim_inactive,
                blur = { enabled = t.blur, passes = t.blur_passes }, shadow = { enabled = t.shadow },
            },
            animations = { enabled = t.animations },
        })
        M.animations("normal", 1)
    end
end

-- Settings → Keyboard & mouse. Used by conf/input.lua at load and by the shell live:
--   hyprctl eval 'dofile(os.getenv("HOME") .. "/.config/hypr/atelier-mode.lua").apply_input()'
-- This machine's hardware lives outside the repo, in ~/.config/atelier/host.lua (optional; see
-- setup/host.example.lua). `mouse` = the `hyprctl devices` name that gets the macOS-style curve.
function M.host()
    local ok, h = pcall(dofile, HOME .. "/.config/atelier/host.lua")
    return (ok and type(h) == "table") and h or {}
end
M.MOUSE_CURVE = "custom 0.25 0.0 0.18 0.417 0.686 0.975 1.278 1.59 1.909 2.233 2.562 2.893 3.227"
function M.apply_input(t)
    t = t or M.settings()
    local input = t.input or M.defaults.input
    hl.config({ input = input })
    local g = t.gestures or M.defaults.gestures
    hl.config({ gestures = {
        workspace_swipe_invert     = g.invert == true,
        workspace_swipe_create_new = g.create_new ~= false,
        workspace_swipe_distance   = math.floor(tonumber(g.distance) or 300),
    } })
    local host = M.host()
    if type(host.mouse) == "string" and host.mouse ~= "" then
        hl.device({
            name          = host.mouse,
            accel_profile = t.mouse_curve ~= false and (host.mouse_curve or M.MOUSE_CURVE) or (input.accel_profile or "adaptive"),
        })
    end
end

-- Settings → Displays. `forget` = outputs that lost their saved settings (back to preferred/auto).
function M.apply_monitors(t, forget)
    t = t or M.settings()
    local reserved = t.reserved or 0
    for _, name in ipairs(forget or {}) do
        pcall(hl.monitor, { output = name, mode = "preferred", position = "auto", scale = 1, reserved = reserved })
    end
    for _, m in ipairs(t.monitors or {}) do
        if type(m) == "table" and type(m.output) == "string" and m.output ~= "" then
            local spec = { reserved = reserved }
            for k, v in pairs(m) do spec[k] = v end
            local ok, err = pcall(hl.monitor, spec)
            if not ok then
                hl.notification.create({ text = "Display " .. m.output .. ": " .. tostring(err), timeout = 8000 })
            end
        end
    end
end

-- ── Live apply ───────────────────────────────────────────────────────────────
-- The shell calls this after every save of settings.json:
--   hyprctl eval 'dofile(os.getenv("HOME") .. "/.config/hypr/atelier-mode.lua").apply_live()'
-- It re-applies only the parts that changed since the config was loaded (or the last call), so a
-- change on an unrelated page costs nothing and a monitor is never re-modeset for no reason.
-- Monitor layout and gesture registration need a config reload; that reload re-reads everything.
local function ser(v)   -- stable text form of a value, for change detection
    if type(v) ~= "table" then return tostring(v) end
    local keys = {}
    for k in pairs(v) do keys[#keys + 1] = k end
    table.sort(keys, function(x, y) return tostring(x) < tostring(y) end)
    local out = {}
    for _, k in ipairs(keys) do out[#out + 1] = tostring(k) .. "=" .. ser(v[k]) end
    return "{" .. table.concat(out, ",") .. "}"
end
local LIVE = { input = true, mouse_curve = true, gestures = true, monitors = true, reserved = true, binds = true }
-- blur threshold for the shell's glass: just under its surface opacity (see conf/rules.lua)
function M.glass_cut(glass)
    return math.floor(math.max(0.3, math.min(0.97, (tonumber(glass) or 0.92) - 0.03)) * 100 + 0.5) / 100
end

function M.live_parts(t)
    local g = t.gestures or {}
    local rest = {}
    for k, v in pairs(t) do if not LIVE[k] then rest[k] = v end end
    return {
        input    = ser({ t.input, t.mouse_curve, g.invert, g.create_new, g.distance }),
        gestures = ser({ g.workspace, g.workspace_fingers, g.overview, g.launcher, g.pinch_fingers }),
        monitors = ser({ t.monitors, t.reserved }),
        -- the shell's glass blur threshold (conf/rules.lua): a layer rule that can't be changed in
        -- place, so a new glass opacity needs the config reloaded (the shell re-maps 1.2 s later)
        glass    = ser(M.glass_cut(t.shell_glass)),
        binds    = ser(t.binds),
        rest     = ser(rest),
    }
end

function M.apply_live()
    local t = M.settings()
    local now, last = M.live_parts(t), atelier_live or {}
    atelier_live = now      -- global: survives between `hyprctl eval` calls
    if now.monitors ~= last.monitors or now.gestures ~= last.gestures or now.glass ~= last.glass then
        hl.exec_cmd("hyprctl reload")   -- monitors re-apply on reload; gestures register only then
        return "reload"
    end
    if now.input ~= last.input then M.apply_input(t) end
    if now.binds ~= last.binds and atelier_apply_binds then atelier_apply_binds(t.binds) end
    if now.rest == last.rest then return "input/binds" end
    hl.config({
        general = { gaps_in = t.gaps_in, gaps_out = t.gaps_out, layout = t.layout },
        decoration = {
            rounding = t.rounding, active_opacity = t.active_opacity, inactive_opacity = t.inactive_opacity,
            dim_inactive = t.dim_inactive, dim_strength = t.dim_strength,
            blur = { enabled = t.blur, passes = t.blur_passes, size = t.blur_size, vibrancy = t.blur_vibrancy,
                     noise = t.blur_noise, contrast = t.blur_contrast, brightness = t.blur_brightness,
                     xray = t.blur_xray, popups = t.blur_popups },
            shadow = { enabled = t.shadow },
        },
        animations = { enabled = t.animations },
        dwindle = { preserve_split = t.dwindle_preserve_split, smart_split = t.dwindle_smart_split },
        master = { orientation = t.master_orientation, mfact = t.master_mfact, new_on_top = t.master_new_on_top },
        scrolling = { column_width = t.scroll_column_width },
    })
    if atelier_apply_solid then atelier_apply_solid(t) end
    if atelier_apply_shell_blur then atelier_apply_shell_blur(t) end
    if atelier_apply_traditional then atelier_apply_traditional(t) end
    -- a performance mode overrides opacity, blur and animations: put it back on top
    if atelier_mode and atelier_mode ~= "normal" then M.apply(atelier_mode) else M.animations("normal", 1) end
    return "applied"
end

-- Callable, so `dofile(".../atelier-mode.lua")("game")` keeps working for Perf.qml.
return setmetatable(M, { __call = function(_, mode) return M.apply(mode) end })
