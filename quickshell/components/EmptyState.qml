import QtQuick
import QtQuick.Layouts
import qs.config

// What an empty, loading or failed list shows, the same everywhere: a quiet glyph, one line,
// and optionally a second, smaller line (what to do about it).
//   EmptyState { icon: "󰍉"; text: "Nothing matches"; hint: "Try fewer words" }
//   EmptyState { busy: true; text: "Reading sensors…" }     // the glyph breathes while loading
//   EmptyState { icon: "󰀦"; text: "Couldn't load"; error: true }
ColumnLayout {
    id: es
    property string icon: ""
    property string text: ""
    property string hint: ""
    property bool busy: false
    property bool error: false
    spacing: Atelier.space2
    Text {
        id: glyph
        Layout.alignment: Qt.AlignHCenter
        visible: text !== ""
        text: es.icon !== "" ? es.icon : es.busy ? "󰑐" : ""
        font.family: Atelier.font; font.pixelSize: 26
        color: es.error ? Atelier.red : Atelier.overlay1
        SequentialAnimation on opacity {
            running: es.busy && es.visible
            loops: Animation.Infinite
            onRunningChanged: if (!running) glyph.opacity = 1
            NumberAnimation { to: 0.35; duration: 700; easing.type: Easing.InOutSine }
            NumberAnimation { to: 1; duration: 700; easing.type: Easing.InOutSine }
        }
    }
    Text {
        Layout.alignment: Qt.AlignHCenter
        Layout.maximumWidth: 360
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.WordWrap
        text: es.text
        font.family: Atelier.fontUi; font.pixelSize: Atelier.fsLg
        color: es.error ? Atelier.red : Atelier.subtext
    }
    Text {
        Layout.alignment: Qt.AlignHCenter
        Layout.maximumWidth: 360
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.WordWrap
        visible: es.hint !== ""
        text: es.hint
        font.family: Atelier.fontUi; font.pixelSize: Atelier.fsSm
        color: Atelier.overlay1
    }
}
