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
// an app's icon, a bell when it has none
Item {
    property var p: null                  // PhoneLock.qml (its root), always passed in
    id: ai
    property var n
    property real size: 32
    width: size; height: size
    readonly property string src: n ? Notifs.iconFor(n) : ""
    IconImage { anchors.fill: parent; visible: ai.src !== ""; source: ai.src; asynchronous: true }
    Text { anchors.centerIn: parent; visible: ai.src === ""; text: "󰂚"; font.family: Atelier.font; font.pixelSize: ai.size * 0.7; color: "white" }
}
