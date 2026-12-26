import QtQuick
import QtQuick.Controls.Basic as Controls
import qs.config

// The one filled action of a view (the music drawer's play button). Round with only an icon,
// a soft rectangle (follows Corner roundness) when it has a label.
ActionSurface {
    id: pb
    property string icon: ""
    property string label: ""
    property int size: label ? 36 : 50
    property color fill: Atelier.primary
    property color ink: fill === Atelier.primary ? Atelier.primaryInk : Atelier.inkOn(fill)
    signal clicked()
    accessibleLabel: label
    onActivated: clicked()

    Controls.ToolTip.visible: pbMa.containsMouse && accessibleLabel !== "" && label === ""
    Controls.ToolTip.text: accessibleLabel
    Controls.ToolTip.delay: 600

    implicitWidth: label ? pbRow.implicitWidth + 32 : size
    implicitHeight: size
    radius: label ? Math.min(size / 2, Atelier.radiusSm) : size / 2
    color: pb.fill
    opacity: enabled ? 1 : 0.4
    scale: Atelier.zoom(pbMa.pressed ? 0.94 : (pbMa.containsMouse ? 1.03 : 1))
    Behavior on scale { Anim { type: "fastSpatial" } }
    StateLayer { mouseArea: pbMa; color: pb.ink }
    Row {
        id: pbRow
        anchors.centerIn: parent
        spacing: 7
        Text { anchors.verticalCenter: parent.verticalCenter; visible: pb.icon !== ""; text: pb.icon
               font.family: Atelier.font; font.pixelSize: pb.label ? Atelier.iconSm : Math.round(pb.size * 0.44); color: pb.ink }
        Text { anchors.verticalCenter: parent.verticalCenter; visible: pb.label !== ""; text: pb.label
               font.family: Atelier.fontUi; font.pixelSize: Atelier.fsLg; font.weight: Atelier.wStrong; color: pb.ink }
    }
    MouseArea { id: pbMa; anchors.fill: parent; enabled: pb.enabled; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: pb.activated() }
}
