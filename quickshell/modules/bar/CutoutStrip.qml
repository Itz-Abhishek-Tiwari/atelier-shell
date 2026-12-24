import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Services.Mpris
import Quickshell.Widgets
import qs.components
import qs.config
import qs.services

// Phone camera rail (Settings → appearance.cutout): the frame edge that holds a camera punch-hole
// (widened with appearance.frameEdges) becomes a second rail in the bar's own language: stacked clock,
// hairline dividers, round icon cells, a progress ring. Everything keeps clear of the hole.
//   clock + date        tap: calendar
//   weather             tap: refresh
//   control center      a toggle button, always shown
//   (the camera)        a clear gap around the hole; the bar shows the battery
//   now playing         while a player is open: the round cover inside a progress ring, prev, play/pause, next
//                       (tap the cover: the Music drawer)
//   or quick actions    overview, screenshot, theme picker (nothing the bar already has)
// Off unless `cutout` names a non-bar edge, e.g. on the POCO M2 Pro (DSI-1 at scale 1.25):
//   "cutout": { "edge": "left", "output": "DSI-1", "along": 0.5, "across": 41, "radius": 28 }
//   along = the hole's centre along the edge (0..1), across = its distance from the screen edge,
//   radius = the hole's radius, all logical px
Item {
    id: root

    required property var screen
    signal openOverlay(string name)

    readonly property var cfg: Settings.appearance.cutout || ({})
    readonly property string edge: cfg.edge === "left" || cfg.edge === "right" ? cfg.edge : ""
    readonly property bool active: edge !== "" && edge !== Atelier.barEdge
        && (!cfg.output || (screen && screen.name === cfg.output))
    readonly property real stripW: edge === "left" ? Atelier.insetLeft : Atelier.insetRight
    readonly property real holeY: height * (typeof cfg.along === "number" ? cfg.along : 0.5)
    readonly property real holeX: {
        const a = typeof cfg.across === "number" ? cfg.across : stripW / 2;
        return edge === "left" ? a : stripW - a;
    }
    readonly property real holeR: typeof cfg.radius === "number" ? cfg.radius : 26
    readonly property real cell: 40
    readonly property real endInset: Math.max(Atelier.barEndInset, 24)   // clear of the rounded corners

    visible: active && stripW >= 56
    x: edge === "right" ? parent.width - stripW : 0
    width: stripW
    height: parent.height
    opacity: Atelier.introFrame

    // ── Data ────────────────────────────────────────────────────────────────
    property date now: new Date()
    Timer {
        interval: 1000 * (60 - new Date().getSeconds()) + 50   // on the minute
        running: root.visible; repeat: true; triggeredOnStart: true
        onTriggered: { root.now = new Date(); interval = 1000 * (60 - root.now.getSeconds()) + 50; }
    }

    readonly property var player: {
        const ps = Mpris.players.values;
        return ps.find(p => p.isPlaying) || ps[0] || null;
    }
    readonly property bool playing: !!(player && player.isPlaying)
    property real progress: 0
    Timer {   // MprisPlayer.position isn't reactive
        interval: 1000; repeat: true; triggeredOnStart: true
        running: root.visible && !!root.player
        onTriggered: {
            const p = root.player;
            root.progress = p && p.length > 0 ? Math.max(0, Math.min(1, p.position / p.length)) : 0;
        }
    }

    // ── Above the camera: clock, date, weather ──────────────────────────────
    Column {
        id: upper
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.endInset + 22
        spacing: 12
        // keep this group short: it must end above the camera hole (nothing can be pressed there);
        // clock + weather + control center end at about y 380, the hole starts at about 404 on the phone

        Item {   // clock + date → calendar
            id: clock
            anchors.horizontalCenter: parent.horizontalCenter
            width: root.cell + 8; height: clockCol.implicitHeight + 14
            Rectangle {
                anchors.fill: parent; radius: Atelier.radiusSm
                color: Atelier.containerHigh
                opacity: clockMa.pressed ? 1 : 0
                Behavior on opacity { Anim { type: "effects" } }
            }
            Column {
                id: clockCol
                anchors.centerIn: parent
                spacing: -4
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: Atelier.hour12(root.now)
                    font.family: Atelier.font; font.pixelSize: 26; font.bold: true
                    color: Atelier.accent
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: Qt.formatTime(root.now, "mm")
                    font.family: Atelier.font; font.pixelSize: 26; font.bold: true
                    color: Atelier.text
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    visible: text !== ""
                    topPadding: 6
                    text: Atelier.ampm(root.now)
                    font.family: Atelier.font; font.pixelSize: 9; font.bold: true
                    color: Atelier.blue
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    topPadding: 8
                    text: Qt.formatDate(root.now, "ddd d").toUpperCase()
                    font.family: Atelier.fontUi; font.pixelSize: Atelier.fsMicro; font.weight: Atelier.wStrong
                    font.letterSpacing: 1
                    color: Atelier.subtext
                }
            }
            MouseArea { id: clockMa; anchors.fill: parent; onClicked: root.openOverlay("calendar") }
        }

        Rectangle { anchors.horizontalCenter: parent.horizontalCenter; width: root.cell - 8; height: 1; color: Atelier.outline; visible: Weather.ok }

        Item {   // weather
            visible: Weather.ok
            anchors.horizontalCenter: parent.horizontalCenter
            width: root.cell; height: wxCol.implicitHeight + 8
            Column {
                id: wxCol
                anchors.centerIn: parent
                spacing: 2
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: Weather.glyph(Weather.w.code || 0)
                    font.family: Atelier.font; font.pixelSize: Atelier.iconMd + 2
                    color: Atelier.sapphire
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: Weather.ok ? Weather.w.temp + "°" : ""
                    font.family: Atelier.font; font.pixelSize: Atelier.fsSm; font.bold: true
                    color: Atelier.text
                }
            }
            MouseArea { anchors.fill: parent; onClicked: Weather.refresh() }
        }

        Rectangle { anchors.horizontalCenter: parent.horizontalCenter; width: root.cell - 8; height: 1; color: Atelier.outline }

        Item {   // control center (wifi, bluetooth, sound, brightness …)
            anchors.horizontalCenter: parent.horizontalCenter
            width: root.cell; height: root.cell
            Rectangle {
                anchors.fill: parent; radius: width / 2
                color: Qt.alpha(Atelier.accent, ccMa.pressed ? 0.3 : 0.16)
                Behavior on color { CAnim {} }
            }
            Text {
                anchors.centerIn: parent
                text: "󰔡"
                font.family: Atelier.font; font.pixelSize: Atelier.iconMd + 2
                color: Atelier.accent
                scale: Atelier.zoom(ccMa.pressed ? 0.85 : 1)
                Behavior on scale { Anim { type: "fastSpatial" } }
            }
            MouseArea { id: ccMa; anchors.fill: parent; onClicked: root.openOverlay("controlcenter") }
        }
    }

    // ── The camera sits in the gap between the two groups (the bar shows the battery) ──

    // ── Below the camera: now playing, or quick actions ─────────────────────
    Column {
        id: lower
        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.max(root.holeY + root.holeR + 28, parent.height - root.endInset - 22 - height)
        spacing: 10

        Rectangle { anchors.horizontalCenter: parent.horizontalCenter; width: root.cell - 8; height: 1; color: Atelier.outline }

        // now playing: the cover inside a progress ring (BarGauge's look)
        Item {
            visible: !!root.player
            anchors.horizontalCenter: parent.horizontalCenter
            width: root.cell + 14; height: width
            Shape {
                id: progRing
                readonly property real stroke: 2.5
                readonly property real r: (Math.min(width, height) - stroke) / 2
                preferredRendererType: Shape.CurveRenderer
                anchors.fill: parent
                ShapePath {
                    strokeColor: Atelier.inkFaint; strokeWidth: progRing.stroke; fillColor: "transparent"
                    PathAngleArc { centerX: progRing.width / 2; centerY: progRing.height / 2; radiusX: progRing.r; radiusY: progRing.r; startAngle: 0; sweepAngle: 360 }
                }
                ShapePath {
                    strokeColor: Atelier.mauve; strokeWidth: progRing.stroke; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                    PathAngleArc {
                        centerX: progRing.width / 2; centerY: progRing.height / 2; radiusX: progRing.r; radiusY: progRing.r
                        startAngle: -90; sweepAngle: Math.max(0.5, 360 * Math.max(0, Math.min(1, root.progress)))
                        Behavior on sweepAngle { NumberAnimation { duration: 600; easing.type: Easing.OutCubic } }
                    }
                }
            }
            ClippingRectangle {   // round: a plain Rectangle's clip is square
                anchors.centerIn: parent
                width: parent.width - 10; height: width; radius: width / 2
                color: Atelier.container
                Image {
                    id: cover
                    anchors.fill: parent
                    source: root.player ? (root.player.trackArtUrl || "") : ""
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    RotationAnimation on rotation {
                        running: root.playing && root.visible
                        loops: Animation.Infinite; from: 0; to: 360; duration: 16000
                    }
                }
                Text {
                    anchors.centerIn: parent
                    visible: cover.status !== Image.Ready
                    text: "󰝚"; font.family: Atelier.font; font.pixelSize: 18; color: Atelier.mauve
                }
            }
            MouseArea { anchors.fill: parent; onClicked: root.openOverlay("media") }
        }
        Repeater {
            model: root.player
                ? [{ icon: "󰒮", tint: Atelier.subtext1, act: "prev" },
                   { icon: root.playing ? "󰏤" : "󰐊", tint: Atelier.mauve, act: "toggle" },
                   { icon: "󰒭", tint: Atelier.subtext1, act: "next" }]
                : [{ icon: "󰕮", tint: Atelier.blue, act: "overview" },
                   { icon: "󰹑", tint: Atelier.peach, act: "screenshot" },
                   { icon: "󰏘", tint: Atelier.pink, act: "theme" }]
            Item {   // a round icon cell, like the bar's
                required property var modelData
                anchors.horizontalCenter: parent.horizontalCenter
                width: root.cell; height: root.cell
                Rectangle {   // play/pause sits on a soft accent disc; the rest show a wash when pressed
                    anchors.fill: parent; radius: width / 2
                    color: modelData.act === "toggle" ? Qt.alpha(Atelier.mauve, 0.2) : Atelier.containerHigh
                    opacity: modelData.act === "toggle" || cma.pressed ? 1 : 0
                    Behavior on opacity { Anim { type: "effects" } }
                }
                Text {
                    anchors.centerIn: parent
                    text: modelData.icon
                    font.family: Atelier.font; font.pixelSize: Atelier.iconMd + (modelData.act === "toggle" ? 2 : 0)
                    color: modelData.tint
                    scale: Atelier.zoom(cma.pressed ? 0.85 : 1)
                    Behavior on scale { Anim { type: "fastSpatial" } }
                }
                MouseArea {
                    id: cma
                    anchors.fill: parent
                    onClicked: {
                        const p = root.player, a = modelData.act;
                        if (a === "toggle") { if (p) p.togglePlaying(); }
                        else if (a === "next") { if (p && p.canGoNext) p.next(); }
                        else if (a === "prev") { if (p && p.canGoPrevious) p.previous(); }
                        else root.openOverlay(a);
                    }
                }
            }
        }
    }
}
