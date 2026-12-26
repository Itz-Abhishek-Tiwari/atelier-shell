pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.services

// Shared design tokens for the Caelestia-style frame + drawers.
// Colours come from the active system theme (~/.config/atelier/theme.json, written by
// `atelier-theme apply <id>`) and update live; Catppuccin Mocha is the fallback.
// Geometry and motion follow Caelestia.
Singleton {
    id: root

    // ── Active theme ─────────────────────────────────────────────────────────
    readonly property var fallback: ({
        id: "catppuccin-mocha", name: "Catppuccin Mocha", variant: "dark",
        colors: {
            base: "#1e1e2e", mantle: "#181825", crust: "#11111b", surface0: "#313244", surface1: "#45475a",
            surface2: "#585b70", overlay0: "#6c7086", overlay1: "#7f849c", text: "#cdd6f4", subtext1: "#bac2de",
            subtext0: "#a6adc8", red: "#f38ba8", peach: "#fab387", yellow: "#f9e2af", green: "#a6e3a1",
            teal: "#94e2d5", sky: "#89dceb", sapphire: "#74c7ec", blue: "#89b4fa", lavender: "#b4befe",
            mauve: "#cba6f7", pink: "#f5c2e7", accent: "#cba6f7", onAccent: "#11111b"
        }
    })
    readonly property var theme: {
        try {
            const t = JSON.parse(themeFile.text() || "null");
            if (t && t.colors && t.colors.base) return t;
        } catch (e) {}
        return fallback;
    }
    readonly property var c: theme.colors
    readonly property string themeId: theme.id
    readonly property string themeName: theme.name
    readonly property string mode: theme.variant === "light" ? "light" : "dark"
    readonly property bool isLight: mode === "light"

    FileView {
        id: themeFile
        path: Quickshell.env("HOME") + "/.config/atelier/theme.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
    }

    // "Caffeine": keeps the screen awake (IdleInhibitor lives in Frame.qml)
    property bool caffeine: false

    // ── Geometry ─────────────────────────────────────────────────────────────
    // (user-adjustable in the Settings app → Settings.qml / settings.json)
    // Traditional with the bar on top: a slim, flat macOS-style bar (no pills; Waybar.qml)
    readonly property bool flatBar: Settings.appearance.layout === "classic" && Settings.appearance.barPosition === "top"
    readonly property int barWidth: flatBar ? 32 : Settings.appearance.barWidth   // bar thickness (part of the frame)
    readonly property int frame: Settings.appearance.frame          // border thickness on top/right/bottom
    readonly property int barEndInset: Math.max(0, Settings.appearance.barEndInset || 0)   // bar ends clear of rounded corners
    readonly property int rounding: Settings.appearance.rounding    // inner frame corners + drawer corners
    // Traditional layout (Settings → Bar → Layout): floating windows with title bars, and the
    // bottom frame edge becomes a bar holding the dock (part of the frame, like the top bar).
    // Not while the bar itself is on the bottom edge.
    readonly property bool classic: Settings.appearance.layout === "classic"
    readonly property bool dockOn: classic && Settings.appearance.barPosition !== "bottom"
    readonly property int dockHeight: Settings.dock.iconSize + 14
    // the dock as a shelf: only the middle of the bottom edge rises to dockHeight (Frame.qml Ring);
    // the rest of the edge stays a thin frame. Windows still keep clear of the full height.
    readonly property bool dockShelf: dockOn && Settings.dock.style !== "bar"
    readonly property int fillet: Math.min(22, rounding)            // concave join between drawer and frame

    // Where the bar lives. The bar is `barWidth` thick on that edge; the other edges get `frame`.
    readonly property string barEdge: ["left", "right", "top", "bottom"].indexOf(Settings.appearance.barPosition) >= 0
        ? Settings.appearance.barPosition : "left"
    readonly property bool barVertical: barEdge === "left" || barEdge === "right"
    // border thickness of one non-bar edge: Settings → frameEdges overrides `frame` per edge
    function edgeFrame(edge) {
        const fe = Settings.appearance.frameEdges || {};
        return typeof fe[edge] === "number" ? Math.max(0, fe[edge]) : frame;
    }
    readonly property int insetLeft: barEdge === "left" ? barWidth : edgeFrame("left")
    readonly property int insetRight: barEdge === "right" ? barWidth : edgeFrame("right")
    readonly property int insetTop: barEdge === "top" ? barWidth : edgeFrame("top")
    readonly property int insetBottom: barEdge === "bottom" ? barWidth : dockOn ? dockHeight : edgeFrame("bottom")
    readonly property int maxInset: Math.max(barWidth, frame, dockOn ? dockHeight : 0)
    function inset(edge) { return edge === "left" ? insetLeft : edge === "right" ? insetRight : edge === "top" ? insetTop : insetBottom; }

    // ── Palette roles (live) ─────────────────────────────────────────────────
    readonly property string font:      "SpaceMono Nerd Font Propo"   // numbers, glyphs, clocks
    readonly property string fontUi: "Inter"                         // labels and body text
    readonly property string fontDisplay: "Inter Display"            // big clocks and headings
    readonly property string fontEmoji: "Noto Color Emoji"

    // Font weights. Inter (fontUi) uses these three roles; SpaceMono (font) has only Regular and
    // Bold, and any weight in between renders ITALIC, so mono text is Normal or wMono.
    // (setup/check-weights.py enforces the mono rule.)
    readonly property int wBody: Font.Normal        // body text
    readonly property int wLabel: Font.Medium       // quiet labels, secondary buttons
    readonly property int wStrong: Font.DemiBold    // titles, names, primary buttons
    readonly property int wMono: Font.Bold          // emphasis on Atelier.font

    // Type scale (px). Use these instead of bare numbers so the whole shell scales together.
    readonly property int fsMicro: 10
    readonly property int fsSm: 11      // captions, chips
    readonly property int fsMd: 12      // body
    readonly property int fsLg: 13      // emphasised body, buttons
    readonly property int fsXl: 15      // card and drawer titles
    readonly property int fsHead: 17    // drawer / section headings
    readonly property int fsTitle: 22   // page titles
    // spacing scale: gaps between items and padding inside surfaces
    readonly property int space1: 4
    readonly property int space2: 8
    readonly property int space3: 12
    readonly property int space4: 16
    readonly property int space5: 24
    // glyph (icon-font) sizes: small inline / standard / large
    readonly property int iconSm: 14
    readonly property int iconMd: 18
    readonly property int iconLg: 24

    // Corner radii: small controls / cards / panels
    // They follow Settings → Appearance → Corner roundness, so cards, chips and fields stay
    // concentric with the frame: 24 px (default) gives 10 / 14 / 18, a square frame gives crisp
    // 3 / 4 / 5 px controls instead of bubbly web-style cards.
    readonly property real _rk: Math.max(0, Math.min(1, rounding / 24))
    readonly property int radiusSm: Math.round(3 + 7 * _rk)
    readonly property int radiusMd: Math.round(4 + 10 * _rk)
    readonly property int radiusLg: Math.round(5 + 13 * _rk)

    // 12-hour clock helpers (the atelier style: "03:49" + an AM/PM chip)
    readonly property bool clock24: Settings.general.clock24
    function hour12(d) { const h = clock24 ? d.getHours() : (d.getHours() % 12 || 12); return (h < 10 ? "0" : "") + h; }
    function ampm(d) { return clock24 ? "" : (d.getHours() < 12 ? "AM" : "PM"); }   // "" in 24h mode (chips hide)
    // the lock screens' own choice (Settings → Lock screen → Clock): system | 12 | 24
    readonly property bool lockClock24: Settings.lock.clock === "24" ? true : Settings.lock.clock === "12" ? false : clock24
    function lockHour(d) { const h = lockClock24 ? d.getHours() : (d.getHours() % 12 || 12); return (h < 10 ? "0" : "") + h; }
    function lockAmpm(d) { return lockClock24 ? "" : (d.getHours() < 12 ? "AM" : "PM"); }

    // "/home/me/x" → "~/x": paths are shown the short way everywhere
    readonly property string home: Quickshell.env("HOME") || ""
    function tildify(path) { return home && path && path.startsWith(home) ? "~" + path.slice(home.length) : path; }

    readonly property string userName: {
        const n = Settings.general.userName;
        if (n) return n;
        const u = Quickshell.env("USER") || "";
        return u ? u.charAt(0).toUpperCase() + u.slice(1) : "there";
    }

    readonly property color base: c.base
    readonly property color mantle: c.mantle
    readonly property color crust: c.crust
    readonly property color surface0: c.surface0
    readonly property color surface1: c.surface1
    readonly property color surface2: c.surface2
    readonly property color overlay0: c.overlay0
    readonly property color overlay1: c.overlay1
    readonly property color text: c.text
    readonly property color subtext1: c.subtext1
    readonly property color subtext: c.subtext0
    readonly property color red: c.red
    readonly property color peach: c.peach
    readonly property color yellow: c.yellow
    readonly property color green: c.green
    readonly property color teal: c.teal
    readonly property color sky: c.sky
    readonly property color sapphire: c.sapphire
    readonly property color blue: c.blue
    readonly property color lavender: c.lavender
    readonly property color mauve: c.mauve
    readonly property color pink: c.pink
    readonly property color accent: c.accent           // for coloured text, icons, rings and borders

    // ── Filled colours (selected chips, switches, active workspace, buttons) ──
    // Text on a filled colour is always the theme's light ink. fill(c) deepens c just enough
    // for that ink to reach 4.5:1 contrast, so no theme ends up with dark text on a mid-tone
    // colour (wallpaper themes did) or washed-out light text (light themes did). Use
    //   color: Atelier.fill(tint)   with   text color: Atelier.onFill
    readonly property color onFill: isLight ? c.base : c.text
    // (no "onAccent" alias: QML reads on+Capital names as signal handlers, so a property called
    // onAccent came out black and every chip/switch/OSD using it had black text on its fill)
    readonly property color accentFill: fill(accent)
    // THE "on / selected" look, everywhere: tonal, like M3's secondary container. A quiet
    // accent-tinted surface with accent-tinted ink (7:1), worked out per theme in OKLCH by
    // atelier-theme (resolved → selected/onSelected). A raw accent as a big fill shouted on some
    // themes (Gruvbox yellow) and went chalky on others (Nord).
    // primary / primaryInk: the one solid, strong action of a view (main buttons, switch tracks):
    // the accent with tamed lightness and chroma. Both fall back to a blend for old theme files.
    // text-coloured ink at three strengths (instead of a different alpha in every file):
    // faint = tracks, dividers, empty fills · dim = disabled, placeholders · soft = secondary
    readonly property color inkFaint: Qt.alpha(c.text, 0.14)
    readonly property color inkDim: Qt.alpha(c.text, 0.3)
    readonly property color inkSoft: Qt.alpha(c.text, 0.55)
    readonly property color selected: c.selected || Qt.tint(c.base, Qt.alpha(accent, 0.24))
    readonly property color selectedInk: c.onSelected || Qt.tint(accent, Qt.alpha(c.text, 0.5))
    readonly property color redSelected: c.redSelected || Qt.tint(c.base, Qt.alpha(c.red, 0.24))
    readonly property color redSelectedInk: c.redOnSelected || Qt.tint(c.red, Qt.alpha(c.text, 0.5))
    readonly property color primary: c.primary || accent
    readonly property color primaryInk: c.onPrimary || inkOn(accent)
    readonly property color accent2: c.accent2 || accent
    function luminance(col) {
        const f = u => u <= 0.04045 ? u / 12.92 : Math.pow((u + 0.055) / 1.055, 2.4);
        return 0.2126 * f(col.r) + 0.7152 * f(col.g) + 0.0722 * f(col.b);
    }
    function contrast(a, b) {
        const x = luminance(a), y = luminance(b);
        return (Math.max(x, y) + 0.05) / (Math.min(x, y) + 0.05);
    }
    // the ink for text on a colour used as-is (not darkened like fill()): dark on light colours,
    // white on deep ones. For "on" states that keep the theme's real accent.
    function inkOn(col) { return luminance(col) > 0.18 ? (isLight ? c.text : c.crust) : "#ffffff"; }
    function fill(col) {
        const ink = onFill, h = col.hslHue < 0 ? 0 : col.hslHue, sat = col.hslSaturation;
        let l = col.hslLightness, out = col;
        for (let i = 0; i < 40 && contrast(ink, out) < 4.5 && l > 0; i++) {
            l = Math.max(0, l - 0.02);
            out = Qt.hsla(h, sat, l, 1);
        }
        return out;
    }

    // The glass surface of the frame, bar and drawers
    // Game mode turns the compositor blur off, so translucent glass would show whatever is
    // behind it as ghost text: go fully opaque there (same colour, so the UI looks the same).
    // Hyprland applies layer rules (the glass blur threshold) only when a surface maps, so after
    // the glass opacity changes the frame and drawer host re-map themselves (remapToken).
    property int remapToken: 0
    Timer { id: remapTimer; interval: 1200; onTriggered: root.remapToken++ }
    readonly property real _glass: Settings.shellGlass
    on_GlassChanged: remapTimer.restart()
    // layer blur is also a map-time rule: re-map when the shell blur is switched
    readonly property bool _shellBlur: Settings.appearance.shellBlur
    on_ShellBlurChanged: remapTimer.restart()

    readonly property color surface: Qt.alpha(isLight || Settings.appearance.glassTone === "base" ? c.base : c.crust,
                                              Perf.lean ? 1 : Math.min(1, Settings.shellGlass + (isLight ? 0.02 : 0)))
    readonly property color shadow: isLight ? Qt.rgba(0, 0, 0, 0.22) : Qt.rgba(0, 0, 0, 0.42)
    readonly property color scrim: Qt.alpha(c.crust, 0.45)

    // Surfaces layered on top of `surface` (M3 "surface container" tones)
    readonly property color container: Qt.alpha(c.text, isLight ? 0.06 : 0.06)
    readonly property color containerHigh: Qt.alpha(c.text, isLight ? 0.11 : 0.11)
    readonly property color outline: Qt.alpha(c.text, 0.08)
    readonly property color hover: Qt.alpha(c.text, 0.05)      // row under the pointer
    readonly property color pressed: Qt.alpha(c.text, 0.10)    // selected / pressed row

    // ── Motion (Caelestia / M3 expressive curves) ───────────────────────────
    // One motion language everywhere: things that arrive or move ease in with one soft
    // overshoot; things that leave, hovers and colour fades stay smooth (an overshooting colour
    // or a bouncing close looks like a glitch). Hyprland's own set is in hypr/atelier-mode.lua
    // (M.motion), one profile per performance mode, and so is this one:
    //
    //   normal  expressive: 500 ms opens with the M3 overshoot
    //   dev     crisp: ~25 % shorter, no overshoot (decelerate only), nothing pulls the eye
    //   game    quick: about half as long, no overshoot, so drawers over a game are on screen
    //           (and redrawing) for as few frames as possible
    //
    // curveElastic: Material 3 "expressive default spatial", the curve Caelestia uses for
    // everything that moves: ONE cubic with a single smooth overshoot (no joins, so no jerk
    // where segments meet). The 1.21 sets the bounce: higher = springier.
    readonly property var curveElastic: [0.38, 1.21, 0.22, 1, 1, 1]
    readonly property var curveSmooth: [0.05, 0.7, 0.1, 1, 1, 1]      // M3 emphasizedDecel, no overshoot
    readonly property var curveOpen: bouncy ? curveElastic : curveSmooth   // drawers, popups, indicators
    readonly property var curveClose: [0.3, 0, 0.8, 0.15, 1, 1]       // emphasizedAccel
    readonly property var curveStandard: [0.2, 0, 0, 1, 1, 1]         // standard (hovers, colours)
    // Settings → Animations: "Shell animations" off, or Battery saver = nothing animates
    readonly property bool still: Perf.saver || !Settings.motion.shell
    // Settings → Animations → Feel: bouncy = the one soft M3 overshoot, smooth = none (Normal mode;
    // Programming and Game are always smooth)
    readonly property bool bouncy: Perf.mode === "normal" && Settings.motion.feel !== "smooth"
    readonly property real modeSpeed: Perf.game || Perf.saver ? 1.9 : Perf.dev ? 1.3 : 1
    readonly property real speed: Math.max(0.25, Settings.general.animSpeed) * modeSpeed    // 2 = twice as fast
    // Battery saver: nothing animates (every duration is 0, so state changes are instant)
    readonly property int durOpen: still ? 0 : Math.round(500 / speed)             // Caelestia's expressiveDefaultSpatial
    readonly property int durClose: still ? 0 : Math.round(200 / speed)
    readonly property int durFast: still ? 0 : Math.round(180 / speed)       // hovers, colour changes
    readonly property int durMedium: still ? 0 : Math.round(300 / speed)     // small moves (indicators, toggles)

    // ── Motion tokens: Caelestia's full Material 3 set (components/Anim.qml, CAnim.qml) ──
    // Every animation picks one of these instead of its own easing + duration, so the whole
    // shell moves as one system:
    //   spatial  = position, size, scale. Expressive curves overshoot once (normal mode);
    //              dev / game swap them for emphasizedDecel (no overshoot), like curveOpen.
    //   effects  = opacity and colour. Never overshoot.
    //   standard / emphasized = plain M3 curves for everything else.
    // Durations follow `speed` (Settings → animation speed × the performance mode) and are 0
    // in battery saver.
    readonly property bool expressive: bouncy
    readonly property var m3: ({
        standard:        [0.2, 0, 0, 1, 1, 1],
        standardAccel:   [0.3, 0, 1, 1, 1, 1],
        standardDecel:   [0, 0, 0, 1, 1, 1],
        emphasized:      [0.05, 0, 2 / 15, 0.06, 1 / 6, 0.4, 5 / 24, 0.82, 0.25, 1, 1, 1],
        emphasizedAccel: [0.3, 0, 0.8, 0.15, 1, 1],
        emphasizedDecel: [0.05, 0.7, 0.1, 1, 1, 1],
        fastSpatial:     expressive ? [0.42, 1.67, 0.21, 0.9, 1, 1] : [0.05, 0.7, 0.1, 1, 1, 1],
        spatial:         expressive ? [0.38, 1.21, 0.22, 1, 1, 1] : [0.05, 0.7, 0.1, 1, 1, 1],
        slowSpatial:     expressive ? [0.39, 1.29, 0.35, 0.98, 1, 1] : [0.05, 0.7, 0.1, 1, 1, 1],
        fastEffects:     [0.31, 0.94, 0.34, 1, 1, 1],
        effects:         [0.34, 0.8, 0.34, 1, 1, 1],
        slowEffects:     [0.34, 0.88, 0.34, 1, 1, 1]
    })
    function ms(base) { return still ? 0 : Math.round(base / speed); }
    // press / hover scale of buttons; 1 when Settings → Animations → Buttons squish is off
    function zoom(s) { return still || !Settings.motion.press ? 1 : s; }
    readonly property var m3dur: ({
        small: ms(200), normal: ms(400), large: ms(600), extraLarge: ms(1000),
        standard: ms(400), standardAccel: ms(200), standardDecel: ms(400),
        emphasized: ms(500), emphasizedAccel: ms(200), emphasizedDecel: ms(400),
        fastSpatial: ms(350), spatial: ms(500), slowSpatial: ms(650),
        fastEffects: ms(150), effects: ms(200), slowEffects: ms(300)
    })

    // ── Login → desktop ──
    // The greeter ends on black (greeter/shell.qml), Hyprland's background is black
    // (hypr/conf/system.lua), and here the desktop comes up out of it: the wallpaper fades
    // in once it has decoded (Background.qml calls playIntro), then the frame and bar
    // (Frame.qml). Only in the first seconds of a Hyprland session: its instance signature
    // is "<commit>_<start time>_<random>", so a shell restart or hot reload later never
    // blacks the screen out.
    readonly property bool sessionStart: {
        if (!Settings.motion.loginIntro || Perf.saver) return false;      // Settings → Animations
        const t = Number(String(Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE") || "").split("_")[1]);
        return t > 0 && Date.now() / 1000 - t < 25;
    }
    property real introWall: sessionStart ? 0 : 1
    property real introFrame: sessionStart ? 0 : 1
    function playIntro() {
        if (introWall > 0 || intro.running) return;     // once, whichever screen is ready first
        intro.start();
    }
    ParallelAnimation {
        id: intro
        NumberAnimation { target: root; property: "introWall"; to: 1; duration: root.ms(700); easing.type: Easing.OutCubic }
        SequentialAnimation {           // the frame follows, overlapping the second half
            PauseAnimation { duration: root.ms(320) }
            NumberAnimation { target: root; property: "introFrame"; to: 1; duration: root.ms(450); easing.type: Easing.BezierSpline; easing.bezierCurve: root.curveSmooth }
        }
    }
    // no wallpaper (or it never decodes): don't stay black
    Timer { running: root.sessionStart; interval: 3000; onTriggered: root.playIntro() }
}
