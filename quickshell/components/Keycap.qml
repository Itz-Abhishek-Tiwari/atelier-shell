import QtQuick
import qs.config

// One key of a shortcut ("Super", "T", "Space"). Shared by the Keyboard shortcuts drawer and
// Settings → Shortcuts so keys look the same everywhere.
Rectangle {
    id: kc
    property string text: ""
    implicitWidth: Math.max(22, cap.implicitWidth + 12)
    implicitHeight: 22
    radius: Math.min(6, Atelier.radiusSm)
    color: Atelier.container
    border.width: 1
    border.color: Atelier.outline
    Text {
        id: cap
        anchors.centerIn: parent
        text: kc.text
        font.family: Atelier.fontUi
        font.pixelSize: Atelier.fsSm
        font.weight: Atelier.wLabel
        color: Atelier.text
    }
}
