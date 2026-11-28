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
Image {
    property var camRoot: null        // CameraOverlay.qml's root, always passed in
    readonly property var _photoViewP: camRoot      // handed to children (`camRoot: camRoot` would bind theirs to itself)
    source: camRoot.camWin.shot ? "file://" + camRoot.camWin.shot.path + "?t=" + camRoot.shotStamp : ""
    fillMode: Image.PreserveAspectFit
    asynchronous: true
    sourceSize.width: 1920; sourceSize.height: 1920
    opacity: status === Image.Ready ? 1 : 0
    Behavior on opacity { Anim { type: "effects" } }
    MouseArea { anchors.fill: parent; onDoubleClicked: Quickshell.execDetached(["xdg-open", camRoot.camWin.shot.path]) }
}
