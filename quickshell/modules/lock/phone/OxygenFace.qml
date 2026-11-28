import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import Quickshell.Services.Mpris
import Quickshell.Services.UPower
import qs.components
import qs.config
import qs.services
import ".."

// Moved out of PhoneLock.qml: `p` is that file's root, passed in.
Item {
    property var p: null                  // PhoneLock.qml (its root), always passed in
    readonly property var _oxygenFaceP: p      // for children (unique name: `p: p` binds a child's p to itself)
    readonly property var o: Settings.lockStyle
    readonly property bool atTop: o.oxygenShelf === "top"
    readonly property color hot: o.oxygenAccent === "theme" ? Atelier.accent : "#eb0029"
    // the hint sits just off the shelf, on its open side
    Hint { p: _oxygenFaceP;
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.atTop ? shelf.y + shelf.height + 22 * p.u : shelf.y - height - 22 * p.u
    }
    Item {
        id: shelf
        x: 0.04 * p.width
        width: p.width * 0.92
        height: 220 * p.u
        y: parent.atTop ? 44 * p.u : p.height - height - 44 * p.u
        // frosted: the wallpaper, blurred, seen through the shelf
        ClippingRectangle {
            anchors.fill: parent
            radius: 52 * p.u
            color: "transparent"
            MultiEffect {
                x: -shelf.x; y: -shelf.y
                width: p.width; height: p.height
                source: p.wallImage
                autoPaddingEnabled: false
                blurEnabled: true; blurMax: 64; blur: 1
                brightness: -0.12
            }
            Rectangle { anchors.fill: parent; color: Qt.rgba(0, 0, 0, 0.28) }
        }
        Rectangle {
            anchors.fill: parent; radius: 52 * p.u
            color: "transparent"; border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.18)
        }
        // the accent line
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            y: shelf.parent.atTop ? parent.height - height - 14 * p.u : 14 * p.u
            width: 90 * p.u; height: 5 * p.u; radius: height / 2
            color: shelf.parent.hot
        }
        Row {
            anchors.verticalCenter: parent.verticalCenter
            x: 56 * p.u
            spacing: 44 * p.u
            Row {
                anchors.verticalCenter: parent.verticalCenter
                Text { text: p.hh; font.family: p.display; font.pixelSize: 140 * p.u; font.weight: Font.Bold; color: shelf.parent.hot }
                Text { text: ":" + p.mm; font.family: p.display; font.pixelSize: 140 * p.u; font.weight: Font.Bold; color: "white" }
                Text { visible: shelf.parent.o.oxygenSeconds; anchors.baseline: parent.children[0].baseline
                    text: " " + Qt.formatTime(p.now, "ss"); font.family: p.display; font.pixelSize: 48 * p.u; font.weight: Font.Medium; color: Qt.rgba(1, 1, 1, 0.6) }
                Text { visible: p.ampm !== ""; anchors.baseline: parent.children[0].baseline
                    text: " " + p.ampm; font.family: p.display; font.pixelSize: 36 * p.u; font.weight: Font.DemiBold; color: Qt.rgba(1, 1, 1, 0.75) }
            }
            Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 2 * p.u; height: 120 * p.u; color: Qt.rgba(1, 1, 1, 0.2) }
            Column {
                anchors.verticalCenter: parent.verticalCenter
                spacing: Atelier.space2 * p.u
                Text { text: Qt.formatDate(p.now, "dddd").toUpperCase(); font.family: p.display; font.pixelSize: Atelier.iconLg * p.u
                    font.weight: Font.DemiBold; font.letterSpacing: 6 * p.u; color: shelf.parent.hot }
                Text { text: Qt.formatDate(p.now, "d MMMM"); font.family: p.display; font.pixelSize: 44 * p.u; font.weight: Font.Medium; color: "white" }
                Text { visible: p.temp !== ""; text: "󰖐  " + p.temp + (p.condition ? " · " + p.condition : "")
                    font.family: p.display; font.pixelSize: 22 * p.u; color: Qt.rgba(1, 1, 1, 0.8) }
            }
        }
        // status chips + the unlock button, on the right
        Row {
            anchors.verticalCenter: parent.verticalCenter
            anchors.right: parent.right; anchors.rightMargin: 48 * p.u
            spacing: 14 * p.u
            ShelfChip { p: _oxygenFaceP; icon: SysState.wifiIcon; label: SysState.wifiConnected ? SysState.ssid : "Offline" }
            ShelfChip { p: _oxygenFaceP; visible: p.hasBattery; icon: p.charging ? "󰂄" : "󰁹"; label: p.batPct + "%" }
            ShelfChip { p: _oxygenFaceP; visible: p.notifs.length > 0; icon: "󰂚"; label: String(p.notifs.length) }
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: 96 * p.u; height: 96 * p.u; radius: width / 2
                color: shelf.parent.hot
                scale: Atelier.zoom(unlockMa.pressed ? 0.92 : unlockMa.containsMouse ? 1.05 : 1)
                Behavior on scale { Anim { type: "fastSpatial" } }
                Text { anchors.centerIn: parent; text: "󰌾"; font.family: Atelier.font; font.pixelSize: 40 * p.u; color: "white" }
                MouseArea { id: unlockMa; anchors.fill: parent; enabled: !p.thumb; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: { p.lockRoot.authMode = true; p.forceActiveFocus(); } }
            }
        }
    }
}
