import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Widgets
import Quickshell.Services.Mpris
import Quickshell.Services.UPower
import qs.components
import qs.config
import qs.services

// Desktop widget: typography straight on the wallpaper, behind windows (Bottom layer). No cards,
// no chips. Bottom-left by default so it never covers the wallpaper's subject. Everything below
// is adjustable in Settings → Widgets (position, clock font/weight/size/colour, text colour,
// shadow, opacity, date format, greeting, which lines show):
//   DATE (small caps) · a large light clock · greeting
//   then a few quiet lines you pick: weather · now playing (click: play/pause)
//   · next task (click: open the file) · system (cpu · memory · disk · battery)
// A soft shadow keeps it readable on any wallpaper. Not drawn in Game mode.
PanelWindow {
    id: root
    visible: Settings.widgets.enabled && !Perf.hideWidgets   // not drawn (or refreshed) in Game mode (Settings → Modes)

    property bool isLight: Atelier.isLight
    signal requestOverlay(string name)

    // ── Placement ───────────────────────────────────────────────────────────
    readonly property var w: Settings.widgets
    readonly property bool atLeft: w.hAlign === "left"
    readonly property bool atRight: w.hAlign === "right"
    readonly property bool atTop: w.vAlign === "top"
    readonly property bool atBottom: w.vAlign === "bottom"
    readonly property int halign: atLeft ? Qt.AlignLeft : atRight ? Qt.AlignRight : Qt.AlignHCenter
    readonly property int pad: 40                     // room for the shadow around the text
    readonly property int gutter: Math.round(w.gutter * k)   // distance from the frame's inner edge

    // Nudge from that spot (Settings → Desktop → Fine tune): + is right / down, in px.
    readonly property int offX: Math.round(w.offsetX || 0)
    readonly property int offY: Math.round(w.offsetY || 0)
    readonly property real screenW: root.screen ? root.screen.width : 1920
    readonly property real screenH: root.screen ? root.screen.height : 1080
    // an unanchored axis is centred by layer-shell; once it is nudged, that axis is anchored to the
    // left / top edge at the centred spot plus the nudge (layer-shell ignores margins on a free axis)
    readonly property bool anchorL: atLeft || (!atRight && offX !== 0)
    readonly property bool anchorT: atTop || (!atBottom && offY !== 0)
    anchors { left: anchorL; right: atRight; top: anchorT; bottom: atBottom }
    margins {
        left: atLeft ? Atelier.insetLeft + gutter - pad + offX : anchorL ? Math.round((screenW - implicitWidth) / 2) + offX : 0
        right: Atelier.insetRight + gutter - pad - offX
        top: atTop ? Atelier.insetTop + gutter - pad + offY : anchorT ? Math.round((screenH - implicitHeight) / 2) + offY : 0
        bottom: Atelier.insetBottom + gutter - pad - offY
    }
    implicitWidth: column.implicitWidth + 2 * pad
    implicitHeight: column.implicitHeight + 2 * pad
    color: "transparent"

    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.exclusionMode: ExclusionMode.Ignore
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    WlrLayershell.namespace: "quickshell-desktop-widgets"

    readonly property string home: Quickshell.env("HOME")
    readonly property string userName: Atelier.userName

    // ── Time ─────────────────────────────────────────────────────────────────
    property date now: new Date()
    Timer {
        running: true
        interval: (60 - root.now.getSeconds()) * 1000 + 50     // wake on the minute
        onTriggered: { root.now = new Date(); restart(); }
    }
    readonly property int hour: now.getHours()
    readonly property string greeting: hour >= 5 && hour < 12 ? "Good morning"
        : hour < 17 && hour >= 12 ? "Good afternoon" : hour < 21 && hour >= 17 ? "Good evening" : "Working late"

    // ── Weather (the shared Weather service) ─────────────
    readonly property string weatherRaw: Weather.line
    readonly property string temp: (weatherRaw.match(/[+-]?\d+°[CF]/) || [""])[0].replace("+", "")
    readonly property string condition: weatherRaw.replace(/[+-]?\d+°[CF]/, "").trim()
    readonly property string weatherIcon: {
        const c = condition.toLowerCase(), night = hour < 6 || hour >= 19;
        if (/thunder|storm/.test(c)) return "󰖓";
        if (/snow|sleet|blizzard/.test(c)) return "󰖘";
        if (/rain|drizzle|shower/.test(c)) return "󰖗";
        if (/fog|mist|haze|smoke/.test(c)) return "󰖑";
        if (/partly/.test(c)) return night ? "󰼱" : "󰖕";
        if (/cloud|overcast/.test(c)) return "󰖐";
        return night ? "󰖔" : "󰖙";
    }

    // ── System (read straight from /proc; disk via df once a minute) ────────
    property real cpu: 0
    property var _cpuPrev: null
    property real mem: 0
    property string memText: ""
    property real disk: 0
    property string diskText: ""

    // Only refresh what can be seen: the widgets sit on the wallpaper, so with any window on
    // this monitor's workspace they're covered. Updating them anyway redraws the background
    // layer, and translucent windows on top then re-blur it. Back on an empty desktop the
    // timers restart and refresh at once (triggeredOnStart), so nothing looks stale.
    readonly property var hyprMonitor: Hyprland.monitorFor(root.screen)
    readonly property bool exposed: {
        if (!root.visible) return false;
        const ws = hyprMonitor ? hyprMonitor.activeWorkspace : null;
        return !ws || !ws.toplevels || ws.toplevels.values.length === 0;
    }

    FileView { id: procStat; path: "/proc/stat"; printErrors: false }
    FileView { id: procMem; path: "/proc/meminfo"; printErrors: false }
    Timer {
        interval: 4000      // stats update without animating: an idle desktop shouldn't redraw at 120 fps
        running: root.exposed
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            procStat.reload();
            procMem.reload();
            const f = (procStat.text().split("\n")[0] || "").trim().split(/\s+/).slice(1).map(Number);
            if (f.length >= 4) {
                const idle = f[3] + (f[4] || 0), total = f.reduce((a, b) => a + b, 0);
                if (root._cpuPrev) {
                    const dt = total - root._cpuPrev.total, di = idle - root._cpuPrev.idle;
                    if (dt > 0) root.cpu = 1 - di / dt;
                }
                root._cpuPrev = { total: total, idle: idle };
            }
            const m = procMem.text();
            const kb = k => Number((m.match(new RegExp("^" + k + ":\\s+(\\d+)", "m")) || [0, 0])[1]);
            const tot = kb("MemTotal"), avail = kb("MemAvailable");
            if (tot > 0) {
                root.mem = (tot - avail) / tot;
                root.memText = ((tot - avail) / 1048576).toFixed(1) + " / " + (tot / 1048576).toFixed(1) + " GB";
            }
        }
    }
    Process {
        id: dfProc
        running: true
        command: ["df", "-B1", "--output=used,size", "/"]
        stdout: StdioCollector {
            onStreamFinished: {
                const n = text.trim().split("\n").pop().trim().split(/\s+/).map(Number);
                if (n.length === 2 && n[1] > 0) {
                    root.disk = n[0] / n[1];
                    root.diskText = Math.round(n[0] / 1e9) + " / " + Math.round(n[1] / 1e9) + " GB";
                }
            }
        }
    }
    Timer { interval: 60000; running: root.exposed; repeat: true; onTriggered: dfProc.running = true }

    readonly property var battery: UPower.displayDevice
    readonly property bool hasBattery: !!(battery && battery.isLaptopBattery)

    // ── Media ───────────────────────────────────────────────────────────────
    readonly property var player: {
        const ps = Mpris.players.values;
        return ps.find(p => p.isPlaying) || ps[0] || null;
    }
    Timer {   // MprisPlayer.position isn't reactive; poke it while playing
        interval: 1000
        running: !!(root.player && root.player.isPlaying) && root.exposed
        repeat: true
        onTriggered: if (root.player) root.player.positionChanged()
    }

    // ── Tasks (~/day_plan.md: "- [ ] task" / "- [x] task") ──────────────────
    FileView {
        id: planFile
        path: Settings.expand(Settings.widgets.tasksFile)
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
    }
    readonly property var tasks: {
        const lines = (planFile.text() || "").split("\n"), out = [];
        for (let i = 0; i < lines.length; i++) {
            const m = lines[i].match(/^\s*- \[([ xX])\]\s+(.*)$/);
            if (m) out.push({ line: i, done: m[1] !== " ", text: m[2] });
        }
        return out;
    }
    readonly property int tasksDone: tasks.filter(t => t.done).length

    // ═════════════════════════════════════════════════════════════════════════
    // UI: one column of text in Inter. A large light clock (Inter Display, tabular figures),
    // the date as small spaced capitals, a soft greeting, then quiet detail lines with a tinted
    // glyph each (the only colour: the accent comes from the wallpaper, so it can vanish on it).
    readonly property real k: Settings.widgets.scale            // 0.8 small · 1 medium · 1.25 large

    // ── Ink follows the wallpaper, not the theme ────────────────────────────
    // scripts/wall-luma.py measures the wallpaper right behind this block. Dark or mid-tone
    // there → light text with a dark shadow; bright → dark text with a faint light shadow.
    // Both inks come from the theme palette (its lightest / darkest roles) so they stay tinted.
    property real luma: -1          // -1 = not measured yet → light text
    property real spread: 0.1       // how busy the area is; busier → stronger shadow
    property color wallColor: Qt.rgba(0.2, 0.2, 0.2, 1)   // the wallpaper's mean colour behind the block
    readonly property bool onBright: w.textColor === "dark" || (w.textColor === "auto" && luma >= 0.6)
    readonly property color lightInk: Atelier.isLight ? Atelier.base : Atelier.text
    readonly property color darkInk: Atelier.isLight ? Atelier.text : Atelier.crust
    readonly property var box: {
        const sw = root.screen ? root.screen.width : 1920, sh = root.screen ? root.screen.height : 1080;
        const w = root.implicitWidth, h = root.implicitHeight;
        const x = anchorL ? root.margins.left : atRight ? sw - root.margins.right - w : (sw - w) / 2;
        const y = anchorT ? root.margins.top : atBottom ? sh - root.margins.bottom - h : (sh - h) / 2;
        return [sw, sh, x, y, w, h].map(Math.round);
    }
    readonly property string _lumaKey: Wallpaper.current + "|" + box.join(",")
    on_LumaKeyChanged: lumaDebounce.restart()
    Timer { id: lumaDebounce; interval: 400; onTriggered: { lumaProc.running = false; lumaProc.running = true; } }
    Process {
        id: lumaProc
        command: ["python3", "-I", Quickshell.shellDir + "/scripts/wall-luma.py", Wallpaper.current].concat(root.box.map(String))
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const r = JSON.parse(text);
                    root.luma = r.luma; root.spread = r.spread;
                    if (r.rgb) root.wallColor = Qt.rgba(r.rgb[0], r.rgb[1], r.rgb[2], 1);
                } catch (e) {}
            }
        }
    }

    readonly property color ink: onBright ? darkInk : lightInk
    readonly property color inkSoft: Qt.alpha(ink, 0.88)
    readonly property color inkFaint: Qt.alpha(ink, 0.66)
    readonly property string hourText: {
        const h = Atelier.hour12(root.now);
        return w.leadingZero ? h : String(Number(h));            // 9:15 unless leading zero is on
    }
    readonly property string clockFamily: w.clockFont === "mono" ? Atelier.font
        : w.clockFont === "serif" ? "Noto Serif" : "Inter Display"
    // SpaceMono has only Regular and Bold: a thin/light mono clock would render italic
    readonly property int clockWeight: w.clockFont === "mono" ? (w.clockWeight === "bold" ? Font.Bold : Font.Normal)
        : ({ thin: Font.Thin, light: Font.Light, regular: Font.Normal, bold: Font.Bold })[w.clockWeight] ?? Font.Light
    // ── Colours you pick (Settings → Widgets → Colours) ─────────────────────
    // "text" = the ink above · "auto" = the theme colour that stands out most on the wallpaper
    // behind the widget (the accent when it reads, since wallpaper themes take their accent from
    // the wallpaper itself and it can vanish on it) · "accent" · a palette role · "#rrggbb"
    readonly property var roles: ["accent", "blue", "sapphire", "sky", "teal", "green", "yellow", "peach", "red", "pink", "mauve", "lavender"]
    readonly property color autoColor: {
        const bg = root.wallColor;
        if (Atelier.contrast(Atelier.accent, bg) >= 3) return Atelier.accent;
        let best = root.ink, bestC = 0;
        for (const r of roles) {
            const c = Atelier.contrast(Atelier[r], bg);
            if (c > bestC) { bestC = c; best = Atelier[r]; }
        }
        return bestC >= 3 ? best : root.ink;
    }
    function resolve(spec) {
        if (!spec || spec === "text") return root.ink;
        if (spec === "auto") return root.autoColor;
        if (spec.startsWith("#")) return spec;
        return Atelier[spec] !== undefined ? Atelier[spec] : root.ink;
    }
    readonly property color clockInk: resolve(w.clockColor)
    readonly property color dateInk: w.dateColor === "text" ? inkSoft : resolve(w.dateColor)
    readonly property bool glyphsColourful: w.glyphColor === "colourful"
    readonly property color glyphInk: resolve(w.glyphColor)
    readonly property string dateText: {
        const f = ({ long: "dddd, d MMMM", short: "ddd d MMM", numeric: "dd/MM/yyyy", iso: "yyyy-MM-dd" })[w.dateFormat] || "dddd, d MMMM";
        const t = Qt.formatDate(root.now, f);
        return w.dateCaps ? t.toUpperCase() : t;
    }
    readonly property real shadowK: w.shadow === "strong" ? 1.6 : 1

    // ── Glass clock (Settings → Desktop → Glass), iOS 26 style ─────────────
    // The digits are glass: the wallpaper behind them, blurred and shifted a little (refraction),
    // light falling on the top, a thin bright rim and a breath of the clock colour. Not compositor
    // blur (that frosted every pixel of the text's soft shadow): the wallpaper itself, cropped to
    // this window, blurred once by MultiEffect. Static until the wallpaper or the widget moves.
    readonly property bool glassOn: w.glass
    Item {
        id: wallCrop
        anchors.fill: parent
        visible: false
        clip: true
        layer.enabled: root.glassOn
        Image {
            // the whole screen's wallpaper, shifted so this window's part lines up
            x: -root.box[2]
            y: -root.box[3]
            width: root.box[0]
            height: root.box[1]
            source: root.glassOn && Wallpaper.current ? "file://" + Wallpaper.current : ""
            fillMode: Image.PreserveAspectCrop
            sourceSize.width: root.box[0]
            sourceSize.height: root.box[1]
            asynchronous: true
            cache: false
        }
    }
    MultiEffect {
        id: wallBlur
        anchors.fill: parent
        source: wallCrop
        visible: false
        layer.enabled: root.glassOn
        autoPaddingEnabled: false
        blurEnabled: true
        blurMax: 48
        blur: Math.max(0.1, Math.min(1, root.w.glassBlur))
    }

    ColumnLayout {
        id: column
        anchors.centerIn: parent
        spacing: 0
        opacity: Math.max(0.3, Math.min(1, root.w.opacity))

        // soft, wide shadow under all the text (re-rendered only when the text changes)
        layer.enabled: root.w.shadow !== "off"
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: root.onBright ? Qt.rgba(1, 1, 1, Math.min(0.6, (0.18 + root.spread * 0.6) * root.shadowK))
                                       : Qt.rgba(0, 0, 0, Math.min(0.85, (0.32 + root.spread * 0.8) * root.shadowK))
            shadowBlur: 1.0
            blurMax: 40
            shadowVerticalOffset: 2
            autoPaddingEnabled: true
        }

        Text {
            visible: Settings.widgets.showDate
            Layout.alignment: root.halign
            text: root.dateText
            font.family: Atelier.fontUi; font.pixelSize: Math.round((root.w.dateCaps ? 13 : 15) * root.k)
            font.weight: root.w.dateCaps ? Atelier.wStrong : Atelier.wLabel
            font.letterSpacing: (root.w.dateCaps ? 3 : 0.3) * root.k
            color: dateMa.containsMouse ? Qt.lighter(root.dateInk, 1.1) : root.dateInk
            Behavior on color { CAnim {} }
            MouseArea { id: dateMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.requestOverlay("calendar") }
        }

        // clock: light display numerals, the colon a touch softer, a small AM/PM at cap height
        Item {
            Layout.alignment: root.halign
            Layout.topMargin: Settings.widgets.showDate ? -Math.round(4 * root.k) : 0
            implicitWidth: clock.implicitWidth + (ampm.visible ? ampm.implicitWidth + ampm.anchors.leftMargin : 0)
            implicitHeight: clock.implicitHeight
            Text {
                id: clock
                readonly property int px: Math.round(Math.max(48, Math.min(240, root.w.clockSize)) * root.k)
                textFormat: Text.StyledText
                text: root.hourText + "<font color='" + Qt.alpha(root.clockInk, 0.66) + "'>:</font>" + Qt.formatTime(root.now, "mm")
                font.family: root.clockFamily; font.pixelSize: px; font.weight: root.clockWeight
                font.letterSpacing: (root.w.clockFont === "display" ? -px / 44 : root.w.clockFont === "serif" ? -px / 90 : 0)
                font.features: { "tnum": 1 }
                color: root.glassOn ? "white" : root.clockInk
                Behavior on color { CAnim {} }
                // in glass mode only the shape (the mask) for the glass below
                visible: !root.glassOn
                layer.enabled: root.glassOn
            }

            // ── glass digits ──
            Item {
                id: glassDigits
                visible: root.glassOn
                anchors.fill: clock
                // the blurred wallpaper right behind the digits
                ShaderEffectSource {
                    id: glassSrc
                    anchors.fill: parent
                    visible: false
                    live: true
                    sourceItem: root.glassOn ? wallBlur : null
                    sourceRect: {
                        const _ = root.box.join() + clock.width + clock.height + column.x + column.y;
                        const p = clock.mapToItem(wallBlur, 0, 0);
                        // shifted a little, so what's behind looks bent by the glass
                        return Qt.rect(p.x + clock.width * 0.012, p.y - clock.height * 0.06, clock.width, clock.height);
                    }
                }
                MultiEffect {
                    anchors.fill: parent
                    source: glassSrc
                    maskEnabled: true
                    maskSource: clock
                    maskThresholdMin: 0.3
                    maskSpreadAtMin: 0.3
                    brightness: root.onBright ? -0.03 : 0.12
                    saturation: 0.3
                }
                // light falling on the glass: bright at the top, gone by the middle
                Rectangle {
                    id: sheen
                    anchors.fill: parent
                    visible: false
                    layer.enabled: root.glassOn
                    gradient: Gradient {
                        GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, 0.45) }
                        GradientStop { position: 0.5; color: Qt.rgba(1, 1, 1, 0.06) }
                        GradientStop { position: 1.0; color: Qt.rgba(1, 1, 1, 0.0) }
                    }
                }
                MultiEffect {
                    anchors.fill: parent
                    source: sheen
                    maskEnabled: true
                    maskSource: clock
                    maskThresholdMin: 0.3
                    maskSpreadAtMin: 0.3
                }
                // a breath of the clock colour
                MultiEffect {
                    anchors.fill: parent
                    source: clock
                    colorization: 1.0
                    colorizationColor: root.clockInk
                    opacity: Math.max(0, Math.min(0.85, root.w.glassTint))
                }
                // the rim
                Text {
                    anchors.fill: parent
                    text: root.hourText + ":" + Qt.formatTime(root.now, "mm")
                    font: clock.font
                    color: "transparent"
                    style: Text.Outline
                    styleColor: Qt.rgba(1, 1, 1, root.onBright ? 0.45 : 0.7)
                }
            }
            Text {
                id: ampm
                visible: !Atelier.clock24 && root.w.showAmPm
                anchors.left: clock.right
                anchors.leftMargin: Math.round(10 * root.k)
                anchors.top: clock.top
                anchors.topMargin: Math.round(clock.px * 0.25)
                text: Atelier.ampm(root.now)
                font.family: Atelier.fontUi; font.pixelSize: Math.round(15 * root.k); font.weight: Atelier.wStrong
                font.letterSpacing: 2 * root.k
                color: root.inkFaint
            }
        }

        Text {
            visible: Settings.widgets.showGreeting
            Layout.alignment: root.halign
            Layout.topMargin: -Math.round(6 * root.k)
            text: root.w.greetingText !== "" ? root.w.greetingText : root.greeting + ", " + root.userName
            font.family: Atelier.fontUi; font.pixelSize: Math.round(19 * root.k); font.weight: Font.Light
            color: root.inkSoft
        }

        ColumnLayout {
            id: lines
            Layout.alignment: root.halign
            Layout.topMargin: visibleCount > 0 ? Math.round(26 * root.k) : 0
            spacing: Math.round(10 * root.k)
            readonly property int visibleCount: children.filter(c => c.visible).length

            Line {
                visible: Settings.widgets.showWeather && root.temp !== ""
                glyph: root.weatherIcon; tint: Atelier.sapphire
                text: root.temp + "  " + root.condition
                    + (Settings.widgets.weatherLocation ? "   ·   " + Settings.widgets.weatherLocation.charAt(0).toUpperCase() + Settings.widgets.weatherLocation.slice(1) : "")
            }
            Line {
                visible: Settings.widgets.showMedia && root.player !== null
                glyph: root.player && root.player.isPlaying ? "󰎆" : "󰏤"; tint: Atelier.pink
                text: root.player ? (root.player.trackTitle || root.player.identity) + (root.player.trackArtist ? "   ·   " + root.player.trackArtist : "") : ""
                onClicked: if (root.player) root.player.togglePlaying()
            }
            Line {
                visible: Settings.widgets.showTasks && root.tasks.length > 0
                readonly property var next: root.tasks.find(t => !t.done)
                glyph: next ? "󰄱" : "󰄲"; tint: Atelier.green
                text: next ? next.text + "   ·   " + root.tasksDone + " of " + root.tasks.length
                           : "All " + root.tasks.length + " tasks done"
                onClicked: Quickshell.execDetached([Settings.behavior.terminal, "-e", "nvim", Settings.expand(Settings.widgets.tasksFile)])
            }
            Line {
                visible: Settings.widgets.showSystem
                glyph: "󰍛"; tint: Atelier.peach
                text: "CPU " + Math.round(root.cpu * 100) + "%   ·   RAM " + Math.round(root.mem * 100) + "%   ·   Disk " + Math.round(root.disk * 100) + "%"
                    + (root.hasBattery ? "   ·   Battery " + Math.round(root.battery.percentage * 100) + "%" : "")
            }
        }
    }

    // one detail line: a tinted glyph + quiet text, aligned with the clock
    component Line: Item {
        id: ln
        property string glyph
        property string text
        property color tint: Atelier.accent
        signal clicked()
        Layout.alignment: root.halign
        implicitWidth: lnRow.implicitWidth
        implicitHeight: lnRow.implicitHeight
        Row {
            id: lnRow
            spacing: Math.round(12 * root.k)
            Text {
                anchors.verticalCenter: parent.verticalCenter
                width: Math.round(16 * root.k)
                horizontalAlignment: Text.AlignHCenter
                text: ln.glyph; font.family: Atelier.font; font.pixelSize: Math.round(15 * root.k)
                // colourful: each line's own hue, mixed with the ink so it keeps its contrast
                color: root.glyphsColourful ? Qt.tint(root.ink, Qt.alpha(ln.tint, 0.7)) : root.glyphInk
                Behavior on color { CAnim {} }
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                width: Math.min(implicitWidth, 520 * root.k)
                elide: Text.ElideRight
                text: ln.text
                font.family: Atelier.fontUi; font.pixelSize: Math.round(14.5 * root.k)
                font.features: { "tnum": 1 }
                color: lnMa.containsMouse ? root.ink : root.inkSoft
                Behavior on color { CAnim {} }
            }
        }
        MouseArea {
            id: lnMa
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: ln.clicked()
        }
    }
}
