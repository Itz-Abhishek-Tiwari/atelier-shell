import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import Quickshell.Services.Mpris
import Quickshell.Services.UPower
import qs.components
import qs.config
import qs.services
import ".."

// Moved out of PhoneLock.qml: `p` is that file's root, passed in.
// frosted glass: the blurred wallpaper behind this card (frostSrc) + a dark wash + a hairline.
// Readable over any wallpaper; the position is re-read while visible (layouts settle late).
Item {
    property var p: null                  // PhoneLock.qml (its root), always passed in
    id: fr
    property real radius: 28 * p.u
    property real wash: 0.3
    property point at: Qt.point(0, 0)
    function sync() {
        const q = fr.mapToItem(p, 0, 0);
        if (Math.abs(q.x - at.x) > 0.5 || Math.abs(q.y - at.y) > 0.5) at = Qt.point(q.x, q.y);
    }
    Component.onCompleted: Qt.callLater(sync)
    onWidthChanged: Qt.callLater(sync)
    onHeightChanged: Qt.callLater(sync)
    onVisibleChanged: if (visible) Qt.callLater(sync)
    Timer { interval: 500; repeat: true; running: fr.visible && !p.auth && (p.thumb ? false : p.lockRoot.active); onTriggered: fr.sync() }
    ClippingRectangle {
        anchors.fill: parent
        radius: fr.radius
        color: "transparent"
        ShaderEffectSource {
            anchors.fill: parent
            sourceItem: p.frostSource
            sourceRect: Qt.rect(fr.at.x, fr.at.y, fr.width, fr.height)
        }
        // the song cover's tint, when it shows behind the cards (same strength as the backdrop)
        ShaderEffectSource {
            anchors.fill: parent
            visible: p.coverGlow.opacity > 0
            opacity: p.coverGlow.opacity
            sourceItem: p.coverGlow
            sourceRect: Qt.rect(fr.at.x, fr.at.y, fr.width, fr.height)
        }
        Rectangle { anchors.fill: parent; color: Qt.rgba(0, 0, 0, fr.wash) }
    }
    Rectangle {
        anchors.fill: parent
        radius: fr.radius
        color: "transparent"
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.14)
    }
}
