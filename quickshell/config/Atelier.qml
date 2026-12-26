pragma Singleton
import QtQuick
import Quickshell
import qs.services

// The shell's design tokens: the shared Atelier design system (AtelierBase.qml: colours, type,
// spacing, shape, ink, motion) fed with the shell's own settings and performance mode, plus the
// shell-only parts: frame and bar geometry, the glass surface, the login intro.
AtelierBase {
    id: root

    // ── Inputs to the shared design system ───────────────────────────────────
    rounding: Settings.appearance.rounding              // inner frame corners + drawer corners
    // Settings → Animations: "Shell animations" off, or Battery saver = nothing animates
    still: Perf.saver || !Settings.motion.shell
    expressive: bouncy
    speed: Math.max(0.25, Settings.general.animSpeed) * modeSpeed    // 2 = twice as fast
    pressSquish: Settings.motion.press
    clock24: Settings.general.clock24
    lockClock: Settings.lock.clock                      // Settings → Lock screen → Clock
    // The glass surface of the frame, bar and drawers. Game mode turns the compositor blur off,
    // so translucent glass would show whatever is behind it as ghost text: go fully opaque there.
    surface: Qt.alpha(isLight || Settings.appearance.glassTone === "base" ? c.base : c.crust,
                      Perf.lean ? 1 : Math.min(1, Settings.shellGlass + (isLight ? 0.02 : 0)))

    // Motion per performance mode (Hyprland's own set is in hypr/atelier-mode.lua, M.motion):
    //   normal  expressive: 500 ms opens with the M3 overshoot (Settings → Animations → Feel)
    //   dev     crisp: ~25 % shorter, no overshoot
    //   game    quick: about half as long, no overshoot, so drawers over a game are on screen
    //           (and redrawing) for as few frames as possible
    readonly property bool bouncy: Perf.mode === "normal" && Settings.motion.feel !== "smooth"
    readonly property real modeSpeed: Perf.game || Perf.saver ? 1.9 : Perf.dev ? 1.3 : 1

    // "Caffeine": keeps the screen awake (IdleInhibitor lives in Frame.qml)
    property bool caffeine: false

    readonly property string userName: {
        const n = Settings.general.userName;
        if (n) return n;
        const u = Quickshell.env("USER") || "";
        return u ? u.charAt(0).toUpperCase() + u.slice(1) : "there";
    }

    // ── Geometry ─────────────────────────────────────────────────────────────
    // (user-adjustable in the Settings app → Settings.qml / settings.json)
    // Traditional with the bar on top: a slim, flat macOS-style bar (no pills; Waybar.qml)
    readonly property bool flatBar: Settings.appearance.layout === "classic" && Settings.appearance.barPosition === "top"
    readonly property int barWidth: flatBar ? 32 : Settings.appearance.barWidth   // bar thickness (part of the frame)
    readonly property int frame: Settings.appearance.frame          // border thickness on top/right/bottom
    readonly property int barEndInset: Math.max(0, Settings.appearance.barEndInset || 0)   // bar ends clear of rounded corners
    // Traditional layout (Settings → Windows → Layout): floating windows with title bars, and the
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

    // Hyprland applies layer rules (the glass blur threshold) only when a surface maps, so after
    // the glass opacity or the shell blur changes, the frame and drawer host re-map themselves.
    property int remapToken: 0
    Timer { id: remapTimer; interval: 1200; onTriggered: root.remapToken++ }
    readonly property real _glass: Settings.shellGlass
    on_GlassChanged: remapTimer.restart()
    readonly property bool _shellBlur: Settings.appearance.shellBlur
    on_ShellBlurChanged: remapTimer.restart()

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
}
