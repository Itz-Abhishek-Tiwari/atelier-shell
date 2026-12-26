import QtQuick
import Quickshell
import Quickshell.Io

// The Atelier design system: theme colours, type, spacing, shape, ink, selection, motion.
// ONE file for all three apps. The shell's config/Atelier.qml, the login screen's and Atelier
// Music's are each `AtelierBase { … }` with their own inputs (greeter/config and apps/music/config
// link this file). Add a token here and every app has it; nothing to keep in step by hand.
//
// Inputs an app may bind (defaults suit a standalone app):
//   themePath / theme   where colours come from (theme.json, live) or a theme object directly
//   rounding            Settings → Appearance → Corner roundness
//   speed, still        animation speed multiplier; still = nothing animates (battery saver)
//   expressive          M3 overshoot on things that move (normal mode)
//   pressSquish         Settings → Animations → Buttons squish
//   clock24, lockClock  Settings → General 24-hour clock; the lock screen's own "system|12|24"
//   font                mono / numbers face
//   surface             the app's glass surface colour
Singleton {
    id: root

    // ── Theme ────────────────────────────────────────────────────────────────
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
    // the active system theme, written by `atelier-theme apply <id>`; "" = don't read a file
    property string themePath: Quickshell.env("HOME") + "/.config/atelier/theme.json"
    property var theme: {
        try {
            const t = JSON.parse(themeFile.text() || "null");
            if (t && t.colors && t.colors.base) return t;
        } catch (e) {}
        return fallback;
    }
    FileView {
        id: themeFile
        path: root.themePath
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
    }
    readonly property var c: theme.colors
    readonly property string themeId: theme.id || ""
    readonly property string themeName: theme.name || ""
    readonly property string mode: theme.variant === "light" ? "light" : "dark"
    readonly property bool isLight: mode === "light"

    // ── Inputs (see the header) ──────────────────────────────────────────────
    property real rounding: 24
    property real speed: 1
    property bool still: false
    property bool expressive: true
    property bool pressSquish: true
    property bool clock24: false
    property string lockClock: "system"
    property string font: "SpaceMono Nerd Font Propo"   // numbers, glyphs, clocks

    // ── Type ─────────────────────────────────────────────────────────────────
    readonly property string fontUi: "Inter"                 // labels and body text
    readonly property string fontDisplay: "Inter Display"    // big clocks and headings
    readonly property string fontEmoji: "Noto Color Emoji"
    // Font weights. Inter (fontUi) uses these three roles; SpaceMono (font) has only Regular and
    // Bold, and any weight in between renders ITALIC, so mono text is Normal or wMono.
    // (setup/check-weights.py enforces the mono rule.)
    readonly property int wBody: Font.Normal        // body text
    readonly property int wLabel: Font.Medium       // quiet labels, secondary buttons
    readonly property int wStrong: Font.DemiBold    // titles, names, primary buttons
    readonly property int wMono: Font.Bold          // emphasis on Atelier.font
    // Type scale (px). Use these instead of bare numbers so everything scales together.
    readonly property int fsMicro: 10
    readonly property int fsSm: 11      // captions, chips
    readonly property int fsMd: 12      // body
    readonly property int fsLg: 13      // emphasised body, buttons
    readonly property int fsBody: 14    // text you read or act on in roomy panels (Settings, control center)
    readonly property int fsXl: 15      // card and drawer titles
    readonly property int fsHead: 17    // drawer / section headings
    readonly property int fsTitle: 22   // page titles

    // ── Spacing, glyphs, shape ───────────────────────────────────────────────
    readonly property int space1: 4
    readonly property int space2: 8
    readonly property int space3: 12
    readonly property int space4: 16
    readonly property int space5: 24
    readonly property int iconSm: 14
    readonly property int iconMd: 18
    readonly property int iconLg: 24
    // Corner radii follow Corner roundness so cards, chips and fields stay concentric with the
    // frame: 24 px (default) gives 10 / 14 / 18, a square frame gives crisp 3 / 4 / 5 px.
    readonly property real _rk: Math.max(0, Math.min(1, rounding / 24))
    readonly property int radiusSm: Math.round(3 + 7 * _rk)
    readonly property int radiusMd: Math.round(4 + 10 * _rk)
    readonly property int radiusLg: Math.round(5 + 13 * _rk)

    // ── Clock (the atelier style: "03:49" + an AM/PM chip) ───────────────────
    function hour12(d) { const h = clock24 ? d.getHours() : (d.getHours() % 12 || 12); return (h < 10 ? "0" : "") + h; }
    function ampm(d) { return clock24 ? "" : (d.getHours() < 12 ? "AM" : "PM"); }   // "" in 24h mode (chips hide)
    readonly property bool lockClock24: lockClock === "24" ? true : lockClock === "12" ? false : clock24
    function lockHour(d) { const h = lockClock24 ? d.getHours() : (d.getHours() % 12 || 12); return (h < 10 ? "0" : "") + h; }
    function lockAmpm(d) { return lockClock24 ? "" : (d.getHours() < 12 ? "AM" : "PM"); }

    // ── Palette roles ────────────────────────────────────────────────────────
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
    readonly property color accent: c.accent           // coloured text, icons, rings and borders

    // ── Fills, ink, selection ────────────────────────────────────────────────
    // Text on a filled colour is the theme's light ink; fill(c) deepens c until that ink reaches
    // 4.5:1. Use  color: Atelier.fill(tint)  with  text color: Atelier.onFill.
    // (No "onAccent"/"onSelected" names: QML reads on+Capital as a signal handler, so such a
    // property silently comes out black.)
    readonly property color onFill: isLight ? c.base : c.text
    readonly property color accentFill: fill(accent)
    // text-coloured ink at three strengths: faint = tracks, dividers · dim = disabled,
    // placeholders · soft = secondary text
    readonly property color inkFaint: Qt.alpha(c.text, 0.14)
    readonly property color inkDim: Qt.alpha(c.text, 0.3)
    readonly property color inkSoft: Qt.alpha(c.text, 0.55)
    // THE "on / selected" look everywhere: tonal, like M3's secondary container, worked out per
    // theme in OKLCH by atelier-theme (resolved → selected/onSelected); blends for old theme files.
    // primary / primaryInk: the one solid, strong action of a view (main buttons, switch tracks).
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
    // ink for text on a colour used as-is: dark on light colours, white on deep ones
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

    // ── Surfaces ─────────────────────────────────────────────────────────────
    property color surface: Qt.alpha(isLight ? c.base : c.crust, 0.92)   // the app's glass
    readonly property color shadow: isLight ? Qt.rgba(0, 0, 0, 0.22) : Qt.rgba(0, 0, 0, 0.42)
    readonly property color scrim: Qt.alpha(c.crust, 0.45)
    // layered on top of `surface` (M3 "surface container" tones)
    readonly property color container: Qt.alpha(c.text, 0.06)
    readonly property color containerHigh: Qt.alpha(c.text, 0.11)
    readonly property color outline: Qt.alpha(c.text, 0.08)
    readonly property color hover: Qt.alpha(c.text, 0.05)      // row under the pointer
    readonly property color pressed: Qt.alpha(c.text, 0.10)    // selected / pressed row

    // ── Motion (Caelestia / Material 3) ──────────────────────────────────────
    // Things that arrive or move ease in with one soft overshoot (when `expressive`); things that
    // leave, hovers and colour fades stay smooth. Every duration follows `speed` and is 0 when
    // `still`. components/Anim.qml and CAnim.qml read m3 / m3dur.
    readonly property var curveElastic: [0.38, 1.21, 0.22, 1, 1, 1]   // M3 expressive default spatial
    readonly property var curveSmooth: [0.05, 0.7, 0.1, 1, 1, 1]      // M3 emphasizedDecel, no overshoot
    readonly property var curveOpen: expressive ? curveElastic : curveSmooth   // drawers, popups, indicators
    readonly property var curveClose: [0.3, 0, 0.8, 0.15, 1, 1]       // emphasizedAccel
    readonly property var curveStandard: [0.2, 0, 0, 1, 1, 1]         // hovers, colours
    function ms(base) { return still ? 0 : Math.round(base / Math.max(0.25, speed)); }
    // press / hover scale of buttons; 1 when squish is off or nothing animates
    function zoom(s) { return still || !pressSquish ? 1 : s; }
    readonly property int durOpen: ms(500)
    readonly property int durClose: ms(200)
    readonly property int durFast: ms(180)       // hovers, colour changes
    readonly property int durMedium: ms(300)     // small moves (indicators, toggles)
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
    readonly property var m3dur: ({
        small: ms(200), normal: ms(400), large: ms(600), extraLarge: ms(1000),
        standard: ms(400), standardAccel: ms(200), standardDecel: ms(400),
        emphasized: ms(500), emphasizedAccel: ms(200), emphasizedDecel: ms(400),
        fastSpatial: ms(350), spatial: ms(500), slowSpatial: ms(650),
        fastEffects: ms(150), effects: ms(200), slowEffects: ms(300)
    })

    // "/home/me/x" → "~/x": paths are shown the short way everywhere
    readonly property string home: Quickshell.env("HOME") || ""
    function tildify(path) { return home && path && path.startsWith(home) ? "~" + path.slice(home.length) : path; }
}
