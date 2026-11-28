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
    anchors.fill: parent
    anchors.margins: Atelier.space4
    spacing: 10
    visible: !wifiOverlayRoot.promptPassword

    // Title: Wireless
    Text {
        text: "Wi-Fi"
        font.family: Atelier.fontUi
        font.pixelSize: Atelier.fsXl
        font.weight: Atelier.wStrong
        color: wifiOverlayRoot.colText
    }

    // Toggle Row: Enabled
    RowLayout {
        Layout.fillWidth: true
        spacing: Atelier.space2

        Text {
            text: "Enabled"
            font.family: Atelier.fontUi
            font.pixelSize: Atelier.fsLg
            color: wifiOverlayRoot.colText
            Layout.fillWidth: true
        }

        // Sleek Pill Switch
        ToggleSwitch { id: switchPill; on: wifiOverlayRoot.wifiEnabled; onToggled: wifiOverlayRoot.toggleWifi() }
    }

    // Subtitle: X networks available
    Text {
        text: !wifiOverlayRoot.wifiEnabled ? "Wi-Fi is off"
            : (wifiOverlayRoot.scannedNetworks.length === 0 || wifiOverlayRoot.scanRetries > 0)
                ? (wifiOverlayRoot.scanRetries >= 8 ? "No networks found" : "Scanning…")
                : wifiOverlayRoot.scannedNetworks.length + (wifiOverlayRoot.scannedNetworks.length === 1 ? " network available" : " networks available")
        font.family: Atelier.fontUi
        font.pixelSize: Atelier.fsMd
        color: wifiOverlayRoot.colSubtext
    }

    // Divider line
    Rectangle {
        Layout.fillWidth: true
        height: 1
        color: wifiOverlayRoot.colBorder
    }

    // Networks List
    ListView {
        id: netList
        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true
        spacing: Atelier.space1
        boundsBehavior: Flickable.StopAtBounds

        model: wifiOverlayRoot.scannedNetworks.slice(0, 8)

        delegate: Item {
            id: netRow
            required property var modelData
            required property int index

            width: netList.width
            height: 38

            Rectangle {
                anchors.fill: parent
                radius: Atelier.radiusSm
                color: netRowMa.containsMouse ? wifiOverlayRoot.colContainer : "transparent"
                Behavior on color { CAnim {} }
            }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: Atelier.space2
                anchors.rightMargin: Atelier.space2
                spacing: Atelier.space2

                // Signal Strength Icon
                Text {
                    text: modelData.signal >= 75 ? "󰤨" : (modelData.signal >= 50 ? "󰤥" : (modelData.signal >= 25 ? "󰤢" : "󰤟"))
                    font.family: wifiOverlayRoot.fontMono
                    font.pixelSize: Atelier.iconSm
                    color: modelData.inUse ? wifiOverlayRoot.colPrimary : wifiOverlayRoot.colSubtext
                    Behavior on color { CAnim {} }
                }

                // Lock icon
                Text {
                    visible: Boolean(modelData.security && modelData.security.length > 0)
                    text: "󰌾"
                    font.family: wifiOverlayRoot.fontMono
                    font.pixelSize: Atelier.fsMicro
                    color: wifiOverlayRoot.colSubtext
                }

                // SSID Name
                Text {
                    text: modelData.ssid + (wifiOverlayRoot.busySsid === modelData.ssid ? "  · connecting…" : "")
                    font.family: Atelier.fontUi
                    font.pixelSize: Atelier.fsMd
                    font.bold: modelData.inUse
                    color: modelData.inUse ? wifiOverlayRoot.colPrimary : wifiOverlayRoot.colText
                    Behavior on color { CAnim {} }
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                }

                // Action button: says what it does (Connect / Disconnect) instead of a link icon
                Rectangle {
                    width: actLabel.implicitWidth + 18; height: 26
                    radius: Atelier.radiusSm
                    color: modelData.inUse
                        ? Atelier.fill(wifiOverlayRoot.colPrimary)   // fill + onFill ink: readable in every theme
                        : (actionMa.containsMouse ? Atelier.inkFaint : "transparent")
                    border.color: modelData.inUse ? "transparent" : Atelier.inkFaint
                    border.width: 1

                    Text {
                        anchors.centerIn: parent
                        id: actLabel
                        text: modelData.inUse ? "Disconnect" : "Connect"
                        font.family: Atelier.fontUi
                        font.pixelSize: Atelier.fsSm; font.weight: Atelier.wStrong
                        color: modelData.inUse ? wifiOverlayRoot.colOnPrimary : wifiOverlayRoot.colText
                        Behavior on color { CAnim {} }
                    }

                    MouseArea {
                        id: actionMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (modelData.inUse) {
                                wifiOverlayRoot.disconnectCurrent();
                            } else {
                                wifiOverlayRoot.connectToNetwork(modelData.ssid, modelData.security);
                            }
                        }
                    }
                }
            }

            MouseArea {
                id: netRowMa
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    if (modelData.inUse) {
                        wifiOverlayRoot.disconnectCurrent();
                    } else {
                        wifiOverlayRoot.connectToNetwork(modelData.ssid, modelData.security);
                    }
                }
            }
        }
    }

    // Bottom: Open Settings button
    Rectangle {
        Layout.fillWidth: true
        height: 36
        radius: Atelier.radiusMd
        color: settingsMa.containsMouse
            ? Qt.alpha(Atelier.accent, 0.22)
            : Qt.alpha(Atelier.accent, 0.14)
        border.color: Qt.alpha(Atelier.accent, 0.20)
        border.width: 1

        Row {
            anchors.centerIn: parent
            spacing: Atelier.space2

            Text {
                text: "󰒓"
                font.family: wifiOverlayRoot.fontMono
                font.pixelSize: Atelier.fsLg
                color: Atelier.accent
                anchors.verticalCenter: parent.verticalCenter
            }

            Text {
                text: "Open settings"
                font.family: Atelier.fontUi
                font.pixelSize: Atelier.fsMd
                font.weight: Atelier.wStrong
                color: Atelier.accent
                anchors.verticalCenter: parent.verticalCenter
            }
        }

        MouseArea {
            id: settingsMa
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: wifiOverlayRoot.openSettings()
        }
    }
}
