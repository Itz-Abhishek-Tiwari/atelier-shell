import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets
import qs.components
import qs.config
import qs.services
import ".."

// Moved out of LauncherOverlay.qml.
RowLayout {
    property var chatProcess: null    // passed in from LauncherOverlay.qml
    property var launchRoot: null    // passed in from LauncherOverlay.qml
    property var resultsList: null    // passed in from LauncherOverlay.qml
    readonly property alias searchInputItem: searchInput      // used by LauncherOverlay.qml
    Layout.fillWidth: true
    Layout.preferredHeight: 44
    spacing: Atelier.space3

    Text {
        text: {
            var c = launchRoot.query.trim()[0];
            return c === "=" ? "󰃬" : c === "?" ? "󰖟" : c === ">" ? "󱓞" : c === "$" ? "󰆍" : "󰍉";
        }
        font.family: Atelier.fontUi
        font.pixelSize: Atelier.iconMd
        color: launchRoot.colMauve
        Layout.alignment: Qt.AlignVCenter
    }

    TextInput {
        id: searchInput
        Layout.fillWidth: true
        font.family: Atelier.fontUi
        font.pixelSize: Atelier.iconSm
        font.weight: Atelier.wStrong
        color: launchRoot.colText
        selectByMouse: true
        clip: true
        focus: true

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: !searchInput.text
            text: "Search apps, actions, or calculate…"
            font.family: Atelier.fontUi
            font.pixelSize: Atelier.fsLg
            color: launchRoot.colSubtext
            opacity: 0.6
        }

        Keys.onEscapePressed: launchRoot.close()
        // List grows upward, so Up moves away from the search field
        Keys.onUpPressed: resultsList.incrementCurrentIndex()
        Keys.onDownPressed: resultsList.decrementCurrentIndex()
        Keys.onTabPressed: resultsList.incrementCurrentIndex()
        Keys.onBacktabPressed: resultsList.decrementCurrentIndex()
        Keys.onReturnPressed: launchRoot.activate(resultsList.currentIndex)
        Keys.onEnterPressed: launchRoot.activate(resultsList.currentIndex)
    }

    // Prefix hints while empty, clear button while typing
    Text {
        visible: !searchInput.text
        Layout.alignment: Qt.AlignVCenter
        text: "= calc   ? web   ?? / ??? / ???? Codex · Claude · Gemini   > actions   $ run"
        font.family: Atelier.fontUi
        font.pixelSize: Atelier.fsMicro
        color: launchRoot.colSubtext
        opacity: 0.55
    }

    Chip {
        visible: chatProcess.running
        interactive: !launchRoot.cancellingAnswer
        tint: Atelier.red
        text: launchRoot.cancellingAnswer ? "Cancelling…" : "Cancel"
        onClicked: {
            launchRoot.cancellingAnswer = true;
            chatProcess.signal(15); // SIGTERM, forwarded to Codex by timeout
            searchInput.forceActiveFocus();
        }
    }

    Rectangle {
        visible: searchInput.text.length > 0
        implicitWidth: 24
        implicitHeight: 24
        radius: Atelier.radiusMd
        color: clearMa.containsMouse ? launchRoot.colRowActive : "transparent"
        Layout.alignment: Qt.AlignVCenter

        Text {
            anchors.centerIn: parent
            text: "󰅖"
            font.family: launchRoot.fontMono
            font.pixelSize: Atelier.fsMd
            color: launchRoot.colSubtext
        }

        MouseArea {
            id: clearMa
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: { searchInput.text = ""; searchInput.forceActiveFocus(); }
        }
    }
}
