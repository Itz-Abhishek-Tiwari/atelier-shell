import QtQuick
import qs.components
import qs.config

// One icon button of the bar: the same square, glyph size and states in both designs and on every
// edge. Icons are plain ink; colour is kept for what needs attention (`iconColor`).
ActionSurface {
    id: bi
    property var bar: null              // Waybar.qml's root, always passed in
    property string icon
    property color iconColor: Atelier.text
    property color hoverColor: iconColor
    property bool active: false         // its drawer is open
    property bool dot: false            // something new: a small accent dot in the corner
    property string count: ""           // a small number under (side bar) or beside (top/bottom) the icon
    property string hoverName: ""       // opens its drawer on hover (Waybar.setHover)
    signal clicked()

    accessibleLabel: hoverName === "wifi" ? "Wi-Fi" : hoverName === "bluetooth" ? "Bluetooth" : hoverName === "git" ? "Git" : ""
    onActivated: clicked()
    radius: bar.cellRadius
    color: active ? Atelier.selected : "transparent"
    Behavior on color { CAnim {} }
    StateLayer { mouseArea: ma }

    implicitWidth: bar.vertical || count === "" ? bar.cell : glyph.implicitWidth + num.implicitWidth + 18
    implicitHeight: bar.vertical && count !== "" ? bar.cell + 11 : bar.cell

    Text {
        id: glyph
        x: bi.bar.vertical || bi.count === "" ? (parent.width - width) / 2 : 7
        y: (bi.bar.cell - height) / 2
        text: bi.icon
        font.family: Atelier.font
        font.pixelSize: bi.bar.glyph
        color: bi.active ? Atelier.selectedInk : ma.containsMouse ? bi.hoverColor : bi.iconColor
        Behavior on color { CAnim {} }
        scale: Atelier.zoom(ma.pressed ? 0.88 : 1)
        Behavior on scale { Anim { type: "fastSpatial" } }
    }
    Text {
        id: num
        visible: bi.count !== ""
        x: bi.bar.vertical ? (parent.width - width) / 2 : glyph.x + glyph.width + 4
        y: bi.bar.vertical ? bi.bar.cell - 4 : (parent.height - height) / 2
        text: bi.count
        font.family: Atelier.fontUi; font.pixelSize: bi.bar.vertical ? Atelier.fsMicro : Atelier.fsMd; font.weight: Atelier.wStrong
        font.features: { "tnum": 1 }
        color: bi.active ? Atelier.selectedInk : Atelier.subtext1
    }
    Rectangle {
        visible: bi.dot
        x: bi.bar.cell / 2 + bi.bar.glyph * 0.2; y: bi.bar.cell / 2 - bi.bar.glyph * 0.5
        width: 7; height: 7; radius: 3.5
        color: Atelier.accent
    }
    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: bi.activated()
        onContainsMouseChanged: if (bi.hoverName !== "") bi.bar.setHover(bi.hoverName, bi, containsMouse)
    }
}
