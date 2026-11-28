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
// tiny uppercase section label (the site's .lbl)
Text {
    property var root: null        // ControlCenter.qml's root, always passed in
    readonly property var _sectionLabelP: root      // handed to children (`root: root` would bind theirs to itself)
    font.family: Atelier.fontUi
    font.pixelSize: Atelier.fsMicro
    font.weight: Atelier.wStrong
    font.letterSpacing: 1.3
    font.capitalization: Font.AllUppercase
    color: Atelier.subtext
}
