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
Rectangle {
    property var root: null        // ControlCenter.qml's root, always passed in
    readonly property var _warnDotP: root      // handed to children (`root: root` would bind theirs to itself)
    width: 7; height: 7; radius: 4
    color: Atelier.peach
    anchors.top: parent.top; anchors.right: parent.right; anchors.margins: 7
}
