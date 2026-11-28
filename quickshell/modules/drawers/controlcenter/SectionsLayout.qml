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

// Layout: SECTIONS — the tiles grouped under their category (Connections · Focus & display ·
// Phone), each group a row of square tiles: as quick to scan as the list, as quick to tap as tiles.
ColumnLayout {
    id: sec
    property var root: null        // ControlCenter.qml's root, always passed in
    readonly property var _sectionsLayoutP: root
    spacing: Atelier.space3
    Repeater {
        model: sec.root ? sec.root.groups : []
        ColumnLayout {
            required property var modelData
            Layout.fillWidth: true
            spacing: Atelier.space2
            SmallCaps { text: modelData; Layout.leftMargin: 2 }
            RowLayout {
                Layout.fillWidth: true
                spacing: Atelier.space2
                Repeater {
                    model: sec.root.groupIds[parent.parent.modelData]
                    QuickTile { root: _sectionsLayoutP; required property var modelData; tid: modelData; implicitHeight: 60 }
                }
            }
        }
    }
}
