import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import qs.components
import qs.config
import ".."

// Moved out of EmojiOverlay.qml.
GridView {
    id: gifGrid
    property var gifProc: null    // passed in from EmojiOverlay.qml
    property var root: null    // passed in from EmojiOverlay.qml
    visible: root.tab === "gifs" && root.hasKey && !root.editingKey
    Layout.fillWidth: true
    Layout.fillHeight: true
    clip: true
    cellWidth: Math.floor(width / 4)
    cellHeight: 112
    model: root.shownGifs
    boundsBehavior: Flickable.StopAtBounds
    highlightMoveDuration: 0
    SmoothWheel { flickable: gifGrid }
    delegate: Item {
        id: gifCell
        required property var modelData
        required property int index
        width: gifGrid.cellWidth
        height: gifGrid.cellHeight
        readonly property bool current: gifGrid.currentIndex === index
        readonly property bool live: gMa.containsMouse && root.animActive
        ClippingRectangle {
            anchors.fill: parent
            anchors.margins: 3
            radius: Atelier.radiusMd
            color: Atelier.container
            Image {             // still frame: cheap, the grid never animates as a whole
                anchors.fill: parent
                source: gifCell.modelData.still
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                sourceSize.width: 160
                sourceSize.height: 112
                visible: !(anim.status === AnimatedImage.Ready && gifCell.live)
            }
            AnimatedImage {     // plays only while the pointer is on it
                id: anim
                anchors.fill: parent
                source: gifCell.live ? gifCell.modelData.preview : ""
                playing: gifCell.live
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                visible: gifCell.live && status === AnimatedImage.Ready
            }
        }
        Rectangle {             // selection ring (outside the clip, so the picture never shifts)
            anchors.fill: parent
            anchors.margins: 3
            radius: Atelier.radiusMd
            color: "transparent"
            border.width: 2
            border.color: Atelier.pink
            visible: gifCell.current
        }
        MouseArea {
            id: gMa
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            cursorShape: Qt.PointingHandCursor
            onEntered: gifGrid.currentIndex = gifCell.index
            onClicked: (m) => m.button === Qt.RightButton ? root.copyGifFile(gifCell.modelData) : root.pickGif(gifCell.modelData)
        }
    }

    Text {
        anchors.centerIn: parent
        visible: gifGrid.count === 0
        horizontalAlignment: Text.AlignHCenter
        text: gifProc.running ? "Searching…"
            : root.gifError === "badkey" ? "The API key was refused. Check it with the key button above."
            : root.gifError === "offline" ? "No connection to " + (Settings.emoji.gifProvider === "tenor" ? "Tenor" : "GIPHY") + "."
            : root.gifError ? "Something went wrong: " + root.gifError
            : root.gifMode === "recent" && root.query === "" ? "GIFs you pick show up here"
            : "No GIFs found"
        font.family: Atelier.fontUi
        font.pixelSize: Atelier.fsMd
        color: Atelier.subtext
    }
}
