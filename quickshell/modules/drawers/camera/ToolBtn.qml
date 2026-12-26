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
Rectangle {
    property var camRoot: null        // CameraOverlay.qml's root, always passed in
    readonly property var _toolBtnP: camRoot      // handed to children (`camRoot: camRoot` would bind theirs to itself)
    id: tb
    property string glyph
    property bool on: false
    property bool danger: false
    property string badge: ""
    property string tip: ""
    signal clicked()
    width: badge ? tbRow.implicitWidth + 24 : 36; height: 36; radius: Atelier.radiusLg
    color: on ? Qt.rgba(1, 1, 1, 0.9)
         : tbMa.containsMouse ? (danger ? Qt.alpha(Atelier.red, 0.55) : Qt.rgba(0, 0, 0, 0.6))
         : Qt.rgba(0, 0, 0, 0.42)
    border.width: on ? 0 : 1; border.color: Qt.rgba(1, 1, 1, 0.12)
    scale: Atelier.zoom(tbMa.pressed ? 0.9 : 1)
    Behavior on color { CAnim {} }
    Behavior on scale { Anim { type: "fastSpatial" } }
    Row {
        id: tbRow
        anchors.centerIn: parent
        spacing: 5
        Text { anchors.verticalCenter: parent.verticalCenter; text: tb.glyph; font.family: Atelier.font; font.pixelSize: Atelier.fsXl
            color: tb.on ? (camRoot?.camWin?.inkOnLight ?? "white") : "white" }
        Text { anchors.verticalCenter: parent.verticalCenter; visible: tb.badge !== ""; text: tb.badge
            font.family: Atelier.fontUi; font.pixelSize: Atelier.fsMd; font.weight: Atelier.wStrong; color: tb.on ? (camRoot?.camWin?.inkOnLight ?? "white") : "white" }
    }
    // tooltip under the button
    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.bottom; anchors.topMargin: 6
        visible: tb.tip !== "" && tipDelay.shown
        width: tipText.implicitWidth + 14; height: 22; radius: Math.min(height / 2, Atelier.radiusSm)
        color: Qt.rgba(0, 0, 0, 0.75)
        z: 10
        Text { id: tipText; anchors.centerIn: parent; text: tb.tip; font.family: Atelier.fontUi; font.pixelSize: Atelier.fsSm; color: "white" }
    }
    Timer { id: tipDelay; property bool shown: false; interval: 550; running: tbMa.containsMouse && !shown
        onTriggered: shown = true }
    MouseArea { id: tbMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
        onExited: tipDelay.shown = false
        onClicked: { tipDelay.shown = false; tb.clicked(); } }
}
