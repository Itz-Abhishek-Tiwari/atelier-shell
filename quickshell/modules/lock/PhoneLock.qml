import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import Quickshell.Services.Mpris
import Quickshell.Services.UPower
import qs.components
import qs.config
import qs.services
import "phone"

// The Cupertino lock screen (iOS: date over a huge clock, glass gauges, a notification pile, corner
// buttons), and the host for lock faces that plugins bring (docs/guide/plugins.md).
// An echo of the layout and type, not a copy: no logos or brand fonts, your wallpaper.
// Made for a laptop: a keyboard login (avatar, name, password field, Caps Lock warning)
// instead of a phone passcode pad, Wi-Fi and battery top right, and on a wide screen the
// notifications sit in a column on the right instead of under the clock.
//
// Same contract as LockContent.qml: PAM lives in LockScreen.qml (lockRoot); this file only
// shows state, fills lockRoot.buffer and calls submit(). Every size scales with the height
// (u), so Settings can show a live miniature (thumb: true with a stub lockRoot, no input).
Item {
    id: p

    // reached by the files in phone/
    readonly property var frostSource: frostSrc
    // handed to the face files (a name of its own: `p: p` would bind their p to itself)
    readonly property var _phoneLockP: p
    readonly property var coverGlow: coverFx
    readonly property var wallImage: wall
    required property var lockRoot
    property string variant: "cupertino"
    property var screen: null
    property bool isPreview: false
    property bool thumb: false

    // one unit = a thousandth of the height, times the Size setting (Settings → the style's options)
    readonly property real u: height / 1000 * Math.max(0.5, Math.min(1.1, Settings.lockStyle.size || 0.72))
    readonly property bool auth: !thumb && lockRoot.authMode
    readonly property bool leaving: !thumb && lockRoot.unlocking
    readonly property string display: "Inter Display"
    readonly property real ts: u * 1.3          // multiply the shell's type tokens (Atelier.fsMd …) by this
    readonly property var pluginEntry: (Plugins.lockStyles.find(x => x.id === variant) || {}).entry || null
    readonly property string pluginFile: Plugins.lockFile(variant)      // a user plugin's Face.qml (docs/guide/plugins.md)
    readonly property bool owns: pluginFile !== ""                      // it draws the whole screen: no shared dark overlay or status icons

    focus: !thumb
    Component.onCompleted: if (!thumb) forceActiveFocus()

    property date now: new Date()
    Timer {
        interval: p.thumb ? 30000 : 1000
        repeat: true
        triggeredOnStart: true
        running: p.thumb ? p.visible : p.lockRoot.active
        onTriggered: p.now = new Date()
    }

    // ── Data ────────────────────────────────────────────────────────────────
    readonly property string hh: Atelier.lockHour(now)                 // 12 or 24 h (Settings → Lock screen → Clock)
    readonly property string ampm: Atelier.lockAmpm(now)               // "" in 24-hour mode
    readonly property string h1: hh.replace(/^0(?=\d)/, "")          // no leading zero
    readonly property string mm: Qt.formatTime(now, "mm")
    readonly property var battery: UPower.displayDevice
    readonly property bool hasBattery: !!(battery && battery.isLaptopBattery)
    readonly property int batPct: battery ? Math.round(battery.percentage * 100) : 0
    readonly property bool charging: !!(battery && battery.state === UPowerDeviceState.Charging)
    readonly property var notifs: Settings.notifications.lockShowCount ? Notifs.list : []
    readonly property var player: { const ps = Mpris.players.values; return ps.find(x => x.isPlaying) || null; }
    readonly property string weather: lockRoot.weather || ""
    readonly property string temp: (weather.match(/[+-]?\d+°[CF]?/) || [""])[0].replace("+", "")
    readonly property string condition: weather.replace(/[+-]?\d+°[CF]?/, "").trim()
    readonly property bool wide: width / Math.max(1, height) > 1.3
    // the right-hand column (notifications, now playing) on a wide screen
    readonly property real sideW: Math.min(0.28 * width, 540 * u)
    readonly property string countText: notifs.length + (notifs.length === 1 ? " notification" : " notifications")

    // ── Input: typing always goes to the password (as in LockContent.qml) ──
    Keys.onPressed: (e) => {
        const r = p.lockRoot;
        if (p.thumb || r.unlocking) return;
        if (e.key === Qt.Key_Print) {
            if (r.screenshot) r.screenshot(p.screen ? p.screen.name : "");
            e.accepted = true;
            return;
        }
        if (e.key === Qt.Key_Escape) {
            if (r.buffer.length > 0 || r.message) { r.buffer = ""; r.message = ""; }
            else if (p.isPreview && !r.authMode) r.previewing = false;
            r.authMode = false;
        } else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) {
            r.authMode = true;
            r.submit();
        } else if (e.key === Qt.Key_Backspace) {
            r.authMode = true;
            r.buffer = (e.modifiers & Qt.ControlModifier) ? "" : r.buffer.slice(0, -1);
        } else if (e.text && e.text.length === 1 && e.text.charCodeAt(0) >= 32 && !r.checking) {
            r.authMode = true;
            r.buffer += e.text;
            r.message = "";
        }
        e.accepted = true;
    }
    MouseArea {
        anchors.fill: parent
        enabled: !p.thumb
        onClicked: { p.lockRoot.authMode = true; p.forceActiveFocus(); }
    }
    // Caps Lock from the keyboard LEDs (Qt key events don't carry it), only while typing
    property bool capsOn: false
    Process {
        id: capsProc
        command: ["sh", "-c", "cat /sys/class/leds/*::capslock/brightness 2>/dev/null | sort -r | head -n1"]
        stdout: StdioCollector { onStreamFinished: p.capsOn = parseInt(text.trim()) > 0 }
    }
    Timer { interval: 700; repeat: true; triggeredOnStart: true; running: p.auth && p.lockRoot.active; onTriggered: capsProc.running = true }

    // ── Background: the wallpaper; blurred and dimmed under the password view ──
    Image {
        id: wall
        anchors.fill: parent
        source: Wallpaper.current ? "file://" + Wallpaper.current : ""
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        sourceSize.width: p.thumb ? 480 : p.width
        sourceSize.height: p.thumb ? 270 : p.height
        visible: false
    }
    MultiEffect {
        anchors.fill: parent
        source: wall
        autoPaddingEnabled: false
        blurEnabled: !p.thumb
        blurMax: 64
        blur: p.auth && !p.owns ? 0.9 : 0
        scale: p.leaving ? 1.08 : 1
        Behavior on blur { NumberAnimation { duration: Atelier.ms(320); easing.type: Easing.BezierSpline; easing.bezierCurve: Atelier.m3.emphasizedDecel } }
        Behavior on scale { Anim { type: "spatial" } }
    }
    // While a song plays, its cover (blurred into colour) crossfades in over the wallpaper.
    // Decoded tiny and blurred once per track: no per-frame cost. Not in style thumbnails.
    Image {
        id: coverBg
        anchors.fill: parent
        visible: false
        source: Settings.lock.coverGlow && !p.thumb && p.player && p.player.isPlaying ? (p.player.trackArtUrl || "") : ""
        sourceSize: Qt.size(64, 64)
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
    }
    MultiEffect {
        id: coverFx
        anchors.fill: parent
        source: coverBg
        autoPaddingEnabled: false
        blurEnabled: true; blurMax: 64; blur: 1.0; blurMultiplier: 2.0
        saturation: 0.35
        brightness: -0.18
        scale: (p.leaving ? 1.08 : 1) * 1.3          // past the edges: the blur's soft border never shows
        Behavior on scale { Anim { type: "spatial" } }
        // a tint over the wallpaper, not a replacement: a grey or busy cover used to wash the
        // whole screen out. The frosted cards sample this same mix (see Frost), so they match.
        opacity: coverBg.status === Image.Ready && coverBg.source != "" ? 0.55 : 0
        Behavior on opacity { Anim { type: "slowEffects"; duration: Atelier.ms(900) } }
    }
    // the wallpaper blurred once (static: costs nothing per frame); every Frost card shows its
    // own patch of it, so cards read as frosted glass instead of a thin tint over busy pixels
    MultiEffect {
        id: frostSrc
        anchors.fill: parent
        visible: false
        source: wall
        autoPaddingEnabled: false
        blurEnabled: true
        blurMax: 64
        blur: 1
        brightness: -0.06
        saturation: 0.15
    }
    // legibility: a soft dark at the top and bottom, more under the password view
    Rectangle {
        anchors.fill: parent
        visible: !p.owns
        gradient: Gradient {
            GradientStop { position: 0;    color: Qt.rgba(0, 0, 0, 0.38) }
            GradientStop { position: 0.45; color: Qt.rgba(0, 0, 0, 0.06) }
            GradientStop { position: 0.7;  color: Qt.rgba(0, 0, 0, 0.1) }
            GradientStop { position: 1;    color: Qt.rgba(0, 0, 0, 0.5) }
        }
    }
    Rectangle {
        anchors.fill: parent
        color: "black"
        visible: !p.owns
        opacity: p.auth ? 0.28 : 0
        Behavior on opacity { Anim { type: "slowEffects" } }
    }

    // ═══ Status, top right: Wi-Fi · battery ══
    Row {
        visible: !p.owns
        anchors.right: parent.right; anchors.top: parent.top
        anchors.rightMargin: 40 * p.u; anchors.topMargin: 32 * p.u
        spacing: 22 * p.u
        opacity: p.leaving ? 0 : 0.95
        Behavior on opacity { Anim { type: "slowEffects" } }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: SysState.wifiIcon + (SysState.wifiConnected ? "  " + SysState.ssid : "")
            font.family: p.display; font.pixelSize: 22 * p.u; font.weight: Font.Normal
            color: "white"
        }
        Text {
            visible: p.hasBattery
            anchors.verticalCenter: parent.verticalCenter
            text: (p.charging ? "󰂄 " : p.batPct <= 15 ? "󰂃 " : "󰁹 ") + p.batPct + "%"
            font.family: p.display; font.pixelSize: 22 * p.u; font.weight: Font.Normal
            color: p.batPct <= 15 && !p.charging ? Qt.tint("white", Qt.alpha(Atelier.red, 0.8)) : "white"
            Behavior on color { CAnim {} }
        }
    }

    // ═══ The face (clock, date, widgets), per style ═════════════════════════
    Item {
        id: faceWrap
        anchors.fill: parent
        opacity: (p.owns ? p.leaving : (p.auth || p.leaving)) ? 0 : 1
        Behavior on opacity { Anim { type: "slowEffects" } }
        transform: Translate {
            y: !p.owns && (p.auth || p.leaving) ? -60 * p.u : 0
            Behavior on y { Anim { type: "spatial" } }
        }
        layer.enabled: !p.thumb && !p.owns
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowBlur: 0.7
            shadowOpacity: 0.3
            shadowColor: "black"
            shadowVerticalOffset: 3
        }
        Loader {
            anchors.fill: parent
            active: p.pluginFile === ""
            sourceComponent: Component { CupertinoFace { p: _phoneLockP } }
        }
        // a plugin's face: gets `ph` (this lock) like the built-in full-screen faces; a broken file falls back to nothing
        Loader {
            anchors.fill: parent
            active: p.pluginFile !== ""
            source: p.pluginFile
            onLoaded: { item.ph = p; Plugins.attach(item, p.pluginEntry); }
            onStatusChanged: if (status === Loader.Error && !p.thumb) Plugins.reportError(p.pluginEntry.plugin, p.pluginEntry.id + ": could not load " + p.pluginEntry.file)
        }
    }

    // ═══ Password view: a laptop login (avatar, name, password field) ═══════
    Item {
        id: authView
        anchors.fill: parent
        visible: opacity > 0
        opacity: p.auth && !p.leaving && !p.owns ? 1 : 0
        Behavior on opacity { Anim { type: "slowEffects" } }
        Column {
            anchors.centerIn: parent
            anchors.verticalCenterOffset: -40 * p.u
            spacing: 18 * p.u
            scale: p.auth ? 1 : 0.96
            Behavior on scale { Anim { type: "spatial" } }

            ClippingRectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 120 * p.u; height: 120 * p.u
                radius: width / 2
                color: Qt.rgba(1, 1, 1, 0.18)
                Image { id: face; anchors.fill: parent; source: Profile.faceUrl; fillMode: Image.PreserveAspectCrop; asynchronous: true
                    sourceSize.width: 240; sourceSize.height: 240 }
                Text { anchors.centerIn: parent; visible: face.status !== Image.Ready; text: Atelier.userName.charAt(0).toUpperCase()
                    font.family: p.display; font.pixelSize: 52 * p.u; color: "white" }
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Atelier.userName
                font.family: p.display; font.pixelSize: 34 * p.u
                font.weight: Font.DemiBold
                color: "white"
            }

            // the password field: dots inside, Enter arrow on the right
            Item {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 440 * p.u; height: 64 * p.u
                transform: Translate { id: shake }
                Rectangle {
                    anchors.fill: parent
                    radius: 32 * p.u
                    color: Qt.rgba(1, 1, 1, 0.16)
                    border.width: Math.max(1, 1.5 * p.u)
                    border.color: p.lockRoot.message ? Qt.alpha(Atelier.red, 0.85) : Qt.rgba(1, 1, 1, 0.35)
                    Behavior on border.color { CAnim {} }
                }
                Text {
                    anchors.left: parent.left; anchors.leftMargin: 26 * p.u
                    anchors.verticalCenter: parent.verticalCenter
                    visible: p.lockRoot.buffer.length === 0
                    text: p.lockRoot.checking ? "Checking…" : "Password"
                    font.family: p.display; font.pixelSize: 22 * p.u
                    color: Qt.rgba(1, 1, 1, 0.6)
                }
                Row {
                    anchors.left: parent.left; anchors.leftMargin: 26 * p.u
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 10 * p.u
                    Repeater {
                        model: Math.min(p.lockRoot.buffer.length, 20)
                        Rectangle {
                            width: 13 * p.u; height: 13 * p.u
                            radius: width / 2
                            color: "white"
                            scale: 0
                            Component.onCompleted: scale = 1
                            Behavior on scale { Anim { type: "fastSpatial" } }
                        }
                    }
                }
                Rectangle {
                    anchors.right: parent.right; anchors.rightMargin: Atelier.space2 * p.u
                    anchors.verticalCenter: parent.verticalCenter
                    width: 48 * p.u; height: 48 * p.u
                    radius: width / 2
                    visible: p.lockRoot.buffer.length > 0 || p.lockRoot.checking
                    color: Qt.rgba(1, 1, 1, goMa.containsMouse ? 0.34 : 0.2)
                    Text {
                        anchors.centerIn: parent
                        text: p.lockRoot.checking ? "󰑐" : "󰁔"
                        font.family: Atelier.font; font.pixelSize: Atelier.iconLg * p.u; color: "white"
                        RotationAnimation on rotation { running: p.lockRoot.checking; loops: Animation.Infinite; from: 0; to: 360; duration: 800 }
                    }
                    MouseArea { id: goMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: p.lockRoot.submit() }
                }
            }

            // wrong password / Caps Lock / how to leave
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: p.lockRoot.message ? p.lockRoot.message
                    : p.capsOn ? "Caps Lock is on"
                    : p.isPreview ? "Preview · Esc to go back" : "Enter to unlock · Esc to go back"
                font.family: p.display; font.pixelSize: 19 * p.u
                font.weight: p.lockRoot.message ? Font.DemiBold : Font.Normal
                color: p.lockRoot.message ? Qt.tint("white", Qt.alpha(Atelier.red, 0.8))
                     : p.capsOn ? Qt.tint("white", Qt.alpha(Atelier.yellow, 0.7)) : Qt.rgba(1, 1, 1, 0.75)
            }
        }

        // sleep · restart · power along the bottom (power asks once)
        Row {
            id: powerRow
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom; anchors.bottomMargin: 56 * p.u
            spacing: 34 * p.u
            property bool confirm: false
            Connections { target: authView; function onVisibleChanged() { powerRow.confirm = false; } }
            Repeater {
                model: powerRow.confirm
                    ? [{ id: "sleep", icon: "󰤄", label: "Sleep" }, { id: "reboot", icon: "󰑓", label: "Restart" }, { id: "poweroff", icon: "⏻", label: "Shut down" }]
                    : [{ id: "sleep", icon: "󰤄", label: "Sleep" }, { id: "ask", icon: "⏻", label: "Power" }]
                Column {
                    id: pw
                    required property var modelData
                    spacing: 6 * p.u
                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: 58 * p.u; height: 58 * p.u
                        radius: width / 2
                        color: Qt.rgba(1, 1, 1, pwMa.containsMouse ? 0.3 : 0.16)
                        Behavior on color { CAnim {} }
                        Text { anchors.centerIn: parent; text: pw.modelData.icon; font.family: Atelier.font; font.pixelSize: Atelier.iconLg * p.u; color: "white" }
                        MouseArea {
                            id: pwMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                const id = pw.modelData.id;
                                if (id === "ask") powerRow.confirm = true;
                                else if (id === "sleep") Quickshell.execDetached(["systemctl", "suspend"]);
                                else Quickshell.execDetached(["systemctl", id]);
                            }
                        }
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: pw.modelData.label
                        font.family: p.display
                        font.pixelSize: 16 * p.u
                        color: Qt.rgba(1, 1, 1, 0.75)
                    }
                }
            }
        }
    }

    // wrong password: shake the dots
    Connections {
        target: p.thumb ? null : p.lockRoot
        ignoreUnknownSignals: true
        function onFailed() { shakeAnim.restart(); }
    }
    SequentialAnimation {
        id: shakeAnim
        NumberAnimation { target: shake; property: "x"; to: -20 * p.u; duration: Atelier.ms(60) }
        NumberAnimation { target: shake; property: "x"; to: 18 * p.u; duration: Atelier.ms(70) }
        NumberAnimation { target: shake; property: "x"; to: -10 * p.u; duration: Atelier.ms(70) }
        NumberAnimation { target: shake; property: "x"; to: 6 * p.u; duration: Atelier.ms(60) }
        NumberAnimation { target: shake; property: "x"; to: 0; duration: Atelier.ms(60) }
    }

    Loader {
        anchors.fill: parent
        active: !p.thumb
        sourceComponent: Component { LockShotFeedback { lockRoot: p.lockRoot } }
    }
}
