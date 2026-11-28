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
    id: galleryView
    property var camRoot: null    // passed in from CameraOverlay.qml
    readonly property var _cameraOverlayP: camRoot   // handed to children (`camRoot: camRoot` would bind theirs to itself)
    property var win: null    // passed in from CameraOverlay.qml
    readonly property alias viewerItem: viewer      // used by CameraOverlay.qml
    anchors.fill: parent
    visible: camRoot.gallery

    // the photo / video
    Loader {
        id: viewer
        anchors.fill: parent
        anchors.topMargin: 64; anchors.bottomMargin: 96
        active: camRoot.gallery && !!win.shot
        sourceComponent: win.shot && win.shot.type === "video" ? videoView : photoView
    }
    Component { id: photoView; PhotoView { camRoot: _cameraOverlayP } }
    Component { id: videoView; VideoView { camRoot: _cameraOverlayP } }

    // prev / next
    Repeater {
        model: [-1, 1]
        Rectangle {
            anchors.verticalCenter: viewer.verticalCenter
            x: modelData < 0 ? 14 : galleryView.width - width - 14
            width: 40; height: 40; radius: 20
            visible: win.shots.length > 1
            color: navMa.containsMouse ? Qt.rgba(0, 0, 0, 0.6) : Qt.rgba(0, 0, 0, 0.38)
            border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.16)
            Text { anchors.centerIn: parent; text: modelData < 0 ? "\u{F0141}" : "\u{F0142}"
                font.family: Atelier.font; font.pixelSize: 22; color: "white" }
            MouseArea { id: navMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                onClicked: win.step(modelData) }
        }
    }

    // top bar: back · counter + date · actions
    Item {
        anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
        anchors.margins: 14
        height: 36

        Rectangle {
            anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter
            width: backRow.implicitWidth + 26; height: 36; radius: Atelier.radiusLg
            color: backMa.containsMouse ? Qt.rgba(1, 1, 1, 0.16) : Qt.rgba(1, 1, 1, 0.08)
            border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.14)
            Behavior on color { CAnim {} }
            Row {
                id: backRow
                anchors.centerIn: parent
                spacing: 7
                Text { anchors.verticalCenter: parent.verticalCenter; text: "\u{F004D}"; font.family: Atelier.font; font.pixelSize: Atelier.fsXl; color: "white" }
                Text { anchors.verticalCenter: parent.verticalCenter; text: "Camera"
                    font.family: Atelier.fontUi; font.pixelSize: Atelier.fsMd; font.weight: Atelier.wStrong; color: "white" }
            }
            MouseArea { id: backMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: win.closeGallery() }
        }

        Column {
            anchors.centerIn: parent
            spacing: 1
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: win.shots.length ? (win.shotIndex + 1) + " of " + win.shots.length : "No photos yet"
                font.family: Atelier.fontUi; font.pixelSize: Atelier.fsLg; font.weight: Atelier.wStrong; color: "white"
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                visible: text !== ""
                // Photo_2026-11-22_14-05-09.jpg → "22 Nov 2026 · 2:05 PM"
                text: {
                    if (!win.shot) return "";
                    const m = win.shot.path.match(/(\d{4})-(\d{2})-(\d{2})_(\d{2})-(\d{2})-(\d{2})/);
                    if (!m) return win.shot.path.split("/").pop();
                    const d = new Date(+m[1], +m[2] - 1, +m[3], +m[4], +m[5], +m[6]);
                    return Qt.formatDateTime(d, Atelier.clock24 ? "d MMM yyyy · H:mm" : "d MMM yyyy · h:mm AP");
                }
                font.family: Atelier.font; font.pixelSize: Atelier.fsMicro; color: Qt.rgba(1, 1, 1, 0.6)
            }
        }

        Row {
            anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
            spacing: Atelier.space2
            visible: !!win.shot
            ToolBtn { camRoot: _cameraOverlayP; glyph: "\u{F0003}"; tip: "AirDrop to iPhone"; visible: AirDrop.available; onClicked: AirDrop.send([win.shot.path]) }
            ToolBtn { camRoot: _cameraOverlayP; glyph: "\u{F018F}"; tip: "Copy (C)"; onClicked: win.copyShot() }
            ToolBtn { camRoot: _cameraOverlayP; glyph: "\u{F03CC}"; tip: "Open (O)"; onClicked: Quickshell.execDetached(["xdg-open", win.shot.path]) }
            ToolBtn { camRoot: _cameraOverlayP; glyph: "󰉋"; tip: "Folder"; onClicked: Quickshell.execDetached(["xdg-open", camRoot.dir]) }
            ToolBtn { camRoot: _cameraOverlayP; glyph: "\u{F0A7A}"; tip: "Delete (Del)"; danger: true; onClicked: win.trashShot() }
        }
    }

    // filmstrip
    ListView {
        id: strip
        anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
        anchors.leftMargin: 14; anchors.rightMargin: 14; anchors.bottomMargin: Atelier.space4
        height: 64
        orientation: ListView.Horizontal
        spacing: Atelier.space2
        clip: true
        model: win.shots
        currentIndex: win.shotIndex
        highlightMoveDuration: 220
        preferredHighlightBegin: width / 2 - 32; preferredHighlightEnd: width / 2 + 32
        highlightRangeMode: ListView.ApplyRange
        delegate: Item {
            width: 64; height: 64
            readonly property bool cur: index === win.shotIndex
            scale: cur ? 1 : (tMa.containsMouse ? 0.96 : 0.9)
            opacity: cur ? 1 : 0.7
            Behavior on scale { Anim { type: "fastSpatial" } }
            Behavior on opacity { Anim { type: "effects" } }
            ClippingRectangle {
                anchors.fill: parent
                radius: Atelier.radiusMd
                color: Qt.rgba(1, 1, 1, 0.08)
                border.width: parent.cur ? 2 : 0; border.color: "white"
                Image {
                    anchors.fill: parent
                    source: modelData.thumb ? "file://" + modelData.thumb + (modelData.type === "photo" ? "?t=" + camRoot.shotStamp : "") : ""
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    sourceSize.width: 128; sourceSize.height: 128
                }
                Text { anchors.centerIn: parent; visible: modelData.type === "video"; text: "\u{F040A}"
                    font.family: Atelier.font; font.pixelSize: Atelier.iconMd; color: "white"; style: Text.Outline; styleColor: Qt.rgba(0, 0, 0, 0.4) }
            }
            MouseArea { id: tMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: win.shotIndex = index }
        }
        WheelHandler {
            onWheel: (ev) => win.step(ev.angleDelta.y > 0 || ev.angleDelta.x > 0 ? -1 : 1)
        }
    }

    // status toast (gallery)
    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top; anchors.topMargin: 62
        visible: win.status !== ""
        width: gsText.implicitWidth + 26; height: 34; radius: Atelier.radiusLg
        color: Qt.rgba(0, 0, 0, 0.6)
        border.width: 1; border.color: win.statusBad ? Qt.alpha(Atelier.red, 0.6) : Qt.rgba(1, 1, 1, 0.12)
        Text { id: gsText; anchors.centerIn: parent; text: win.status; font.family: Atelier.fontUi; font.pixelSize: Atelier.fsLg; color: "white" }
    }
}
