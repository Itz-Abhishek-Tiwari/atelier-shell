import QtQuick
import QtQuick.Layouts
import qs.config
import qs.components

// A titled group of settings, native style: a small label above, and the rows inside one
// rounded group (SettingRow draws the hairline dividers between rows).
ColumnLayout {
    id: card

    property string title: ""
    property string icon: ""
    property color tint: Atelier.accent
    property bool highlighted: false          // e.g. the display picked in Displays → Arrangement
    default property alias content: col.data

    Layout.fillWidth: true
    spacing: 7

    // group title: the small spaced caps label used across the shell (control center sections)
    SmallCaps {
        visible: card.title !== ""
        Layout.leftMargin: 4
        Layout.topMargin: 4
        text: card.title
    }

    Rectangle {
        Layout.fillWidth: true
        implicitHeight: col.implicitHeight + 8
        radius: Atelier.radiusMd
        color: Atelier.container
        border.width: card.highlighted ? 2 : 1
        border.color: card.highlighted ? Qt.alpha(Atelier.accent, 0.6) : Atelier.outline

        ColumnLayout {
            id: col
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.leftMargin: Atelier.space4
            anchors.rightMargin: Atelier.space4
            anchors.topMargin: Atelier.space1
            spacing: 0
        }
    }
}
