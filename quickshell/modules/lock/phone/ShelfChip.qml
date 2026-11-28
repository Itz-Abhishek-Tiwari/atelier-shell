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
// a status pill in Oxygen's shelf
Rectangle {
    property var p: null                  // PhoneLock.qml (its root), always passed in
    id: sc
    property string icon
    property string label
    anchors.verticalCenter: parent ? parent.verticalCenter : undefined
    width: scRow.width + 36 * p.u
    height: 56 * p.u
    radius: height / 2
    color: Qt.rgba(1, 1, 1, 0.12)
    Row {
        id: scRow
        anchors.centerIn: parent
        spacing: 10 * p.u
        Text { anchors.verticalCenter: parent.verticalCenter; text: sc.icon; font.family: Atelier.font; font.pixelSize: 22 * p.u; color: "white" }
        Text { anchors.verticalCenter: parent.verticalCenter; text: sc.label; font.family: p.display; font.pixelSize: 21 * p.u; font.weight: Font.Medium; color: "white"
            elide: Text.ElideRight; width: Math.min(implicitWidth, 220 * p.u) }
    }
}
