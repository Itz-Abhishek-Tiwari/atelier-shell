import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire
import qs.components
import qs.config
import qs.services
import ".."

// Moved out of MediaOverlay.qml: `root` is that file's root, passed in.
Rectangle {
    property var root: null        // MediaOverlay.qml's root, always passed in
    readonly property var _roundBtnP: root      // handed to children (`root: root` would bind theirs to itself)
    id: rb
    property string icon
    property int size: 34
    property int glyphSize: 15
    property bool on: false
    signal clicked()
    implicitWidth: size; implicitHeight: size; radius: size / 2
    opacity: enabled ? 1 : 0.35
    color: on ? Qt.alpha(Atelier.accent, 0.16) : "transparent"
    Behavior on color { CAnim {} }
    StateLayer { mouseArea: rbMa }
    Text {
        anchors.centerIn: parent
        text: rb.icon
        font.family: Atelier.font; font.pixelSize: rb.glyphSize
        color: rb.on ? Atelier.accent : (rbMa.containsMouse ? Atelier.text : Atelier.subtext1)
        Behavior on color { CAnim {} }
    }
    MouseArea { id: rbMa; anchors.fill: parent; enabled: rb.enabled; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: rb.clicked() }
}
