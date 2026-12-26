import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import QtMultimedia
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import qs.components
import qs.config
import qs.services
import ".."

// Moved out of CameraOverlay.qml: `camRoot` is that file's root, passed in.
Item {
    property var camRoot: null        // CameraOverlay.qml's root, always passed in
    readonly property var _segBtnP: camRoot      // handed to children (`camRoot: camRoot` would bind theirs to itself)
    id: sb
    property string key
    property string glyph
    property string label
    readonly property bool on: (camRoot?.camWin?.source ?? "") === key
    width: sbRow.implicitWidth + 26; height: 28
    Row {
        id: sbRow
        anchors.centerIn: parent
        spacing: 7
        Text { anchors.verticalCenter: parent.verticalCenter; text: sb.glyph; font.family: Atelier.font; font.pixelSize: Atelier.iconSm
            color: sb.on ? (camRoot?.camWin?.inkOnLight ?? "white") : "white" }
        Text { anchors.verticalCenter: parent.verticalCenter; text: sb.label; font.family: Atelier.fontUi; font.pixelSize: Atelier.fsMd
            font.weight: Atelier.wStrong; color: sb.on ? (camRoot?.camWin?.inkOnLight ?? "white") : "white" }
    }
    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: camRoot.camWin.pickSource(sb.key) }
}
