import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Widgets
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import Quickshell.Services.SystemTray
import Quickshell.Bluetooth
import qs.components
import qs.config
import qs.services
import ".."

// Moved out of Waybar.qml: `bar` is that file's root, passed in.
ActionSurface {
    property var bar: null        // Waybar.qml's root, always passed in
    readonly property var _barIconP: bar      // handed to children (`bar: bar` would bind theirs to itself)
    id: bi
    property string icon
    property color iconColor: Atelier.text
    property int size: 16
    property bool active: false
    property string hoverName: ""       // opens its drawer on hover (see setHover)
    signal clicked()
    color: "transparent"
    radius: Atelier.radiusSm
    accessibleLabel: hoverName === "wifi" ? "Wi-Fi" : hoverName === "bluetooth" ? "Bluetooth" : ""
    actionable: accessibleLabel !== ""
    onActivated: clicked()

    implicitWidth: 28
    implicitHeight: 28

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: bi.active ? Qt.alpha(Atelier.accent, 0.25) : "transparent"
        Behavior on color { CAnim {} }
        StateLayer { mouseArea: biMa }
    }
    Text {
        anchors.centerIn: parent
        text: bi.icon
        font.family: Atelier.font
        font.pixelSize: bi.size
        color: bi.iconColor
        scale: Atelier.zoom(biMa.pressed ? 0.85 : (biMa.containsMouse ? 1.15 : 1))
        Behavior on scale { Anim { type: "fastSpatial" } }
    }
    MouseArea {
        id: biMa
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: bi.activated()
        onContainsMouseChanged: if (bi.hoverName !== "") bar.setHover(bi.hoverName, bi, containsMouse)
    }
}
