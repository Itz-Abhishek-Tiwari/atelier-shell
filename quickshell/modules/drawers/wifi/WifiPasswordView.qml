import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.components
import qs.config
import ".."

// Moved out of WifiOverlay.qml.
ColumnLayout {
    property var wifiOverlayRoot: null    // passed in from WifiOverlay.qml
    readonly property alias passInputItem: passInput      // used by WifiOverlay.qml
    anchors.fill: parent
    anchors.margins: Atelier.space4
    spacing: Atelier.space3
    visible: wifiOverlayRoot.promptPassword

    Text {
        text: "Password for " + wifiOverlayRoot.selectedSsid
        font.family: Atelier.fontUi
        font.pixelSize: Atelier.fsLg
        font.weight: Atelier.wStrong
        color: wifiOverlayRoot.colText
        Layout.fillWidth: true
        elide: Text.ElideRight
    }

    Text {
        visible: wifiOverlayRoot.errorText !== ""
        text: wifiOverlayRoot.errorText
        font.family: Atelier.fontUi
        font.pixelSize: Atelier.fsMd
        color: Atelier.red
        Layout.fillWidth: true
    }

    Rectangle {
        Layout.fillWidth: true
        height: 40
        radius: Atelier.radiusMd
        color: wifiOverlayRoot.colContainer
        border.color: wifiOverlayRoot.colBorder
        border.width: 1

        TextInput {
            id: passInput
            anchors.fill: parent
            anchors.leftMargin: Atelier.space3
            anchors.rightMargin: 40
            verticalAlignment: TextInput.AlignVCenter
            font.family: Atelier.fontUi
            font.pixelSize: Atelier.fsLg
            color: wifiOverlayRoot.colText
            echoMode: wifiOverlayRoot.showPassword ? TextInput.Normal : TextInput.Password
            clip: true
            selectByMouse: true

            Text {
                text: "Enter Wi-Fi password..."
                font.family: Atelier.fontUi
                font.pixelSize: Atelier.fsMd
                color: wifiOverlayRoot.colSubtext
                opacity: 0.6
                visible: !passInput.text
                anchors.verticalCenter: parent.verticalCenter
            }

            Keys.onReturnPressed: wifiOverlayRoot.submitPassword()
            Keys.onEscapePressed: { wifiOverlayRoot.promptPassword = false; wifiOverlayRoot.errorText = ""; }
        }

        // show / hide password
        Rectangle {
            width: 28; height: 28
            radius: Atelier.radiusMd
            anchors.right: parent.right
            anchors.rightMargin: 6
            anchors.verticalCenter: parent.verticalCenter
            color: eyeMa.containsMouse ? wifiOverlayRoot.colContainer : "transparent"
            Behavior on color { CAnim {} }
            scale: Atelier.zoom(eyeMa.pressed ? 0.86 : (eyeMa.containsMouse ? 1.18 : 1.0))
            Behavior on scale { Anim { type: "fastSpatial" } }

            Text {
                anchors.centerIn: parent
                text: wifiOverlayRoot.showPassword ? "\u{F06D1}" : "\u{F0208}"   // eye-off / eye
                font.family: Atelier.fontUi
                font.pixelSize: Atelier.fsXl
                color: wifiOverlayRoot.showPassword ? wifiOverlayRoot.colPrimary : wifiOverlayRoot.colSubtext
                Behavior on color { CAnim {} }
            }

            MouseArea {
                id: eyeMa
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    wifiOverlayRoot.showPassword = !wifiOverlayRoot.showPassword;
                    passInput.forceActiveFocus();
                }
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: Atelier.space2

        Rectangle {
            Layout.fillWidth: true
            height: 34
            radius: Atelier.radiusMd
            color: "transparent"
            StateLayer { mouseArea: cancelMa }

            Text {
                anchors.centerIn: parent
                text: "Cancel"
                font.family: Atelier.fontUi
                font.pixelSize: Atelier.fsMd
                color: wifiOverlayRoot.colSubtext
            }

            MouseArea {
                id: cancelMa
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: { wifiOverlayRoot.promptPassword = false; wifiOverlayRoot.errorText = ""; }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            height: 34
            radius: Atelier.radiusMd
            color: Atelier.fill(wifiOverlayRoot.colPrimary)

            Text {
                anchors.centerIn: parent
                text: "Connect"
                font.family: Atelier.fontUi
                font.pixelSize: Atelier.fsMd
                font.weight: Atelier.wStrong
                color: wifiOverlayRoot.colOnPrimary
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: wifiOverlayRoot.submitPassword()
            }
        }
    }
}
