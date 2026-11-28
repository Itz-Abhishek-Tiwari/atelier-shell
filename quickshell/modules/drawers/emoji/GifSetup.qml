import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import qs.components
import qs.config
import ".."

// Moved out of EmojiOverlay.qml.
ColumnLayout {
    property var root: null    // passed in from EmojiOverlay.qml
    property var search: null    // passed in from EmojiOverlay.qml
    visible: root.tab === "gifs" && (!root.hasKey || root.editingKey)
    Layout.fillWidth: true
    Layout.fillHeight: true
    spacing: Atelier.space3
    Item { Layout.fillHeight: true }
    Text {
        Layout.alignment: Qt.AlignHCenter
        text: "󰵸"
        font.family: Atelier.font; font.pixelSize: 30; color: Atelier.pink
    }
    Text {
        Layout.alignment: Qt.AlignHCenter
        Layout.maximumWidth: 440
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.WordWrap
        text: "GIF search needs a free API key from GIPHY or Tenor. Get one, paste it here, and it stays on this computer (in ~/.config/atelier/settings.json)."
        font.family: Atelier.fontUi; font.pixelSize: Atelier.fsMd; color: Atelier.subtext
    }
    RowLayout {
        Layout.alignment: Qt.AlignHCenter
        spacing: 6
        Repeater {
            model: [{ id: "giphy", label: "GIPHY" }, { id: "tenor", label: "Tenor" }]
            Chip {
                required property var modelData
                text: modelData.label
                tint: Settings.emoji.gifProvider === modelData.id ? Atelier.pink : Atelier.overlay1
                interactive: true
                implicitHeight: 30
                onClicked: Settings.emoji.gifProvider = modelData.id
            }
        }
        Chip { icon: "󰖟"; text: "Get a free key"; tint: Atelier.blue; interactive: true; implicitHeight: 30; onClicked: root.openUrl(root.keyUrl) }
    }
    Rectangle {
        Layout.alignment: Qt.AlignHCenter
        implicitWidth: 440
        implicitHeight: 34
        radius: Atelier.radiusLg
        color: Atelier.container
        border.width: 1
        border.color: keyIn.activeFocus ? Qt.alpha(Atelier.pink, 0.6) : Atelier.outline
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Atelier.space3
            anchors.rightMargin: Atelier.space1
            spacing: Atelier.space2
            Text { text: "󰌆"; font.family: Atelier.font; font.pixelSize: Atelier.fsLg; color: Atelier.subtext }
            TextInput {
                id: keyIn
                Layout.fillWidth: true
                text: Settings.emoji.gifKey
                font.family: Atelier.font; font.pixelSize: Atelier.fsSm
                color: Atelier.text
                clip: true
                selectByMouse: true
                echoMode: activeFocus ? TextInput.Normal : TextInput.Password
                Keys.onReturnPressed: saveKey.clicked()
                Keys.onEscapePressed: { root.editingKey = false; search.forceActiveFocus(); }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: !keyIn.text
                    text: "Paste your API key"
                    font.family: Atelier.fontUi; font.pixelSize: Atelier.fsMd; color: Atelier.subtext; opacity: 0.6
                }
            }
            Chip {
                id: saveKey
                text: "Save"; icon: "󰄬"; tint: Atelier.pink; interactive: true; implicitHeight: 26
                onClicked: {
                    Settings.emoji.gifKey = keyIn.text.trim();
                    root.editingKey = false;
                    root.gifError = "";
                    root.gifs = [];
                    Qt.callLater(root.loadGifs);
                    search.forceActiveFocus();
                }
            }
        }
    }
    Item { Layout.fillHeight: true }
}
