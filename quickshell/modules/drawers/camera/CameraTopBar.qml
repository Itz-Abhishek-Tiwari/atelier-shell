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

// Moved out of CameraOverlay.qml.
Item {
    id: topBar
    property var camRoot: null    // passed in from CameraOverlay.qml
    readonly property var _cameraOverlayP: camRoot   // handed to children (`camRoot: camRoot` would bind theirs to itself)
    property var camera: null    // passed in from CameraOverlay.qml
    property var recorder: null    // passed in from CameraOverlay.qml
    property var win: null    // passed in from CameraOverlay.qml
    anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
    anchors.margins: 14
    height: 36

    // source switch (segmented)
    Rectangle {
        id: seg
        visible: Settings.phone.webcam          // a phone has only its own camera: nothing to switch
        anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter
        width: segRow.implicitWidth + 8; height: 36; radius: Atelier.radiusLg
        color: Qt.rgba(0, 0, 0, 0.42)
        border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.12)
        opacity: win.recording ? 0.45 : 1
        // sliding highlight
        Rectangle {
            y: 4; height: 28; radius: Atelier.radiusMd; color: "white"
            x: 4 + (win.source === "iphone" ? lapSeg.width : 0)
            width: win.source === "iphone" ? iphSeg.width : lapSeg.width
            Behavior on x { Anim { type: "fastSpatial" } }
            Behavior on width { Anim { type: "fastSpatial" } }
        }
        Row {
            id: segRow
            x: 4; y: 4
            SegBtn { camRoot: _cameraOverlayP; id: lapSeg; key: "laptop"; glyph: "󰌢"; label: "Laptop" }
            SegBtn { camRoot: _cameraOverlayP; id: iphSeg; key: "iphone"; glyph: "󰄜"; label: PhoneCam.live && win.source === "iphone" ? "iPhone · " + PhoneCam.linkLabel : "iPhone" }
        }
    }

    // format badge (what's actually being captured), or the REC pill
    Rectangle {
        anchors.centerIn: parent
        visible: !win.recording && win.showing && fmtText.text !== ""
        width: fmtText.implicitWidth + 22; height: 26; radius: Math.min(height / 2, Atelier.radiusSm)
        color: Qt.rgba(0, 0, 0, 0.42)
        border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.12)
        Text {
            id: fmtText
            anchors.centerIn: parent
            readonly property var f: camera.cameraFormat
            text: f && f.resolution.width > 0
                ? f.resolution.width + "×" + f.resolution.height + " · " + Math.round(f.maxFrameRate) + " fps"
                  + (win.zoom > 1.01 ? " · " + win.zoom.toFixed(1) + "×" : "")
                : ""
            font.family: Atelier.font; font.pixelSize: Atelier.fsSm; color: Qt.rgba(1, 1, 1, 0.85)
        }
    }
    Rectangle {
        anchors.centerIn: parent
        visible: win.recording
        width: recRow.implicitWidth + 24; height: 32; radius: Atelier.radiusLg
        color: Atelier.red
        Row {
            id: recRow
            anchors.centerIn: parent
            spacing: Atelier.space2
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: 8; height: 8; radius: 4; color: "white"
                SequentialAnimation on opacity {
                    running: win.recording; loops: Animation.Infinite
                    NumberAnimation { to: 0.25; duration: 600 } NumberAnimation { to: 1; duration: 600 }
                }
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                readonly property int s: Math.floor(recorder.duration / 1000)
                text: String(Math.floor(s / 60)).padStart(2, "0") + ":" + String(s % 60).padStart(2, "0")
                font.family: Atelier.font; font.pixelSize: Atelier.iconSm; font.bold: true; color: "white"
            }
        }
    }

    // tools
    Row {
        anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
        spacing: Atelier.space2
        ToolBtn { camRoot: _cameraOverlayP; glyph: "\u{F00DF}"; on: win.showAdjust; tip: "Adjust (B)"; onClicked: win.showAdjust = !win.showAdjust }
        ToolBtn { camRoot: _cameraOverlayP; glyph: "󰔛"; on: win.timer > 0; badge: win.timer ? win.timer + "s" : ""
            tip: "Timer (T)"; onClicked: win.timer = win.timer === 0 ? 3 : (win.timer === 3 ? 10 : 0) }
        ToolBtn { camRoot: _cameraOverlayP; glyph: "󰋁"; on: camRoot.grid; tip: "Grid (G)"; onClicked: camRoot.grid = !camRoot.grid }
        ToolBtn { camRoot: _cameraOverlayP; glyph: "󰯎"; on: win.mirror; tip: "Mirror (M)"; onClicked: win.mirror = !win.mirror }
        ToolBtn { camRoot: _cameraOverlayP; glyph: "\u{F02D7}"; on: win.showHelp; tip: "Shortcuts (?)"; onClicked: win.showHelp = !win.showHelp }
    }
}
