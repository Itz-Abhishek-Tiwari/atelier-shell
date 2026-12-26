import QtQuick
import qs.config

// A segmented tab bar: equal segments in a rounded container, the current one filled.
// model: [{ id, icon, label, badge? }]. Fixed segments (segmentWidth), or `stretch: true` to
// share whatever width the bar is given (Layout.fillWidth) — every drawer's tabs use this.
Rectangle {
    id: sg
    property var model: []
    property string current: ""
    property int segmentWidth: 104
    property bool stretch: false
    property int barHeight: 36
    signal picked(string id)

    implicitWidth: model.length * segmentWidth + 6 + (model.length - 1) * 2
    implicitHeight: barHeight
    radius: Atelier.radiusLg
    color: Atelier.container

    Row {
        id: segRow
        anchors.fill: parent
        anchors.margins: 3
        spacing: 2
        Repeater {
            model: sg.model
            ActionSurface {
                id: seg
                required property var modelData
                readonly property bool on: sg.current === modelData.id
                accessibleLabel: modelData.label
                checkable: true
                checked: on
                onActivated: sg.picked(modelData.id)
                width: sg.stretch ? (segRow.width - segRow.spacing * (sg.model.length - 1)) / Math.max(1, sg.model.length) : sg.segmentWidth
                height: segRow.height
                radius: Math.max(2, Atelier.radiusSm - 2)
                color: on ? Atelier.selected : "transparent"
                Behavior on color { CAnim {} }
                StateLayer { mouseArea: segMa; color: parent.on ? Atelier.selectedInk : Atelier.text }
                Row {
                    anchors.centerIn: parent
                    spacing: 6
                    Text { anchors.verticalCenter: parent.verticalCenter; visible: !!seg.modelData.icon
                           text: seg.modelData.icon || ""; font.family: Atelier.font; font.pixelSize: Atelier.fsLg
                           color: seg.on ? Atelier.selectedInk : Atelier.subtext }
                    Text { anchors.verticalCenter: parent.verticalCenter
                           text: seg.modelData.label; font.family: Atelier.fontUi; font.pixelSize: Atelier.fsMd; font.weight: Atelier.wStrong
                           color: seg.on ? Atelier.selectedInk : Atelier.text }
                    Text { anchors.verticalCenter: parent.verticalCenter; visible: (seg.modelData.badge || "") !== ""
                           text: seg.modelData.badge || ""; font.family: Atelier.font; font.pixelSize: Atelier.fsSm
                           color: seg.on ? Qt.alpha(Atelier.selectedInk, 0.7) : Atelier.subtext }
                }
                MouseArea { id: segMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: seg.activated() }
            }
        }
    }
}
