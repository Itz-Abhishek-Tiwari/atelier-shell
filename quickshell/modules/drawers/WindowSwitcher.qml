import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets
import qs.components
import qs.config
import qs.services

// Alt-Tab window switcher: a bottom drawer with a live preview of every open window, most
// recently used first. Hold Alt and tap Tab (Shift+Tab goes back); letting go of Alt focuses the
// highlighted window. Esc cancels, Enter or a click picks. Hyprland binds Alt+Tab / Alt+Shift+Tab
// to `switcher next|prev` and the Alt release to `switcher commit`.
// IPC `switcher next|prev|commit|cancel`.
// Recents (`switcher recents`, the phone's camera-strip button): the same drawer for touch. It stays open
// until you pick, tap outside or close it; each window has a close button and closes when swiped up,
// and "Close all" closes every window.
Item {
    id: root
    visible: false
    anchors.fill: parent    // fills the shared DrawerHost window

    property bool isLight: Atelier.isLight
    property bool animActive: false
    property var wins: []                // [{ addr, cls, title, ws }], most recent first
    property int sel: 0
    property double openedAt: 0
    property double lastStep: 0
    property bool loaded: false
    property int pendingSteps: 0         // Tab taps that arrived before the list did
    property bool commitWhenLoaded: false
    property bool touchMode: false       // opened as Recents: no Alt-release commit, close buttons

    signal closedSignal()

    readonly property var current: loaded && wins.length ? wins[Math.min(sel, wins.length - 1)] : null

    function dispatchLua(lua, legacy) { Hyprland.dispatch(Hyprland.usingLua ? lua : legacy); }
    function entryFor(cls) { return cls ? DesktopEntries.heuristicLookup(cls) : null; }
    function nameFor(w) {
        // Quickshell apps (Atelier Music …) share one class: their title ends with the app's name
        if (w.cls === "org.quickshell" && w.title) return w.title.split(" · ").pop();
        const e = entryFor(w.cls); return (e && e.name) || w.cls || w.title;
    }
    function iconFor(w) { const e = entryFor(w.cls); return Quickshell.iconPath(e && e.icon ? e.icon : (w.cls || "").toLowerCase(), "application-x-executable"); }
    function toplevelFor(addr) {
        const a = String(addr).replace(/^0x/, "");
        return Hyprland.toplevels.values.find(t => String(t.address).replace(/^0x/, "") === a) || null;
    }

    // next/prev from the keybind (or Tab inside the drawer: de-duplicated)
    function step(dir) {
        const now = Date.now();
        if (now - lastStep < 60) return;
        lastStep = now;
        if (!visible || !animActive) {
            open();
            pendingSteps = dir;
            return;
        }
        if (!loaded) { pendingSteps += dir; return; }
        if (wins.length) sel = (sel + dir + wins.length) % wins.length;
    }
    function recents() {
        if (visible && animActive) { cancel(); return; }
        open();
        touchMode = true;
    }
    function closeWindow(addr) {
        root.dispatchLua(`hl.dsp.window.close({ window = "address:${addr}" })`, `closewindow address:${addr}`);
        const i = wins.findIndex(w => w.addr === addr);
        if (i >= 0) {
            const l = wins.slice(); l.splice(i, 1); wins = l;
            if (sel >= wins.length) sel = Math.max(0, wins.length - 1);
        }
        if (wins.length === 0) autoClose.restart();
        else refresh.restart();          // an app that asks "save changes?" stays open: show it again
    }
    function closeAll() {
        const l = wins.slice();
        for (const w of l) closeWindow(w.addr);
    }
    Timer { id: refresh; interval: 700; onTriggered: if (root.visible && root.animActive) { clients.running = false; clients.running = true; } }
    function open() {
        touchMode = false;
        wins = [];
        loaded = false;
        sel = 0;
        pendingSteps = 0;
        commitWhenLoaded = false;
        openedAt = Date.now();
        visible = true;
        animActive = true;
        Hyprland.refreshToplevels();
        clients.running = false;
        clients.running = true;
        focusTimer.restart();
    }
    function close() {
        animActive = false;
        closeTimer.restart();
        closedSignal();
    }
    function commit() {
        if (!visible || !animActive) return;
        // a quick Alt+Tab: Alt came up before the window list did, so switch as soon as it arrives
        if (!loaded) { commitWhenLoaded = true; return; }
        // Close FIRST: while the drawer holds exclusive keyboard focus Hyprland won't hand focus to a
        // window (the request is dropped). The focus goes out once the host has let go.
        pendingFocus = (wins.length && sel >= 0 && sel < wins.length) ? wins[sel].addr : "";
        close();
        if (pendingFocus) focusLater.restart();
    }
    property string pendingFocus: ""
    Timer {
        id: focusLater
        interval: 60
        onTriggered: {
            const a = root.pendingFocus;
            root.pendingFocus = "";
            if (a) root.dispatchLua(`hl.dsp.focus({ window = "address:${a}" })`, `focuswindow address:${a}`);
        }
    }
    function cancel() {
        if (visible && animActive) close();
    }

    Process {
        id: clients
        command: ["hyprctl", "clients", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                let list = [];
                try { list = JSON.parse(text); } catch (e) {}
                list = list.filter(c => c.mapped && !c.hidden && c.workspace && c.workspace.id > 0 && (c.class || c.title))
                           .sort((a, b) => a.focusHistoryID - b.focusHistoryID);
                root.wins = list.map(c => ({ addr: c.address, cls: c.class || c.initialClass || "", title: c.title || c.class,
                                             ws: c.workspace.name, w: c.size[0], h: c.size[1] }));
                root.loaded = true;
                // the window you're in is entry 0, so the first Tab lands on entry 1
                const n = root.wins.length;
                root.sel = root.touchMode ? Math.min(root.sel, Math.max(0, n - 1))
                                          : n === 0 ? 0 : ((root.pendingSteps % n) + n) % n;
                root.pendingSteps = 0;
                if (n === 0) autoClose.restart();
                if (root.commitWhenLoaded) { root.commitWhenLoaded = false; root.commit(); }
            }
        }
    }
    Timer { id: autoClose; interval: 900; onTriggered: root.cancel() }
    Timer { id: focusTimer; interval: 30; onTriggered: keys.forceActiveFocus() }
    Timer { id: closeTimer; interval: Atelier.durClose + 40; onTriggered: if (!root.animActive) root.visible = false }

    MouseArea { anchors.fill: parent; onClicked: root.cancel() }

    readonly property int tileW: 216
    readonly property int tileH: 168
    readonly property int gap: 10
    readonly property int perRow: Math.max(1, Math.min(Math.max(wins.length, 1), Math.floor((Math.min(root.width - 200, 1180) - 36 + gap) / (tileW + gap))))
    readonly property int rows: Math.max(1, Math.ceil(Math.max(1, wins.length) / perRow))

    EdgeDrawer {
        id: drawer
        edge: "bottom"
        open: root.animActive
        bodyWidth: Math.max(440, root.perRow * (root.tileW + root.gap) - root.gap + 36)
        bodyHeight: Math.min(root.height * 0.7, root.rows * (root.tileH + root.gap) - root.gap + 36 + 50 + 14 + 14 + 18)
        Behavior on bodyWidth { NumberAnimation { duration: Atelier.durMedium; easing.type: Easing.BezierSpline; easing.bezierCurve: Atelier.curveStandard } }
        Behavior on bodyHeight { NumberAnimation { duration: Atelier.durMedium; easing.type: Easing.BezierSpline; easing.bezierCurve: Atelier.curveStandard } }

        MouseArea { anchors.fill: parent }

        Item {
            id: keys
            anchors.fill: parent
            focus: true
            Keys.onPressed: (e) => {
                if (e.key === Qt.Key_Escape) root.cancel();
                else if (e.key === Qt.Key_Tab) root.step(e.modifiers & Qt.ShiftModifier ? -1 : 1);
                else if (e.key === Qt.Key_Backtab || e.key === Qt.Key_Left) root.step(-1);
                else if (e.key === Qt.Key_Right) root.step(1);
                else if (e.key === Qt.Key_Up) root.step(-root.perRow);
                else if (e.key === Qt.Key_Down) root.step(root.perRow);
                else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) root.commit();
                else return;
                e.accepted = true;
            }
            // letting go of Alt picks the window
            Keys.onReleased: (e) => {
                if (!root.touchMode && (e.key === Qt.Key_Alt || e.key === Qt.Key_Meta)) { root.commit(); e.accepted = true; }
            }
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 18
            spacing: 14

            // ── header: the highlighted window ────────────────────────────────
            RowLayout {
                Layout.fillWidth: true
                spacing: 10
                Rectangle {
                    implicitWidth: 36; implicitHeight: 36; radius: Atelier.radiusMd
                    color: Qt.alpha(Atelier.accent, 0.14)
                    border.width: 1
                    border.color: Qt.alpha(Atelier.accent, 0.35)
                    IconImage {
                        anchors.centerIn: parent
                        visible: !!root.current
                        implicitSize: 22
                        source: root.current ? root.iconFor(root.current) : ""
                    }
                    Text { anchors.centerIn: parent; visible: !root.current; text: "󰖲"; font.family: Atelier.font; font.pixelSize: Atelier.iconMd; color: Atelier.accent }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    spacing: 0
                    Text { Layout.fillWidth: true; elide: Text.ElideRight
                           text: root.current ? root.current.title : (root.loaded ? "No open windows" : "Windows")
                           font.family: Atelier.fontUi; font.pixelSize: Atelier.fsXl; font.weight: Atelier.wStrong; color: Atelier.text }
                    Text { Layout.fillWidth: true; elide: Text.ElideRight
                           text: root.current ? root.nameFor(root.current) + "  ·  workspace " + root.current.ws : ""
                           font.family: Atelier.fontUi; font.pixelSize: Atelier.fsSm; color: Atelier.subtext }
                }
                Chip { visible: !root.touchMode && root.wins.length > 0; text: (root.sel + 1) + " / " + root.wins.length; mono: true; tint: Atelier.accent; implicitHeight: 22; pad: 9 }
                Rectangle {   // Recents: close every window
                    visible: root.touchMode && root.wins.length > 0
                    implicitWidth: caRow.implicitWidth + 28; implicitHeight: 38
                    radius: height / 2
                    color: Qt.alpha(Atelier.red, caMa.pressed ? 0.3 : 0.16)
                    border.width: 1; border.color: Qt.alpha(Atelier.red, 0.4)
                    Behavior on color { CAnim {} }
                    Row {
                        id: caRow
                        anchors.centerIn: parent
                        spacing: 8
                        Text { text: "󰆴"; font.family: Atelier.font; font.pixelSize: Atelier.iconSm + 2; color: Atelier.red; anchors.verticalCenter: parent.verticalCenter }
                        Text { text: "Close all"; font.family: Atelier.fontUi; font.pixelSize: Atelier.fsMd; font.weight: Atelier.wStrong; color: Atelier.red; anchors.verticalCenter: parent.verticalCenter }
                    }
                    MouseArea { id: caMa; anchors.fill: parent; onClicked: root.closeAll() }
                }
            }

            // ── the windows ──────────────────────────────────────────────────
            Grid {
                Layout.alignment: Qt.AlignHCenter
                Layout.fillHeight: true
                columns: root.perRow
                spacing: root.gap
                Repeater {
                    model: root.wins
                    Rectangle {
                        id: tile
                        required property var modelData
                        required property int index
                        readonly property bool on: root.sel === index
                        readonly property var toplevel: root.animActive ? root.toplevelFor(modelData.addr) : null
                        width: root.tileW; height: root.tileH
                        radius: Atelier.radiusLg
                        color: on ? Atelier.containerHigh : Atelier.container
                        StateLayer { mouseArea: tm }
                        border.width: on ? 2 : 1
                        border.color: on ? Atelier.accent : Atelier.outline
                        Behavior on color { CAnim {} }
                        Behavior on border.color { CAnim {} }
                        // Recents: swipe the tile up to close the window
                        property real lift: 0
                        transform: Translate { y: tile.lift }
                        opacity: 1 - Math.min(0.7, Math.max(0, -tile.lift) / (root.tileH * 1.2))
                        Behavior on lift { enabled: !tm.pressed; NumberAnimation { duration: Atelier.durMedium; easing.type: Easing.OutCubic } }

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: Atelier.space2
                            spacing: 7
                            // the preview, letterboxed into the tile
                            ClippingRectangle {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                radius: Atelier.radiusSm
                                color: Atelier.base
                                ScreencopyView {
                                    id: shot
                                    readonly property real ratio: tile.modelData.w > 0 ? tile.modelData.w / tile.modelData.h : 1.6
                                    anchors.centerIn: parent
                                    width: Math.min(parent.width, parent.height * ratio)
                                    height: width / ratio
                                    captureSource: tile.toplevel && tile.toplevel.wayland ? tile.toplevel.wayland : null
                                    live: false
                                }
                                IconImage {
                                    anchors.centerIn: parent
                                    visible: !shot.hasContent
                                    implicitSize: 44
                                    source: root.iconFor(tile.modelData)
                                }
                            }
                            RowLayout {
                                Layout.fillWidth: true
                                Layout.leftMargin: 2
                                Layout.rightMargin: 2
                                spacing: 7
                                IconImage { implicitSize: 16; source: root.iconFor(tile.modelData) }
                                Text {
                                    Layout.fillWidth: true
                                    elide: Text.ElideRight
                                    text: root.nameFor(tile.modelData)
                                    font.family: Atelier.fontUi; font.pixelSize: Atelier.fsMd; font.weight: tile.on ? Atelier.wStrong : Atelier.wLabel
                                    color: tile.on ? Atelier.text : Atelier.subtext1
                                    Behavior on color { CAnim {} }
                                }
                            }
                        }
                        MouseArea {
                            id: tm
                            anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            property real y0: 0
                            property bool swiping: false
                            onPressed: (m) => { y0 = m.y; swiping = false; }
                            onPositionChanged: (m) => {
                                if (!root.touchMode || !pressed) return;
                                const dy = m.y - y0;
                                if (dy < -12) swiping = true;
                                if (swiping) tile.lift = Math.min(0, dy);
                            }
                            onReleased: {
                                if (swiping && tile.lift < -root.tileH * 0.35) { tile.lift = -root.tileH * 1.5; root.closeWindow(tile.modelData.addr); }
                                else tile.lift = 0;
                            }
                            onClicked: { if (swiping) return; root.sel = tile.index; root.commit(); }
                        }
                        Rectangle {   // Recents: close button
                            visible: root.touchMode
                            anchors.top: parent.top; anchors.right: parent.right
                            anchors.margins: 6
                            width: 34; height: 34; radius: 17
                            color: xMa.pressed ? Atelier.red : Qt.alpha(Atelier.crust, 0.82)
                            border.width: 1; border.color: Qt.alpha(Atelier.red, 0.5)
                            Behavior on color { CAnim {} }
                            Text { anchors.centerIn: parent; text: "󰅖"; font.family: Atelier.font; font.pixelSize: Atelier.iconSm + 2
                                   color: xMa.pressed ? Atelier.crust : Atelier.red }
                            MouseArea { id: xMa; anchors.fill: parent; anchors.margins: -6; onClicked: root.closeWindow(tile.modelData.addr) }
                        }
                    }
                }
            }

            HintLine { Layout.fillWidth: true
                       text: root.touchMode ? "Tap to switch  ·  swipe up or tap  ✕  to close an app  ·  tap outside to go back"
                                            : "Tab / Shift+Tab or arrows move  ·  let go of Alt, Enter or click to switch  ·  Esc cancels" }
        }
    }
}
