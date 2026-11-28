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
RowLayout {
    property var root: null        // ControlCenter.qml's root, always passed in
    readonly property var _cardsLayoutP: root      // handed to children (`root: root` would bind theirs to itself)
    spacing: Atelier.space2
    Rectangle {
        Layout.fillWidth: true
        Layout.preferredWidth: 3
        Layout.fillHeight: true
        implicitHeight: connCol.implicitHeight + 16
        radius: Atelier.radiusLg
        color: Atelier.container
        border.width: 1; border.color: Atelier.outline
        Column {
            id: connCol
            x: 8; y: 8
            width: parent.width - 16
            spacing: 2
            Repeater {
                model: ["wifi", "bluetooth", "adguard", "airdrop"]
                Rectangle {
                    required property var modelData
                    readonly property var d: root.t(modelData)
                    width: connCol.width
                    height: 52
                    radius: Atelier.radiusMd
                    color: "transparent"
                    Behavior on color { CAnim {} }
                    StateLayer { mouseArea: ccMa }
                    MouseArea { id: ccMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onClicked: (m) => { if (m.button === Qt.RightButton || parent.d.details === "") root.act(parent.modelData); else root.details(parent.modelData); } }
                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 6; anchors.rightMargin: 6
                        spacing: 10
                        Rectangle {   // the round icon toggles
                            implicitWidth: 32; implicitHeight: 32; radius: Atelier.radiusLg
                            color: parent.parent.d.on ? (parent.parent.d.warn ? Qt.alpha(Atelier.peach, 0.25) : root.tone(false, true)) : Atelier.containerHigh
                            Behavior on color { CAnim {} }
                            Text { anchors.centerIn: parent; text: parent.parent.parent.d.icon; font.family: Atelier.font; font.pixelSize: Atelier.iconSm
                                color: parent.parent.parent.d.on ? (parent.parent.parent.d.warn ? Atelier.peach : Atelier.accent) : Atelier.subtext }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.act(parent.parent.parent.modelData) }
                        }
                        ColumnLayout {
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            spacing: 0
                            Text { Layout.fillWidth: true; text: parent.parent.parent.d.label; elide: Text.ElideRight
                                font.family: Atelier.fontUi; font.pixelSize: Atelier.fsMd; font.weight: Font.DemiBold; color: Atelier.text }
                            Text { Layout.fillWidth: true; text: parent.parent.parent.d.sub; elide: Text.ElideRight
                                font.family: Atelier.fontUi; font.pixelSize: Atelier.fsSm
                                color: parent.parent.parent.d.warn ? Atelier.peach : Atelier.subtext }
                        }
                    }
                }
            }
        }
    }
    ColumnLayout {
        Layout.fillWidth: true
        Layout.preferredWidth: 2
        spacing: 6
        Repeater {
            model: ["dnd", "night", "awake", "record", "phonecam", "mic"]
            Rectangle {
                required property var modelData
                readonly property var d: root.t(modelData)
                Layout.fillWidth: true
                implicitHeight: 34
                radius: Atelier.radiusMd
                color: d.on ? root.tone(d.red, chMa2.containsMouse) : (chMa2.containsMouse ? Atelier.containerHigh : Atelier.container)
                border.width: d.warn ? 1.5 : 1
                border.color: d.on ? root.toneEdge(d.red) : Atelier.outline
                Behavior on color { CAnim {} }
                scale: chMa2.pressed ? 0.96 : 1
                Behavior on scale { Anim { type: "fastSpatial" } }
                Row {
                    anchors.verticalCenter: parent.verticalCenter
                    x: 12
                    spacing: Atelier.space2
                    Text { anchors.verticalCenter: parent.verticalCenter; text: parent.parent.d.icon; font.family: Atelier.font; font.pixelSize: Atelier.fsLg
                        color: parent.parent.d.on ? root.toneInk(parent.parent.d.red) : parent.parent.d.warn ? Atelier.peach : Atelier.subtext }
                    Text { anchors.verticalCenter: parent.verticalCenter; text: parent.parent.d.short; font.family: Atelier.fontUi; font.pixelSize: Atelier.fsMd; font.weight: Font.Medium
                        color: Atelier.text }
                }
                MouseArea { id: chMa2; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    onClicked: (m) => { if (m.button === Qt.RightButton) root.details(parent.modelData); else root.act(parent.modelData); } }
            }
        }
    }
}
