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
// this month, today ringed (Harmony)
Frost {
    id: mm
    property bool mondayFirst: true
    readonly property int y0: p.now.getFullYear()
    readonly property int m0: p.now.getMonth()
    readonly property int days: new Date(y0, m0 + 1, 0).getDate()
    readonly property int lead: { const d = new Date(y0, m0, 1).getDay(); return mondayFirst ? (d + 6) % 7 : d; }
    readonly property real cell: (width - 48 * p.u) / 7
    height: mmCol.height + 48 * p.u
    radius: 36 * p.u
    Column {
        id: mmCol
        x: 24 * p.u; y: 24 * p.u
        spacing: 10 * p.u
        Text { text: Qt.formatDate(p.now, "MMMM yyyy"); font.family: p.display; font.pixelSize: 26 * p.u; font.weight: Font.DemiBold; color: "white"; leftPadding: 8 * p.u }
        Grid {
            columns: 7
            Repeater {
                model: mm.mondayFirst ? ["M", "T", "W", "T", "F", "S", "S"] : ["S", "M", "T", "W", "T", "F", "S"]
                Text { required property string modelData; width: mm.cell; height: mm.cell * 0.7; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                    text: modelData; font.family: p.display; font.pixelSize: Atelier.iconMd * p.u; font.weight: Font.DemiBold; color: Qt.rgba(1, 1, 1, 0.55) }
            }
            Repeater {
                model: Math.ceil((mm.lead + mm.days) / 7) * 7
                Item {
                    required property int index
                    readonly property int day: index - mm.lead + 1
                    readonly property bool today: day === p.now.getDate()
                    width: mm.cell; height: mm.cell * 0.86
                    Rectangle { anchors.centerIn: parent; width: Math.min(parent.width, parent.height) * 0.9; height: width; radius: width / 2
                        visible: parent.today; color: Atelier.accent }
                    Text { anchors.centerIn: parent; visible: parent.day >= 1 && parent.day <= mm.days; text: parent.day
                        font.family: p.display; font.pixelSize: 20 * p.u; font.weight: parent.today ? Font.Bold : Font.Normal
                        color: parent.today ? Atelier.onFill : "white" }
                }
            }
        }
    }
}
