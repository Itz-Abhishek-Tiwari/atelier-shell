import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import qs.components
import qs.config
import ".."

// Moved out of EmojiOverlay.qml.
RowLayout {
    property var emojiGrid: null    // passed in from EmojiOverlay.qml
    property var gifDebounce: null    // passed in from EmojiOverlay.qml
    property var root: null    // passed in from EmojiOverlay.qml
    readonly property alias searchItem: search      // used by EmojiOverlay.qml
    Layout.fillWidth: true
    spacing: Atelier.space2

    Rectangle {           // segmented tabs
        implicitWidth: tabRow.implicitWidth + 8
        implicitHeight: 34
        radius: Atelier.radiusLg
        color: Atelier.container
        border.width: 1
        border.color: Atelier.outline
        RowLayout {
            id: tabRow
            anchors.centerIn: parent
            spacing: 2
            Repeater {
                model: [{ id: "emoji", icon: "󰞅", label: "Emoji", tint: Atelier.yellow },
                        { id: "gifs", icon: "󰵸", label: "GIFs", tint: Atelier.pink }]
                Rectangle {
                    required property var modelData
                    readonly property bool on: root.tab === modelData.id
                    implicitWidth: tRow.implicitWidth + 22
                    implicitHeight: 26
                    radius: Math.min(height / 2, Atelier.radiusSm)
                    color: on ? Qt.alpha(modelData.tint, 0.18) : "transparent"
                    Behavior on color { CAnim {} }
                    StateLayer { mouseArea: tMa }
                    RowLayout {
                        id: tRow
                        anchors.centerIn: parent
                        spacing: 6
                        Text { text: modelData.icon; font.family: Atelier.font; font.pixelSize: Atelier.fsLg; color: parent.parent.on ? modelData.tint : Atelier.subtext }
                        Text { text: modelData.label; font.family: Atelier.fontUi; font.pixelSize: Atelier.fsMd; font.weight: Atelier.wStrong; color: parent.parent.on ? Atelier.text : Atelier.subtext }
                    }
                    MouseArea { id: tMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.setTab(modelData.id) }
                }
            }
        }
    }

    Rectangle {           // search
        Layout.fillWidth: true
        implicitHeight: 34
        radius: Atelier.radiusLg
        color: Atelier.container
        border.width: 1
        border.color: search.activeFocus ? Qt.alpha(Atelier.accent, 0.5) : Atelier.outline
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Atelier.space3
            anchors.rightMargin: 10
            spacing: Atelier.space2
            Text { text: "󰍉"; font.family: Atelier.font; font.pixelSize: Atelier.fsLg; color: Atelier.subtext }
            TextInput {
                id: search
                Layout.fillWidth: true
                font.family: Atelier.fontUi
                font.pixelSize: Atelier.fsMd
                color: Atelier.text
                clip: true
                selectByMouse: true
                onTextChanged: {
                    emojiGrid.currentIndex = 0;
                    if (root.tab === "gifs") gifDebounce.restart();
                }
                Keys.onPressed: (e) => {
                    const g = root.activeGrid;
                    if (e.key === Qt.Key_Escape) {
                        if (e.isAutoRepeat || Date.now() - root.openedAt < 350) { e.accepted = true; return; }
                        if (text) text = ""; else if (root.editingKey) root.editingKey = false; else root.close();
                    } else if (e.key === Qt.Key_Tab || e.key === Qt.Key_Backtab) {
                        root.setTab(root.tab === "emoji" ? "gifs" : "emoji");
                    } else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) {
                        root.pickCurrent(e.modifiers & Qt.ShiftModifier);
                    } else if (e.key === Qt.Key_Down) g.moveCurrentIndexDown();
                    else if (e.key === Qt.Key_Up) g.moveCurrentIndexUp();
                    else if (e.key === Qt.Key_Right && (text === "" || cursorPosition === text.length)) g.moveCurrentIndexRight();
                    else if (e.key === Qt.Key_Left && (text === "" || cursorPosition === 0)) g.moveCurrentIndexLeft();
                    else return;
                    e.accepted = true;
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: !search.text
                    text: root.tab === "emoji" ? "Search emoji…  try “party” or “lol”"
                        : Settings.emoji.gifProvider === "tenor" ? "Search Tenor…" : "Search GIPHY…"
                    font.family: Atelier.fontUi
                    font.pixelSize: Atelier.fsMd
                    color: Atelier.subtext
                    opacity: 0.6
                }
            }
        }
    }

    Rectangle {           // skin tone (emoji) — click cycles
        visible: root.tab === "emoji"
        implicitWidth: 34; implicitHeight: 34; radius: Atelier.radiusLg
        color: Atelier.container
        StateLayer { mouseArea: toneMa }
        border.width: 1
        border.color: Atelier.outline
        Text { anchors.centerIn: parent; text: root.toneSwatches[Settings.emoji.tone] || "✋"; font.family: Atelier.fontEmoji; font.pixelSize: Atelier.iconMd }
        MouseArea {
            id: toneMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
            onClicked: Settings.emoji.tone = (Settings.emoji.tone + 1) % 6
        }
    }
    Rectangle {           // API key (GIFs)
        visible: root.tab === "gifs" && root.hasKey
        implicitWidth: 34; implicitHeight: 34; radius: Atelier.radiusLg
        color: keyMa.containsMouse || root.editingKey ? Atelier.containerHigh : Atelier.container
        border.width: 1
        border.color: Atelier.outline
        Text { anchors.centerIn: parent; text: "󰌆"; font.family: Atelier.font; font.pixelSize: Atelier.iconSm; color: Atelier.subtext }
        MouseArea { id: keyMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.editingKey = !root.editingKey }
    }
}
