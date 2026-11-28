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
// frosted round corner button (Cupertino)
Rectangle {
    property var p: null                  // PhoneLock.qml (its root), always passed in
    id: rb
    property string icon
    signal clicked()
    width: 64 * p.u; height: 64 * p.u; radius: width / 2
    color: Qt.rgba(1, 1, 1, rbMa.containsMouse ? 0.3 : 0.18)
    scale: Atelier.zoom(rbMa.pressed ? 0.9 : 1)
    Behavior on scale { Anim { type: "fastSpatial" } }
    Text { anchors.centerIn: parent; text: rb.icon; font.family: Atelier.font; font.pixelSize: 26 * p.u; color: "white" }
    MouseArea { id: rbMa; anchors.fill: parent; enabled: !p.thumb; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: rb.clicked() }
}
