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
// a square toggle: icon + one word, filled when on. Right-click = details. Hover = status line.
ActionSurface {
    property var root: null        // ControlCenter.qml's root, always passed in
    readonly property var _quickTileP: root      // handed to children (`root: root` would bind theirs to itself)
    id: qt
    property string tid
    readonly property var d: root.t(tid)
    readonly property bool on: d.on
    accessibleLabel: d.label
    checkable: true
    checked: on
    onActivated: root.act(tid)
    Layout.fillWidth: true
    Layout.preferredWidth: 1
    implicitHeight: 68
    radius: Atelier.radiusMd
    color: on ? root.tone(d.red, qtMa.containsMouse) : (qtMa.containsMouse ? Atelier.containerHigh : Atelier.container)
    border.width: d.warn ? 1.5 : 1
    border.color: on ? root.toneEdge(d.red) : Atelier.outline   // "needs attention" is the WarnDot only
    scale: Atelier.zoom(qtMa.pressed ? 0.94 : 1)
    Behavior on color { CAnim {} }
    Behavior on scale { Anim { type: "fastSpatial" } }
    Column {
        anchors.centerIn: parent
        width: parent.width - 8
        spacing: 5
        Text { anchors.horizontalCenter: parent.horizontalCenter; text: qt.d.icon; font.family: Atelier.font; font.pixelSize: Atelier.iconMd
            color: qt.on ? root.toneInk(qt.d.red) : (qt.d.warn ? Atelier.peach : Atelier.text) }
        Text { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: qt.d.short; elide: Text.ElideRight
            font.family: Atelier.fontUi; font.pixelSize: Atelier.fsMd; font.weight: Atelier.wLabel
            color: qt.on ? root.toneInk(false) : Atelier.subtext }
    }
    WarnDot { root: _quickTileP; visible: qt.d.warn }
    MouseArea {
        id: qtMa
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onClicked: (m) => { if (m.button === Qt.RightButton) root.details(qt.tid); else qt.activated(); }
        onContainsMouseChanged: root.hint = containsMouse ? qt.d.label + " · " + qt.d.sub : (root.hint.startsWith(qt.d.label + " ·") ? "" : root.hint)
    }
}
