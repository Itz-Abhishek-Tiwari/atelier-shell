import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Widgets
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import Quickshell.Services.SystemTray
import Quickshell.Bluetooth
import qs.components
import qs.config
import qs.services
import ".."

// Moved out of Waybar.qml: `bar` is that file's root, passed in.
// A rounded group of items; its content flows along the bar's direction.
Rectangle {
    property var bar: null        // Waybar.qml's root, always passed in
    readonly property var _pillP: bar      // handed to children (`bar: bar` would bind theirs to itself)
    id: pill
    property bool highlighted: false
    property bool clickable: false
    readonly property bool hovered: pillHover.hovered
    HoverHandler { id: pillHover }
    property string hoverName: ""       // opens its drawer on hover (see setHover)
    property int pad: 5
    property int gap: 2
    default property alias content: grid.data
    signal clicked()

    implicitWidth: bar.vertical ? bar.pillWidth : grid.implicitWidth + 2 * pad + 6
    implicitHeight: bar.vertical ? grid.implicitHeight + 2 * pad : bar.pillWidth
    radius: bar.pillRadius
    color: highlighted ? Qt.alpha(Atelier.accent, 0.18) : bar.pillFill
    border.width: bar.pillEdge.a > 0 ? bar.pillBorder : 0
    border.color: bar.pillEdge
    Behavior on color { CAnim {} }

    MouseArea {
        anchors.fill: parent
        enabled: pill.clickable
        hoverEnabled: pill.hoverName !== ""
        cursorShape: Qt.PointingHandCursor
        onClicked: pill.clicked()
        onContainsMouseChanged: if (pill.hoverName !== "") bar.setHover(pill.hoverName, pill, containsMouse)
    }
    Grid {
        id: grid
        anchors.centerIn: parent
        columns: bar.vertical ? 1 : 100
        spacing: pill.gap
        horizontalItemAlignment: Grid.AlignHCenter
        verticalItemAlignment: Grid.AlignVCenter
    }
}
