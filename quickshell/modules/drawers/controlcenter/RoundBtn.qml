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
import ".."

// Moved out of ControlCenter.qml: `root` is that file's root, passed in.
ActionSurface {
    property var root: null        // ControlCenter.qml's root, always passed in
    readonly property var _roundBtnP: root      // handed to children (`root: root` would bind theirs to itself)
    id: rb
    property string icon
    property int size: 34
    property int glyphSize: 15
    property color hoverTint: Atelier.text
    property string tip: ""
    property bool active: false          // lit (e.g. Do Not Disturb on)
    signal clicked()
    accessibleLabel: tip
    onActivated: clicked()
    implicitWidth: size
    implicitHeight: size
    radius: size / 2
    opacity: enabled ? 1 : 0.35
    color: active ? Qt.alpha(Atelier.accent, 0.16) : "transparent"
    Behavior on color { CAnim {} }
    StateLayer { mouseArea: rbMa }
    Text {
        anchors.centerIn: parent
        text: rb.icon
        font.family: Atelier.font
        font.pixelSize: rb.glyphSize
        color: rb.active ? Atelier.accent : rbMa.containsMouse ? rb.hoverTint : Atelier.subtext
        Behavior on color { CAnim {} }
    }
    Tip { root: _roundBtnP; text: rb.tip; shown: rbMa.containsMouse }
    MouseArea { id: rbMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: if (rb.enabled) rb.activated() }
}
