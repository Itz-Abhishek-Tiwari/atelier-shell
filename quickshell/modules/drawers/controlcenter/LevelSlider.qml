import QtQuick
import qs.components
import qs.config

// Volume / brightness: a thick bar you drag, click or scroll anywhere on. The icon on the left can be
// a button (mute), the arrow on the right opens the page with the rest (`more`).
Rectangle {
    id: sl
    property string label: ""
    property string icon: ""
    property string note: ""             // e.g. the output device
    property real value: 0               // 0 … 1
    property bool dimmed: false          // muted
    property bool iconActs: false
    property string more: ""             // accessible name of the arrow; empty = no arrow
    signal moved(real value)
    signal iconClicked()
    signal moreClicked()

    readonly property real pct: Math.max(0, Math.min(1, value))
    implicitHeight: 44
    radius: Atelier.radiusMd
    color: Atelier.container
    border.width: area.activeFocus ? 2 : 1
    border.color: area.activeFocus ? Atelier.text : Atelier.outline

    Rectangle {
        x: 1; y: 1
        width: (parent.width - 2) * sl.pct
        height: parent.height - 2
        radius: Math.max(0, sl.radius - 1)
        color: sl.dimmed ? Atelier.containerHigh : Atelier.selected
        Behavior on color { CAnim {} }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        preventStealing: true
        activeFocusOnTab: true
        Accessible.role: Accessible.Slider
        Accessible.name: sl.label
        Accessible.onIncreaseAction: step(0.05)
        Accessible.onDecreaseAction: step(-0.05)
        Keys.onLeftPressed: step(-0.05)
        Keys.onRightPressed: step(0.05)
        function step(d) { sl.moved(Math.max(0, Math.min(1, sl.pct + d))); }
        function apply(x) { sl.moved(Math.max(0, Math.min(1, x / width))); }
        onPressed: (m) => apply(m.x)
        onPositionChanged: (m) => { if (pressed) apply(m.x); }
        onWheel: (w) => step(w.angleDelta.y > 0 ? 0.05 : -0.05)
    }

    ActionSurface {
        id: iconBtn
        x: 6
        anchors.verticalCenter: parent.verticalCenter
        width: 32; height: 32
        radius: Atelier.radiusSm
        color: "transparent"
        actionable: sl.iconActs
        accessibleLabel: sl.dimmed ? "Unmute" : "Mute"
        onActivated: sl.iconClicked()
        StateLayer { mouseArea: iconMa; visible: sl.iconActs }
        Text {
            anchors.centerIn: parent
            text: sl.icon
            font.family: Atelier.font; font.pixelSize: Atelier.iconMd
            color: sl.dimmed ? Atelier.subtext : Atelier.text
        }
        MouseArea { id: iconMa; anchors.fill: parent; enabled: sl.iconActs; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
            onClicked: iconBtn.activated() }
    }
    Text {
        anchors.left: iconBtn.right; anchors.leftMargin: 6
        anchors.right: pctText.left; anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        text: sl.dimmed ? sl.label + " · muted" : sl.label + (sl.note ? " · " + sl.note : "")
        elide: Text.ElideRight
        font.family: Atelier.fontUi; font.pixelSize: Atelier.fsBody; font.weight: Atelier.wLabel
        color: sl.dimmed ? Atelier.subtext : Atelier.text
    }
    Text {
        id: pctText
        anchors.right: moreBtn.visible ? moreBtn.left : parent.right
        anchors.rightMargin: moreBtn.visible ? 2 : 12
        anchors.verticalCenter: parent.verticalCenter
        text: Math.round(sl.value * 100) + "%"
        font.family: Atelier.font; font.pixelSize: Atelier.fsLg
        color: Atelier.subtext1
    }
    ActionSurface {
        id: moreBtn
        visible: sl.more !== ""
        anchors.right: parent.right; anchors.rightMargin: 6
        anchors.verticalCenter: parent.verticalCenter
        width: 26; height: 32
        radius: Atelier.radiusSm
        color: "transparent"
        accessibleLabel: sl.more
        onActivated: sl.moreClicked()
        StateLayer { mouseArea: moreMa }
        Text { anchors.centerIn: parent; text: "󰅂"; font.family: Atelier.font; font.pixelSize: Atelier.fsBody; color: Atelier.subtext1 }
        MouseArea { id: moreMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: moreBtn.activated() }
    }
}
