import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets
import Quickshell.Bluetooth
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import qs.components
import qs.config
import qs.services
import "controlcenter"

// Control center: drawer out of the right border, sized to its content.
// Quiet, monochrome, typographic (the website's language): tiny uppercase labels, ink-filled
// 5px bars, transparent round controls, numbers in mono, one accent only for "on".
//
// The switches are ONE list (`toggles`, below) drawn in the layout the user picks
// (Settings.controlCenter.layout):
//   list   grouped rows with pill switches (default)     icons  round buttons, labels on hover
//   tiles  wide Wi-Fi/Bluetooth tiles + a 4-across grid  cards  a connections card + a chip column
// Header (full / compact), shortcuts (which ones) and the notification count are settings too.
Item {
    id: root
    readonly property var _controlCenterP: root    // handed to the files in controlcenter/
    visible: false
    anchors.fill: parent    // fills the shared DrawerHost window

    property bool animActive: false
    signal closedSignal()
    signal requestOverlay(string name)

    function toggle() { if (visible && animActive) close(); else open(); }
    function open() {
        visible = true;
        animActive = true;
        Notifs.hideAllPopups();               // they're all in the list here
        SysState.refreshWifi();
        if (!adguardSet.running) adguardGet.running = true;
        focusTimer.restart();
    }
    function close() {
        animActive = false;
        closeTimer.restart();
        closedSignal();
    }

    Timer { id: focusTimer; interval: 40; onTriggered: keys.forceActiveFocus() }
    Timer { id: closeTimer; interval: Atelier.durClose + 40; onTriggered: if (!root.animActive) root.visible = false }

    // ── AdGuard DNS (config/scripts/adguard-dns.sh → ~/.local/bin/adguard-dns) ──
    property string adguard: "off"          // on | family | off
    readonly property string adguardCli: Paths.bin("adguard-dns")
    Process {
        id: adguardGet
        command: [root.adguardCli, "status"]
        stdout: StdioCollector { onStreamFinished: { const t = text.trim(); if (t) root.adguard = t; } }
    }
    Process {
        id: adguardSet
        stdout: StdioCollector { onStreamFinished: { const t = text.trim(); if (t) root.adguard = t; } }
    }
    function setAdguard(mode) {
        if (adguardSet.running) return;
        root.adguard = mode;                  // optimistic; the script echoes the real state back
        adguardSet.command = [root.adguardCli, mode];
        adguardSet.running = true;
    }

    // ── Live data ────────────────────────────────────────────────────────────
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var source: Pipewire.defaultAudioSource
    // the output, when it is something you plugged in or paired; the built-in chip's name says nothing
    readonly property string outputName: {
        const n = root.sink ? (root.sink.nickname || root.sink.description || "") : "";
        return /ALC\d+|HD.?Audio|Analog/i.test(n) ? "" : n;
    }
    PwObjectTracker { objects: [root.sink, root.source].filter(o => o) }

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property var btConnected: Bluetooth.devices.values.filter(d => d.connected)

    readonly property var battery: UPower.displayDevice
    readonly property bool hasBattery: !!(battery && battery.isLaptopBattery)
    readonly property real batPct: battery ? battery.percentage : 0
    readonly property bool charging: !!(battery && battery.state === UPowerDeviceState.Charging)

    property date now: new Date()
    readonly property string greeting: {
        const h = now.getHours();
        return h >= 5 && h < 12 ? "Good morning" : h < 17 && h >= 12 ? "Good afternoon" : h >= 17 && h < 22 ? "Good evening" : "Good night";
    }
    Timer { interval: 1000; running: root.visible; repeat: true; triggeredOnStart: true; onTriggered: root.now = new Date() }

    // ── The switches, once: every layout draws these ──────────────────────
    // Only things that are on or off; anything that opens or runs is an action (allShortcuts).
    // id · group · icon · label · short (one word) · sub (status) · on · warn (on but broken) · details
    readonly property bool micMuted: !root.source || !root.source.audio || root.source.audio.muted
    readonly property var toggles: [
        { id: "wifi", group: "Connections", icon: SysState.wifiIcon, label: "Wi-Fi", short: "Wi-Fi",
          sub: !SysState.wifiEnabled ? "Off" : (SysState.ssid || "Not connected"), on: SysState.wifiEnabled, warn: false, details: "wifi" },
        { id: "bluetooth", group: "Connections", icon: root.adapter && root.adapter.enabled ? "󰂯" : "󰂲", label: "Bluetooth", short: "Bluetooth",
          sub: !(root.adapter && root.adapter.enabled) ? "Off" : root.btConnected.length === 1 ? root.btConnected[0].name
             : root.btConnected.length > 1 ? root.btConnected.length + " devices" : "On",
          on: !!(root.adapter && root.adapter.enabled), warn: false, details: "bluetooth" },
        { id: "adguard", group: "Connections", icon: root.adguard !== "off" ? "󰕥" : "󰒙", label: "AdGuard DNS", short: "AdGuard",
          sub: root.adguard === "family" ? "Blocking ads · family filter" : root.adguard === "on" ? "Blocking ads and trackers" : "Off",
          on: root.adguard !== "off", warn: false, details: "" },
        { id: "dnd", group: "Focus & display", icon: Notifs.dnd ? "󰂛" : "󰂚", label: "Do Not Disturb", short: "Silent",
          sub: Notifs.dnd ? "Notifications are silenced" : "Off", on: Notifs.dnd, warn: false, details: "" },
        { id: "night", group: "Focus & display", icon: NightLight.active ? "󰖔" : "󰖙", label: "Night light", short: "Night",
          sub: NightLight.status, on: NightLight.active, warn: false, details: "settings:displays" },
        { id: "awake", group: "Focus & display", icon: "󰅶", label: "Keep awake", short: "Awake",
          sub: Atelier.caffeine ? "The screen stays on" : "Off", on: Atelier.caffeine, warn: false, details: "" },
        { id: "dark", group: "Focus & display", icon: "\u{F050E}", label: "Dark theme", short: "Dark",
          sub: Atelier.themeName, on: !Atelier.isLight, warn: false, details: "theme" },
        { id: "airdrop", group: "Phone", icon: "\u{F0003}", label: "AirDrop", short: "AirDrop",
          sub: AirDrop.summary, on: AirDrop.enabled, warn: AirDrop.enabled && AirDrop.radioState === "error", details: "" },
        { id: "phonecam", group: "Phone", icon: "󰄜", label: "iPhone camera", short: "iPhone cam",
          sub: PhoneCam.summary, on: PhoneCam.running, warn: PhoneCam.state === "error", details: "camera" },
        // lit when it is doing something: muting. (It used to light up for a microphone that was simply on.)
        { id: "mic", group: "Phone", icon: root.micMuted ? "󰍭" : "󰍬", label: "Mute microphone", short: "Mute mic",
          sub: !root.source ? "No microphone" : root.micMuted ? "Apps can't hear you" : "The microphone is on",
          on: !!root.source && root.micMuted, warn: false, details: "sound" }
    ]
    readonly property var groups: ["Connections", "Focus & display", "Phone"]
    // static ids per group, so the list's rows aren't rebuilt each time a status changes
    readonly property var groupIds: ({ "Connections": ["wifi", "bluetooth", "adguard"],
        "Focus & display": ["dnd", "night", "dark", "awake"], "Phone": Settings.phone.webcam ? ["airdrop", "phonecam", "mic"] : ["airdrop", "mic"] })
    readonly property var _none: ({ icon: "", label: "", short: "", sub: "", on: false, warn: false, details: "" })
    function t(id) { return toggles.find(x => x.id === id) || _none; }
    function act(id) {
        switch (id) {
        case "wifi": SysState.setWifi(!SysState.wifiEnabled); break;
        case "bluetooth": if (root.adapter) root.adapter.enabled = !root.adapter.enabled; break;
        case "adguard": root.setAdguard(root.adguard !== "off" ? "off" : "on"); break;
        case "dnd": Notifs.dnd = !Notifs.dnd; break;
        case "night": NightLight.toggle(); break;
        case "awake": Atelier.caffeine = !Atelier.caffeine; break;
        case "dark": SysState.toggleTheme(); break;
        case "airdrop": AirDrop.toggle(); break;
        case "phonecam": PhoneCam.toggle(); break;
        case "mic": if (root.source && root.source.audio) root.source.audio.muted = !root.source.audio.muted; break;
        }
    }
    function details(id) {
        const d = t(id) ? t(id).details : "";
        if (d === "sound") root.requestOverlay("settings:sound");
        else if (d) root.requestOverlay(d);
    }
    readonly property var layouts: ["list", "tiles", "icons", "cards", "bento", "chips", "sections"]
    readonly property string layoutName: layouts.indexOf(Settings.controlCenter.layout) >= 0
        ? Settings.controlCenter.layout : "list"
    // Each layout restyles the whole drawer, not only the switches:
    //   header   full (big clock) | compact (one line)   — unless Settings picks one ("auto" = this)
    //   weather  full (with the forecast) | slim (now only)
    //   cards    card (bordered) | flat (no box, sits on the glass)
    //   mode     tiles | icons | chips | segment
    //   shortcuts squares | round | chips | rows
    readonly property var looks: ({
        list:     { header: "compact", weather: "slim", cards: "flat", mode: "segment", shortcuts: "rows" },
        tiles:    { header: "full",    weather: "full", cards: "card", mode: "tiles",   shortcuts: "squares" },
        icons:    { header: "compact", weather: "slim", cards: "card", mode: "icons",   shortcuts: "round" },
        cards:    { header: "full",    weather: "full", cards: "card", mode: "chips",   shortcuts: "chips" },
        bento:    { header: "full",    weather: "full", cards: "card", mode: "tiles",   shortcuts: "squares" },
        chips:    { header: "compact", weather: "slim", cards: "flat", mode: "chips",   shortcuts: "chips" },
        sections: { header: "full",    weather: "full", cards: "card", mode: "segment", shortcuts: "rows" }
    })
    readonly property var look: looks[layoutName] || looks.tiles
    readonly property bool compactHeader: Settings.controlCenter.header === "compact"
        || (Settings.controlCenter.header !== "full" && look.header === "compact")
    readonly property bool flatCards: look.cards === "flat"
    function runShortcut(s) {
        if (s.cmd) { Quickshell.execDetached(["sh", "-c", s.cmd]); root.close(); }
        else root.requestOverlay(s.id);
    }
    property string hint: ""                 // the hovered switch's status (icons / tiles)
    // "On" for tiles, icon buttons and chips: the shared tonal selection (Atelier.selected, an
    // opaque accent-tinted container a clear step off the surface, with 7:1 accent-tinted ink),
    // or its red twin while recording. A solid raw accent shouted on bright themes and went
    // chalky on pale ones; an alpha wash vanished on muted ones.
    function tone(red, hovered) { const f = red ? Atelier.redSelected : Atelier.selected; return hovered ? Qt.tint(f, Qt.alpha(toneInk(red), 0.06)) : f; }
    function toneInk(red) { return red ? Atelier.redSelectedInk : Atelier.selectedInk; }
    function toneEdge(red) { return Qt.alpha(red ? Atelier.red : Atelier.accent, 0.35); }

    // every shortcut the user can pick (Settings → Bar & panels → Control center)
    readonly property var allShortcuts: [
        { id: "screenshot", icon: "󰄀", label: "Screenshot" }, { id: "record",    icon: "󰑋", label: "Record" },
        { id: "wallpaper",  icon: "󰸉", label: "Wallpaper" },  { id: "theme",     icon: "󰏘", label: "Theme" },
        { id: "emoji",      icon: "󰞅", label: "Emoji" },      { id: "clipboard", icon: "󰅌", label: "Clipboard" },
        { id: "camera",     icon: "󰄀", label: "Camera" },     { id: "keyboard",  icon: "󰌌", label: "Keyboard" },
        { id: "keybinds",   icon: "󰧺", label: "Shortcuts" },  { id: "settings",  icon: "󰒓", label: "Settings" }
    ]
    readonly property var shortcuts: (Settings.controlCenter.shortcuts || []).map(id => allShortcuts.find(x => x.id === id)).filter(x => x).slice(0, 6).concat(Plugins.controlTiles)
    onVisibleChanged: IPhone.watch(visible)

    // ── Dismiss ──────────────────────────────────────────────────────────────
    Item {
        id: keys
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: root.close()
        MouseArea { anchors.fill: parent; onClicked: root.close() }
    }

    EdgeDrawer {
        id: drawer
        edge: "right"
        open: root.animActive
        bodyWidth: 420
        bodyHeight: Math.min(root.height - Atelier.insetTop - Atelier.insetBottom - 2 * Atelier.fillet - 24, 22 + head.implicitHeight + 8 + content.implicitHeight + 34)
        Behavior on bodyHeight { NumberAnimation { duration: Atelier.durMedium; easing.type: Easing.BezierSpline; easing.bezierCurve: Atelier.curveStandard } }

        // The header (greeting, clock, date, buttons) stays put; everything below it scrolls
        // when the panel is taller than the screen (the clock used to scroll away with it).
        ColumnLayout {
            id: head
            x: 22
            y: 22
            width: parent.width - 44
            spacing: 0

            // ── Header ──────────────────────────────────────────────────────
            // full: greeting + buttons · big clock beside date and a slim battery bar
            // compact: one line, time · date · battery · buttons
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 6
                readonly property bool compact: root.compactHeader

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    Text {
                        visible: !parent.parent.compact
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        text: root.greeting + (Atelier.userName ? ", " + Atelier.userName : "")
                        font.family: Atelier.fontUi
                        font.pixelSize: Atelier.fsBody
                        font.weight: Atelier.wLabel
                        color: Atelier.mauve
                        elide: Text.ElideRight
                    }
                    // compact: everything on this one line
                    Row {
                        visible: parent.parent.compact
                        Layout.fillWidth: true
                        spacing: Atelier.space2
                        Text { anchors.baseline: dateC.baseline; text: Atelier.hour12(root.now) + ":" + Qt.formatTime(root.now, "mm")
                            font.family: Atelier.font; font.pixelSize: 22; font.weight: Font.Bold; color: Atelier.text }
                        Text { anchors.baseline: dateC.baseline; visible: !Atelier.clock24; text: Atelier.ampm(root.now)
                            font.family: Atelier.font; font.pixelSize: Atelier.fsMd; color: Atelier.blue }
                        Text { id: dateC; anchors.verticalCenter: parent.verticalCenter; text: Qt.formatDate(root.now, "ddd d MMM")
                            font.family: Atelier.fontUi; font.pixelSize: Atelier.fsLg; color: Atelier.subtext }
                        Text { anchors.baseline: dateC.baseline; visible: root.hasBattery
                            text: (root.charging ? "󰂄 " : "") + Math.round(root.batPct * 100) + "%"
                            font.family: root.mono; font.pixelSize: Atelier.fsMd
                            color: root.batPct <= 0.15 && !root.charging ? Atelier.red : Atelier.subtext }
                    }
                    RoundBtn { root: _controlCenterP; icon: "󰒓"; size: 30; glyphSize: 14; tip: "Settings"; onClicked: root.requestOverlay("settings") }
                    RoundBtn { root: _controlCenterP; icon: "󰐥"; size: 30; glyphSize: 14; tip: "Power"; hoverTint: Atelier.red; onClicked: root.requestOverlay("power") }
                }

                // full: big clock | date + battery
                RowLayout {
                    visible: !parent.compact
                    Layout.fillWidth: true
                    spacing: 14
                    Row {
                        Layout.alignment: Qt.AlignVCenter
                        Text { text: Atelier.hour12(root.now); font.family: Atelier.font; font.pixelSize: 46; font.weight: Font.Bold; color: Atelier.text }
                        Text {   // the colon breathes once a second, in the accent colour
                            text: ":"
                            font.family: Atelier.font; font.pixelSize: 46; font.weight: Font.Bold
                            color: Atelier.accent
                            opacity: root.now.getSeconds() % 2 ? 0.45 : 1
                            Behavior on opacity { Anim { type: "slowEffects" } }
                        }
                        Text { text: Qt.formatTime(root.now, "mm"); font.family: Atelier.font; font.pixelSize: 46; font.weight: Font.Bold; color: Atelier.text }
                        Text {
                            visible: !Atelier.clock24
                            anchors.top: parent.top; anchors.topMargin: 10
                            leftPadding: 6
                            text: Atelier.ampm(root.now)
                            font.family: Atelier.font; font.pixelSize: Atelier.fsLg; font.weight: Font.Bold
                            color: Atelier.blue
                        }
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter
                        spacing: 3
                        Text { Layout.fillWidth: true; text: Qt.formatDate(root.now, "dddd"); elide: Text.ElideRight
                            font.family: Atelier.fontUi; font.pixelSize: Atelier.fsBody; font.weight: Atelier.wLabel; color: Atelier.text }
                        Text { Layout.fillWidth: true; text: Qt.formatDate(root.now, "d MMMM yyyy"); elide: Text.ElideRight
                            font.family: Atelier.fontUi; font.pixelSize: Atelier.fsLg; color: Atelier.subtext }
                        // battery: a slim bar + number
                        RowLayout {
                            id: battRow
                            visible: root.hasBattery
                            Layout.fillWidth: true
                            Layout.topMargin: 3
                            spacing: 6
                            readonly property color hue: root.batPct <= 0.15 && !root.charging ? Atelier.red
                                : root.charging ? Atelier.green : root.batPct <= 0.3 ? Atelier.yellow : Atelier.green
                            Rectangle {
                                Layout.fillWidth: true
                                implicitHeight: 5; radius: 2.5
                                color: Atelier.containerHigh
                                Rectangle {
                                    width: parent.width * Math.max(0.04, root.batPct); height: parent.height; radius: 2.5
                                    gradient: Gradient {
                                        orientation: Gradient.Horizontal
                                        GradientStop { position: 0; color: Qt.alpha(battRow.hue, 0.55) }
                                        GradientStop { position: 1; color: battRow.hue }
                                    }
                                }
                            }
                            Text { text: (root.charging ? "󰂄  " : "") + Math.round(root.batPct * 100) + "%"
                                font.family: root.mono; font.pixelSize: Atelier.fsMd; color: Atelier.subtext }
                        }
                    }
                }
            }
        }
        // a hairline under the header once the list has scrolled under it
        Rectangle {
            anchors.left: parent.left; anchors.right: parent.right
            anchors.leftMargin: 22; anchors.rightMargin: 22
            y: scroller.y - 1
            height: 1
            color: Atelier.outline
            opacity: scroller.contentY > 2 ? 1 : 0
            Behavior on opacity { Anim { type: "effects" } }
        }

        Flickable {
            id: scroller
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.top: head.bottom
            anchors.topMargin: Atelier.space2
            contentWidth: width
            contentHeight: content.implicitHeight + 34
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            interactive: contentHeight > height
            SmoothWheel { flickable: scroller }

        ColumnLayout {
            id: content
            x: 22
            y: 12
            width: scroller.width - 44
            spacing: 20

            // ── Recording: only while it runs ─────────────────────────────────
            ActionSurface {
                id: recRow
                visible: Recorder.recording
                accessibleLabel: "Stop recording"
                onActivated: Recorder.stop()
                Layout.fillWidth: true
                implicitHeight: 44
                radius: Atelier.radiusMd
                color: Atelier.redSelected
                border.width: 1; border.color: root.toneEdge(true)
                StateLayer { mouseArea: recMa }
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Atelier.space3; anchors.rightMargin: Atelier.space3
                    spacing: 10
                    Text { text: "󰑋"; font.family: Atelier.font; font.pixelSize: Atelier.iconMd; color: Atelier.redSelectedInk }
                    Text { Layout.fillWidth: true; text: "Recording · " + Recorder.elapsedText
                        font.family: Atelier.fontUi; font.pixelSize: Atelier.fsBody; font.weight: Atelier.wLabel; color: Atelier.redSelectedInk }
                    Text { text: "Stop"; font.family: Atelier.fontUi; font.pixelSize: Atelier.fsBody; font.weight: Atelier.wStrong; color: Atelier.redSelectedInk }
                }
                MouseArea { id: recMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: recRow.activated() }
            }

            // ── Updates: shown while there are any; Update opens them in the terminal ──
            Rectangle {
                visible: Settings.updates.check && Updates.count > 0
                Layout.fillWidth: true
                implicitHeight: 54
                radius: Atelier.radiusMd
                color: root.flatCards ? "transparent" : Atelier.container
                StateLayer { mouseArea: upMa }
                border.width: root.flatCards ? 0 : 1
                border.color: Atelier.outline
                Behavior on color { CAnim {} }
                MouseArea { id: upMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: { Updates.run(); root.close(); } }
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 10
                    spacing: 10
                    Rectangle {
                        implicitWidth: 34; implicitHeight: 34; radius: Atelier.radiusLg
                        color: Qt.alpha(Atelier.teal, 0.14)
                        Text { anchors.centerIn: parent; text: "󰚰"; font.family: Atelier.font; font.pixelSize: Atelier.iconMd; color: Atelier.teal }
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        spacing: 1
                        Text { Layout.fillWidth: true; elide: Text.ElideRight
                            text: Updates.count + (Updates.count === 1 ? " update" : " updates") + " available"
                            font.family: Atelier.fontUi; font.pixelSize: Atelier.fsBody; font.weight: Atelier.wLabel; color: Atelier.text }
                        Text { Layout.fillWidth: true; elide: Text.ElideRight
                            text: (Updates.aur.length > 0 ? Updates.repo.length + " system · " + Updates.aur.length + " AUR" : "System packages")
                                  + (Updates.checkedAt > 0 ? " · " + Notifs.ago(Updates.checkedAt) : "")
                            font.family: Atelier.fontUi; font.pixelSize: Atelier.fsMd; color: Atelier.subtext }
                    }
                    Rectangle {
                        implicitWidth: upTxt.implicitWidth + 20; implicitHeight: 28; radius: Atelier.radiusMd
                        color: upMa.containsMouse ? Qt.tint(Atelier.primary, Qt.alpha(Atelier.primaryInk, 0.08)) : Atelier.primary
                        Text { id: upTxt; anchors.centerIn: parent; text: "Update"
                            font.family: Atelier.fontUi; font.pixelSize: Atelier.fsLg; font.weight: Atelier.wStrong; color: Atelier.primaryInk }
                    }
                }
            }

            // ── Plugged-in drives: open in the file manager, eject ──────────────
            Repeater {
                model: Drives.drives
                Rectangle {
                    id: drv
                    required property var modelData
                    Layout.fillWidth: true
                    implicitHeight: 54
                    radius: Atelier.radiusMd
                    color: root.flatCards ? "transparent" : Atelier.container
                    StateLayer { mouseArea: drvMa }
                    border.width: root.flatCards ? 0 : 1
                    border.color: Atelier.outline
                    Behavior on color { CAnim {} }
                    MouseArea { id: drvMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: { Drives.open(drv.modelData); root.close(); } }
                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        spacing: 10
                        Rectangle {
                            implicitWidth: 34; implicitHeight: 34; radius: Atelier.radiusLg
                            color: Qt.alpha(Atelier.sapphire, 0.14)
                            Text { anchors.centerIn: parent; text: "󱊞"; font.family: Atelier.font; font.pixelSize: Atelier.iconMd; color: Atelier.sapphire }
                        }
                        ColumnLayout {
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            spacing: 1
                            Text { Layout.fillWidth: true; elide: Text.ElideRight; text: drv.modelData.label
                                font.family: Atelier.fontUi; font.pixelSize: Atelier.fsBody; font.weight: Atelier.wLabel; color: Atelier.text }
                            Text { Layout.fillWidth: true; elide: Text.ElideRight
                                text: drv.modelData.size + " · " + (drv.modelData.mount ? drv.modelData.mount : "Not opened yet")
                                font.family: Atelier.fontUi; font.pixelSize: Atelier.fsMd; color: Atelier.subtext }
                        }
                        // eject
                        Rectangle {
                            implicitWidth: 30; implicitHeight: 30; radius: Atelier.radiusLg
                            color: ejMa.containsMouse ? Qt.alpha(Atelier.sapphire, 0.18) : "transparent"
                            Behavior on color { CAnim {} }
                            Text { anchors.centerIn: parent; text: "󰇪"; font.family: Atelier.font; font.pixelSize: Atelier.fsXl
                                color: ejMa.containsMouse ? Atelier.sapphire : Atelier.subtext }
                            MouseArea { id: ejMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: Drives.eject(drv.modelData) }
                        }
                    }
                }
            }

            // ── Switches, in the chosen layout ────────────────────────────────
            Loader {
                Layout.fillWidth: true
                sourceComponent: root.layoutName === "tiles" ? tilesLayout
                               : root.layoutName === "icons" ? iconsLayout
                               : root.layoutName === "cards" ? cardsLayout
                               : root.layoutName === "bento" ? bentoLayout
                               : root.layoutName === "chips" ? chipsLayout
                               : root.layoutName === "sections" ? sectionsLayout : listLayout
            }
            // status of the hovered switch (tiles / icons: their labels are one word)
            Text {
                visible: ["tiles", "icons", "bento", "chips", "sections"].indexOf(root.layoutName) >= 0
                Layout.fillWidth: true
                // takes no space: it draws into the normal gap under the switches, so the gap above
                // "Mode" matches every other section instead of being twice as tall
                Layout.preferredHeight: 0
                Layout.topMargin: -17
                Layout.leftMargin: 4
                text: root.hint
                opacity: root.hint !== "" ? 1 : 0
                Behavior on opacity { Anim { type: "effects" } }
                elide: Text.ElideRight
                font.family: Atelier.fontUi; font.pixelSize: Atelier.fsMd; color: Atelier.subtext
            }

            // ── Brightness and volume ─────────────────────────────────────────
            ColumnLayout {
                Layout.fillWidth: true
                Layout.topMargin: ["tiles", "icons", "bento", "chips", "sections"].indexOf(root.layoutName) >= 0 ? -18 : 0   // the hint line above adds a gap
                spacing: Atelier.space2
                LevelSlider {
                    Layout.fillWidth: true
                    label: "Brightness"
                    icon: SysState.brightness > 0.66 ? "󰃠" : SysState.brightness > 0.33 ? "󰃟" : "󰃞"
                    value: SysState.brightness
                    more: "Display settings"
                    onMoved: (v) => SysState.setBrightness(v)
                    onMoreClicked: root.requestOverlay("settings:displays")
                }
                LevelSlider {
                    Layout.fillWidth: true
                    visible: !!(root.sink && root.sink.audio)
                    readonly property var audio: root.sink ? root.sink.audio : null
                    label: "Volume"
                    note: root.outputName
                    value: audio ? audio.volume : 0
                    dimmed: !!audio && audio.muted
                    icon: dimmed || value === 0 ? "󰝟" : value > 0.66 ? "󰕾" : value > 0.33 ? "󰖀" : "󰕿"
                    iconActs: true
                    more: "Sound settings"
                    onMoved: (v) => { if (audio) { audio.muted = false; audio.volume = v; } }
                    onIconClicked: if (audio) audio.muted = !audio.muted
                    onMoreClicked: root.requestOverlay("settings:sound")
                }
            }

            // ── Mode: a segmented control with a sliding highlight ──────────────
            ColumnLayout {
                Layout.fillWidth: true
                spacing: Atelier.space2
                RowLayout {
                    Layout.fillWidth: true
                    SectionLabel { root: _controlCenterP; text: "Mode" }
                    Text {
                        Layout.fillWidth: true
                        text: "· " + Perf.infoOf(Perf.mode).blurb.toLowerCase()
                        font.family: Atelier.fontUi; font.pixelSize: Atelier.fsMd; color: Atelier.subtext
                        elide: Text.ElideRight
                    }
                    Text {
                        text: "Customise"
                        font.family: Atelier.fontUi; font.pixelSize: Atelier.fsMd; font.weight: Atelier.wLabel
                        color: cuMa.containsMouse ? Atelier.text : Atelier.subtext
                        Behavior on color { CAnim {} }
                        MouseArea { id: cuMa; anchors.fill: parent; anchors.margins: -6; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: root.requestOverlay("settings:modes") }
                    }
                }
                // one tile per mode: glyph over a short name, the active one tinted in its own colour
                // the picker follows the layout's look: tiles | icons | chips | segment
                // segment: one bordered track holding the options; the other looks have no track
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: seg.height + 2 * seg.y
                    radius: Atelier.radiusMd
                    color: seg.kind === "segment" ? Atelier.container : "transparent"
                    border.width: seg.kind === "segment" ? 1 : 0
                    border.color: Atelier.outline
                    Row {
                        id: seg
                        readonly property string kind: root.look.mode
                        x: kind === "segment" ? 3 : 0
                        y: kind === "segment" ? 3 : 0
                        width: parent.width - 2 * x
                        spacing: kind === "segment" ? 2 : 6
                        readonly property real cell: (width - spacing * (Perf.info.length - 1)) / Perf.info.length
                        Repeater {
                            model: Perf.info
                            Rectangle {
                                id: tile
                                required property var modelData
                                readonly property bool on: Perf.mode === modelData.id
                                width: seg.cell
                                height: seg.kind === "tiles" ? 60 : seg.kind === "icons" ? 42 : seg.kind === "chips" ? 34 : 30
                                radius: seg.kind === "segment" ? Math.max(2, Atelier.radiusMd - 3) : Atelier.radiusMd
                                // the same "on" look as every other tile (accent tone), not the mode's own colour
                                color: on ? root.tone(false, tileMa.containsMouse) : seg.kind === "segment" ? "transparent" : Atelier.container
                                StateLayer { mouseArea: tileMa }
                                border.width: seg.kind === "segment" ? 0 : 1
                                border.color: on ? root.toneEdge(false) : Atelier.outline
                                scale: Atelier.zoom(tileMa.pressed ? 0.95 : 1)
                                Behavior on color { CAnim {} }
                                Behavior on scale { Anim { type: "fastSpatial" } }
                                // tiles: glyph over the name · icons: the glyph only · chips: glyph + name in a line ·
                                // segment: the name only
                                Row {
                                    visible: seg.kind === "chips" || seg.kind === "segment"
                                    anchors.centerIn: parent
                                    spacing: 6
                                    Text { visible: seg.kind === "chips"; anchors.verticalCenter: parent.verticalCenter; text: tile.modelData.icon
                                           font.family: Atelier.font; font.pixelSize: Atelier.iconSm; color: tile.on ? root.toneInk(false) : Atelier.subtext }
                                    Text { anchors.verticalCenter: parent.verticalCenter; text: tile.modelData.short
                                           font.family: Atelier.fontUi; font.pixelSize: Atelier.fsMd; font.weight: tile.on ? Atelier.wStrong : Atelier.wLabel
                                           color: tile.on ? root.toneInk(false) : Atelier.subtext }
                                }
                                Text {
                                    visible: seg.kind === "icons"
                                    anchors.centerIn: parent
                                    text: tile.modelData.icon
                                    font.family: Atelier.font; font.pixelSize: Atelier.iconMd
                                    color: tile.on ? root.toneInk(false) : Atelier.subtext
                                }
                                Column {
                                    visible: seg.kind === "tiles"
                                    anchors.centerIn: parent
                                    spacing: 3
                                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: tile.modelData.icon
                                        font.family: Atelier.font; font.pixelSize: Atelier.iconMd
                                        color: tile.on ? root.toneInk(false) : Atelier.subtext
                                        Behavior on color { CAnim {} } }
                                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: tile.modelData.short
                                        font.family: Atelier.fontUi; font.pixelSize: Atelier.fsMd
                                        font.weight: tile.on ? Atelier.wStrong : Atelier.wLabel
                                        color: tile.on ? root.toneInk(false) : Atelier.subtext }
                                }
                                MouseArea { id: tileMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: Perf.set(tile.modelData.id)
                                    // icons show no name: say it in the status line
                                    onContainsMouseChanged: if (seg.kind === "icons") root.hint = containsMouse ? tile.modelData.short + " mode" : "" }
                            }
                        }
                    }
                }
            }

            // ── Actions: things that open or run, picked in Settings (up to six). No box around them, so
            // they never read as switches ──
            // squares: icon box over a word · round: icon only · chips / rows: below
            SectionLabel { root: _controlCenterP; visible: root.shortcuts.length > 0; text: "Actions"; Layout.bottomMargin: -12 }
            Row {
                id: shortcutRow
                visible: root.shortcuts.length > 0 && (root.look.shortcuts === "squares" || root.look.shortcuts === "round")
                Layout.fillWidth: true
                Repeater {
                    model: root.shortcuts
                    Item {
                        required property var modelData
                        width: shortcutRow.width / Math.max(4, root.shortcuts.length)
                        height: root.look.shortcuts === "round" ? 44 : 62
                        Rectangle {
                            id: scBtn
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: 42; height: 42
                            radius: root.look.shortcuts === "round" ? Math.min(21, Atelier.radiusLg) : Atelier.radiusMd
                            color: "transparent"
                            StateLayer { mouseArea: scMa }
                            scale: Atelier.zoom(scMa.pressed ? 0.92 : 1)
                            Behavior on scale { Anim { type: "fastSpatial" } }
                            Behavior on color { CAnim {} }
                            Text {
                                anchors.centerIn: parent
                                text: modelData.icon
                                font.family: Atelier.font
                                font.pixelSize: Atelier.iconMd
                                color: scMa.containsMouse ? Atelier.text : Atelier.subtext
                                Behavior on color { CAnim {} }
                            }
                        }
                        Text {
                            visible: root.look.shortcuts === "squares"
                            anchors.horizontalCenter: parent.horizontalCenter
                            anchors.top: scBtn.bottom; anchors.topMargin: 5
                            text: modelData.label
                            font.family: Atelier.fontUi
                            font.pixelSize: Atelier.fsSm
                            color: Atelier.subtext
                        }
                        MouseArea { id: scMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: root.runShortcut(modelData)
                            onContainsMouseChanged: if (root.look.shortcuts === "round") root.hint = containsMouse ? modelData.label : "" }
                    }
                }
            }
            // chips (icon + word, wrapping) and rows (two columns of icon + name)
            GridLayout {
                visible: root.shortcuts.length > 0 && (root.look.shortcuts === "chips" || root.look.shortcuts === "rows")
                Layout.fillWidth: true
                columns: root.look.shortcuts === "rows" ? 2 : Math.min(root.shortcuts.length, 3)
                rowSpacing: Atelier.space2
                columnSpacing: Atelier.space2
                Repeater {
                    model: root.shortcuts
                    Rectangle {
                        id: scItem
                        required property var modelData
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        implicitHeight: root.look.shortcuts === "rows" ? 38 : 32
                        radius: Atelier.radiusSm
                        color: scItemMa.containsMouse ? Atelier.containerHigh : root.flatCards ? "transparent" : Atelier.container
                        border.width: root.flatCards ? 0 : 1
                        border.color: Atelier.outline
                        Behavior on color { CAnim {} }
                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: Atelier.space3; anchors.rightMargin: Atelier.space3
                            spacing: Atelier.space2
                            Text { text: scItem.modelData.icon; font.family: Atelier.font; font.pixelSize: Atelier.iconSm
                                   color: scItemMa.containsMouse ? Atelier.text : Atelier.subtext }
                            Text { Layout.fillWidth: true; text: scItem.modelData.label; elide: Text.ElideRight
                                   font.family: Atelier.fontUi; font.pixelSize: Atelier.fsLg; color: Atelier.text }
                        }
                        MouseArea { id: scItemMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: root.runShortcut(scItem.modelData) }
                    }
                }
            }

            // ── Weather: now, feels like, humidity, wind, and the next two days (click refreshes) ──
            Rectangle {
                id: wxCard
                visible: Weather.ok
                Layout.fillWidth: true
                implicitHeight: wxCol.implicitHeight + 24
                radius: Atelier.radiusMd
                color: root.flatCards ? "transparent" : Atelier.container
                StateLayer { mouseArea: wxMa }
                border.width: root.flatCards ? 0 : 1
                border.color: Atelier.outline
                Behavior on color { CAnim {} }
                readonly property var w: Weather.w
                MouseArea { id: wxMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Weather.refresh() }
                ColumnLayout {
                    id: wxCol
                    anchors.fill: parent
                    anchors.margins: Atelier.space3
                    spacing: 10
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Atelier.space3
                        Text { text: Weather.glyph(wxCard.w.code || 0); font.family: Atelier.font; font.pixelSize: 34; color: Atelier.sapphire }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0
                            Row {
                                spacing: 2
                                Text { text: wxCard.w.temp || ""; font.family: Atelier.font; font.pixelSize: 26; font.weight: Font.Bold; color: Atelier.text }
                                Text { text: wxCard.w.unit || ""; topPadding: 5; font.family: Atelier.font; font.pixelSize: Atelier.fsLg; color: Atelier.subtext }
                            }
                            Text { Layout.fillWidth: true; elide: Text.ElideRight; text: (wxCard.w.desc || "") + (wxCard.w.place ? "  ·  " + wxCard.w.place : "")
                                   font.family: Atelier.fontUi; font.pixelSize: Atelier.fsLg; color: Atelier.subtext }
                        }
                        ColumnLayout {
                            spacing: 2
                            Text { Layout.alignment: Qt.AlignRight; text: "Feels " + (wxCard.w.feels || "") + "°"; font.family: Atelier.fontUi; font.pixelSize: Atelier.fsMd; color: Atelier.subtext1 }
                            Text { Layout.alignment: Qt.AlignRight; text: "󰖎 " + (wxCard.w.humidity || "") + "%"; font.family: Atelier.font; font.pixelSize: Atelier.fsMd; color: Atelier.sapphire }
                            Text { Layout.alignment: Qt.AlignRight; text: "󰖝 " + (wxCard.w.wind || "") + " " + (wxCard.w.windUnit || ""); font.family: Atelier.font; font.pixelSize: Atelier.fsMd; color: Atelier.teal }
                        }
                    }
                    RowLayout {
                        visible: root.look.weather === "full"      // slim: now only, no forecast
                        Layout.fillWidth: true
                        spacing: Atelier.space2
                        Repeater {
                            model: (wxCard.w.days || []).slice(0, 3)
                            Rectangle {
                                required property var modelData
                                required property int index
                                Layout.fillWidth: true
                                Layout.preferredWidth: 1
                                implicitHeight: 46
                                radius: Atelier.radiusMd
                                color: Atelier.containerHigh
                                Row {
                                    anchors.centerIn: parent
                                    spacing: Atelier.space2
                                    Text { anchors.verticalCenter: parent.verticalCenter; text: Weather.glyph(modelData.code); font.family: Atelier.font; font.pixelSize: Atelier.iconMd; color: Atelier.sapphire }
                                    Column {
                                        anchors.verticalCenter: parent.verticalCenter
                                        Text { text: index === 0 ? "Today" : Qt.formatDate(new Date(modelData.date + "T12:00:00"), "ddd"); font.family: Atelier.fontUi; font.pixelSize: Atelier.fsSm; color: Atelier.subtext }
                                        Text { text: modelData.max + "° / " + modelData.min + "°"; font.family: Atelier.font; font.pixelSize: Atelier.fsMd; color: Atelier.text }
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // ── iPhone (Tether): name, status, battery; click opens Tether ──────────
            Rectangle {
                visible: IPhone.paired && IPhone.connected      // "Not nearby" is not worth a row
                Layout.fillWidth: true
                implicitHeight: 54
                radius: Atelier.radiusMd
                color: root.flatCards ? "transparent" : Atelier.container
                StateLayer { mouseArea: phMa }
                border.width: root.flatCards ? 0 : 1
                border.color: Atelier.outline
                Behavior on color { CAnim {} }
                readonly property real pct: IPhone.battery
                readonly property color hue: pct < 0 ? Atelier.subtext : pct <= 0.2 ? Atelier.red : pct <= 0.4 ? Atelier.yellow : Atelier.green
                MouseArea { id: phMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { IPhone.openApp(); root.close(); } }
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 14
                    spacing: 10
                    Rectangle {
                        implicitWidth: 34; implicitHeight: 34; radius: Atelier.radiusLg
                        color: IPhone.connected ? Qt.alpha(Atelier.accent, 0.14) : Atelier.containerHigh
                        Text { anchors.centerIn: parent; text: "󰄜"; font.family: Atelier.font; font.pixelSize: Atelier.iconMd
                            color: IPhone.connected ? Atelier.accent : Atelier.subtext }
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        spacing: 1
                        Text { Layout.fillWidth: true; text: IPhone.name; elide: Text.ElideRight
                            font.family: Atelier.fontUi; font.pixelSize: Atelier.fsBody; font.weight: Atelier.wLabel; color: Atelier.text }
                        Text { Layout.fillWidth: true; text: IPhone.status; elide: Text.ElideRight
                            font.family: Atelier.fontUi; font.pixelSize: Atelier.fsMd; color: Atelier.subtext }
                    }
                    // battery: slim bar + number (only while it's known)
                    ColumnLayout {
                        visible: parent.parent.pct >= 0
                        spacing: Atelier.space1
                        Text {
                            Layout.alignment: Qt.AlignRight
                            text: Math.round(parent.parent.parent.pct * 100) + "%"
                            font.family: root.mono; font.pixelSize: Atelier.fsLg; font.bold: true
                            color: parent.parent.parent.pct <= 0.2 ? Atelier.red : Atelier.text
                            Behavior on color { CAnim {} }
                        }
                        Rectangle {
                            implicitWidth: 44; implicitHeight: 5; radius: 2.5
                            color: Atelier.containerHigh
                            Rectangle {
                                width: parent.width * Math.max(0.05, parent.parent.parent.parent.pct); height: parent.height; radius: 2.5
                                color: parent.parent.parent.parent.hue
                            }
                        }
                    }
                }
            }

            // ── Notifications: just a summary row; the list is its own drawer (left edge) ──
            RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: 2
                spacing: Atelier.space2
                SectionLabel { root: _controlCenterP; text: "Notifications" }
                Rectangle {
                    visible: Notifs.count > 0
                    implicitWidth: ncText.implicitWidth + 12; implicitHeight: 18; radius: 9
                    color: Qt.alpha(Atelier.accent, 0.14)
                    Text { id: ncText; anchors.centerIn: parent; text: Notifs.count; font.family: root.mono; font.pixelSize: Atelier.fsSm; color: Atelier.accent }
                }
                Text {
                    Layout.fillWidth: true
                    text: Notifs.dnd ? "Do Not Disturb" : (Notifs.count === 0 ? "All caught up" : "")
                    font.family: Atelier.fontUi; font.pixelSize: Atelier.fsLg; color: Atelier.subtext
                    elide: Text.ElideRight
                }
                Text {
                    text: "Open"
                    font.family: Atelier.fontUi; font.pixelSize: Atelier.fsLg; font.weight: Atelier.wLabel
                    color: openNMa.containsMouse ? Atelier.text : Atelier.subtext
                    Behavior on color { CAnim {} }
                    MouseArea { id: openNMa; anchors.fill: parent; anchors.margins: -6; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: root.requestOverlay("notifications") }
                }
            }

        }
        }
    }

    // ── Pieces ──────────────────────────────────────────────────────────────
    readonly property string mono: Atelier.font

    // ═══ Layout: TILES — wide Wi-Fi/Bluetooth tiles + a 4-across grid of the rest ═══
    Component { id: tilesLayout; TilesLayout { root: _controlCenterP } }

    // ═══ Layout: LIST — grouped rows with pill switches (the quiet default) ═══
    Component { id: listLayout; ListLayout { root: _controlCenterP } }

    // ═══ Layout: ICONS — slim Wi-Fi/Bluetooth chips + round buttons, labels on hover ═══
    Component { id: iconsLayout; IconsLayout { root: _controlCenterP } }

    // ═══ Layout: CARDS — a connections card on the left, a column of chips on the right ═══
    Component { id: cardsLayout; CardsLayout { root: _controlCenterP } }

    // ═══ Layout: BENTO — a big Wi-Fi tile, mixed sizes around it ═══
    Component { id: bentoLayout; BentoLayout { root: _controlCenterP } }

    // ═══ Layout: CHIPS — small icon + word chips that wrap: the most compact ═══
    Component { id: chipsLayout; ChipsLayout { root: _controlCenterP } }

    // ═══ Layout: SECTIONS — square tiles grouped under their category ═══
    Component { id: sectionsLayout; SectionsLayout { root: _controlCenterP } }
}
