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
    id: bottomBar
    property var camRoot: null    // passed in from CameraOverlay.qml
    property var win: null    // passed in from CameraOverlay.qml
    readonly property alias thumbPopItem: thumbPop      // used by CameraOverlay.qml
    readonly property alias thumbItem: thumb      // used by CameraOverlay.qml
    anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
    anchors.leftMargin: 22; anchors.rightMargin: 22; anchors.bottomMargin: Atelier.space4
    height: 118

    // zoom pills (iPhone-camera style), photo mode only
    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.top; anchors.bottomMargin: Atelier.space1
        visible: opacity > 0
        opacity: win.canZoom && win.showing ? 1 : 0
        Behavior on opacity { Anim { type: "effects" } }
        width: zRow.implicitWidth + 8; height: 34; radius: Atelier.radiusLg
        color: Qt.rgba(0, 0, 0, 0.38)
        Row {
            id: zRow
            anchors.centerIn: parent
            spacing: 2
            Repeater {
                model: [1, 2, 3]
                Rectangle {
                    // the pill nearest the current zoom shows the exact value
                    readonly property bool near: modelData === (win.zoom < 1.5 ? 1 : win.zoom < 2.5 ? 2 : 3)
                    width: near ? 40 : 28; height: 28; radius: Atelier.radiusMd
                    color: near ? Qt.rgba(0, 0, 0, 0.55) : "transparent"
                    Behavior on width { Anim { type: "fastSpatial" } }
                    Text {
                        anchors.centerIn: parent
                        text: parent.near ? (Math.abs(win.zoom - Math.round(win.zoom)) < 0.05 ? Math.round(win.zoom) : win.zoom.toFixed(1)) + "×" : modelData
                        font.family: Atelier.font; font.pixelSize: parent.near ? 12 : 11; font.bold: parent.near
                        color: parent.near ? Atelier.yellow : "white"
                        Behavior on color { CAnim {} }
                    }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: win.setZoom(modelData) }
                }
            }
        }
    }

    // PHOTO · VIDEO
    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        spacing: 22
        opacity: win.recording ? 0 : 1
        Behavior on opacity { Anim { type: "effects" } }
        Repeater {
            model: [{ id: "photo", label: "PHOTO" }, { id: "video", label: "VIDEO" }]
            Text {
                text: modelData.label
                font.family: Atelier.fontUi; font.pixelSize: Atelier.fsMd; font.weight: Atelier.wStrong; font.letterSpacing: 1.6
                color: win.mode === modelData.id ? Atelier.yellow : Qt.rgba(1, 1, 1, 0.75)
                Behavior on color { CAnim {} }
                MouseArea { anchors.fill: parent; anchors.margins: -8; cursorShape: Qt.PointingHandCursor
                    enabled: !win.recording; onClicked: win.mode = modelData.id }
            }
        }
    }

    // last shot → gallery
    Item {
        id: thumb
        anchors.left: parent.left; anchors.bottom: parent.bottom; anchors.bottomMargin: Atelier.space2
        width: 54; height: 54
        visible: camRoot.lastShot !== ""
        opacity: win.recording ? 0.4 : 1
        scale: Atelier.zoom(thMa.pressed ? 0.9 : (thMa.containsMouse ? 1.06 : 1))
        Behavior on scale { Anim { type: "fastSpatial" } }
        ClippingRectangle {
            anchors.fill: parent
            radius: Atelier.radiusMd
            color: Qt.rgba(1, 1, 1, 0.1)
            border.width: 2; border.color: Qt.rgba(1, 1, 1, 0.85)
            Image {
                anchors.fill: parent
                readonly property var hit: win.shots.find(s => s.path === camRoot.lastShot)
                readonly property string src: camRoot.lastIsVideo ? (hit ? hit.thumb : "") : camRoot.lastShot
                source: src ? "file://" + src + "?t=" + camRoot.shotStamp : ""
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                sourceSize.width: 108; sourceSize.height: 108
            }
            Text { anchors.centerIn: parent; visible: camRoot.lastIsVideo; text: "\u{F040A}"; font.family: Atelier.font; font.pixelSize: Atelier.iconMd; color: "white"
                style: Text.Outline; styleColor: Qt.rgba(0, 0, 0, 0.4) }
        }
        SequentialAnimation on scale {
            id: thumbPop; running: false
            NumberAnimation { from: 0.6; to: 1.08; duration: Atelier.ms(220); easing.type: Easing.BezierSpline; easing.bezierCurve: Atelier.m3.emphasizedDecel }
            NumberAnimation { to: 1; duration: Atelier.durFast }
        }
        MouseArea { id: thMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
            onClicked: win.openGallery(0) }
    }

    // shutter
    Item {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        width: 76; height: 76
        opacity: win.showing || win.recording ? 1 : 0.4
        Rectangle {
            anchors.fill: parent; radius: width / 2
            color: "transparent"; border.width: 4; border.color: "white"
        }
        Rectangle {
            anchors.centerIn: parent
            width: win.recording ? 28 : 60; height: width
            radius: win.recording ? 7 : width / 2
            color: win.mode === "video" ? Atelier.red : "white"
            scale: Atelier.zoom(shMa.pressed ? 0.86 : (shMa.containsMouse ? 0.96 : 1))
            Behavior on width { Anim { type: "fastSpatial" } }
            Behavior on radius { Anim { type: "fastSpatial" } }
            Behavior on color { CAnim {} }
            Behavior on scale { Anim { type: "fastSpatial" } }
        }
        MouseArea { id: shMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: win.shutter() }
    }

    // switch camera
    Rectangle {
        // laptop ↔ iPhone, or on a device with its own cameras (Settings.phone.ownCamera) front ↔ back
        visible: Settings.phone.webcam || camRoot.ownCamera !== ""
        anchors.right: parent.right; anchors.bottom: parent.bottom; anchors.bottomMargin: Atelier.space2
        width: 54; height: 54; radius: 27
        color: swMa.containsMouse ? Qt.rgba(0, 0, 0, 0.6) : Qt.rgba(0, 0, 0, 0.42)
        border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.22)
        opacity: win.recording ? 0.4 : 1
        Text { anchors.centerIn: parent; text: "󰓡"; font.family: Atelier.font; font.pixelSize: 22; color: "white"
            rotation: (camRoot.ownCamera !== "" ? camRoot.ownFacing === "back" : win.source === "iphone") ? 180 : 0
            Behavior on rotation { Anim { type: "spatial" } } }
        MouseArea { id: swMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
            onClicked: camRoot.ownCamera !== "" ? camRoot.switchOwn()
                                                : win.pickSource(win.source === "iphone" ? "laptop" : "iphone") }
    }
}
