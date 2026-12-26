import QtQuick
import Quickshell
import Quickshell.Widgets
import qs.components
import qs.config

// A pinned app: its real icon (found from the command), so it matches the workspace and tray icons.
// No desktop entry, or "Real app icons" off in Settings → Bar: the glyph and colour picked there.
ActionSurface {
    id: app
    property var bar: null              // Waybar.qml's root, always passed in
    property var pin: ({})              // { icon, color, cmd }

    readonly property string source: {
        if (!Settings.bar.appIcons || DesktopEntries.applications.values.length === 0) return "";
        for (const alt of (pin.cmd || "").split("||")) {      // "ghostty || kitty": the first one installed
            const exe = (alt.trim().split(/\s+/)[0] || "").split("/").pop();
            const e = exe ? DesktopEntries.heuristicLookup(exe) : null;
            if (e && e.icon) return bar.iconSource(e.icon);
        }
        return "";
    }
    accessibleLabel: "Open " + (pin.cmd || "app").split("||")[0].trim()
    onActivated: Quickshell.execDetached(["sh", "-c", pin.cmd])
    implicitWidth: bar.cell; implicitHeight: bar.cell
    radius: bar.cellRadius
    color: "transparent"
    StateLayer { mouseArea: ma }

    Item {
        anchors.fill: parent
        scale: Atelier.zoom(ma.pressed ? 0.88 : 1)
        Behavior on scale { Anim { type: "fastSpatial" } }
        IconImage {
            anchors.centerIn: parent
            visible: app.source !== ""
            implicitSize: app.bar.appIcon
            source: app.source
            asynchronous: true
        }
        Text {
            anchors.centerIn: parent
            visible: app.source === ""
            text: app.pin.icon || ""
            font.family: Atelier.font; font.pixelSize: app.bar.glyph
            color: Atelier[app.pin.color] !== undefined ? Atelier[app.pin.color] : Atelier.text
        }
    }
    MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: app.activated() }
}
