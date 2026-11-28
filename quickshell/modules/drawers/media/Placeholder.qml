import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire
import qs.components
import qs.config
import qs.services
import ".."

// Moved out of MediaOverlay.qml: `root` is that file's root, passed in.
ColumnLayout {
    property var root: null        // MediaOverlay.qml's root, always passed in
    readonly property var _placeholderP: root      // handed to children (`root: root` would bind theirs to itself)
    id: ph
    property string icon
    property string text
    anchors.centerIn: parent
    spacing: Atelier.space2
    Text { Layout.alignment: Qt.AlignHCenter; text: ph.icon; font.family: Atelier.font; font.pixelSize: 26; color: Atelier.overlay1 }
    Text { Layout.alignment: Qt.AlignHCenter; text: ph.text; font.family: Atelier.fontUi; font.pixelSize: Atelier.fsLg; color: Atelier.subtext }
}
