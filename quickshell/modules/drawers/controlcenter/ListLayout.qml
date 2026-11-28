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
    readonly property var _listLayoutP: root      // handed to children (`root: root` would bind theirs to itself)
    spacing: 14
    Repeater {
        model: root.groups
        ColumnLayout {
            required property var modelData
            readonly property string grp: modelData
            Layout.fillWidth: true
            spacing: 6
            SectionLabel { root: _listLayoutP; Layout.leftMargin: 4; text: parent.grp }
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: rows.implicitHeight + 6
                radius: Atelier.radiusMd
                color: Atelier.container
                border.width: 1; border.color: Atelier.outline
                Column {
                    id: rows
                    x: 0; y: 3
                    width: parent.width
                    Repeater {
                        model: root.groupIds[parent.parent.parent.grp] || []
                        ListRow { root: _listLayoutP; required property var modelData; required property int index; tid: modelData; first: index === 0; width: rows.width }
                    }
                }
            }
        }
    }
}
