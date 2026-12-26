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
Column {
    id: waitBox
    property var camRoot: null    // passed in from CameraOverlay.qml
    property var devices: null    // passed in from CameraOverlay.qml
    property var win: null    // passed in from CameraOverlay.qml
    anchors.centerIn: parent
    anchors.verticalCenterOffset: -30
    spacing: 10
    visible: !win.showing
    readonly property bool iph: win.source === "iphone"
    readonly property bool own: camRoot.ownCamera !== ""          // the phone's own camera, via its helper
    readonly property bool failed: iph ? (PhoneCam.state === "error" || win.stuck)
        : (win.camError !== "" || win.slow || (own && camRoot.ownError !== ""))
    readonly property bool idle: iph && PhoneCam.state === "off"
    readonly property string title: !iph
        ? (own && camRoot.ownError !== "" ? "The camera couldn't start"
           : own && !camRoot.ownReady ? "Starting the camera…"
           : devices.videoInputs.length === 0 ? "No camera found"
           : win.camError !== "" ? "The camera couldn't start"
           : win.slow ? "The camera is taking a while"
           : "Starting the camera…")
        : win.stuck ? "Couldn't open the iPhone video"
        : PhoneCam.state === "error" ? PhoneCam.error
        : PhoneCam.state === "connecting" && PhoneCam.retries > 0 ? "Reconnecting to your iPhone (" + PhoneCam.retries + "/" + PhoneCam.maxRetries + ")…"
        : PhoneCam.state === "connecting" ? "Connecting to your iPhone" + (PhoneCam.linkLabel ? " · " + PhoneCam.linkLabel : "") + "…"
        : PhoneCam.live ? "Starting the iPhone camera…"
        : "Use your iPhone as the camera"
    readonly property string hint: !iph
        ? (own && camRoot.ownError !== "" ? camRoot.ownError
           : win.camError !== "" || win.slow ? "Another app may be using it. Close it, then retry." : "")
        : win.stuck ? "The stream is up but no video arrived. Retry, or reopen DroidCam."
        : PhoneCam.state === "error" || PhoneCam.state === "connecting" || idle
          ? "Open DroidCam on the iPhone and keep it unlocked · USB, hotspot or Wi-Fi"
        : ""

    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        width: 72; height: 72; radius: 36
        color: Qt.rgba(1, 1, 1, 0.07)
        border.width: 1; border.color: waitBox.failed ? Qt.alpha(Atelier.peach, 0.5) : Qt.rgba(1, 1, 1, 0.12)
        Text { anchors.centerIn: parent
            text: waitBox.failed ? "\u{F0028}" : (waitBox.iph ? "󰄜" : "󰌢")
            font.family: Atelier.font; font.pixelSize: 30
            color: waitBox.failed ? Atelier.peach : Qt.rgba(1, 1, 1, 0.75) }
        // spinner ring while connecting/starting
        Rectangle {
            anchors.fill: parent; anchors.margins: -5; radius: width / 2
            color: "transparent"; border.width: 2; border.color: Qt.rgba(1, 1, 1, 0.12)
            visible: !waitBox.failed && !waitBox.idle && devices.videoInputs.length > 0
            Rectangle {
                width: 10; height: 10; radius: 5; color: "white"
                x: parent.width / 2 - 5; y: -4
            }
            RotationAnimation on rotation { running: parent.visible && waitBox.visible && camRoot.visible; loops: Animation.Infinite; from: 0; to: 360; duration: 1100 }
        }
    }
    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        width: Math.min(460, implicitWidth); horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
        text: waitBox.title
        font.family: Atelier.fontUi; font.pixelSize: Atelier.fsXl; font.weight: Atelier.wLabel; color: "white"
    }
    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        visible: text !== ""
        width: Math.min(460, implicitWidth); horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
        text: waitBox.hint
        font.family: Atelier.fontUi; font.pixelSize: Atelier.fsMd; color: Qt.rgba(1, 1, 1, 0.6)
    }
    Item { width: 1; height: 2 }
    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        visible: waitBox.failed || (waitBox.iph && !PhoneCam.running)
        width: cbRow.implicitWidth + 36; height: 38; radius: Math.min(height / 2, Atelier.radiusSm)
        color: cbMa.containsMouse ? Qt.lighter(Atelier.selected, 1.1) : Atelier.selected
        scale: Atelier.zoom(cbMa.pressed ? 0.94 : 1)
        Behavior on scale { Anim { type: "fastSpatial" } }
        Row {
            id: cbRow
            anchors.centerIn: parent
            spacing: Atelier.space2
            Text { anchors.verticalCenter: parent.verticalCenter; text: waitBox.failed ? "\u{F0450}" : "󰄜"
                font.family: Atelier.font; font.pixelSize: Atelier.fsXl; color: Atelier.selectedInk }
            Text { anchors.verticalCenter: parent.verticalCenter
                text: waitBox.failed ? "Try again" : "Connect iPhone"
                font.family: Atelier.fontUi; font.pixelSize: Atelier.fsLg; font.weight: Atelier.wStrong; color: Atelier.selectedInk }
        }
        MouseArea { id: cbMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
            onClicked: waitBox.failed ? win.retry() : PhoneCam.start("drawer") }
    }
    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        visible: waitBox.iph && !win.recording
        text: "or use the laptop camera"
        font.family: Atelier.fontUi; font.pixelSize: Atelier.fsMd; font.underline: lcMa.containsMouse
        color: Qt.rgba(1, 1, 1, 0.7)
        MouseArea { id: lcMa; anchors.fill: parent; anchors.margins: -6; hoverEnabled: true
            cursorShape: Qt.PointingHandCursor; onClicked: win.pickSource("laptop") }
    }
}
