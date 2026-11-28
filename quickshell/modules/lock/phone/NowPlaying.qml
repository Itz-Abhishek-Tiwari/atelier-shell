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
// now playing (Cupertino): art · title/artist · play/pause, and under it the line being
// sung when the song has synced lyrics (the card grows to hold it)
Frost {
    height: 92 * p.u + (lyr.visible ? lyr.implicitHeight + 18 * p.u : 0)
    radius: 24 * p.u
    Behavior on height { Anim { type: "spatial" } }
    Item { id: head; width: parent.width; height: 92 * p.u }
    LockLyrics {
        id: lyr
        anchors.top: head.bottom
        anchors.left: parent.left; anchors.right: parent.right
        anchors.leftMargin: 20 * p.u; anchors.rightMargin: 20 * p.u
        visible: lines.length > 0 && !p.thumb
        player: p.player
        active: !p.thumb && p.lockRoot.active && !!p.player && p.player.isPlaying
        textColor: "white"
        dimColor: Qt.rgba(1, 1, 1, 0.6)
        fontFamily: p.display
        fontSize: 22 * p.u
        divider: false
    }
    ClippingRectangle {
        id: art
        x: 14 * p.u; anchors.verticalCenter: head.verticalCenter
        width: 64 * p.u; height: 64 * p.u; radius: 14 * p.u
        color: Qt.rgba(1, 1, 1, 0.15)
        Image { anchors.fill: parent; source: p.player ? p.player.trackArtUrl : ""; fillMode: Image.PreserveAspectCrop; asynchronous: true
            sourceSize.width: 160; sourceSize.height: 160 }
    }
    Column {
        anchors.left: art.right; anchors.leftMargin: Atelier.space4 * p.u
        anchors.right: ppBtn.left; anchors.rightMargin: Atelier.space3 * p.u
        anchors.verticalCenter: head.verticalCenter
        spacing: 2 * p.u
        Text { width: parent.width; text: p.player ? (p.player.trackTitle || p.player.identity) : ""; elide: Text.ElideRight
            font.family: p.display; font.pixelSize: 21 * p.u; font.weight: Font.DemiBold; color: "white" }
        Text { width: parent.width; text: p.player ? (p.player.trackArtist || "") : ""; elide: Text.ElideRight
            font.family: p.display; font.pixelSize: Atelier.iconMd * p.u; color: Qt.rgba(1, 1, 1, 0.75) }
    }
    Text {
        id: ppBtn
        anchors.right: parent.right; anchors.rightMargin: 26 * p.u; anchors.verticalCenter: head.verticalCenter
        text: p.player && p.player.isPlaying ? "󰏤" : "󰐊"
        font.family: Atelier.font; font.pixelSize: 34 * p.u; color: "white"
        MouseArea { anchors.fill: parent; anchors.margins: -10; enabled: !p.thumb; cursorShape: Qt.PointingHandCursor
            onClicked: if (p.player) p.player.togglePlaying() }
    }
}
