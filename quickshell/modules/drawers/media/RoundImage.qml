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
// A cover with smooth rounded corners: the image is masked by an anti-aliased rounded
// rectangle through MultiEffect (feathered edge). ClippingRectangle cut it with hard, stepped
// corners. Static content, so the effect renders once per image. A tile + glyph shows until
// the image has loaded.
Item {
    property var root: null        // MediaOverlay.qml's root, always passed in
    readonly property var _roundImageP: root      // handed to children (`root: root` would bind theirs to itself)
    id: ri
    property alias source: riImg.source
    property real radius: Atelier.radiusMd
    property int decode: 128
    property string placeholder: "󰎆"
    property color tile: Atelier.container
    readonly property bool ready: riImg.status === Image.Ready
    signal failed()
    Rectangle {
        anchors.fill: parent
        radius: ri.radius
        color: ri.tile
        visible: !ri.ready
        Text { anchors.centerIn: parent; text: ri.placeholder; font.family: Atelier.font; font.pixelSize: Math.round(ri.height * 0.36); color: Atelier.subtext }
    }
    Image {
        id: riImg
        anchors.fill: parent
        visible: false
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        smooth: true
        mipmap: true
        sourceSize.width: ri.decode
        sourceSize.height: ri.decode
        onStatusChanged: if (status === Image.Error) ri.failed()
    }
    Item {
        id: riMask
        anchors.fill: parent
        visible: false
        layer.enabled: true
        layer.smooth: true
        layer.textureSize: Qt.size(Math.ceil(width * 2), Math.ceil(height * 2))   // 2× for a finer edge
        Rectangle { anchors.fill: parent; radius: ri.radius; color: "black"; antialiasing: true }
    }
    MultiEffect {
        anchors.fill: parent
        source: riImg
        maskEnabled: true
        maskSource: riMask
        maskThresholdMin: 0.5
        maskSpreadAtMin: 1.0
        opacity: ri.ready ? 1 : 0
        Behavior on opacity { Anim { type: "slowEffects" } }
    }
}
