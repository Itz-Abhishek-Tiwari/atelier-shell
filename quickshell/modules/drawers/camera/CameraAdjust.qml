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
Rectangle {
    id: adjust
    property var camRoot: null    // passed in from CameraOverlay.qml
    property var topBar: null    // passed in from CameraOverlay.qml
    property var win: null    // passed in from CameraOverlay.qml
    anchors.right: parent.right; anchors.top: topBar.bottom
    anchors.rightMargin: 14; anchors.topMargin: 10
    width: 300
    height: adjCol.implicitHeight + 28
    radius: Atelier.radiusLg
    color: Qt.rgba(0, 0, 0, 0.62)
    border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.12)
    visible: opacity > 0
    opacity: win.showAdjust ? 1 : 0
    scale: win.showAdjust ? 1 : 0.94
    transformOrigin: Item.TopRight
    Behavior on opacity { Anim { type: "effects" } }
    Behavior on scale { Anim { type: "fastSpatial" } }
    MouseArea { anchors.fill: parent }     // don't let clicks reach the picture

    Column {
        id: adjCol
        x: 14; y: 14
        width: parent.width - 28
        spacing: Atelier.space3

        Text {
            text: win.source === "iphone" ? "iPhone camera" : "Laptop camera"
            font.family: Atelier.fontUi; font.pixelSize: Atelier.fsLg; font.weight: Atelier.wStrong; color: "white"
        }

        // brightness
        Column {
            width: parent.width
            spacing: Atelier.space2
            visible: win.source === "laptop" && win.brVal >= 0
            RowLayout {
                width: parent.width
                Text { text: "\u{F00DF}"; font.family: Atelier.font; font.pixelSize: Atelier.iconSm; color: Atelier.yellow }
                Text { text: "Brightness"; Layout.fillWidth: true
                    font.family: Atelier.fontUi; font.pixelSize: Atelier.fsMd; color: Qt.rgba(1, 1, 1, 0.85) }
                Text {
                    visible: win.brVal !== win.brDef
                    text: "Reset"
                    font.family: Atelier.fontUi; font.pixelSize: Atelier.fsSm; font.underline: rsMa.containsMouse; color: Qt.rgba(1, 1, 1, 0.65)
                    MouseArea { id: rsMa; anchors.fill: parent; anchors.margins: -6; hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor; onClicked: win.setBrightness(win.brDef) }
                }
            }
            Item {
                id: brTrack
                width: parent.width; height: 18
                readonly property real frac: win.brMax > win.brMin ? (win.brVal - win.brMin) / (win.brMax - win.brMin) : 0
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width; height: 6; radius: 3
                    color: Qt.rgba(1, 1, 1, 0.16)
                    Rectangle {
                        width: Math.max(6, parent.width * brTrack.frac); height: parent.height; radius: 3
                        gradient: Gradient {
                            orientation: Gradient.Horizontal
                            GradientStop { position: 0; color: Qt.alpha(Atelier.yellow, 0.55) }
                            GradientStop { position: 1; color: Atelier.yellow }
                        }
                    }
                }
                Rectangle {
                    width: 16; height: 16; radius: Atelier.radiusSm; color: "white"
                    anchors.verticalCenter: parent.verticalCenter
                    x: (parent.width - width) * brTrack.frac
                    scale: Atelier.zoom(brMa.pressed ? 1.2 : 1)
                    Behavior on scale { Anim { type: "fastSpatial" } }
                }
                MouseArea {
                    id: brMa
                    anchors.fill: parent; anchors.margins: -6
                    cursorShape: Qt.PointingHandCursor
                    function set(mx) { win.setBrightness(win.brMin + Math.max(0, Math.min(1, (mx - 6) / brTrack.width)) * (win.brMax - win.brMin)); }
                    onPressed: (m) => set(m.x)
                    onPositionChanged: (m) => { if (pressed) set(m.x); }
                }
            }
        }

        // resolution
        Column {
            width: parent.width
            spacing: Atelier.space2
            visible: win.source === "laptop" && win.sizes.length > 1
            Text { text: "Resolution"; font.family: Atelier.fontUi; font.pixelSize: Atelier.fsMd; color: Qt.rgba(1, 1, 1, 0.85) }
            Flow {
                width: parent.width
                spacing: 6
                Repeater {
                    model: win.sizes
                    Rectangle {
                        readonly property bool on: (camRoot.laptopWidth === 0 && index === 0) || camRoot.laptopWidth === modelData.w
                        width: rsText.implicitWidth + 20; height: 28; radius: Atelier.radiusMd
                        color: on ? "white" : (rsChip.containsMouse ? Qt.rgba(1, 1, 1, 0.16) : Qt.rgba(1, 1, 1, 0.08))
                        border.width: on ? 0 : 1; border.color: Qt.rgba(1, 1, 1, 0.14)
                        Behavior on color { CAnim {} }
                        Text { id: rsText; anchors.centerIn: parent
                            text: modelData.h + "p" + (modelData.fps !== 30 ? " " + modelData.fps : "")
                            font.family: Atelier.font; font.pixelSize: Atelier.fsSm; color: parent.on ? win.inkOnLight : "white" }
                        MouseArea { id: rsChip; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            enabled: !win.recording
                            onClicked: camRoot.laptopWidth = index === 0 ? 0 : modelData.w }
                    }
                }
            }
        }

        Text {
            width: parent.width; wrapMode: Text.WordWrap
            visible: win.source === "iphone"
            text: "Lens, resolution, focus and exposure are set in the DroidCam app on the iPhone."
                + (PhoneCam.live ? "\nConnected over " + PhoneCam.linkLabel + "." : "")
            font.family: Atelier.fontUi; font.pixelSize: Atelier.fsMd; lineHeight: 1.15; color: Qt.rgba(1, 1, 1, 0.75)
        }
        Text {
            width: parent.width; wrapMode: Text.WordWrap
            visible: win.source === "laptop" && win.brVal < 0 && win.sizes.length <= 1
            text: "This camera has no adjustable settings."
            font.family: Atelier.fontUi; font.pixelSize: Atelier.fsMd; color: Qt.rgba(1, 1, 1, 0.75)
        }
    }
}
