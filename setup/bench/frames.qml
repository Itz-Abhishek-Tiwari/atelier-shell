import QtQuick
import Quickshell
import Quickshell.Wayland

// A 4×4 px always-redrawing layer: it gets one frame per frame the compositor really shows, so the
// gaps between its frames are the desktop's frame pacing. Prints "<ms since epoch>" per frame.
// Run by motion.py.
ShellRoot {
    PanelWindow {
        anchors { top: true; right: true }
        implicitWidth: 4; implicitHeight: 4
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "atelier-bench"
        Rectangle {
            id: dot
            anchors.fill: parent
            color: "#808080"
        }
        FrameAnimation {
            running: true
            onTriggered: { dot.opacity = 0.5 + (currentFrame % 2) * 0.1; console.info("F", Date.now()); }
        }
    }
}
