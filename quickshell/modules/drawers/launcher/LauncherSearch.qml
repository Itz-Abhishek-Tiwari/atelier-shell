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

// The launcher's search field: a pill with the mode glyph (search / calc / web / actions / run)
// on the left and Cancel / clear on the right. The prefix hints live under it in LauncherOverlay.
Rectangle {
    id: field
    property var chatProcess: null    // passed in from LauncherOverlay.qml
    property var launchRoot: null    // passed in from LauncherOverlay.qml
    property var resultsList: null    // passed in from LauncherOverlay.qml
    readonly property alias searchInputItem: searchInput      // used by LauncherOverlay.qml
    Layout.fillWidth: true
    Layout.preferredHeight: 50
    radius: Math.min(height / 2, Atelier.radiusLg)
    color: Atelier.containerHigh
    border.width: 1
    border.color: searchInput.activeFocus ? Qt.alpha(Atelier.accent, 0.5) : Atelier.outline
    Behavior on border.color { CAnim {} }

    readonly property string mode: {
        var t = launchRoot.query.trim();
        var c = t[0];
        return t.startsWith("??") ? "ask" : c === "=" ? "calc" : c === "?" ? "web" : c === ">" ? "actions" : c === "$" ? "run" : "";
    }
    readonly property var modeInfo: ({
        "":        { glyph: "󰍉", label: "",        tint: Atelier.accent },
        calc:      { glyph: "󰃬", label: "Calc",    tint: Atelier.yellow },
        web:       { glyph: "󰖟", label: "Web",     tint: Atelier.blue },
        ask:       { glyph: "󰭹", label: launchRoot.questionCli, tint: Atelier.teal },
        actions:   { glyph: "󱓞", label: "Actions", tint: Atelier.accent },
        run:       { glyph: "󰆍", label: "Run",     tint: Atelier.green }
    })
    readonly property var mi: modeInfo[mode]

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 8
        anchors.rightMargin: 8
        spacing: Atelier.space3

        // mode badge: a round glyph, widening into a labelled pill in a prefix mode
        Rectangle {
            Layout.alignment: Qt.AlignVCenter
            Layout.preferredHeight: 34
            Layout.preferredWidth: field.mode ? badgeRow.implicitWidth + 22 : 34
            radius: Math.min(height / 2, Atelier.radiusMd)
            color: Qt.alpha(field.mi.tint, 0.16)
            Behavior on Layout.preferredWidth { Anim { type: "fastSpatial" } }
            Behavior on color { CAnim {} }
            clip: true
            Row {
                id: badgeRow
                anchors.centerIn: parent
                spacing: 6
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: field.mi.glyph
                    font.family: Atelier.font
                    font.pixelSize: Atelier.iconMd
                    color: field.mi.tint
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: field.mode !== ""
                    text: field.mi.label
                    font.family: Atelier.fontUi
                    font.pixelSize: Atelier.fsSm
                    font.weight: Atelier.wStrong
                    color: field.mi.tint
                }
            }
        }

        TextInput {
            id: searchInput
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            font.family: Atelier.fontUi
            font.pixelSize: Atelier.fsXl
            font.weight: Atelier.wLabel
            color: launchRoot.colText
            selectionColor: Qt.alpha(Atelier.accent, 0.35)
            selectByMouse: true
            clip: true
            focus: true

            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: !searchInput.text
                text: "Search apps, actions, or calculate…"
                font.family: Atelier.fontUi
                font.pixelSize: Atelier.fsXl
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
            implicitWidth: 30
            implicitHeight: 30
            radius: Math.min(height / 2, Atelier.radiusMd)
            color: clearMa.containsMouse ? launchRoot.colRowActive : "transparent"
            Layout.alignment: Qt.AlignVCenter

            Text {
                anchors.centerIn: parent
                text: "󰅖"
                font.family: launchRoot.fontMono
                font.pixelSize: Atelier.fsLg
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
}
