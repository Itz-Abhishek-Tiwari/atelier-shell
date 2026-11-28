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
// a small tooltip under its parent, after a short hover
Rectangle {
    property var root: null        // ControlCenter.qml's root, always passed in
    readonly property var _tipP: root      // handed to children (`root: root` would bind theirs to itself)
    id: tip
    property string text
    property bool shown: false
    visible: text !== "" && tipDelay.done
    anchors.horizontalCenter: parent.horizontalCenter
    anchors.top: parent.bottom; anchors.topMargin: 6
    z: 100
    width: tipText.implicitWidth + 14; height: 22; radius: Atelier.radiusSm
    color: Atelier.base
    border.width: 1; border.color: Atelier.outline
    Text { id: tipText; anchors.centerIn: parent; text: tip.text; font.family: Atelier.fontUi; font.pixelSize: Atelier.fsSm; color: Atelier.text }
    Timer { id: tipDelay; property bool done: false; interval: 550; running: tip.shown && !done; onTriggered: done = true }
    onShownChanged: if (!shown) tipDelay.done = false
}
