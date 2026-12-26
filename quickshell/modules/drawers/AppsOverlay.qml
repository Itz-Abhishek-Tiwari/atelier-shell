import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import qs.components
import qs.config

// App grid drawer: every installed app, browsable by category, rising from the bottom edge.
// The launcher (Super+Space) is for searching; this is for looking around.
//   Type to filter · ←↑↓→ move · Enter launch · Tab / Shift+Tab switch category · Esc close
// Launches count towards the same usage file as the launcher, so "Frequent" and the
// launcher's ranking agree.
Item {
    id: root
    visible: false
    anchors.fill: parent    // fills the shared DrawerHost window
    readonly property Item bodyItem: drawer

    property bool isLight: Atelier.isLight
    property bool animActive: false
    property real openedAt: 0

    signal closedSignal()

    readonly property int cols: 8   // 8 so the 9 category tabs (incl. Android) fit the panel width
    readonly property int cellW: 106
    readonly property int cellH: 114
    readonly property int visibleRows: 4
    readonly property int pad: 24
    readonly property int bodyW: cols * cellW + 2 * pad
    // search pill + tabs + grid (Frequent card scrolls with it), with 16 px gaps
    readonly property int bodyH: pad + 48 + 16 + 34 + 16 + visibleRows * cellH + 50

    // ── Data ─────────────────────────────────────────────────────────────────
    // one cell per app name: duplicate .desktop files (system + user copies) would show twice
    readonly property var apps: {
        const seen = {};
        return DesktopEntries.applications.values
            .filter(e => {
                if (e.noDisplay) return false;
                const k = e.name.toLowerCase();
                if (seen[k]) return false;
                seen[k] = true;
                return true;
            })
            .sort((a, b) => a.name.localeCompare(b.name));
    }

    // freedesktop main categories → our tabs (first match wins)
    readonly property var groups: [
        // Waydroid's per-app entries (setup/waydroid.sh); first, so "Settings" etc. don't land in System
        { id: "android", glyph: "󰀲",  label: "Android",  tint: Atelier.green,    cats: ["X-WayDroid-App"] },
        { id: "dev", glyph: "󰅩",      label: "Dev",      tint: Atelier.green,    cats: ["Development", "IDE", "TextEditor"] },
        { id: "internet", glyph: "󰖟", label: "Internet", tint: Atelier.blue,     cats: ["Network", "WebBrowser", "Email", "Chat", "InstantMessaging"] },
        { id: "media", glyph: "󰝚",    label: "Media",    tint: Atelier.pink,     cats: ["AudioVideo", "Audio", "Video", "Graphics", "Photography", "Music"] },
        { id: "games", glyph: "󰊴",    label: "Games",    tint: Atelier.peach,    cats: ["Game"] },
        { id: "office", glyph: "󰈙",   label: "Office",   tint: Atelier.yellow,   cats: ["Office", "Education", "Science", "Documentation"] },
        { id: "system", glyph: "󰒓",   label: "System",   tint: Atelier.sky,      cats: ["System", "Settings", "Utility", "Monitor", "TerminalEmulator", "FileManager", "Accessories"] }
    ]

    function groupOf(app) {
        const cs = app.categories || [];
        for (const g of groups)
            if (g.cats.some(c => cs.includes(c))) return g.id;
        return "other";
    }

    // tabs that actually have apps
    readonly property var tabs: {
        const used = {};
        for (const a of apps) used[groupOf(a)] = true;
        const t = [{ id: "all", glyph: "󰀻", label: "All", tint: Atelier.accent }];
        for (const g of groups) if (used[g.id]) t.push(g);
        if (used.other) t.push({ id: "other", glyph: "󰇘", label: "Other", tint: Atelier.lavender });
        return t;
    }
    property string tab: "all"

    property var usage: ({})
    FileView {
        id: usageFile
        path: Quickshell.statePath("launcher-usage.json")   // shared with the launcher
        printErrors: false
        // follow the launcher's writes instead of reload() on open: a reload while the first
        // read is in flight drops it, and Frequent stayed empty on the first open
        watchChanges: true
        onFileChanged: reload()
        onLoaded: { try { root.usage = JSON.parse(text()) || {}; } catch (e) { root.usage = {}; } }
    }

    readonly property var frequent: apps
        .filter(a => (usage["app:" + a.id] || 0) > 0)
        .sort((a, b) => (usage["app:" + b.id] || 0) - (usage["app:" + a.id] || 0))
        .slice(0, cols)

    readonly property string query: filter.text.trim().toLowerCase()
    readonly property var shown: {
        const q = query;
        return apps.filter(a => {
            if (q) {
                const hay = (a.name + " " + (a.genericName || "") + " " + (a.keywords || []).join(" ")).toLowerCase();
                return hay.includes(q);     // a filter spans every category
            }
            return tab === "all" || groupOf(a) === tab;
        });
    }
    onShownChanged: grid.currentIndex = 0

    function iconFor(app) {
        const icon = app.icon || "";
        return icon.startsWith("/") ? "file://" + icon : (icon ? Quickshell.iconPath(icon, true) : "");
    }

    function launch(app) {
        const u = Object.assign({}, usage);
        u["app:" + app.id] = (u["app:" + app.id] || 0) + 1;
        usage = u;
        usageFile.setText(JSON.stringify(u));
        if (app.runInTerminal) Quickshell.execDetached([Settings.behavior.terminal, "-e"].concat(app.command));
        else app.execute();
        close();
    }

    function stepTab(d) {
        const i = tabs.findIndex(t => t.id === tab);
        tab = tabs[(i + d + tabs.length) % tabs.length].id;
        filter.text = "";
    }

    // ── Open / close ─────────────────────────────────────────────────────────
    function toggle() { if (visible && animActive) close(); else open(); }

    function open() {
        visible = true;
        animActive = true;
        openedAt = Date.now();
        filter.text = "";
        tab = "all";
        grid.currentIndex = 0;
        grid.positionViewAtBeginning();
        focusTimer.restart();
    }

    function close() {
        animActive = false;
        closeTimer.restart();
        closedSignal();
    }

    Timer { id: focusTimer; interval: 30; onTriggered: filter.forceActiveFocus() }
    Timer {
        id: closeTimer
        interval: Atelier.durClose + 40
        onTriggered: if (!root.animActive) root.visible = false
    }

    MouseArea { anchors.fill: parent; onClicked: root.close() }

    EdgeDrawer {
        id: drawer
        edge: Atelier.barEdge === "bottom" ? "top" : "bottom"   // from the bottom (top if the bar lives there)
        open: root.animActive
        bodyWidth: root.bodyW
        bodyHeight: root.bodyH

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: root.pad
            anchors.bottomMargin: 20
            spacing: 16

            // ── search pill ───────────────────────────────────────────────────
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 48
                radius: Math.min(height / 2, Atelier.radiusLg)
                color: Atelier.containerHigh
                border.width: 1
                border.color: filter.activeFocus ? Qt.alpha(Atelier.accent, 0.5) : Atelier.outline
                Behavior on border.color { CAnim {} }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 18
                    anchors.rightMargin: 8
                    spacing: Atelier.space3

                    Text {
                        text: "󰍉"
                        font.family: Atelier.font
                        font.pixelSize: Atelier.iconMd
                        color: Atelier.accent
                    }

                    TextField {
                        id: filter
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        background: null
                        leftPadding: 0
                        placeholderText: "Search " + root.apps.length + " apps"
                        placeholderTextColor: Qt.alpha(Atelier.subtext, 0.6)
                        color: Atelier.text
                        font.family: Atelier.fontUi
                        font.pixelSize: Atelier.fsXl
                        verticalAlignment: TextInput.AlignVCenter

                        Keys.onPressed: (e) => {
                            if (e.isAutoRepeat && Date.now() - root.openedAt < 350) { e.accepted = true; return; }
                            const n = root.shown.length;
                            if (e.key === Qt.Key_Escape) { root.close(); e.accepted = true; }
                            else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) {
                                if (n > 0) root.launch(root.shown[grid.currentIndex]);
                                e.accepted = true;
                            }
                            else if (e.key === Qt.Key_Tab) { root.stepTab(1); e.accepted = true; }
                            else if (e.key === Qt.Key_Backtab) { root.stepTab(-1); e.accepted = true; }
                            else if (e.key === Qt.Key_Down) { grid.currentIndex = Math.min(n - 1, grid.currentIndex + root.cols); e.accepted = true; }
                            else if (e.key === Qt.Key_Up) { grid.currentIndex = Math.max(0, grid.currentIndex - root.cols); e.accepted = true; }
                            else if (e.key === Qt.Key_Right && filter.cursorPosition === filter.text.length) { grid.currentIndex = Math.min(n - 1, grid.currentIndex + 1); e.accepted = true; }
                            else if (e.key === Qt.Key_Left && filter.cursorPosition === filter.text.length) { grid.currentIndex = Math.max(0, grid.currentIndex - 1); e.accepted = true; }
                        }
                    }

                    // result count, as a quiet pill at the end of the field
                    Rectangle {
                        Layout.preferredHeight: 32
                        Layout.preferredWidth: countLabel.implicitWidth + 24
                        radius: Math.min(height / 2, Atelier.radiusSm)
                        color: Atelier.container
                        Text {
                            id: countLabel
                            anchors.centerIn: parent
                            text: root.shown.length + (root.query ? " found" : root.shown.length === 1 ? " app" : " apps")
                            font.family: Atelier.fontUi
                            font.pixelSize: Atelier.fsSm
                            font.weight: Atelier.wLabel
                            color: Atelier.subtext
                        }
                    }
                }
            }

            // ── category tabs (dimmed while filtering: the filter spans everything) ──
            Row {
                Layout.preferredHeight: 34
                spacing: 6
                opacity: root.query ? 0.35 : 1
                Behavior on opacity { Anim { type: "effects" } }

                Repeater {
                    model: root.tabs
                    Rectangle {
                        id: tabPill
                        required property var modelData
                        readonly property bool on: root.tab === modelData.id && !root.query
                        width: tabContent.implicitWidth + 26
                        height: 34
                        radius: Math.min(height / 2, Atelier.radiusMd)
                        color: on ? Qt.alpha(modelData.tint, 0.18) : tabMa.containsMouse ? Atelier.hover : "transparent"
                        border.width: 1
                        border.color: on ? Qt.alpha(modelData.tint, 0.5) : Atelier.outline
                        Behavior on color { CAnim {} }
                        Behavior on border.color { CAnim {} }

                        Row {
                            id: tabContent
                            anchors.centerIn: parent
                            spacing: 7
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: tabPill.modelData.glyph || ""
                                font.family: Atelier.font
                                font.pixelSize: Atelier.iconSm
                                color: tabPill.on ? tabPill.modelData.tint : Atelier.subtext
                                Behavior on color { CAnim {} }
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: tabPill.modelData.label
                                font.family: Atelier.fontUi
                                font.pixelSize: Atelier.fsMd
                                font.weight: tabPill.on ? Atelier.wStrong : Atelier.wLabel
                                color: tabPill.on ? tabPill.modelData.tint : Atelier.subtext1
                                Behavior on color { CAnim {} }
                            }
                        }
                        MouseArea {
                            id: tabMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: { root.tab = tabPill.modelData.id; filter.text = ""; filter.forceActiveFocus(); }
                        }
                    }
                }
            }

            // ── the grid ──────────────────────────────────────────────────────
            GridView {
                id: grid
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                cellWidth: root.cellW
                cellHeight: root.cellH
                boundsBehavior: Flickable.StopAtBounds
                ScrollFade { parent: grid; flickable: grid }
                highlightMoveDuration: 0
                model: root.shown

                // "Frequent" card on top of All (not while filtering)
                header: Item {
                    width: grid.width
                    height: root.tab === "all" && !root.query && root.frequent.length > 0 ? root.cellH + 46 : 0
                    visible: height > 0

                    Rectangle {
                        width: parent.width
                        height: parent.height - 14
                        radius: Atelier.radiusLg
                        color: Atelier.container
                        border.width: 1
                        border.color: Atelier.outline

                        Text {
                            x: 16
                            y: 12
                            text: "FREQUENT"
                            font.family: Atelier.fontUi
                            font.pixelSize: Atelier.fsMicro
                            font.weight: Atelier.wStrong
                            font.letterSpacing: 1.6
                            color: Atelier.accent
                        }
                        Row {
                            y: 22
                            Repeater {
                                model: root.frequent
                                AppCell { required property var modelData; app: modelData; current: false }
                            }
                        }
                    }
                }

                delegate: AppCell {
                    required property var modelData
                    required property int index
                    app: modelData
                    current: grid.currentIndex === index
                }
                onCurrentIndexChanged: positionViewAtIndex(currentIndex, GridView.Contain)

                EmptyState {
                    anchors.centerIn: parent
                    visible: root.shown.length === 0
                    icon: "󰍉"
                    text: "Nothing matches “" + filter.text + "”"
                    hint: "Space opens the launcher: it also searches the web and runs commands"
                }
            }
        }
    }

    component AppCell: Item {
        id: cell
        property var app
        property bool current: false
        width: root.cellW
        height: root.cellH

        Rectangle {
            anchors.fill: parent
            anchors.margins: 4
            radius: Atelier.radiusLg
            color: cell.current ? Qt.alpha(Atelier.accent, 0.14) : cellMa.containsMouse ? Atelier.hover : "transparent"
            border.width: 1
            border.color: cell.current ? Qt.alpha(Atelier.accent, 0.45) : "transparent"
            Behavior on color { CAnim {} }
            Behavior on border.color { CAnim {} }
        }

        Item {
            id: iconBox
            width: 54
            height: 54
            anchors.horizontalCenter: parent.horizontalCenter
            y: 14
            scale: Atelier.zoom(cellMa.pressed ? 0.9 : cellMa.containsMouse ? 1.06 : 1)
            Behavior on scale { Anim { type: "fastSpatial" } }
            readonly property string src: cell.app ? root.iconFor(cell.app) : ""
            IconImage { anchors.fill: parent; visible: iconBox.src !== ""; source: iconBox.src; asynchronous: true }
            Rectangle {   // letter tile when the theme lacks the icon
                anchors.fill: parent
                visible: iconBox.src === ""
                radius: Atelier.radiusMd
                color: Qt.alpha(Atelier.lavender, 0.16)
                Text {
                    anchors.centerIn: parent
                    text: cell.app ? cell.app.name.charAt(0).toUpperCase() : ""
                    font.family: Atelier.fontUi
                    font.pixelSize: 24
                    font.weight: Atelier.wStrong
                    color: Atelier.lavender
                }
            }
        }

        Text {
            anchors.top: iconBox.bottom
            anchors.topMargin: 9
            anchors.horizontalCenter: parent.horizontalCenter
            width: root.cellW - 16
            horizontalAlignment: Text.AlignHCenter
            text: cell.app ? cell.app.name : ""
            font.family: Atelier.fontUi
            font.pixelSize: Atelier.fsSm
            font.weight: cell.current ? Atelier.wStrong : Atelier.wLabel
            color: cell.current ? Atelier.text : Atelier.subtext1
            Behavior on color { CAnim {} }
            wrapMode: Text.Wrap
            maximumLineCount: 2
            elide: Text.ElideRight
            lineHeight: 0.95
        }

        MouseArea {
            id: cellMa
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: if (cell.app) root.launch(cell.app)
        }
    }
}
