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
Item {
    id: row
    property var launchRoot: null    // passed in from LauncherOverlay.qml
    property var resultsList: null    // passed in from LauncherOverlay.qml
    required property var modelData
    required property int index
    readonly property bool isCurrent: resultsList.currentIndex === index

    width: resultsList.width
    height: launchRoot.rowHeight

    Rectangle {
        anchors.fill: parent
        radius: Atelier.radiusMd
        color: row.isCurrent ? launchRoot.colRowActive : (rowMa.containsMouse ? launchRoot.colRowHover : "transparent")
        Behavior on color { CAnim {} }
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 10
        anchors.rightMargin: Atelier.space3
        spacing: Atelier.space3

        // Icon: app icon, or a tinted glyph tile for actions/calc/web
        Item {
            implicitWidth: 34
            implicitHeight: 34
            Layout.alignment: Qt.AlignVCenter

            IconImage {
                anchors.fill: parent
                visible: row.modelData.kind === "app"
                source: row.modelData.icon || ""
                asynchronous: true
            }

            Rectangle {
                anchors.fill: parent
                visible: row.modelData.kind !== "app"
                radius: Atelier.radiusSm
                color: row.modelData.color ? Qt.alpha(row.modelData.color, 0.16) : "transparent"

                Text {
                    anchors.centerIn: parent
                    text: row.modelData.glyph || ""
                    font.family: launchRoot.fontMono
                    font.pixelSize: Atelier.iconMd
                    color: row.modelData.color || launchRoot.colText
                }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: 1

            Text {
                Layout.fillWidth: true
                text: row.modelData.title
                font.family: Atelier.fontUi
                font.pixelSize: row.modelData.kind === "calc" ? 15 : 13
                font.weight: Atelier.wStrong
                color: launchRoot.colText
                elide: Text.ElideRight
            }

            Text {
                Layout.fillWidth: true
                visible: text.length > 0
                text: row.modelData.subtitle || ""
                font.family: Atelier.fontUi
                font.pixelSize: Atelier.fsMicro
                color: launchRoot.colSubtext
                opacity: 0.8
                elide: Text.ElideRight
            }
        }

        Text {
            Layout.alignment: Qt.AlignVCenter
            text: row.isCurrent ? row.modelData.tag + "  ↵" : ""   // only the selected row says what Enter does
            font.family: Atelier.fontUi
            font.pixelSize: Atelier.fsMicro
            color: row.isCurrent ? launchRoot.colMauve : launchRoot.colSubtext
            Behavior on color { CAnim {} }
            opacity: row.isCurrent ? 1 : 0.6
        }
    }

    MouseArea {
        id: rowMa
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: launchRoot.activate(row.index)
        onPositionChanged: resultsList.currentIndex = row.index
    }
}
