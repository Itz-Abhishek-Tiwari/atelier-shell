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
    id: emojiGrid
    property var root: null    // passed in from EmojiOverlay.qml
    property var search: null    // passed in from EmojiOverlay.qml
    visible: root.tab === "emoji"
    Layout.fillWidth: true
    Layout.fillHeight: true
    clip: true
    readonly property int cols: Math.max(1, Math.floor(width / 46))
    cellWidth: Math.floor(width / cols)
    cellHeight: 46
    model: root.shownEmoji
    boundsBehavior: Flickable.StopAtBounds
    keyNavigationWraps: false
    highlightMoveDuration: 0
    cacheBuffer: 200
    SmoothWheel { flickable: emojiGrid }
    delegate: Item {
        id: ec
        required property var modelData
        required property int index
        width: emojiGrid.cellWidth
        height: emojiGrid.cellHeight
        readonly property bool current: emojiGrid.currentIndex === index
        Rectangle {
            anchors.fill: parent
            anchors.margins: 2
            radius: Atelier.radiusSm
            color: ec.current ? Qt.alpha(Atelier.yellow, 0.18) : "transparent"
            StateLayer { mouseArea: eMa }
        }
        Text {
            anchors.centerIn: parent
            text: root.glyph(ec.modelData)
            font.family: Atelier.fontEmoji
            font.pixelSize: 26
            scale: Atelier.zoom(eMa.pressed ? 0.86 : (eMa.containsMouse ? 1.15 : 1))
            Behavior on scale { Anim { type: "fastSpatial" } }
        }
        MouseArea {
            id: eMa
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onEntered: emojiGrid.currentIndex = ec.index
            onClicked: (m) => root.pickEmoji(ec.modelData, m.modifiers & Qt.ShiftModifier)
        }
    }

    Text {                 // empty states
        anchors.centerIn: parent
        visible: emojiGrid.count === 0
        horizontalAlignment: Text.AlignHCenter
        text: !root.emojiLoaded ? (root.emojiError ? "Couldn't download the emoji list.\nCheck the connection and open this again."
                                                    : "Loading emoji…")
            : root.query ? "No emoji for “" + search.text.trim() + "”"
            : "Emoji you pick show up here"
        font.family: Atelier.fontUi
        font.pixelSize: Atelier.fsMd
        color: Atelier.subtext
    }
}
