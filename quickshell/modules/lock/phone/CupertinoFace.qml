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
import ".."

// Moved out of PhoneLock.qml: `p` is that file's root, passed in.
Item {
    property var p: null                  // PhoneLock.qml (its root), always passed in
    readonly property var _cupertinoFaceP: p      // for children (unique name: `p: p` binds a child's p to itself)
    readonly property var o: Settings.lockStyle
    readonly property color ink: o.cupertinoTint === "accent" ? Qt.tint("white", Qt.alpha(Atelier.accent, 0.5))
                               : o.cupertinoTint === "soft" ? Qt.rgba(1, 1, 1, 0.82) : "white"
    Column {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 0.07 * p.height
        spacing: 0
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatDate(p.now, "dddd, d MMMM")
            font.family: p.display; font.pixelSize: 32 * p.u; font.weight: Font.DemiBold
            color: Qt.rgba(1, 1, 1, 0.88)
        }
        // the clock stays centred; AM/PM hangs off its right at the baseline
        Item {
            anchors.horizontalCenter: parent.horizontalCenter
            width: cupClock.width; height: cupClock.height
            Text {
                id: cupClock
                text: p.h1 + ":" + p.mm
                font.family: p.display; font.pixelSize: 250 * p.u
                font.weight: o.cupertinoWeight === "regular" ? Font.Medium : o.cupertinoWeight === "heavy" ? Font.Black : Font.Bold
                font.letterSpacing: -6 * p.u
                color: parent.parent.parent.ink
                lineHeight: 0.92
            }
            Text {
                visible: p.ampm !== ""
                anchors.left: cupClock.right; anchors.leftMargin: 14 * p.u
                anchors.baseline: cupClock.baseline
                text: p.ampm
                font.family: p.display; font.pixelSize: 40 * p.u; font.weight: Font.DemiBold
                color: Qt.rgba(1, 1, 1, 0.8)
            }
        }
        // gauges, like the round lock-screen widgets
        Row {
            visible: o.cupertinoWidgets
            anchors.horizontalCenter: parent.horizontalCenter
            topPadding: 8 * p.u
            spacing: 22 * p.u
            Gauge { p: _cupertinoFaceP;
                visible: p.hasBattery
                value: p.batPct / 100
                tint: p.batPct <= 15 && !p.charging ? Atelier.red : p.charging ? Atelier.green : "white"
                cap: p.charging ? "󰂄" : "󰁹"; big: String(p.batPct)
            }
            Gauge { p: _cupertinoFaceP; visible: p.temp !== ""; value: -1; cap: "󰖐"; big: p.temp.replace(/[CF]$/, "") }
            Gauge { p: _cupertinoFaceP; value: -1; cap: Qt.formatDate(p.now, "ddd").toUpperCase(); big: Qt.formatDate(p.now, "d") }
            Gauge { p: _cupertinoFaceP; visible: p.notifs.length > 0; value: -1; cap: "󰂚"; big: String(p.notifs.length) }
        }
    }
    // notifications at the bottom: a pile (newest on top, two edges peeking), a list or a count
    Item {
        id: pile
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom; anchors.bottomMargin: 120 * p.u
        width: Math.min(620 * p.u, p.width * 0.8)
        height: childrenRect.height
        visible: p.notifs.length > 0 || !!p.player
        Column {
            width: parent.width
            spacing: 10 * p.u
            NowPlaying { p: _cupertinoFaceP; width: parent.width; visible: !!p.player }
            Item {
                visible: o.cupertinoNotifs === "pile" && p.notifs.length > 0
                width: parent.width; height: 74 * p.u + Math.min(2, p.notifs.length - 1) * 10 * p.u
                Repeater {
                    model: Math.min(2, Math.max(0, p.notifs.length - 1))
                    Rectangle {
                        required property int index
                        z: -1 - index
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: (index + 1) * 10 * p.u
                        width: parent.width - (index + 1) * 36 * p.u
                        height: 74 * p.u; radius: 24 * p.u
                        color: Qt.rgba(1, 1, 1, 0.12 - index * 0.03)
                    }
                }
                Notes { p: _cupertinoFaceP; width: parent.width; max: 1; showMore: false }
            }
            Notes { p: _cupertinoFaceP; visible: o.cupertinoNotifs === "list" && p.notifs.length > 0; width: parent.width; max: 3 }
            Text {
                visible: p.notifs.length > 0 && (o.cupertinoNotifs === "count" || (o.cupertinoNotifs === "pile" && p.notifs.length > 1))
                anchors.horizontalCenter: parent.horizontalCenter
                text: o.cupertinoNotifs === "count" ? "󰂚  " + p.countText : (p.notifs.length - 1) + " more"
                font.family: p.display; font.pixelSize: 21 * p.u; font.weight: Font.DemiBold; color: Qt.rgba(1, 1, 1, 0.85)
            }
        }
    }
    RoundBtn { p: _cupertinoFaceP; anchors.left: parent.left; anchors.bottom: parent.bottom; anchors.margins: 56 * p.u
        icon: "󰄀"; onClicked: if (p.lockRoot.screenshot) p.lockRoot.screenshot(p.screen ? p.screen.name : "") }
    RoundBtn { p: _cupertinoFaceP; anchors.right: parent.right; anchors.bottom: parent.bottom; anchors.margins: 56 * p.u
        icon: "󰤄"; onClicked: Quickshell.execDetached(["systemctl", "suspend"]) }
    Hint { p: _cupertinoFaceP; anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: 56 * p.u }
}
