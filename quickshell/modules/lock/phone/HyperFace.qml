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
    readonly property var _hyperFaceP: p      // for children (unique name: `p: p` binds a child's p to itself)
    readonly property var o: Settings.lockStyle
    readonly property var grad: ({
        accent: [Qt.tint("white", Qt.alpha(Atelier.accent, 0.25)), Qt.tint("white", Qt.alpha(Atelier.accent, 0.75))],
        sunset: ["#ffe2b8", "#ff8a8a"],
        ocean:  ["#c9f2ff", "#6f9dff"],
        mono:   ["#ffffff", "#cfcfcf"]
    })[o.hyperGradient] || ["#ffffff", "#cfcfcf"]
    readonly property int weight: o.hyperWeight === "thin" ? Font.ExtraLight : o.hyperWeight === "bold" ? Font.Bold : Font.Normal
    Column {
        id: hClock
        x: 0.07 * p.width
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: -40 * p.u
        spacing: -80 * p.u
        GradText { p: _hyperFaceP; text: p.hh; px: 330 * p.u; weight: parent.parent.weight; from: parent.parent.grad[0]; to: parent.parent.grad[1] }
        GradText { p: _hyperFaceP;
            id: hMin
            text: p.mm; px: 330 * p.u; weight: parent.parent.weight; from: parent.parent.grad[0]; to: parent.parent.grad[1]
            Text {
                visible: p.ampm !== ""
                anchors.left: parent.right; anchors.leftMargin: 18 * p.u
                anchors.top: parent.top; anchors.topMargin: 0.24 * parent.height
                text: p.ampm
                font.family: p.display; font.pixelSize: 44 * p.u; font.weight: Font.DemiBold
                color: "white"
            }
        }
    }
    Column {
        anchors.left: hClock.left; anchors.leftMargin: Atelier.space4 * p.u
        anchors.top: hClock.bottom; anchors.topMargin: 6 * p.u
        spacing: Atelier.space1 * p.u
        Text { text: Qt.formatDate(p.now, "dddd"); font.family: p.display; font.pixelSize: 38 * p.u; font.weight: Font.DemiBold; color: "white" }
        Text { text: Qt.formatDate(p.now, "d MMMM yyyy"); font.family: p.display; font.pixelSize: 26 * p.u; color: Qt.rgba(1, 1, 1, 0.8) }
    }
    // cards on the right
    Column {
        visible: o.hyperCards
        anchors.right: parent.right; anchors.rightMargin: 0.06 * p.width
        anchors.verticalCenter: parent.verticalCenter
        width: Math.min(480 * p.u, p.width * 0.32)
        spacing: Atelier.space4 * p.u
        FrostCard { p: _hyperFaceP;
            width: parent.width; height: 150 * p.u
            visible: p.temp !== ""
            Text { x: 30 * p.u; anchors.verticalCenter: parent.verticalCenter; text: p.temp
                font.family: p.display; font.pixelSize: 78 * p.u; font.weight: Font.Light; color: "white" }
            Column {
                anchors.right: parent.right; anchors.rightMargin: 30 * p.u; anchors.verticalCenter: parent.verticalCenter
                spacing: Atelier.space1 * p.u
                Text { anchors.right: parent.right; text: "󰖐"; font.family: Atelier.font; font.pixelSize: 40 * p.u; color: "white" }
                Text { anchors.right: parent.right; text: p.condition || "Weather"; font.family: p.display; font.pixelSize: 22 * p.u; color: Qt.rgba(1, 1, 1, 0.8) }
            }
        }
        FrostCard { p: _hyperFaceP;
            width: parent.width; height: 120 * p.u
            visible: p.hasBattery
            Column {
                x: 30 * p.u; width: parent.width - 60 * p.u
                anchors.verticalCenter: parent.verticalCenter
                spacing: Atelier.space3 * p.u
                Item {
                    width: parent.width; height: batT.height
                    Text { id: batT; text: p.batPct + "%"; font.family: p.display; font.pixelSize: 44 * p.u; font.weight: Font.DemiBold; color: "white" }
                    Text { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                        text: p.charging ? "󰂄  Charging" : "󰁹  On battery"; font.family: p.display; font.pixelSize: 22 * p.u; color: Qt.rgba(1, 1, 1, 0.8) }
                }
                Rectangle {
                    width: parent.width; height: 10 * p.u; radius: height / 2
                    color: Qt.rgba(1, 1, 1, 0.2)
                    Rectangle { width: parent.width * p.batPct / 100; height: parent.height; radius: parent.radius
                        gradient: Gradient { orientation: Gradient.Horizontal
                            GradientStop { position: 0; color: hClock.parent.grad[0] }
                            GradientStop { position: 1; color: hClock.parent.grad[1] } } }
                }
            }
        }
        FrostCard { p: _hyperFaceP;
            width: parent.width; height: 70 * p.u + Math.min(3, p.notifs.length) * 48 * p.u
            visible: p.notifs.length > 0
            Column {
                x: 30 * p.u; y: 22 * p.u; width: parent.width - 60 * p.u
                spacing: 10 * p.u
                Text { text: p.countText; font.family: p.display; font.pixelSize: Atelier.iconLg * p.u; font.weight: Font.DemiBold; color: "white" }
                Repeater {
                    model: p.notifs.slice(0, 3)
                    Row {
                        spacing: Atelier.space3 * p.u
                        width: parent.width
                        AppIcon { p: _hyperFaceP; n: modelData; size: 34 * p.u }
                        Text { width: parent.width - 50 * p.u; anchors.verticalCenter: parent.verticalCenter; elide: Text.ElideRight
                            text: (modelData.appName || "") + " · " + (modelData.summary || "")
                            font.family: p.display; font.pixelSize: 20 * p.u; color: Qt.rgba(1, 1, 1, 0.88) }
                    }
                }
            }
        }
        NowPlaying { p: _hyperFaceP; width: parent.width; visible: !!p.player }
    }
    Hint { p: _hyperFaceP; anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: 50 * p.u }
}
