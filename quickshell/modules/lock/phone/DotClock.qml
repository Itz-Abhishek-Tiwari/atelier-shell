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
// a 5×7 dot-matrix clock (Dot): lit dots white, the colon in red, unlit dots faint
Row {
    property var p: null                  // PhoneLock.qml (its root), always passed in
    id: dc
    property string text
    property real dot: 16
    property color ink: "white"
    property bool redInk: false             // red digits: the colon goes white instead
    readonly property var glyphs: ({
        "0": ["01110", "10001", "10001", "10001", "10001", "10001", "01110"],
        "1": ["00100", "01100", "00100", "00100", "00100", "00100", "01110"],
        "2": ["01110", "10001", "00001", "00010", "00100", "01000", "11111"],
        "3": ["11111", "00010", "00100", "00010", "00001", "10001", "01110"],
        "4": ["00010", "00110", "01010", "10010", "11111", "00010", "00010"],
        "5": ["11111", "10000", "11110", "00001", "00001", "10001", "01110"],
        "6": ["00110", "01000", "10000", "11110", "10001", "10001", "01110"],
        "7": ["11111", "00001", "00010", "00100", "01000", "01000", "01000"],
        "8": ["01110", "10001", "10001", "01110", "10001", "10001", "01110"],
        "9": ["01110", "10001", "10001", "01111", "00001", "00010", "01100"],
        ":": ["0", "0", "1", "0", "1", "0", "0"]
    })
    spacing: dot * 1.4
    Repeater {
        model: dc.text.split("")
        Grid {
            id: g
            required property string modelData
            readonly property var bits: dc.glyphs[modelData] || dc.glyphs["0"]
            readonly property bool colon: modelData === ":"
            columns: bits[0].length
            spacing: dc.dot * 0.35
            Repeater {
                model: g.bits.length * g.columns
                Rectangle {
                    required property int index
                    readonly property bool lit: g.bits[Math.floor(index / g.columns)].charAt(index % g.columns) === "1"
                    width: dc.dot; height: dc.dot; radius: width / 2
                    color: lit ? (g.colon ? (dc.redInk ? "white" : "#ff1f2d") : dc.ink) : Qt.rgba(1, 1, 1, 0.05)
                }
            }
        }
    }
}
