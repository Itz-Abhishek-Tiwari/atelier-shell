import QtQuick
import qs.config

// Clock → calendar. Side bar: hours over minutes. Top/bottom bar: the date and the time in one line.
Pill {
    id: clk
    property bool showDate: true
    hoverName: "calendar"
    clickable: true
    highlighted: bar.activeOverlay === "calendar"
    pad: bar.vertical ? 7 : 11
    gap: 0
    onClicked: bar.openCalendar(bar.centerOf(clk))
    readonly property color ink: highlighted ? Atelier.selectedInk : Atelier.text
    readonly property color dim: highlighted ? Atelier.selectedInk : Atelier.subtext1

    component Digits: Text {
        font.family: Atelier.fontUi; font.pixelSize: Atelier.fsXl; font.weight: Atelier.wStrong
        font.features: { "tnum": 1 }
        color: clk.ink
    }
    Column {
        visible: clk.bar.vertical
        spacing: -2
        Digits { anchors.horizontalCenter: parent.horizontalCenter; text: Atelier.hour12(clk.bar.now) }
        Digits { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatTime(clk.bar.now, "mm") }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: text !== ""            // empty in 24-hour mode
            topPadding: 3
            text: Atelier.ampm(clk.bar.now)
            font.family: Atelier.fontUi; font.pixelSize: Atelier.fsMicro; font.weight: Atelier.wStrong
            color: clk.dim
        }
    }
    Row {
        visible: !clk.bar.vertical
        spacing: 10
        Text {
            visible: clk.showDate
            anchors.verticalCenter: parent.verticalCenter
            text: Qt.formatDate(clk.bar.now, "ddd d MMM")
            font.family: Atelier.fontUi; font.pixelSize: Atelier.fsLg; font.weight: Atelier.wLabel
            color: clk.dim
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: Atelier.clock24 ? Qt.formatTime(clk.bar.now, "HH:mm") : Qt.formatTime(clk.bar.now, "h:mm AP")
            font.family: Atelier.fontUi; font.pixelSize: Atelier.fsLg; font.weight: Atelier.wStrong
            font.features: { "tnum": 1 }
            color: clk.ink
        }
    }
}
