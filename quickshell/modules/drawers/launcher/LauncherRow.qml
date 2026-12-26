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

// One launcher result: icon tile, title + subtitle, and (on the selected row) what Enter does.
Item {
    id: row
    property var launchRoot: null    // passed in from LauncherOverlay.qml
    property var resultsList: null    // passed in from LauncherOverlay.qml
    required property var modelData
    required property int index
    readonly property bool isCurrent: resultsList.currentIndex === index
    readonly property color tint: modelData.kind === "app" || modelData.kind === "appGlyph" ? Atelier.accent : (modelData.color || Atelier.accent)

    width: resultsList.width
    height: launchRoot.rowHeight

    Rectangle {
        anchors.fill: parent
        radius: Atelier.radiusLg
        // selection is the fill alone: a 1-px border here sat 10 px from the icon tile and read as
        // a ring around it
        color: row.isCurrent ? Qt.alpha(row.tint, 0.13) : (rowMa.containsMouse ? launchRoot.colRowHover : "transparent")
        Behavior on color { CAnim {} }
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 10
        anchors.rightMargin: 12
        spacing: 14

        // Icon: app icon, or a tinted glyph tile for actions/calc/web
        Item {
            implicitWidth: 38
            implicitHeight: 38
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
                // concentric with the row's corner (row radius minus the 9-px inset), and a solid tone
                // of the icon's colour: a translucent one let the blurred wallpaper through (muddy grey)
                radius: Math.max(Atelier.radiusSm, Atelier.radiusLg - 9)
                color: row.modelData.color
                    ? Qt.tint(Atelier.isLight ? Atelier.base : Atelier.mantle, Qt.alpha(row.modelData.color, Atelier.isLight ? 0.2 : 0.17))
                    : "transparent"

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
            spacing: 2

            Text {
                Layout.fillWidth: true
                text: row.modelData.title
                font.family: Atelier.fontUi
                font.pixelSize: row.modelData.kind === "calc" ? Atelier.fsHead : Atelier.fsLg
                font.weight: Atelier.wStrong
                color: launchRoot.colText
                elide: Text.ElideRight
            }

            Text {
                Layout.fillWidth: true
                visible: text.length > 0
                text: row.modelData.subtitle || ""
                font.family: Atelier.fontUi
                font.pixelSize: Atelier.fsSm
                color: launchRoot.colSubtext
                opacity: 0.85
                elide: Text.ElideRight
            }
        }

        // only the selected row says what Enter does
        Rectangle {
            Layout.alignment: Qt.AlignVCenter
            visible: row.isCurrent
            implicitHeight: 24
            implicitWidth: tagRow.implicitWidth + 18
            radius: Math.min(height / 2, Atelier.radiusSm)
            color: Qt.alpha(row.tint, 0.16)
            Row {
                id: tagRow
                anchors.centerIn: parent
                spacing: 6
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: row.modelData.tag || ""
                    font.family: Atelier.fontUi
                    font.pixelSize: Atelier.fsSm
                    font.weight: Atelier.wStrong
                    color: row.tint
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "↵"
                    font.family: Atelier.fontUi
                    font.pixelSize: Atelier.fsSm
                    color: row.tint
                }
            }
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
