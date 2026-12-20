import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Mpris
import qs.config
import qs.services

// Separate card-based desktop widgets. The original typographic DesktopWidgets stays independent.
PanelWindow {
    id: root
    visible: Settings.widgets.cardsEnabled && !Perf.hideWidgets
    color: "transparent"
    implicitWidth: stack.implicitWidth + 28
    implicitHeight: stack.implicitHeight + 28
    anchors { top: true; right: true }
    margins { top: Atelier.insetTop + 34; right: Atelier.insetRight + 34 }
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.exclusionMode: ExclusionMode.Ignore
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    WlrLayershell.namespace: "quickshell-desktop-cards"

    property date now: new Date()
    property real cpu: 0
    property real memory: 0
    property var previous: null
    readonly property var player: {
        const values = Mpris.players.values;
        return values.find(p => p.isPlaying) || values[0] || null;
    }
    readonly property color ink: Atelier.text
    readonly property string weatherSummary: Weather.line || "Weather loading"

    Timer {
        interval: 30000; repeat: true; running: true; triggeredOnStart: true
        onTriggered: root.now = new Date()
    }
    FileView { id: procStat; path: "/proc/stat"; printErrors: false }
    FileView { id: procMem; path: "/proc/meminfo"; printErrors: false }
    Timer {
        interval: 4000; repeat: true; running: root.visible; triggeredOnStart: true
        onTriggered: {
            procStat.reload(); procMem.reload();
            const fields = (procStat.text().split("\n")[0] || "").trim().split(/\s+/).slice(1).map(Number);
            if (fields.length >= 4) {
                const idle = fields[3] + (fields[4] || 0), total = fields.reduce((a, b) => a + b, 0);
                if (root.previous) {
                    const dt = total - root.previous.total, di = idle - root.previous.idle;
                    if (dt > 0) root.cpu = Math.max(0, Math.min(1, 1 - di / dt));
                }
                root.previous = { total: total, idle: idle };
            }
            const mem = procMem.text();
            const total = Number((mem.match(/^MemTotal:\s+(\d+)/m) || [0, 0])[1]);
            const free = Number((mem.match(/^MemAvailable:\s+(\d+)/m) || [0, 0])[1]);
            if (total > 0) root.memory = 1 - free / total;
        }
    }

    Column {
        id: stack
        anchors.centerIn: parent
        spacing: 10
        opacity: 1

        Rectangle {
            width: 312 * Settings.widgets.cardsScale; height: 114 * Settings.widgets.cardsScale; radius: 24 * Settings.widgets.cardsScale
            color: Qt.alpha(Atelier.base, 0.9); border.width: 1; border.color: Qt.alpha(Atelier.text, 0.1)
            Column {
                anchors.fill: parent; anchors.margins: 18 * Settings.widgets.cardsScale; spacing: 8 * Settings.widgets.cardsScale
                Text { text: Qt.formatDate(root.now, "ddd, d MMMM").toUpperCase(); color: Atelier.subtext; font.family: Atelier.fontUi; font.pixelSize: 10 * Settings.widgets.cardsScale; font.letterSpacing: 1.2 }
                Text { text: Qt.formatTime(root.now, Atelier.clock24 ? "HH:mm" : "h:mm"); color: Atelier.text; font.family: Atelier.fontDisplay; font.pixelSize: 42 * Settings.widgets.cardsScale; font.weight: Font.Light; font.features: { "tnum": 1 } }
            }
        }

        Rectangle {
            visible: Settings.widgets.cardsWeather
            width: 312 * Settings.widgets.cardsScale; height: 68 * Settings.widgets.cardsScale; radius: 18 * Settings.widgets.cardsScale
            color: Qt.alpha(Atelier.surface0, 0.92); border.width: 1; border.color: Qt.alpha(Atelier.text, 0.08)
            Row {
                anchors.fill: parent; anchors.margins: 15 * Settings.widgets.cardsScale; spacing: 12
                Text { text: "󰖐"; color: Atelier.sky; font.family: Atelier.font; font.pixelSize: 23 * Settings.widgets.cardsScale; anchors.verticalCenter: parent.verticalCenter }
                Column {
                    anchors.verticalCenter: parent.verticalCenter; spacing: 2
                    Text { text: "WEATHER"; color: Atelier.subtext; font.family: Atelier.fontUi; font.pixelSize: 9 * Settings.widgets.cardsScale; font.letterSpacing: 1 }
                    Text { text: root.weatherSummary; color: Atelier.text; font.family: Atelier.fontUi; font.pixelSize: 12 * Settings.widgets.cardsScale; elide: Text.ElideRight; width: 230 * Settings.widgets.cardsScale }
                }
            }
        }

        Rectangle {
            visible: Settings.widgets.cardsSystem
            width: 312 * Settings.widgets.cardsScale; height: 96 * Settings.widgets.cardsScale; radius: 18 * Settings.widgets.cardsScale
            color: Qt.alpha(Atelier.surface0, 0.92); border.width: 1; border.color: Qt.alpha(Atelier.text, 0.08)
            Column {
                anchors.fill: parent; anchors.margins: 15 * Settings.widgets.cardsScale; spacing: 9 * Settings.widgets.cardsScale
                Text { text: "SYSTEM PULSE"; color: Atelier.subtext; font.family: Atelier.fontUi; font.pixelSize: 9 * Settings.widgets.cardsScale; font.letterSpacing: 1 }
                Row {
                    spacing: 8
                    Text { text: "CPU"; color: Atelier.text; font.family: Atelier.font; font.pixelSize: 9 * Settings.widgets.cardsScale }
                    Rectangle { width: 148 * Settings.widgets.cardsScale; height: 5 * Settings.widgets.cardsScale; radius: 3; color: Qt.alpha(Atelier.blue, 0.22); anchors.verticalCenter: parent.verticalCenter
                        Rectangle { width: parent.width * root.cpu; height: parent.height; radius: 3; color: Atelier.blue } }
                    Text { text: Math.round(root.cpu * 100) + "%"; color: Atelier.subtext; font.family: Atelier.font; font.pixelSize: 9 * Settings.widgets.cardsScale }
                }
                Row {
                    spacing: 8
                    Text { text: "RAM"; color: Atelier.text; font.family: Atelier.font; font.pixelSize: 9 * Settings.widgets.cardsScale }
                    Rectangle { width: 148 * Settings.widgets.cardsScale; height: 5 * Settings.widgets.cardsScale; radius: 3; color: Qt.alpha(Atelier.mauve, 0.22); anchors.verticalCenter: parent.verticalCenter
                        Rectangle { width: parent.width * root.memory; height: parent.height; radius: 3; color: Atelier.mauve } }
                    Text { text: Math.round(root.memory * 100) + "%"; color: Atelier.subtext; font.family: Atelier.font; font.pixelSize: 9 * Settings.widgets.cardsScale }
                }
            }
        }

        Rectangle {
            visible: Settings.widgets.cardsFocus
            width: 312 * Settings.widgets.cardsScale; height: 74 * Settings.widgets.cardsScale; radius: 18 * Settings.widgets.cardsScale
            color: Qt.alpha(Atelier.surface0, 0.92); border.width: 1; border.color: Qt.alpha(Atelier.text, 0.08)
            Column {
                anchors.fill: parent; anchors.margins: 15 * Settings.widgets.cardsScale; spacing: 6
                Text { text: root.player ? "NOW PLAYING" : "FOCUS"; color: Atelier.subtext; font.family: Atelier.fontUi; font.pixelSize: 9 * Settings.widgets.cardsScale; font.letterSpacing: 1 }
                Text { width: parent.width; elide: Text.ElideRight; text: root.player ? (root.player.trackTitle || root.player.identity) : "Make room for one good thing"; color: Atelier.text; font.family: Atelier.fontUi; font.pixelSize: 13 * Settings.widgets.cardsScale; font.weight: Atelier.wStrong }
                Text { visible: !!root.player; text: root.player ? (root.player.trackArtist || "") : ""; color: Atelier.subtext; font.family: Atelier.fontUi; font.pixelSize: 10 * Settings.widgets.cardsScale }
            }
        }
    }
}
