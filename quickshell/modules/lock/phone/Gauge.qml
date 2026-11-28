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
// a round lock-screen gauge (Cupertino): a ring when value >= 0, a small label over a big one
Item {
    property var p: null                  // PhoneLock.qml (its root), always passed in
    readonly property var _gaugeP: p      // for children (unique name: `p: p` binds a child's p to itself)
    id: gg
    property real value: -1
    property color tint: "white"
    property string cap
    property string big
    width: 104 * p.u; height: 104 * p.u
    Frost { p: _gaugeP; anchors.fill: parent; radius: width / 2 }
    Shape {
        anchors.fill: parent
        visible: gg.value >= 0
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: Qt.rgba(1, 1, 1, 0.22); strokeWidth: 6 * p.u; fillColor: "transparent"; capStyle: ShapePath.RoundCap
            PathAngleArc { centerX: gg.width / 2; centerY: gg.height / 2; radiusX: gg.width / 2 - 9 * p.u; radiusY: radiusX; startAngle: 0; sweepAngle: 360 }
        }
        ShapePath {
            strokeColor: gg.tint; strokeWidth: 6 * p.u; fillColor: "transparent"; capStyle: ShapePath.RoundCap
            PathAngleArc { centerX: gg.width / 2; centerY: gg.height / 2; radiusX: gg.width / 2 - 9 * p.u; radiusY: radiusX; startAngle: -90; sweepAngle: 360 * Math.max(0.01, gg.value) }
        }
    }
    Column {
        anchors.centerIn: parent
        spacing: -2 * p.u
        Text { anchors.horizontalCenter: parent.horizontalCenter; text: gg.cap
            font.family: /^[A-Z]+$/.test(gg.cap) ? p.display : Atelier.font; font.pixelSize: Atelier.iconMd * p.u; font.weight: /^[A-Z]+$/.test(gg.cap) ? Font.DemiBold : Atelier.wMono
            color: Qt.rgba(1, 1, 1, 0.85) }
        Text { anchors.horizontalCenter: parent.horizontalCenter; text: gg.big
            font.family: p.display; font.pixelSize: 34 * p.u; font.weight: Font.DemiBold; color: "white" }
    }
}
