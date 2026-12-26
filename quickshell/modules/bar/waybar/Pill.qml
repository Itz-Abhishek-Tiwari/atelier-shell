import QtQuick
import qs.components
import qs.config

// A group of bar items that flows along the bar. The Pills design draws a surface behind it
// (Settings → Bar → Bar style); in the Dock design and the flat bar it is just the group.
Rectangle {
    id: pill
    property var bar: null              // Waybar.qml's root, always passed in
    property bool highlighted: false
    property bool clickable: false
    readonly property bool hovered: hover.hovered
    HoverHandler { id: hover }
    property string hoverName: ""       // opens its drawer on hover (Waybar.setHover)
    property int pad: bar.plain ? 0 : 3
    property int gap: bar.plain ? bar.itemGap : 0
    default property alias content: grid.data
    signal clicked()

    readonly property bool framed: !bar.plain && bar.pillEdge.a > 0
    implicitWidth: bar.vertical ? bar.pillWidth : grid.implicitWidth + 2 * pad
    implicitHeight: bar.vertical ? grid.implicitHeight + 2 * pad : bar.pillWidth
    radius: bar.pillRadius
    color: highlighted ? Atelier.selected : bar.plain ? "transparent" : bar.pillFill
    border.width: framed ? bar.pillBorder : 0
    border.color: bar.pillEdge
    Behavior on color { CAnim {} }

    StateLayer { mouseArea: ma; visible: pill.clickable }
    MouseArea {
        id: ma
        anchors.fill: parent
        enabled: pill.clickable
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: pill.clicked()
        onContainsMouseChanged: if (pill.hoverName !== "") pill.bar.setHover(pill.hoverName, pill, containsMouse)
    }
    Grid {
        id: grid
        anchors.centerIn: parent
        columns: pill.bar.vertical ? 1 : 100
        spacing: pill.gap
        horizontalItemAlignment: Grid.AlignHCenter
        verticalItemAlignment: Grid.AlignVCenter
    }
}
