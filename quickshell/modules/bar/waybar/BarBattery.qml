import QtQuick
import qs.components
import qs.config

// Battery: a capsule with the number inside, so it is the same size on every edge.
// Ink normally, green while charging, red when low.
Item {
    id: bat
    property var bar: null              // Waybar.qml's root, always passed in
    readonly property real pct: Math.max(0, Math.min(1, bar.batPct))
    readonly property color tint: bar.charging ? Atelier.green : pct <= 0.15 ? Atelier.red : Atelier.text
    implicitWidth: bar.cell; implicitHeight: bar.cell

    Rectangle {
        id: body
        anchors.centerIn: parent
        anchors.horizontalCenterOffset: -1
        width: Math.min(bat.bar.cell - 4, Math.round(bat.bar.glyph * 1.5)); height: Math.round(width * 0.54)
        radius: height * 0.3
        color: Qt.alpha(bat.tint, 0.72)
        Behavior on color { CAnim {} }
        Rectangle {
            width: Math.max(parent.radius * 2, parent.width * bat.pct); height: parent.height
            radius: parent.radius
            color: bat.tint
            Behavior on color { CAnim {} }
        }
        Text {
            anchors.centerIn: parent
            text: Math.round(bat.pct * 100)
            font.family: Atelier.fontUi; font.pixelSize: Math.round(body.height * 0.76); font.weight: Font.Bold
            font.features: { "tnum": 1 }
            color: Atelier.base
        }
    }
    Rectangle {
        anchors.left: body.right; anchors.leftMargin: 1
        anchors.verticalCenter: body.verticalCenter
        width: 2; height: Math.round(body.height * 0.4); radius: 1
        color: Qt.alpha(bat.tint, 0.72)
    }
}
