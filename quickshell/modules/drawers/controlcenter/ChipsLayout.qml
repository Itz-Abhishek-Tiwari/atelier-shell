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

// Layout: CHIPS — every switch as a small chip (icon + one word) that wraps onto as many lines
// as it needs: the most compact layout, leaves the most room for notifications.
// Right-click a chip for its details, like the tiles.
Flow {
    id: flow
    property var root: null        // ControlCenter.qml's root, always passed in
    Layout.fillWidth: true
    spacing: Atelier.space2
    Repeater {
        model: ["wifi", "bluetooth", "adguard", "dnd", "night", "awake", "record", "airdrop", "phonecam", "mic"]
        ActionSurface {
            id: ch
            required property var modelData
            readonly property var d: flow.root.t(modelData)
            readonly property bool on: d.on
            accessibleLabel: d.label
            checkable: true
            checked: on
            onActivated: flow.root.act(modelData)
            implicitWidth: chRow.implicitWidth + 24
            implicitHeight: 34
            radius: Math.min(height / 2, Atelier.radiusSm)
            color: on ? flow.root.tone(d.red, chMa.containsMouse) : (chMa.containsMouse ? Atelier.containerHigh : Atelier.container)
            border.width: 1
            border.color: on ? flow.root.toneEdge(d.red) : Atelier.outline
            scale: Atelier.zoom(chMa.pressed ? 0.95 : 1)
            Behavior on color { CAnim {} }
            Behavior on scale { Anim { type: "fastSpatial" } }
            Row {
                id: chRow
                anchors.centerIn: parent
                spacing: 7
                Text { anchors.verticalCenter: parent.verticalCenter; text: ch.d.icon; font.family: Atelier.font; font.pixelSize: Atelier.iconSm
                       color: ch.on ? flow.root.toneInk(ch.d.red) : (ch.d.warn ? Atelier.peach : Atelier.subtext) }
                Text { anchors.verticalCenter: parent.verticalCenter; text: ch.d.short
                       font.family: Atelier.fontUi; font.pixelSize: Atelier.fsMd; font.weight: Atelier.wLabel
                       color: ch.on ? flow.root.toneInk(ch.d.red) : Atelier.subtext }
            }
            Rectangle {      // needs attention: the same dot as the tiles
                visible: ch.d.warn
                anchors.top: parent.top; anchors.right: parent.right; anchors.margins: 4
                width: 6; height: 6; radius: 3; color: Atelier.peach
            }
            MouseArea {
                id: chMa
                anchors.fill: parent
                hoverEnabled: true
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                cursorShape: Qt.PointingHandCursor
                onClicked: (m) => { if (m.button === Qt.RightButton) flow.root.details(ch.modelData); else ch.activated(); }
                onContainsMouseChanged: flow.root.hint = containsMouse ? ch.d.label + " · " + ch.d.sub
                    : (flow.root.hint.startsWith(ch.d.label + " ·") ? "" : flow.root.hint)
            }
        }
    }
}
