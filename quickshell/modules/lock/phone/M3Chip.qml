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
// a Material 3 assist chip
Rectangle {
    property var p: null                  // PhoneLock.qml (its root), always passed in
    id: mc
    property string icon
    property string label
    width: mcRow.width + 40 * p.u
    height: 52 * p.u
    radius: height / 2
    color: Qt.tint(Qt.rgba(0.09, 0.09, 0.11, 1), Qt.alpha(Atelier.accent, 0.24))
    Row {
        id: mcRow
        anchors.centerIn: parent
        spacing: 10 * p.u
        Text { anchors.verticalCenter: parent.verticalCenter; text: mc.icon; font.family: Atelier.font; font.pixelSize: 22 * p.u
            color: Qt.tint("white", Qt.alpha(Atelier.accent, 0.4)) }
        Text { anchors.verticalCenter: parent.verticalCenter; text: mc.label; font.family: p.display; font.pixelSize: 22 * p.u; font.weight: Font.Medium
            color: Qt.tint("white", Qt.alpha(Atelier.accent, 0.22)) }
    }
}
