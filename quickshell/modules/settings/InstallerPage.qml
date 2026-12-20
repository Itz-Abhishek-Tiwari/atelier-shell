import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services

// Settings → Install & remove. Finding, installing and removing apps lives in one place, the
// Software drawer (from the launcher, the control center or this button); this page used to repeat it with
// a second search box, list and button style. Now it only summarises and opens the drawer.
ColumnLayout {
    id: page
    required property var win
    Layout.fillWidth: true
    spacing: 20

    readonly property bool shown: !!win && win.visible && win.page === "installer"
    onShownChanged: if (shown) Packages.ensureReady()

    SettingCard {
        title: "Apps"
        SettingRow {
            label: "Software"
            description: "Search the Arch repos and the AUR, install apps, and remove the ones you installed"
                + (Packages.installed.length ? " · " + Packages.installed.filter(p => p.app !== "").length + " apps installed" : "")
            Chip { icon: "󰏓"; text: "Open Software"; tint: Atelier.accent; interactive: true; implicitHeight: 32
                   onClicked: page.win.requestOverlay("software") }
        }
    }
}
