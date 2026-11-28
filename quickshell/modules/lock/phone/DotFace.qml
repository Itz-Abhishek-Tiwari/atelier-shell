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
    readonly property var _dotFaceP: p      // for children (unique name: `p: p` binds a child's p to itself)
    readonly property var o: Settings.lockStyle
    readonly property string mono: Atelier.font
    readonly property color ink: o.dotColor === "red" ? "#ff1f2d" : o.dotColor === "theme" ? Atelier.accent : "white"
    Column {
        anchors.centerIn: parent
        anchors.verticalCenterOffset: -40 * p.u
        spacing: 40 * p.u
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: (Qt.formatDate(p.now, "dddd  d MMM") + (p.ampm ? "  " + p.ampm : "")).toUpperCase()
            font.family: parent.parent.mono; font.pixelSize: 30 * p.u; font.letterSpacing: 12 * p.u
            color: "white"
        }
        DotClock { p: _dotFaceP; anchors.horizontalCenter: parent.horizontalCenter; text: p.hh + ":" + p.mm; dot: 20 * p.u; ink: parent.parent.ink
            redInk: parent.parent.o.dotColor === "red" }
        // seconds: 60 dots, the elapsed ones lit
        Row {
            visible: parent.parent.o.dotSeconds
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 6 * p.u
            Repeater {
                model: 60
                Rectangle {
                    required property int index
                    width: 7 * p.u; height: 7 * p.u; radius: width / 2
                    color: index <= p.now.getSeconds() ? (index === p.now.getSeconds() ? "#ff1f2d" : "white") : Qt.rgba(1, 1, 1, 0.12)
                }
            }
        }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 40 * p.u
            Text { visible: p.temp !== ""; anchors.verticalCenter: parent.verticalCenter; text: p.temp.toUpperCase()
                font.family: parent.parent.parent.mono; font.pixelSize: Atelier.iconLg * p.u; font.letterSpacing: 4 * p.u; color: "white" }
            // battery as 10 dots
            Row {
                visible: p.hasBattery
                anchors.verticalCenter: parent.verticalCenter
                spacing: Atelier.space3 * p.u
                Text { anchors.verticalCenter: parent.verticalCenter; text: "BAT"; font.family: parent.parent.parent.parent.mono
                    font.pixelSize: Atelier.iconLg * p.u; font.letterSpacing: 4 * p.u; color: "white" }
                Row {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 5 * p.u
                    Repeater {
                        model: 10
                        Rectangle {
                            required property int index
                            width: 12 * p.u; height: 12 * p.u
                            color: index < Math.round(p.batPct / 10) ? (p.batPct <= 15 ? "#ff1f2d" : "white") : Qt.rgba(1, 1, 1, 0.15)
                        }
                    }
                }
                Text { anchors.verticalCenter: parent.verticalCenter; text: p.batPct + "%" + (p.charging ? " +" : "")
                    font.family: parent.parent.parent.parent.mono; font.pixelSize: Atelier.iconLg * p.u; color: "white" }
            }
            Text { visible: p.notifs.length > 0; anchors.verticalCenter: parent.verticalCenter; text: p.notifs.length + " NOTIF"
                font.family: parent.parent.parent.mono; font.pixelSize: Atelier.iconLg * p.u; font.letterSpacing: 4 * p.u; color: "white" }
        }
    }
    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom; anchors.bottomMargin: 56 * p.u
        text: "[ TYPE TO UNLOCK ]"
        font.family: parent.mono; font.pixelSize: 20 * p.u; font.letterSpacing: 8 * p.u
        color: Qt.rgba(1, 1, 1, 0.6)
    }
}
