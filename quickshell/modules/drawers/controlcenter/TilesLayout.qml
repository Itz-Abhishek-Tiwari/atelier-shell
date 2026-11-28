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
    readonly property var _tilesLayoutP: root      // handed to children (`root: root` would bind theirs to itself)
    spacing: Atelier.space2
    RowLayout {
        Layout.fillWidth: true
        spacing: Atelier.space2
        WideTile { root: _tilesLayoutP; tid: "wifi" }
        WideTile { root: _tilesLayoutP; tid: "bluetooth" }
    }
    GridLayout {
        Layout.fillWidth: true
        columns: 4
        rowSpacing: Atelier.space2
        columnSpacing: Atelier.space2
        Repeater {
            model: ["adguard", "dnd", "night", "awake", "record", "airdrop", "phonecam", "mic"]
            QuickTile { root: _tilesLayoutP; required property var modelData; tid: modelData }
        }
    }
}
