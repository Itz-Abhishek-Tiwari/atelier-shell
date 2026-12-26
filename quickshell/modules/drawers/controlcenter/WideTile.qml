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
    readonly property var _wideTileP: root      // handed to children (`root: root` would bind theirs to itself)
    id: wt
    property string tid
    readonly property var d: root.t(tid)
    readonly property bool on: d.on
    accessibleLabel: d.label
    checkable: true
    checked: on
    onActivated: root.act(tid)
    Layout.fillWidth: true
    Layout.preferredWidth: 1          // equal halves
    implicitHeight: 60
    radius: Atelier.radiusLg
    color: on ? root.tone(false, wtMa.containsMouse) : (wtMa.containsMouse ? Atelier.containerHigh : Atelier.container)
    border.width: 1
    border.color: on ? root.toneEdge(false) : Atelier.outline
    scale: Atelier.zoom(wtMa.pressed ? 0.97 : 1)
    Behavior on color { CAnim {} }
    Behavior on scale { Anim { type: "fastSpatial" } }

    MouseArea { id: wtMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: wt.activated() }
    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Atelier.space3
        anchors.rightMargin: 6
        spacing: 10
        Rectangle {
            implicitWidth: 32; implicitHeight: 32; radius: Atelier.radiusLg
            color: wt.on ? Qt.alpha(root.toneInk(false), 0.12) : Atelier.containerHigh
            Text { anchors.centerIn: parent; text: wt.d.icon; font.family: Atelier.font; font.pixelSize: Atelier.fsXl
                color: wt.on ? root.toneInk(false) : Atelier.text }
        }
        ColumnLayout {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            spacing: 0
            Text { Layout.fillWidth: true; text: wt.d.label; elide: Text.ElideRight
                font.family: Atelier.fontUi; font.pixelSize: Atelier.fsBody; font.weight: Atelier.wStrong
                color: wt.on ? root.toneInk(false) : Atelier.text }
            Text { Layout.fillWidth: true; text: wt.d.sub; elide: Text.ElideRight
                font.family: Atelier.fontUi; font.pixelSize: Atelier.fsMd
                color: wt.on ? Qt.alpha(root.toneInk(false), 0.7) : Atelier.subtext }
        }
        ActionSurface {
            id: detailsButton
            accessibleLabel: wt.d.label + " details"
            onActivated: root.details(wt.tid)
            implicitWidth: 26; implicitHeight: 26; radius: Math.min(13, Atelier.radiusSm)
            color: "transparent"
            Behavior on color { CAnim {} }
            StateLayer { mouseArea: detMa }
            Text { anchors.centerIn: parent; text: "󰅂"; font.family: Atelier.font; font.pixelSize: Atelier.fsBody
                color: wt.on ? root.toneInk(false) : Atelier.subtext }
            MouseArea { id: detMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: detailsButton.activated() }
        }
    }
}
