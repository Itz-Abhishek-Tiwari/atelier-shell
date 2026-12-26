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
ColumnLayout {
    property var root: null        // ControlCenter.qml's root, always passed in
    readonly property var _iconsLayoutP: root      // handed to children (`root: root` would bind theirs to itself)
    spacing: 10
    RowLayout {
        Layout.fillWidth: true
        spacing: Atelier.space2
        Repeater {
            model: ["wifi", "bluetooth"]
            Rectangle {
                required property var modelData
                readonly property var d: root.t(modelData)
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                implicitHeight: 40
                radius: Math.min(height / 2, Atelier.radiusSm)
                color: Atelier.container
                StateLayer { mouseArea: chipMa }
                border.width: 1; border.color: d.on ? Qt.alpha(Atelier.accent, 0.45) : Atelier.outline
                Behavior on color { CAnim {} }
                MouseArea { id: chipMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    onClicked: (m) => { if (m.button === Qt.RightButton) root.act(parent.modelData); else root.details(parent.modelData); } }
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 6; anchors.rightMargin: Atelier.space3
                    spacing: Atelier.space2
                    Rectangle {     // the round part toggles; the rest opens the menu
                        implicitWidth: 28; implicitHeight: 28; radius: Atelier.radiusMd
                        color: parent.parent.d.on ? root.tone(false, true) : Atelier.containerHigh
                        Text { anchors.centerIn: parent; text: parent.parent.parent.d.icon; font.family: Atelier.font; font.pixelSize: Atelier.fsBody
                            color: parent.parent.parent.d.on ? root.toneInk(false) : Atelier.subtext }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.act(parent.parent.parent.modelData) }
                    }
                    Text {
                        Layout.fillWidth: true
                        text: parent.parent.d.on && parent.parent.d.sub !== "On" ? parent.parent.d.sub : parent.parent.d.label
                        elide: Text.ElideRight
                        font.family: Atelier.fontUi; font.pixelSize: Atelier.fsLg; font.weight: Atelier.wLabel
                        color: parent.parent.d.on ? Atelier.text : Atelier.subtext
                        Behavior on color { CAnim {} }
                    }
                }
            }
        }
    }
    Flow {
        Layout.fillWidth: true
        spacing: (width - 8 * 40) / 7
        Repeater {
            model: ["adguard", "dnd", "night", "dark", "awake", "airdrop", "phonecam", "mic"]
            Rectangle {
                required property var modelData
                readonly property var d: root.t(modelData)
                width: 40; height: 40; radius: Math.min(20, Atelier.radiusLg)
                color: d.on ? root.tone(d.red, icMa.containsMouse) : (icMa.containsMouse ? Atelier.containerHigh : Atelier.container)
                border.width: d.warn ? 1.5 : 1
                border.color: d.on ? root.toneEdge(d.red) : Atelier.outline
                scale: Atelier.zoom(icMa.pressed ? 0.9 : (icMa.containsMouse ? 1.06 : 1))
                Behavior on color { CAnim {} }
                Behavior on scale { Anim { type: "fastSpatial" } }
                Text { anchors.centerIn: parent; text: parent.d.icon; font.family: Atelier.font; font.pixelSize: Atelier.iconMd
                    color: parent.d.on ? root.toneInk(parent.d.red) : parent.d.warn ? Atelier.peach : Atelier.subtext }
                MouseArea {
                    id: icMa
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    cursorShape: Qt.PointingHandCursor
                    onClicked: (m) => { if (m.button === Qt.RightButton) root.details(parent.modelData); else root.act(parent.modelData); }
                    onContainsMouseChanged: {
                        const l = parent.d.label + " · " + parent.d.sub;
                        root.hint = containsMouse ? l : (root.hint === l ? "" : root.hint);
                    }
                }
            }
        }
    }
}
