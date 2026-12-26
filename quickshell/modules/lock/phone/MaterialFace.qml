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
Item {
    property var p: null                  // PhoneLock.qml (its root), always passed in
    readonly property var _materialFaceP: p      // for children (unique name: `p: p` binds a child's p to itself)
    readonly property var o: Settings.lockStyle
    readonly property bool inLine: o.materialLayout === "line"
    // opaque tonal surfaces (Material You): hours = the theme's accent fill with its light
    // ink, minutes = a deep accent-tinted tone with accent-tinted light digits
    readonly property color base: Qt.rgba(0.07, 0.07, 0.09, 1)
    readonly property color toneA: Atelier.selected
    readonly property color toneB: Qt.tint(base, Qt.alpha(Atelier.accent, 0.2))
    readonly property color onA: Atelier.selectedInk
    readonly property color onTone: Qt.tint("white", Qt.alpha(Atelier.accent, 0.45))
    // the clock (Pixel style): chunky rounded digits, no tiles. Hours in a light accent
    // tone, minutes in white; stacked in "grid", one line in "line". AM/PM small beside.
    readonly property color hourInk: Qt.tint("white", Qt.alpha(Atelier.accent, 0.6))
    Item {
        id: tiles
        readonly property real px: (inLineFace ? 230 : 300) * p.u * (tiles.parent.o.materialShrink && p.notifs.length > 0 ? 0.85 : 1)
        readonly property bool inLineFace: tiles.parent.inLine
        width: clockCol.width
        height: clockCol.height
        x: inLineFace ? (p.width - width) / 2 : 0.1 * p.width
        y: inLineFace ? 0.12 * p.height : 0.1 * p.height
        Grid {
            id: clockCol
            columns: tiles.inLineFace ? 3 : 1
            rowSpacing: -0.3 * tiles.px
            columnSpacing: 0
            horizontalItemAlignment: Grid.AlignHCenter
            Text { text: p.hh; font.family: p.display; font.pixelSize: tiles.px; font.weight: Font.Black
                font.letterSpacing: -0.04 * tiles.px; font.features: { "tnum": 1 }; color: tiles.parent.hourInk }
            // a drawn colon: the font's black-weight colon blobs at this size
            Item {
                visible: tiles.inLineFace
                width: 0.2 * tiles.px; height: clockCol.children[0].height
                Column {
                    anchors.centerIn: parent
                    anchors.verticalCenterOffset: 0.04 * tiles.px
                    spacing: 0.24 * tiles.px
                    Repeater { model: 2
                        Rectangle { width: 0.105 * tiles.px; height: width; radius: width / 2; color: Qt.rgba(1, 1, 1, 0.75) } }
                }
            }
            Text { text: p.mm; font.family: p.display; font.pixelSize: tiles.px; font.weight: Font.Black
                font.letterSpacing: -0.04 * tiles.px; font.features: { "tnum": 1 }; color: "white" }
        }
    }
    // AM/PM: small, level with the top of the hours (line: the top of the clock)
    Text {
        visible: p.ampm !== ""
        x: tiles.x + tiles.width + 12 * p.u
        y: tiles.y + 0.2 * tiles.px
        text: p.ampm
        font.family: p.display; font.pixelSize: 40 * p.u; font.weight: Font.Bold
        color: parent.hourInk
    }
    // at a glance: date, weather, then notification chips
    Column {
        // line: centred under the clock; grid: left-aligned under the stacked clock
        x: parent.inLine ? (p.width - width) / 2 : tiles.x + 0.03 * tiles.px
        y: tiles.y + tiles.height + (parent.inLine ? 50 : 20) * p.u
        width: Math.min(560 * p.u, p.width * (parent.inLine ? 0.6 : 0.4))
        spacing: 14 * p.u
        Text { anchors.horizontalCenter: parent.parent.inLine ? parent.horizontalCenter : undefined
            text: Qt.formatDate(p.now, "dddd, MMM d"); font.family: p.display; font.pixelSize: 44 * p.u; font.weight: Font.Medium; color: "white" }
        Row {
            anchors.horizontalCenter: parent.parent.inLine ? parent.horizontalCenter : undefined
            spacing: 10 * p.u
            M3Chip { p: _materialFaceP; visible: p.temp !== ""; icon: "󰖐"; label: p.temp + (p.condition ? " · " + p.condition : "") }
            M3Chip { p: _materialFaceP; visible: p.hasBattery; icon: p.charging ? "󰂄" : "󰁹"; label: p.batPct + "%" + (p.charging ? " · Charging" : "") }
        }
        Repeater {
            model: p.notifs.slice(0, 3)
            Rectangle {
                width: parent.width; height: 68 * p.u; radius: 26 * p.u
                color: tiles.parent.toneB
                Row {
                    x: 18 * p.u; anchors.verticalCenter: parent.verticalCenter
                    spacing: 14 * p.u
                    AppIcon { p: _materialFaceP; n: modelData; size: 34 * p.u }
                    Text { width: 420 * p.u; anchors.verticalCenter: parent.verticalCenter; elide: Text.ElideRight
                        text: (modelData.appName || "") + " · " + (modelData.summary || "")
                        font.family: p.display; font.pixelSize: 21 * p.u; color: tiles.parent.onTone }
                }
            }
        }
    }
    // the lock button, Material FAB-style
    Column {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom; anchors.bottomMargin: 44 * p.u
        spacing: Atelier.space3 * p.u
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 84 * p.u; height: 84 * p.u; radius: 28 * p.u
            color: fabMa.containsMouse ? Qt.lighter(tiles.parent.toneA, 1.2) : tiles.parent.toneA
            Text { anchors.centerIn: parent; text: "󰌾"; font.family: Atelier.font; font.pixelSize: 34 * p.u; color: tiles.parent.onA }
            MouseArea { id: fabMa; anchors.fill: parent; enabled: !p.thumb; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                onClicked: { p.lockRoot.authMode = true; p.forceActiveFocus(); } }
        }
        Hint { p: _materialFaceP; anchors.horizontalCenter: parent.horizontalCenter }
    }
}
