import QtQuick
import Quickshell.Widgets
import qs.components
import qs.config

// Workspaces. Dock design and flat bar: dots, the active one a short accent bar. Pills design: a tile
// slides to the active one, and a workspace in use shows its first app's icon.
Pill {
    id: ws
    readonly property bool dots: bar.plain
    readonly property int slot: dots ? 16 : bar.cell

    Item {
        implicitWidth: ws.bar.vertical ? ws.bar.cell : ws.bar.wsCount * ws.slot
        implicitHeight: ws.bar.vertical ? ws.bar.wsCount * ws.slot : ws.bar.cell

        Rectangle {
            id: tile
            visible: !ws.dots
            readonly property real along: (ws.bar.activeWs - 1) * ws.slot
            // Settings → Animations → Workspace indicator. Two ends chase `along`: the same speed
            // = slide; the leading end faster = stretch (it stretches, then pulls its tail in);
            // fade = jump there and fade in.
            readonly property string style: Settings.motion.workspaces
            property real head: along
            property real tail: along
            Behavior on head { enabled: tile.style !== "fade"
                NumberAnimation { duration: Atelier.ms(tile.style === "stretch" ? 240 : 340); easing.type: Easing.BezierSpline; easing.bezierCurve: Atelier.curveSmooth } }
            Behavior on tail { enabled: tile.style !== "fade"
                NumberAnimation { duration: Atelier.ms(tile.style === "stretch" ? 520 : 340); easing.type: Easing.BezierSpline; easing.bezierCurve: Atelier.curveSmooth } }
            onAlongChanged: if (style === "fade") fadeIn.restart()
            NumberAnimation { id: fadeIn; target: tile; property: "opacity"; from: 0; to: 1; duration: Atelier.ms(260); easing.type: Easing.OutCubic }
            readonly property real lo: Math.min(head, tail)
            readonly property real span: Math.abs(head - tail) + ws.bar.cell
            x: ws.bar.vertical ? 0 : lo
            y: ws.bar.vertical ? lo : 0
            width: ws.bar.vertical ? ws.bar.cell : span
            height: ws.bar.vertical ? span : ws.bar.cell
            radius: ws.bar.cellRadius
            color: Qt.tint(Atelier.selected, Qt.alpha(Atelier.accent, 0.2))     // app icons sit on it: a touch stronger than elsewhere
        }

        Grid {
            columns: ws.bar.vertical ? 1 : 100
            Repeater {
                model: ws.bar.wsCount
                Item {
                    id: w
                    required property int index
                    readonly property int num: index + 1
                    readonly property bool on: ws.bar.activeWs === num
                    readonly property var info: ws.bar.wsById[num] || null
                    readonly property bool used: !!(info && info.toplevels.values.length > 0)
                    readonly property bool urgent: !!(info && info.urgent)
                    readonly property string icon: !ws.dots && used ? ws.bar.iconForWorkspace(info) : ""
                    width: ws.bar.vertical ? ws.bar.cell : ws.slot
                    height: ws.bar.vertical ? ws.slot : ws.bar.cell

                    Rectangle {   // hover (icons)
                        anchors.fill: parent
                        visible: !ws.dots && !w.on
                        radius: ws.bar.cellRadius
                        color: "transparent"
                        StateLayer { mouseArea: ma }
                    }
                    IconImage {
                        anchors.centerIn: parent
                        visible: w.icon !== ""
                        implicitSize: ws.bar.appIcon
                        source: w.icon
                        asynchronous: true
                    }
                    Text {        // no icon to show: the number
                        anchors.centerIn: parent
                        visible: !ws.dots && w.icon === "" && (w.on || w.used)
                        text: w.num
                        font.family: Atelier.fontUi; font.pixelSize: Atelier.fsLg; font.weight: Atelier.wStrong
                        color: w.on ? Atelier.selectedInk : Atelier.text
                    }
                    Rectangle {   // a dot (Pills: only for empty workspaces)
                        anchors.centerIn: parent
                        visible: ws.dots || (!w.used && !w.on)
                        readonly property int len: ws.dots && w.on ? 16 : 6
                        width: ws.bar.vertical ? 6 : len
                        height: ws.bar.vertical ? len : 6
                        radius: 3
                        color: w.urgent ? Atelier.red : ws.dots && w.on ? Atelier.accent : Atelier.text
                        opacity: ws.dots && w.on ? 1 : ma.containsMouse ? 0.9 : w.used ? 0.7 : 0.28
                        Behavior on width { Anim { type: "effects" } }
                        Behavior on height { Anim { type: "effects" } }
                        Behavior on opacity { Anim { type: "effects" } }
                    }
                    Rectangle {   // urgent, on an app icon
                        visible: !ws.dots && w.urgent
                        x: parent.width - 10; y: 4
                        width: 7; height: 7; radius: 3.5
                        color: Atelier.red
                    }
                    MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: ws.bar.goToWorkspace(w.num) }
                }
            }
        }
    }
    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: (e) => ws.bar.scrollWorkspace(e.angleDelta.y > 0)
    }
}
