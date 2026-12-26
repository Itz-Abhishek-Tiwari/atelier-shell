import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Widgets
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import Quickshell.Services.SystemTray
import Quickshell.Bluetooth
import qs.components
import qs.config
import qs.services
import "waybar"

// The bar. Lives inside Frame.qml's bar strip (the frame draws the surface), on any screen edge
// (Settings → Bar → Position): a column on the left/right, a row on the top/bottom.
// One set of parts (waybar/) draws both designs, so they can't drift apart:
//   pills  each group sits on its own surface; workspaces show their app's icon
//   dock   bare icons with hairlines between groups; workspaces are dots
//   (the Traditional layout's flat top bar is the dock look, slimmer, naming the focused app)
// Two groups hold on to the bar's ends:
//   logo · workspaces · pinned apps · title      tray · git · in use · clock · status · power
// On a top/bottom bar the clock moves to the middle of the screen.
// Colour: app icons are real icons, everything else is ink; a tint means something needs attention.
Item {
    id: bar
    readonly property var _waybarP: bar    // handed to the files in waybar/
    anchors.fill: parent

    // the value is the position of the clicked item ALONG the bar (y for left/right, x for top/bottom)
    signal openWifi(real centerY)
    signal openBluetooth(real centerY)
    signal openPower()
    signal openLauncher()
    signal openCalendar(real centerY)
    signal openPrivacy(real centerY)
    signal openGit(real centerY)
    signal openWallpaper()
    signal openControlCenter()
    signal openNotifications()

    // ── Open on hover (Settings → Bar → Behaviour) ──────────────────────────
    // hoverTarget: which hover-capable item the pointer is on ("wifi" | "bluetooth" | "calendar" | "git" | "").
    // After a short dwell the shell opens that drawer (hoverOpen). shell.qml keeps a hover-opened
    // drawer open while the pointer is on it or on its icon (hoverTarget), Caelestia-style.
    property string hoverTarget: ""
    property real hoverCenter: 0
    signal hoverOpen(string name, real centerY)
    function setHover(name, item, inside) {
        if (inside) {
            bar.hoverTarget = name;
            bar.hoverCenter = bar.centerOf(item);
            if (Settings.bar.openOnHover) hoverDwell.restart();
        } else if (bar.hoverTarget === name) {
            bar.hoverTarget = "";
            hoverDwell.stop();
        }
    }
    // spans ALONG the bar of the hover icons, for the drawer window (DrawerHost.barZones)
    function zones() {
        const out = [];
        const list = [["calendar", bar.clockItem], ["wifi", wifiIcon], ["bluetooth", btIcon], ["git", gitPill]];
        for (const [name, item] of list) {
            if (!item || !item.visible) continue;
            const p = item.mapToItem(null, 0, 0);
            const a = bar.vertical ? p.y : p.x, len = bar.vertical ? item.height : item.width;
            out.push({ name: name, a: a, b: a + len, c: bar.centerOf(item) });
        }
        return out;
    }
    Timer {
        id: hoverDwell
        interval: 140            // brushing past an icon doesn't open it
        onTriggered: if (bar.hoverTarget !== "") bar.hoverOpen(bar.hoverTarget, bar.hoverCenter)
    }

    property string activeOverlay: ""

    readonly property bool vertical: Atelier.barVertical
    readonly property bool flat: Atelier.flatBar                                    // Traditional, bar on top
    readonly property bool plain: flat || Settings.bar.design === "dock"            // no surfaces behind groups
    // Settings → Bar → Bar style: how the Pills design draws its groups
    readonly property string barStyle: Settings.bar.style
    readonly property color pillFill: barStyle === "flat" || barStyle === "outline" ? "transparent"
        : barStyle === "accent" ? Qt.alpha(Atelier.accent, 0.2)
        : barStyle === "square" ? Atelier.containerHigh : Atelier.container
    readonly property color pillEdge: barStyle === "outline" ? Qt.alpha(Atelier.accent, 0.6) : "transparent"
    readonly property int pillBorder: 1

    // sizes: everything follows the bar's thickness, corners follow Corner roundness
    readonly property int cell: Math.max(24, Math.min(40, Atelier.barWidth - 12))   // one icon's square
    readonly property int glyph: Math.round(cell * 0.57)
    readonly property int appIcon: 2 * Math.round(cell * 0.31)
    readonly property int pillWidth: cell + 2
    readonly property real pillRadius: barStyle === "square" ? Math.min(6, Atelier.radiusSm) : Math.min(pillWidth / 2, Atelier.radiusLg)
    readonly property real cellRadius: Math.max(2, pillRadius - 1)
    readonly property int itemGap: vertical ? 2 : 3
    readonly property int endPad: vertical ? 8 : 10
    // the gap between groups; shrinks when a side bar is too short for everything (a rotated phone screen)
    readonly property real groupGap: {
        const want = plain ? 8 : barStyle === "flat" ? 14 : 6;
        if (!vertical) return want;
        let used = 0, n = 0;
        for (const g of [startGroup, endGroup]) for (const c of g.children) {
            if (!c.visible || !(c.implicitHeight > 0)) continue;       // hidden, or a Repeater
            used += c.implicitHeight; n++;
        }
        return Math.max(0, Math.min(want, (height - 2 * endPad - used) / Math.max(1, n)));
    }
    readonly property bool clockCentred: !vertical && !flat
    readonly property Item clockItem: clockCentred ? midClock : endClock
    function centerOf(item) {
        const p = item.mapToItem(bar, item.width / 2, item.height / 2);
        return vertical ? p.y : p.x;
    }

    // ── Data ─────────────────────────────────────────────────────────────────
    readonly property int activeWs: Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : 1
    readonly property var wsById: {
        const m = {};
        for (const w of Hyprland.workspaces.values) if (w.id > 0) m[w.id] = w;
        return m;
    }

    // Icon of a workspace's first window (via its desktop entry), "" if unknown
    function iconForWorkspace(ws) {
        const t = ws.toplevels.values[0];
        const cls = t && t.lastIpcObject ? (t.lastIpcObject.class || t.lastIpcObject.initialClass || "") : "";
        if (!cls) return "";
        const e = DesktopEntries.heuristicLookup(cls);
        return iconSource(e && e.icon ? e.icon : cls.toLowerCase());
    }
    // the icon theme often has a sharp "claude" where the app only ships a small "claude-desktop" bitmap
    function iconSource(name) {
        if (name.startsWith("/")) return "file://" + name;
        const short = name.replace(/-desktop$/, "");
        return (short !== name && Quickshell.iconPath(short, true)) || Quickshell.iconPath(name, true);
    }
    readonly property int wsCount: {
        let m = Math.max(1, Math.min(10, Settings.bar.minWorkspaces));
        for (const w of Hyprland.workspaces.values) if (w.id > m && w.id <= 10) m = w.id;
        return Math.max(m, activeWs);
    }

    // window class info (for workspace icons) is only fetched on request: refresh on window events
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            const n = event.name;
            if (n === "openwindow" || n === "closewindow" || n === "movewindow" || n === "movewindowv2") Hyprland.refreshToplevels();
        }
    }

    function goToWorkspace(id) {
        Hyprland.dispatch(Hyprland.usingLua ? `hl.dsp.focus({ workspace = ${id} })` : `workspace ${id}`);
    }
    function scrollWorkspace(up) {
        const r = up ? "-1" : "+1";
        Hyprland.dispatch(Hyprland.usingLua ? `hl.dsp.focus({ workspace = "r${r}" })` : `workspace r${r}`);
    }

    readonly property var sink: Pipewire.defaultAudioSink
    PwObjectTracker { objects: bar.sink ? [bar.sink] : [] }
    readonly property real volume: sink && sink.audio ? sink.audio.volume : 0
    readonly property bool muted: sink && sink.audio ? sink.audio.muted : false

    readonly property var battery: UPower.displayDevice
    readonly property bool hasBattery: !!(battery && battery.isLaptopBattery)
    readonly property real batPct: battery ? battery.percentage : 0
    readonly property bool charging: !!(battery && battery.state === UPowerDeviceState.Charging)

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool btOn: !!(adapter && adapter.enabled)
    readonly property bool btConnected: Bluetooth.devices.values.some(d => d.connected)

    property date now: new Date()
    // wake once per minute, on the minute (the bar shows hh:mm only)
    Timer {
        running: true
        interval: (60 - bar.now.getSeconds()) * 1000 + 50
        onTriggered: { bar.now = new Date(); restart(); }
    }

    // A click on a tray icon, shared by every bar design: left = activate, middle = secondary, right = menu
    function trayClick(it, cell, button) {
        if (button === Qt.LeftButton && !it.onlyMenu) it.activate();
        else if (button === Qt.MiddleButton) it.secondaryActivate();
        else if (it.hasMenu) {
            // open the menu toward the screen's inside
            const dx = bar.vertical ? (Atelier.barEdge === "left" ? cell.width + 8 : -8) : 0;
            const dy = bar.vertical ? 0 : (Atelier.barEdge === "top" ? cell.height + 8 : -8);
            const p = cell.mapToItem(null, dx, dy);
            it.display(bar.QsWindow.window, p.x, p.y);
        }
    }

    // a hairline between groups (Dock design)
    component Divider: Item {
        property bool shown: true
        visible: shown && bar.plain && !bar.flat
        implicitWidth: bar.vertical ? bar.cell : 1
        implicitHeight: bar.vertical ? 1 : bar.cell
        Rectangle {
            anchors.centerIn: parent
            width: bar.vertical ? Math.round(bar.cell * 0.6) : 1
            height: bar.vertical ? 1 : Math.round(bar.cell * 0.6)
            color: Atelier.inkFaint
        }
    }
    component EndGroup: Grid {
        columns: bar.vertical ? 1 : 100
        spacing: bar.groupGap
        horizontalItemAlignment: Grid.AlignHCenter
        verticalItemAlignment: Grid.AlignVCenter
    }

    // ── The start: logo · workspaces · pinned apps ───────────────────────────
    EndGroup {
        id: startGroup
        x: bar.vertical ? (bar.width - width) / 2 : bar.endPad
        y: bar.vertical ? bar.endPad : (bar.height - height) / 2

        BarIcon { bar: _waybarP;
            visible: Settings.bar.showLogo
            accessibleLabel: "Apps"
            icon: "󰣇"
            iconColor: Atelier.accent
            active: bar.activeOverlay === "apps"
            onClicked: bar.openLauncher()
        }
        Workspaces { bar: _waybarP; visible: Settings.bar.showWorkspaces }
        Divider { shown: appsPill.visible && Settings.bar.showWorkspaces }
        Pill { bar: _waybarP;
            id: appsPill
            visible: Settings.bar.showApps && Settings.bar.pinned.length > 0 && !Atelier.dockOn   // the dock has them
            Repeater {
                model: Settings.bar.pinned
                BarApp { bar: _waybarP; required property var modelData; pin: modelData }
            }
        }
    }

    // ── The focused window's title, in the free space after the start ────────
    Item {
        id: titleSlot
        readonly property real from: bar.vertical ? startGroup.y + startGroup.height + 12 : startGroup.x + startGroup.width + 14
        readonly property real to: bar.vertical ? endGroup.y - 12 : (bar.clockCentred && midClock.visible ? midClock.x : endGroup.x) - 14
        readonly property real len: Math.max(0, to - from)
        x: bar.vertical ? 0 : from
        y: bar.vertical ? from : 0
        width: bar.vertical ? bar.width : len
        height: bar.vertical ? len : bar.height
        visible: (Settings.bar.showTitle || bar.flat) && len > 60      // the flat bar always names the app
        clip: true

        readonly property string title: ToplevelManager.activeToplevel ? (ToplevelManager.activeToplevel.title || "") : ""
        readonly property string appId: ToplevelManager.activeToplevel ? (ToplevelManager.activeToplevel.appId || "") : ""
        readonly property var app: appId ? DesktopEntries.heuristicLookup(appId) : null
        readonly property string appName: app && app.name ? app.name
            : appId ? appId.split(".").pop().replace(/^./, c => c.toUpperCase()) : "Desktop"

        Row {             // top/bottom
            visible: !bar.vertical
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width
            spacing: Atelier.space2
            IconImage {
                anchors.verticalCenter: parent.verticalCenter
                visible: bar.flat && !!(titleSlot.app && titleSlot.app.icon)
                implicitSize: 16
                source: visible ? bar.iconSource(titleSlot.app.icon) : ""
                asynchronous: true
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: bar.flat
                text: titleSlot.appName
                font.family: Atelier.fontUi; font.pixelSize: Atelier.fsLg; font.weight: Atelier.wStrong
                color: Atelier.text
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                width: Math.max(0, parent.width - x)
                visible: Settings.bar.showTitle && titleSlot.title !== "" && !(bar.flat && titleSlot.title === titleSlot.appName)
                text: titleSlot.title
                font.family: Atelier.fontUi; font.pixelSize: Atelier.fsMd
                color: Atelier.subtext
                elide: Text.ElideRight
            }
        }
        Text {            // side bar: along the edge
            visible: bar.vertical
            anchors.centerIn: parent
            width: titleSlot.height
            rotation: 90
            horizontalAlignment: Text.AlignHCenter
            text: titleSlot.title
            font.family: Atelier.fontUi; font.pixelSize: Atelier.fsMd
            color: Atelier.subtext
            elide: Text.ElideRight
        }
    }

    // ── Top/bottom bar: the clock in the middle of the screen, unless the ends need the room ──
    BarClock { bar: _waybarP;
        id: midClock
        visible: Settings.bar.showClock && bar.clockCentred
        showDate: bar.width > 1000
        x: Math.round(Math.max(startGroup.x + startGroup.width + bar.groupGap,
                      Math.min((bar.width - width) / 2, endGroup.x - bar.groupGap - width)))
        y: (bar.height - height) / 2
    }

    // ── The end: tray · git · in use · clock · status · power ────────────────
    EndGroup {
        id: endGroup
        x: bar.vertical ? (bar.width - width) / 2 : bar.width - width - bar.endPad
        y: bar.vertical ? bar.height - height - bar.endPad : (bar.height - height) / 2

        Pill { bar: _waybarP;
            visible: Settings.bar.showTray && trayRepeater.count > 0
            Repeater {
                id: trayRepeater
                // the live ObjectModel, not `.values`: a JS-array snapshot keeps raw pointers, and when an
                // app quits its item is destroyed before the Repeater rebuilds -> segfault in Qt
                model: SystemTray.items
                Rectangle {
                    id: trayItem
                    required property SystemTrayItem modelData
                    implicitWidth: bar.cell; implicitHeight: bar.cell
                    radius: bar.cellRadius
                    color: "transparent"
                    StateLayer { mouseArea: trayMa }
                    IconImage {
                        anchors.centerIn: parent
                        implicitSize: bar.appIcon
                        source: trayItem.modelData.icon
                    }
                    MouseArea {
                        id: trayMa
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                        cursorShape: Qt.PointingHandCursor
                        onClicked: (m) => bar.trayClick(trayItem.modelData, trayItem, m.button)
                    }
                }
            }
        }

        // Git: the focused project's branch (top/bottom bar) and number of changes; peach = uncommitted work
        Pill { bar: _waybarP;
            visible: Settings.bar.showGit && GitStatus.active
            BarIcon { bar: _waybarP;
                id: gitPill
                hoverName: "git"
                active: bar.activeOverlay === "git"
                icon: "󰘬"
                iconColor: GitStatus.dirty > 0 ? Atelier.peach : Atelier.text
                readonly property string changes: GitStatus.dirty > 99 ? "99+" : GitStatus.dirty > 0 ? String(GitStatus.dirty) : ""
                readonly property string branch: GitStatus.branch.length > 18 ? GitStatus.branch.slice(0, 17) + "…" : GitStatus.branch
                count: bar.vertical ? changes : branch + (changes ? "  " + changes : "")
                onClicked: bar.openGit(bar.centerOf(gitPill))
            }
        }

        // In use right now: microphone / camera / screen (services/Privacy.qml), a mode, a recording
        Pill { bar: _waybarP;
            id: privacyPill
            visible: Settings.bar.showPrivacy && Privacy.any
            Repeater {
                model: Privacy.inUse
                BarIcon { bar: _waybarP;
                    required property var modelData
                    accessibleLabel: modelData.label
                    active: bar.activeOverlay === "privacy"
                    icon: modelData.icon
                    iconColor: Atelier[modelData.color]
                    onClicked: bar.openPrivacy(bar.centerOf(privacyPill))
                }
            }
        }
        Pill { bar: _waybarP;
            visible: Perf.mode !== "normal"
            BarIcon { bar: _waybarP;
                accessibleLabel: Perf.label + " is on. Back to Normal"
                icon: Perf.infoOf(Perf.mode).icon
                iconColor: Perf.infoOf(Perf.mode).tint
                onClicked: Perf.set("normal")
            }
        }
        Pill { bar: _waybarP;       // click stops it
            id: recPill
            visible: Recorder.recording
            clickable: true
            pad: 8
            gap: bar.vertical ? 4 : 6
            color: Atelier.redSelected
            onClicked: Recorder.stop()
            Rectangle { implicitWidth: 8; implicitHeight: 8; radius: 4; color: Atelier.red }
            Text {
                text: Recorder.elapsedText
                font.family: Atelier.fontUi; font.pixelSize: bar.vertical ? Atelier.fsMicro : Atelier.fsMd; font.weight: Atelier.wStrong
                font.features: { "tnum": 1 }
                color: Atelier.redSelectedInk
            }
        }

        Divider { shown: endClock.visible }
        BarClock { bar: _waybarP; id: endClock; visible: Settings.bar.showClock && !bar.clockCentred }
        Divider { shown: Settings.bar.showStatus }

        Pill { bar: _waybarP;
            visible: Settings.bar.showStatus
            BarIcon { bar: _waybarP;
                id: wifiIcon
                hoverName: "wifi"
                icon: SysState.wifiIcon
                iconColor: SysState.wifiConnected ? Atelier.text : Atelier.subtext
                active: bar.activeOverlay === "wifi"
                onClicked: bar.openWifi(bar.centerOf(wifiIcon))
            }
            BarIcon { bar: _waybarP;
                id: btIcon
                hoverName: "bluetooth"
                icon: !bar.btOn ? "󰂲" : bar.btConnected ? "󰂱" : "󰂯"
                iconColor: bar.btConnected ? Atelier.text : Atelier.subtext
                active: bar.activeOverlay === "bluetooth"
                onClicked: bar.openBluetooth(bar.centerOf(btIcon))
            }
            BarIcon { bar: _waybarP;
                accessibleLabel: bar.muted ? "Unmute audio" : "Mute audio"
                icon: bar.muted ? "󰝟" : bar.volume > 0.6 ? "󰕾" : bar.volume > 0.25 ? "󰖀" : "󰕿"
                iconColor: bar.muted ? Atelier.subtext : Atelier.text
                onClicked: if (bar.sink && bar.sink.audio) bar.sink.audio.muted = !bar.sink.audio.muted
                WheelHandler {
                    onWheel: (e) => {
                        if (!bar.sink || !bar.sink.audio) return;
                        bar.sink.audio.volume = Math.max(0, Math.min(1, bar.sink.audio.volume + (e.angleDelta.y > 0 ? 0.05 : -0.05)));
                        bar.sink.audio.muted = false;
                    }
                }
            }
            BarBattery { bar: _waybarP; visible: bar.hasBattery }
            BarIcon { bar: _waybarP;
                accessibleLabel: "Notifications"
                icon: Notifs.dnd ? "󰂛" : "󰂚"
                iconColor: Notifs.dnd ? Atelier.subtext : Atelier.text
                dot: Notifs.count > 0 && !Notifs.dnd
                active: bar.activeOverlay === "notifications"
                onClicked: bar.openNotifications()
            }
        }

        PluginBarItems {}

        BarIcon { bar: _waybarP;
            visible: Settings.bar.showPower
            accessibleLabel: "Power menu"
            icon: "⏻"
            hoverColor: Atelier.red
            active: bar.activeOverlay === "power"
            onClicked: bar.openPower()
        }
    }

    // which apps use the microphone / camera / screen: a small popup beside the icons
    PopupWindow {
        visible: privacyPill.hovered && privacyPill.visible && bar.activeOverlay !== "privacy"
        anchor.item: privacyPill
        anchor.edges: Atelier.barEdge === "left" ? Edges.Right : Atelier.barEdge === "right" ? Edges.Left
                    : Atelier.barEdge === "top" ? Edges.Bottom : Edges.Top
        anchor.gravity: anchor.edges
        anchor.margins.left: 6; anchor.margins.right: 6; anchor.margins.top: 6; anchor.margins.bottom: 6
        implicitWidth: privacyText.implicitWidth + 20
        implicitHeight: privacyText.implicitHeight + 14
        color: "transparent"
        Rectangle {
            anchors.fill: parent
            radius: Atelier.radiusMd
            color: Atelier.containerHigh
            border.width: 1; border.color: Atelier.outline
            Text {
                id: privacyText
                anchors.centerIn: parent
                text: Privacy.summary
                font.family: Atelier.fontUi; font.pixelSize: Atelier.fsMd
                color: Atelier.text
                lineHeight: 1.25
            }
        }
    }
}
