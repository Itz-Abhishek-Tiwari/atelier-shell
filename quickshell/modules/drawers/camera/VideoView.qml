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
    readonly property var _videoViewP: camRoot      // handed to children (`camRoot: camRoot` would bind theirs to itself)
    function toggle() { vid.playbackState === MediaPlayer.PlayingState ? vid.pause() : vid.play(); }
    Video {
        id: vid
        anchors.fill: parent
        source: camRoot.camWin.shot ? "file://" + camRoot.camWin.shot.path : ""
        fillMode: VideoOutput.PreserveAspectFit
    }
    Image {      // poster until it plays
        anchors.fill: parent
        visible: vid.playbackState === MediaPlayer.StoppedState && camRoot.camWin.shot && camRoot.camWin.shot.thumb !== ""
        source: visible ? "file://" + camRoot.camWin.shot.thumb : ""
        sourceSize.width: 640; sourceSize.height: 640
        asynchronous: true
        fillMode: Image.PreserveAspectFit
    }
    Rectangle {
        anchors.centerIn: parent
        width: 64; height: 64; radius: 32
        color: Qt.rgba(0, 0, 0, 0.5); border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.25)
        visible: vid.playbackState !== MediaPlayer.PlayingState
        Text { anchors.centerIn: parent; anchors.horizontalCenterOffset: 2; text: "\u{F040A}"
            font.family: Atelier.font; font.pixelSize: 30; color: "white" }
    }
    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: parent.toggle() }
    // progress
    Rectangle {
        anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
        anchors.margins: 18
        height: 4; radius: 2; color: Qt.rgba(1, 1, 1, 0.18)
        visible: vid.duration > 0 && vid.playbackState !== MediaPlayer.StoppedState
        Rectangle { height: parent.height; radius: 2; color: "white"
            width: parent.width * (vid.duration > 0 ? vid.position / vid.duration : 0) }
    }
}
