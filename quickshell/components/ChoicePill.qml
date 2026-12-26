import QtQuick
import qs.config

// A pill you pick (presets, phases, filters): filled with the accent when chosen.
ActionSurface {
    id: cp
    property string icon: ""
    property string label: ""
    property bool on: false
    property bool mono: false
    signal clicked()
    accessibleLabel: label
    checkable: true
    checked: on
    onActivated: clicked()

    implicitWidth: cpRow.implicitWidth + 24
    implicitHeight: 30
    radius: Atelier.radiusMd
    color: on ? Atelier.selected : Atelier.container
    border.width: on ? 0 : 1
    border.color: Atelier.outline
    scale: Atelier.zoom(cpMa.pressed ? 0.96 : 1)
    Behavior on color { CAnim {} }
    Behavior on scale { Anim { type: "fastSpatial" } }
    StateLayer { mouseArea: cpMa; color: cp.on ? Atelier.selectedInk : Atelier.text }
    Row {
        id: cpRow
        anchors.centerIn: parent
        spacing: 6
        Text { anchors.verticalCenter: parent.verticalCenter; visible: cp.icon !== ""; text: cp.icon
               font.family: Atelier.font; font.pixelSize: Atelier.fsMd; color: cp.on ? Atelier.selectedInk : Atelier.subtext }
        Text { anchors.verticalCenter: parent.verticalCenter; text: cp.label
               font.family: cp.mono ? Atelier.font : Atelier.fontUi; font.pixelSize: Atelier.fsMd; font.weight: cp.mono ? Atelier.wMono : Atelier.wStrong
               color: cp.on ? Atelier.selectedInk : Atelier.text }
    }
    MouseArea { id: cpMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: cp.activated() }
}
