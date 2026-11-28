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
// text filled with a vertical gradient (Hyper's clock)
Item {
    property var p: null                  // PhoneLock.qml (its root), always passed in
    id: gt
    property string text
    property real px: 100
    property int weight: Font.Normal
    property color from: "white"
    property color to: "white"
    width: gtText.implicitWidth
    height: gtText.implicitHeight
    Text {
        id: gtText
        text: gt.text
        font.family: p.display; font.pixelSize: gt.px; font.weight: gt.weight
        font.letterSpacing: -gt.px * 0.03
        color: "white"
        visible: false
        layer.enabled: true
    }
    Rectangle {
        id: gtFill
        anchors.fill: parent
        visible: false
        layer.enabled: true
        gradient: Gradient {
            GradientStop { position: 0.15; color: gt.from }
            GradientStop { position: 0.9; color: gt.to }
        }
    }
    MultiEffect {
        anchors.fill: parent
        source: gtFill
        maskEnabled: true
        maskSource: gtText
        maskThresholdMin: 0.4
        maskSpreadAtMin: 0.6
    }
}
