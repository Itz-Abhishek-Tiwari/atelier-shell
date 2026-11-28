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
// pill switch (the site's .tg)
ActionSurface {
    property var root: null        // ControlCenter.qml's root, always passed in
    readonly property var _pillSwitchP: root      // handed to children (`root: root` would bind theirs to itself)
    id: ps
    property bool on: false
    property bool warn: false
    signal toggled()
    checkable: true
    checked: on
    onActivated: toggled()
    implicitWidth: 36
    implicitHeight: 20
    radius: Atelier.radiusSm
    color: on ? Atelier.accent : Atelier.containerHigh     // "needs attention" is the row's dot, not an orange track
    border.width: on ? 0 : 1
    border.color: Atelier.outline
    Behavior on color { CAnim {} }
    Rectangle {
        width: 14; height: 14
        radius: Math.min(7, Math.max(2, ps.radius - 2))     // follows the track's corners (round only when it is)
        y: 3
        x: ps.on ? parent.width - width - 3 : 3
        color: ps.on ? "#ffffff" : Atelier.subtext          // a white knob on the accent track, like a phone switch
        Behavior on x { Anim { type: "fastSpatial" } }
    }
    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ps.activated() }
}
