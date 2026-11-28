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
// notification stack: app + title only (never the message), "+N more"
Column {
    property var p: null                  // PhoneLock.qml (its root), always passed in
    readonly property var _notesP: p      // for children (unique name: `p: p` binds a child's p to itself)
    id: ns
    property int max: 3
    property bool dark: false
    property bool showMore: true
    spacing: Atelier.space2 * p.u
    Repeater {
        model: p.notifs.slice(0, ns.max)
        Frost { p: _notesP;
            // no `required` on purpose (see LockContent.qml: a deleted notification can segfault)
            width: ns.width
            height: 70 * p.u
            radius: 22 * p.u
            wash: ns.dark ? 0.45 : 0.3
            Item {
                id: nIcon
                x: 16 * p.u; anchors.verticalCenter: parent.verticalCenter
                width: 38 * p.u; height: 38 * p.u
                readonly property string src: Notifs.iconFor(modelData)
                IconImage { anchors.fill: parent; visible: parent.src !== ""; source: parent.src; asynchronous: true }
                Text { anchors.centerIn: parent; visible: parent.src === ""; text: "󰂚"; font.family: Atelier.font; font.pixelSize: Atelier.iconLg * p.u; color: "white" }
            }
            Column {
                anchors.left: nIcon.right; anchors.leftMargin: 14 * p.u
                anchors.right: parent.right; anchors.rightMargin: 18 * p.u
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2 * p.u
                Item {
                    width: parent.width; height: appT.height
                    Text { id: appT; width: parent.width - timeT.width - 8; text: modelData.appName || "Notification"; elide: Text.ElideRight
                        font.family: p.display; font.pixelSize: 17 * p.u; color: Qt.rgba(1, 1, 1, 0.75) }
                    Text { id: timeT; anchors.right: parent.right; text: Notifs.timeAgo(Notifs.receivedAt(modelData))
                        font.family: p.display; font.pixelSize: 17 * p.u; color: Qt.rgba(1, 1, 1, 0.6) }
                }
                Text { width: parent.width; text: modelData.summary || ""; elide: Text.ElideRight
                    font.family: p.display; font.pixelSize: 21 * p.u; font.weight: Font.DemiBold; color: "white" }
            }
        }
    }
    Text {
        visible: ns.showMore && p.notifs.length > ns.max
        anchors.horizontalCenter: parent.horizontalCenter
        text: "+" + (p.notifs.length - ns.max) + " more"
        font.family: p.display; font.pixelSize: Atelier.iconMd * p.u; font.weight: Font.Medium; color: Qt.rgba(1, 1, 1, 0.75)
    }
}
