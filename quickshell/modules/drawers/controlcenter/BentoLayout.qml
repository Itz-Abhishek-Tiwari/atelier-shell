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

// Layout: BENTO — mixed sizes, like a phone's control centre: a big Wi-Fi tile (two rows),
// Bluetooth and AdGuard beside it, then a 4-across grid of the rest.
GridLayout {
    property var root: null        // ControlCenter.qml's root, always passed in
    readonly property var _bentoLayoutP: root
    columns: 4
    rowSpacing: Atelier.space2
    columnSpacing: Atelier.space2

    // the big one: Wi-Fi, two columns × two rows, with the network name in full
    WideTile {
        root: _bentoLayoutP; tid: "wifi"
        Layout.columnSpan: 2; Layout.rowSpan: 2
        Layout.fillHeight: true
        Layout.preferredWidth: 2
    }
    WideTile { root: _bentoLayoutP; tid: "bluetooth"; Layout.columnSpan: 2; Layout.preferredWidth: 2; implicitHeight: 52 }
    QuickTile { root: _bentoLayoutP; tid: "adguard"; implicitHeight: 52 }
    QuickTile { root: _bentoLayoutP; tid: "mic"; implicitHeight: 52 }
    Repeater {
        model: ["dnd", "night", "awake", "record", "airdrop", "phonecam"]
        QuickTile { root: _bentoLayoutP; required property var modelData; tid: modelData
                    Layout.columnSpan: index < 2 ? 2 : 1; Layout.preferredWidth: index < 2 ? 2 : 1
                    required property int index }
    }
}
