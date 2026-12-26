import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets
import Quickshell.Bluetooth
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import qs.components
import qs.config
import qs.services
import ".."

// Moved out of ControlCenter.qml: `root` is that file's root, passed in.
Item {
    property var root: null        // ControlCenter.qml's root, always passed in
    readonly property var _listRowP: root      // handed to children (`root: root` would bind theirs to itself)
    id: lr
    property string tid
    property bool first: false
    readonly property var d: root.t(tid)
    implicitHeight: 42
    // the status only where it says something (a name, a problem), not "On"/"Off"
    readonly property string status: d.warn ? d.sub
        : (tid === "wifi" || tid === "bluetooth") && d.on && d.sub !== "On" ? d.sub
        : tid === "record" && d.on ? d.sub : ""
    Rectangle {   // hairline between rows
        visible: !lr.first
        anchors.top: parent.top; anchors.left: parent.left; anchors.right: parent.right
        anchors.leftMargin: 44; anchors.rightMargin: Atelier.space3
        height: 1; color: Atelier.outline
    }
    Rectangle {   // hover wash
        anchors.fill: parent; anchors.margins: 3
        radius: Atelier.radiusMd
        color: Atelier.containerHigh
        opacity: lrMa.containsMouse ? 0.6 : 0
        Behavior on opacity { Anim { type: "effects" } }
    }
    MouseArea { id: lrMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.act(lr.tid) }
    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 14
        anchors.rightMargin: Atelier.space3
        spacing: Atelier.space3
        Text {
            Layout.preferredWidth: 18
            horizontalAlignment: Text.AlignHCenter
            text: lr.d.icon
            font.family: Atelier.font; font.pixelSize: Atelier.fsXl
            color: lr.d.warn ? Atelier.peach : lr.d.on ? (lr.d.red ? Atelier.red : Atelier.text) : Atelier.subtext
            Behavior on color { CAnim {} }
        }
        Text {
            text: lr.d.label
            font.family: Atelier.fontUi; font.pixelSize: Atelier.fsBody; font.weight: Atelier.wLabel
            color: Atelier.text
        }
        Text {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            horizontalAlignment: Text.AlignRight
            text: lr.status
            elide: Text.ElideRight
            font.family: Atelier.fontUi; font.pixelSize: Atelier.fsMd
            color: lr.d.warn ? Atelier.peach : Atelier.subtext
            Behavior on color { CAnim {} }
        }
        Text {    // a chevron where there's more (Wi-Fi networks, Bluetooth devices, night light…)
            visible: lr.d.details !== ""
            text: "󰅂"
            font.family: Atelier.font; font.pixelSize: Atelier.fsLg
            color: chMa.containsMouse ? Atelier.text : Atelier.subtext
            MouseArea { id: chMa; anchors.fill: parent; anchors.margins: -8; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.details(lr.tid) }
        }
        PillSwitch { root: _listRowP; accessibleLabel: lr.d.label; on: lr.d.on; warn: lr.d.warn; onToggled: root.act(lr.tid) }
    }
}
