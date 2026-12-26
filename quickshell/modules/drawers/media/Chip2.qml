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
Rectangle {
    property var root: null        // MediaOverlay.qml's root, always passed in
    readonly property var _chip2P: root      // handed to children (`root: root` would bind theirs to itself)
    id: c2
    property string label
    property bool on: false
    property bool mono: false
    signal clicked()
    implicitWidth: c2t.implicitWidth + 24
    implicitHeight: 30
    radius: Atelier.radiusMd
    color: on ? Atelier.selected : Atelier.container
    StateLayer { mouseArea: c2Ma }
    border.width: on ? 0 : 1
    border.color: Atelier.outline
    Behavior on color { CAnim {} }
    Text {
        id: c2t
        anchors.centerIn: parent
        text: c2.label
        font.family: c2.mono ? Atelier.font : Atelier.fontUi; font.pixelSize: Atelier.fsMd; font.weight: c2.mono ? Atelier.wMono : Atelier.wStrong
        color: c2.on ? Atelier.selectedInk : Atelier.text
        Behavior on color { CAnim {} }
    }
    MouseArea { id: c2Ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: c2.clicked() }
}
