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
    readonly property var _harmonyFaceP: p      // for children (unique name: `p: p` binds a child's p to itself)
    readonly property var o: Settings.lockStyle
    Row {
        id: hDate
        x: 0.07 * p.width
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: -60 * p.u
        spacing: 34 * p.u
        Text {
            id: dayNum
            text: Qt.formatDate(p.now, "d")
            font.family: p.display; font.pixelSize: 400 * p.u; font.weight: Font.Light
            font.letterSpacing: -12 * p.u
            color: parent.parent.o.harmonyAccent ? Qt.tint("white", Qt.alpha(Atelier.accent, 0.7)) : "white"
            Behavior on color { CAnim {} }
        }
        Column {
            anchors.top: parent.top; anchors.topMargin: 90 * p.u
            spacing: Atelier.space2 * p.u
            Text { text: Qt.formatDate(p.now, "MMMM"); font.family: p.display; font.pixelSize: 56 * p.u; font.weight: Font.DemiBold; color: "white" }
            Text { text: Qt.formatDate(p.now, "dddd"); font.family: p.display; font.pixelSize: 36 * p.u; color: Qt.rgba(1, 1, 1, 0.85) }
            Text { text: Qt.formatDate(p.now, "yyyy"); font.family: p.display; font.pixelSize: 28 * p.u; color: Qt.rgba(1, 1, 1, 0.6) }
            Item { width: 1; height: 20 * p.u }
            Rectangle { width: 80 * p.u; height: 3 * p.u; color: Qt.rgba(1, 1, 1, 0.7) }
            Item { width: 1; height: 12 * p.u }
            Row {
                spacing: 10 * p.u
                Text { text: p.h1 + ":" + p.mm; font.family: p.display; font.pixelSize: 72 * p.u; font.weight: Font.Light; color: "white" }
                Text { visible: p.ampm !== ""; anchors.baseline: parent.children[0].baseline; text: p.ampm
                    font.family: p.display; font.pixelSize: 26 * p.u; font.weight: Font.Medium; color: Qt.rgba(1, 1, 1, 0.8) }
            }
            Text { visible: p.temp !== ""; text: "󰖐  " + p.temp + (p.condition ? "  " + p.condition : "")
                font.family: p.display; font.pixelSize: Atelier.iconLg * p.u; color: Qt.rgba(1, 1, 1, 0.8) }
        }
    }
    Column {
        anchors.right: parent.right; anchors.rightMargin: 0.06 * p.width
        anchors.verticalCenter: parent.verticalCenter
        width: Math.min(500 * p.u, p.width * 0.3)
        spacing: Atelier.space4 * p.u
        MiniMonth { p: _harmonyFaceP; visible: parent.parent.o.harmonyCalendar; width: parent.width; mondayFirst: parent.parent.o.harmonyWeekStart !== "sun" }
        Notes { p: _harmonyFaceP; width: parent.width; max: 2; visible: p.notifs.length > 0 }
    }
    Hint { p: _harmonyFaceP; anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: 50 * p.u; glyph: "󰌾" }
}
