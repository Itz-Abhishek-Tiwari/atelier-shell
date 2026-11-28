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
// "Start typing to unlock": a small frosted pill, readable on any wallpaper
Frost {
    id: hint
    property string glyph: "󰌾"
    width: hintRow.width + 40 * p.u
    height: 44 * p.u
    radius: height / 2
    wash: 0.24
    Row {
        id: hintRow
        anchors.centerIn: parent
        spacing: 10 * p.u
        Text { visible: hint.glyph !== ""; anchors.verticalCenter: parent.verticalCenter; text: hint.glyph
            font.family: Atelier.font; font.pixelSize: Atelier.iconMd * p.u; color: Qt.rgba(1, 1, 1, 0.9) }
        Text { anchors.verticalCenter: parent.verticalCenter; text: "Start typing to unlock"
            font.family: p.display; font.pixelSize: 19 * p.u; font.weight: Font.Medium; color: Qt.rgba(1, 1, 1, 0.92) }
    }
}
