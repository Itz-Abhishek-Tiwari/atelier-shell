import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.components
import qs.config
import qs.services

// Git drawer: the repository of the focused window (services/GitStatus.qml finds it), opened
// from the bar's git pill. Branch with ahead/behind and the last fetch, one-click fetch / pull /
// push / stash, the changed files (click opens one), a branch switcher, the latest commits
// (click copies the hash), a quick "commit everything", and the repo in a terminal, an editor
// or lazygit. Data: scripts/gitinfo.py (read-only). Actions run git with no prompts
// (GIT_TERMINAL_PROMPT=0): anything that needs a password says so and offers the terminal.
// Open: click the bar's git pill · IPC `git toggle|open|close`.
Item {
    id: root
    visible: false
    anchors.fill: parent    // fills the shared DrawerHost window
    readonly property Item bodyItem: drawer

    property bool isLight: Atelier.isLight
    property bool animActive: false
    property real centerY: 0
    property double openedAt: 0
    signal closedSignal()

    // the repo is fixed when the drawer opens: clicking in it shouldn't switch projects
    property string repo: ""
    property var info: ({})
    readonly property bool has: !!info.repo
    readonly property var files: info.files || []
    property bool showBranches: false
    property string busy: ""                 // the running action's label
    property string result: ""               // its outcome, one line
    property bool resultBad: false
    property var now: new Date()

    function open(cy) {
        centerY = cy || 0;
        repo = GitStatus.repo;
        showBranches = false;
        result = "";
        visible = true;
        animActive = true;
        openedAt = Date.now();
        refresh();
        focusTimer.restart();
    }
    function close() {
        animActive = false;
        closeTimer.restart();
        closedSignal();
    }
    function hideNow() { animActive = false; closeTimer.stop(); visible = false; }

    function refresh() {
        if (!repo) { info = ({}); return; }
        infoProc.command = ["python3", "-I", Quickshell.shellDir + "/scripts/gitinfo.py", repo];
        infoProc.running = true;
    }

    // ── actions ─────────────────────────────────────────────────────────────
    function run(label, args, okText) {
        if (busy !== "" || !repo) return;
        busy = label;
        result = "";
        act.okText = okText;
        act.command = ["env", "GIT_TERMINAL_PROMPT=0", "GIT_ASKPASS=true", "SSH_ASKPASS_REQUIRE=never",
                       "git", "-C", repo].concat(args);
        act.running = true;
    }
    function inRepo(argv) {     // start something with the repo as its working directory
        Quickshell.execDetached(["sh", "-c", 'cd "$0" && exec "$@"', repo].concat(argv));
    }
    function openTerminal() { inRepo([Settings.behavior.terminal]); close(); }
    function openLazygit() { inRepo([Settings.behavior.terminal, "-e", "lazygit"]); close(); }
    function openEditor() { inRepo(["code", "."]); close(); }
    function openFile(path) { Quickshell.execDetached(["xdg-open", repo + "/" + path]); }
    function copy(text, what) { Quickshell.execDetached(["wl-copy", text]); result = "Copied " + what; resultBad = false; }

    function ago(t) {
        if (!t) return "never";
        const s = Math.max(0, Math.round(now.getTime() / 1000 - t));
        return s < 60 ? "just now" : s < 3600 ? Math.floor(s / 60) + "m ago" : s < 86400 ? Math.floor(s / 3600) + "h ago"
             : s < 86400 * 30 ? Math.floor(s / 86400) + "d ago" : Qt.formatDate(new Date(t * 1000), "d MMM yyyy");
    }
    readonly property var kindStyle: ({
        staged:    { tag: "S", tint: Atelier.green },
        modified:  { tag: "M", tint: Atelier.peach },
        untracked: { tag: "U", tint: Atelier.subtext },
        deleted:   { tag: "D", tint: Atelier.red },
        renamed:   { tag: "R", tint: Atelier.blue },
        conflict:  { tag: "!", tint: Atelier.red }
    })

    Process {
        id: infoProc
        stdout: StdioCollector {
            onStreamFinished: { try { root.info = JSON.parse(text); } catch (e) { root.info = ({}); } }
        }
    }
    Process {
        id: act
        property string okText: ""
        stderr: StdioCollector { id: actErr }
        onExited: (code) => {
            const err = actErr.text.trim().split("\n").filter(l => l && !l.startsWith("hint:")).pop() || "";
            root.resultBad = code !== 0;
            root.result = code === 0 ? act.okText
                : /could not read Username|Authentication failed|Permission denied|terminal prompts disabled/i.test(actErr.text)
                    ? "Needs your password or key: open it in the terminal"
                    : (err.replace(/^(error|fatal): /, "") || "git exited with " + code);
            root.busy = "";
            root.refresh();
            GitStatus.refresh();
        }
    }

    Timer { id: focusTimer; interval: 40; onTriggered: keys.forceActiveFocus() }
    Timer { id: closeTimer; interval: Atelier.durClose + 40; onTriggered: if (!root.animActive) root.visible = false }
    Timer { interval: 30000; repeat: true; running: root.visible; onTriggered: root.now = new Date() }

    MouseArea { anchors.fill: parent; onClicked: root.close() }

    EdgeDrawer {
        id: drawer
        edge: Atelier.barEdge
        open: root.animActive
        anchorPos: root.centerY > 0 ? root.centerY : -1
        bodyWidth: 440
        bodyHeight: content.implicitHeight + 2 * Atelier.space4
        Behavior on bodyHeight { NumberAnimation { duration: Atelier.ms(240); easing.type: Easing.BezierSpline; easing.bezierCurve: Atelier.curveStandard } }

        MouseArea { anchors.fill: parent }   // clicks inside don't close

        Item {
            id: keys
            anchors.fill: parent
            focus: true
            Keys.onPressed: (e) => {
                if (e.isAutoRepeat && Date.now() - root.openedAt < 350) { e.accepted = true; return; }
                if (msg.activeFocus) return;
                if (e.key === Qt.Key_Escape) { if (root.showBranches) root.showBranches = false; else root.close(); }
                else if (e.key === Qt.Key_F) root.run("Fetching", ["fetch", "--prune"], "Fetched");
                else if (e.key === Qt.Key_P && (e.modifiers & Qt.ShiftModifier)) root.run("Pushing", ["push"], "Pushed");
                else if (e.key === Qt.Key_P) root.run("Pulling", ["pull", "--ff-only"], "Up to date");
                else if (e.key === Qt.Key_B) root.showBranches = !root.showBranches;
                else if (e.key === Qt.Key_T) root.openTerminal();
                else if (e.key === Qt.Key_L && root.info.tools && root.info.tools.lazygit) root.openLazygit();
                else if (e.key === Qt.Key_R) root.refresh();
                else return;
                e.accepted = true;
            }
        }

        ColumnLayout {
            id: content
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: Atelier.space4
            spacing: Atelier.space3

            // ── header: repo · branch · ahead/behind ──────────────────────────
            RowLayout {
                Layout.fillWidth: true
                spacing: Atelier.space2
                DrawerTitle {
                    Layout.fillWidth: true
                    icon: "󰊢"
                    tint: root.files.length > 0 ? Atelier.peach : Atelier.green
                    title: root.has ? root.info.name : "Git"
                    subtitle: !root.repo ? "The focused window isn't in a repository"
                        : !root.has ? "Reading…"
                        : (root.files.length ? root.files.length + (root.files.length === 1 ? " change" : " changes") : "Clean")
                          + "  ·  fetched " + root.ago(root.info.lastFetch)
                }
                IconButton { accessibleLabel: "Refresh"; icon: "󰑐"; size: 30; glyphSize: 14; enabled: root.has; onClicked: root.refresh() }
            }

            // branch chip (opens the switcher) + sync state
            RowLayout {
                visible: root.has
                Layout.fillWidth: true
                spacing: Atelier.space2
                Chip {
                    icon: root.info.detached ? "󰜘" : "󰘬"
                    text: root.info.branch || ""
                    mono: true
                    tint: Atelier.accent
                    interactive: true
                    implicitHeight: 30
                    selected: root.showBranches
                    onClicked: root.showBranches = !root.showBranches
                }
                Chip {
                    visible: (root.info.ahead || 0) > 0
                    icon: "󰁝"; text: String(root.info.ahead || 0); mono: true; tint: Atelier.green; implicitHeight: 30
                }
                Chip {
                    visible: (root.info.behind || 0) > 0
                    icon: "󰁅"; text: String(root.info.behind || 0); mono: true; tint: Atelier.peach; implicitHeight: 30
                }
                Chip {
                    visible: (root.info.stashes || 0) > 0
                    icon: "󰏗"; text: root.info.stashes + " stashed"; tint: Atelier.lavender; implicitHeight: 30
                }
                Item { Layout.fillWidth: true }
                Text {
                    visible: !root.info.upstream && !root.info.detached
                    text: "no upstream"
                    font.family: Atelier.fontUi; font.pixelSize: Atelier.fsSm; color: Atelier.subtext
                }
                Text {
                    visible: root.files.length > 0 && ((root.info.added || 0) + (root.info.removed || 0)) > 0
                    text: "+" + (root.info.added || 0) + "  −" + (root.info.removed || 0)
                    font.family: Atelier.font; font.pixelSize: Atelier.fsSm; font.weight: Font.Bold
                    color: Atelier.subtext
                }
            }

            // ── actions ───────────────────────────────────────────────────────
            GridLayout {
                visible: root.has
                Layout.fillWidth: true
                columns: 4
                rowSpacing: Atelier.space2
                columnSpacing: Atelier.space2
                ActionTile { icon: "󰇚"; label: "Fetch"; onActivated: root.run("Fetching", ["fetch", "--prune"], "Fetched") }
                ActionTile {
                    icon: "󰁅"; label: "Pull"
                    badge: (root.info.behind || 0) > 0 ? String(root.info.behind) : ""
                    enabled: !!root.info.upstream
                    onActivated: root.run("Pulling", ["pull", "--ff-only"], "Up to date")
                }
                ActionTile {
                    icon: "󰁝"; label: "Push"
                    badge: (root.info.ahead || 0) > 0 ? String(root.info.ahead) : ""
                    enabled: !root.info.detached
                    onActivated: root.info.upstream ? root.run("Pushing", ["push"], "Pushed")
                                                    : root.run("Publishing", ["push", "-u", "origin", root.info.branch], "Published " + root.info.branch)
                }
                ActionTile {
                    icon: root.files.length > 0 ? "󰏗" : "󰏖"
                    label: root.files.length > 0 ? "Stash" : "Pop"
                    enabled: root.files.length > 0 || (root.info.stashes || 0) > 0
                    onActivated: root.files.length > 0
                        ? root.run("Stashing", ["stash", "push", "--include-untracked", "-m", "Atelier · " + Qt.formatDateTime(new Date(), "d MMM HH:mm")], "Stashed your changes")
                        : root.run("Restoring", ["stash", "pop"], "Restored the last stash")
                }
                ActionTile { icon: "󰆍"; label: "Terminal"; onActivated: root.openTerminal() }
                ActionTile { icon: "󰨞"; label: "VS Code"; onActivated: root.openEditor() }
                ActionTile { icon: "󰊢"; label: "lazygit"; enabled: !!(root.info.tools && root.info.tools.lazygit); onActivated: root.openLazygit() }
                ActionTile { icon: "󰆏"; label: "Copy name"; onActivated: root.copy(root.info.branch, "the branch name") }
            }

            // what the last action did (or is doing)
            Text {
                visible: root.busy !== "" || root.result !== ""
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                text: root.busy !== "" ? root.busy + "…" : root.result
                font.family: Atelier.fontUi; font.pixelSize: Atelier.fsSm
                color: root.busy !== "" ? Atelier.subtext : root.resultBad ? Atelier.red : Atelier.green
            }

            // ── branch switcher ───────────────────────────────────────────────
            ColumnLayout {
                visible: root.has && root.showBranches
                Layout.fillWidth: true
                spacing: Atelier.space1
                SmallCaps { text: "Switch branch"; Layout.leftMargin: 2 }
                Panel {
                    Layout.fillWidth: true
                    implicitHeight: Math.min(branchList.contentHeight, 6 * 32) + 8
                    clip: true
                    ListView {
                        id: branchList
                        anchors.fill: parent
                        anchors.margins: 4
                        model: root.info.branches || []
                        boundsBehavior: Flickable.StopAtBounds
                        delegate: Rectangle {
                            required property var modelData
                            width: branchList.width
                            height: 32
                            radius: Atelier.radiusSm
                            color: brMa.containsMouse && !modelData.current ? Atelier.containerHigh : "transparent"
                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: Atelier.space2; anchors.rightMargin: Atelier.space2
                                spacing: Atelier.space2
                                Text { text: modelData.current ? "󰄬" : "󰘬"; font.family: Atelier.font; font.pixelSize: Atelier.iconSm
                                       color: modelData.current ? Atelier.green : Atelier.subtext }
                                Text { Layout.fillWidth: true; text: modelData.name; elide: Text.ElideMiddle
                                       font.family: Atelier.font; font.pixelSize: Atelier.fsMd; color: Atelier.text }
                                Text { text: root.ago(modelData.when); font.family: Atelier.fontUi; font.pixelSize: Atelier.fsSm; color: Atelier.subtext }
                            }
                            MouseArea {
                                id: brMa
                                anchors.fill: parent
                                hoverEnabled: true
                                enabled: !modelData.current
                                cursorShape: Qt.PointingHandCursor
                                onClicked: { root.showBranches = false; root.run("Switching", ["switch", modelData.name], "On " + modelData.name); }
                            }
                        }
                        ScrollFade { parent: branchList; flickable: branchList; tint: Atelier.container }
                    }
                }
            }

            // ── changes ───────────────────────────────────────────────────────
            ColumnLayout {
                visible: root.has && !root.showBranches
                Layout.fillWidth: true
                spacing: Atelier.space1
                SmallCaps { text: root.files.length ? "Changes" : "Changes · none, the tree is clean"; Layout.leftMargin: 2 }
                Panel {
                    visible: root.files.length > 0
                    Layout.fillWidth: true
                    implicitHeight: Math.min(fileList.contentHeight, 6 * 28) + 8
                    clip: true
                    ListView {
                        id: fileList
                        anchors.fill: parent
                        anchors.margins: 4
                        model: root.files
                        boundsBehavior: Flickable.StopAtBounds
                        delegate: Rectangle {
                            id: fileRow
                            required property var modelData
                            readonly property var st: root.kindStyle[modelData.kind] || root.kindStyle.modified
                            width: fileList.width
                            height: 28
                            radius: Atelier.radiusSm
                            color: fMa.containsMouse ? Atelier.containerHigh : "transparent"
                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: Atelier.space2; anchors.rightMargin: Atelier.space2
                                spacing: Atelier.space2
                                Text { Layout.preferredWidth: 14; horizontalAlignment: Text.AlignHCenter; text: fileRow.st.tag
                                       font.family: Atelier.font; font.pixelSize: Atelier.fsSm; font.weight: Font.Bold; color: fileRow.st.tint }
                                Text {
                                    Layout.fillWidth: true
                                    elide: Text.ElideLeft            // keep the file name, drop the folders
                                    text: fileRow.modelData.path
                                    font.family: Atelier.fontUi; font.pixelSize: Atelier.fsMd
                                    color: fileRow.modelData.kind === "deleted" ? Atelier.subtext : Atelier.text
                                    font.strikeout: fileRow.modelData.kind === "deleted"
                                }
                            }
                            MouseArea {
                                id: fMa
                                anchors.fill: parent
                                hoverEnabled: true
                                enabled: fileRow.modelData.kind !== "deleted"
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.openFile(fileRow.modelData.path)
                            }
                        }
                        ScrollFade { parent: fileList; flickable: fileList; tint: Atelier.container }
                    }
                }
                // quick commit: everything, with a message
                RowLayout {
                    visible: root.files.length > 0
                    Layout.fillWidth: true
                    Layout.topMargin: Atelier.space1
                    spacing: Atelier.space2
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 32
                        radius: Atelier.radiusSm
                        color: Atelier.containerHigh
                        border.width: 1
                        border.color: msg.activeFocus ? Qt.alpha(Atelier.accent, 0.6) : Atelier.outline
                        TextInput {
                            id: msg
                            anchors.fill: parent
                            anchors.leftMargin: Atelier.space3; anchors.rightMargin: Atelier.space3
                            verticalAlignment: Text.AlignVCenter
                            clip: true
                            font.family: Atelier.fontUi; font.pixelSize: Atelier.fsMd
                            color: Atelier.text
                            Keys.onEscapePressed: { text = ""; keys.forceActiveFocus(); }
                            onAccepted: commitBtn.commit()
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                visible: !msg.text
                                text: "Commit message: stage everything and commit"
                                font: msg.font
                                color: Atelier.subtext
                            }
                        }
                    }
                    Chip {
                        id: commitBtn
                        function commit() {
                            const m = msg.text.trim();
                            if (!m) { msg.forceActiveFocus(); return; }
                            msg.text = "";
                            keys.forceActiveFocus();
                            root.run("Committing", ["commit", "--all", "--quiet", "-m", m], "Committed")
                        }
                        icon: "󰜘"; text: "Commit"; tint: Atelier.green; interactive: msg.text.trim() !== ""; implicitHeight: 32
                        onClicked: commit()
                    }
                }
            }

            // ── recent commits ────────────────────────────────────────────────
            ColumnLayout {
                visible: root.has && !root.showBranches && (root.info.commits || []).length > 0
                Layout.fillWidth: true
                spacing: Atelier.space1
                SmallCaps { text: "Recent commits"; Layout.leftMargin: 2 }
                Repeater {
                    model: (root.info.commits || []).slice(0, 5)
                    Rectangle {
                        id: cRow
                        required property var modelData
                        Layout.fillWidth: true
                        implicitHeight: 28
                        radius: Atelier.radiusSm
                        color: cMa.containsMouse ? Atelier.containerHigh : "transparent"
                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: Atelier.space2; anchors.rightMargin: Atelier.space2
                            spacing: Atelier.space2
                            Text { text: cRow.modelData.hash; font.family: Atelier.font; font.pixelSize: Atelier.fsSm; color: Atelier.accent }
                            Text { Layout.fillWidth: true; text: cRow.modelData.subject; elide: Text.ElideRight
                                   font.family: Atelier.fontUi; font.pixelSize: Atelier.fsMd; color: Atelier.text }
                            Text { text: root.ago(cRow.modelData.when); font.family: Atelier.fontUi; font.pixelSize: Atelier.fsSm; color: Atelier.subtext }
                        }
                        MouseArea { id: cMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: root.copy(cRow.modelData.hash, cRow.modelData.hash) }
                    }
                }
            }

            EmptyState {
                visible: !root.has
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: Atelier.space3
                Layout.bottomMargin: Atelier.space3
                icon: "󰊢"
                busy: !!root.repo
                text: root.repo ? "Reading the repository…" : "No repository here"
                hint: root.repo ? "" : "Focus a terminal or editor inside a git project, then open this again"
            }

            HintLine {
                visible: root.has
                Layout.fillWidth: true
                text: "F fetch · P pull · ⇧P push · B branches · T terminal · L lazygit · Esc close"
            }
        }
    }

    // a square action: glyph over a word, an optional count badge, dims while another action runs
    component ActionTile: ActionSurface {
        id: at
        property string icon
        property string label
        property string badge: ""
        accessibleLabel: label
        Layout.fillWidth: true
        Layout.preferredWidth: 1
        implicitHeight: 56
        radius: Atelier.radiusMd
        opacity: enabled ? (root.busy !== "" ? 0.6 : 1) : 0.35
        color: atMa.containsMouse && enabled ? Atelier.containerHigh : Atelier.container
        border.width: 1
        border.color: Atelier.outline
        scale: Atelier.zoom(atMa.pressed ? 0.95 : 1)
        Behavior on scale { Anim { type: "fastSpatial" } }
        Column {
            anchors.centerIn: parent
            spacing: 3
            Text { anchors.horizontalCenter: parent.horizontalCenter; text: at.icon
                   font.family: Atelier.font; font.pixelSize: Atelier.iconMd; color: Atelier.text }
            Text { anchors.horizontalCenter: parent.horizontalCenter; text: at.label
                   font.family: Atelier.fontUi; font.pixelSize: Atelier.fsSm; color: Atelier.subtext }
        }
        Rectangle {
            visible: at.badge !== ""
            anchors.top: parent.top; anchors.right: parent.right; anchors.margins: 5
            width: Math.max(16, bt.implicitWidth + 8); height: 16; radius: 8
            color: Atelier.selected
            Text { id: bt; anchors.centerIn: parent; text: at.badge; font.family: Atelier.font; font.pixelSize: Atelier.fsMicro; font.bold: true; color: Atelier.selectedInk }
        }
        MouseArea {
            id: atMa
            anchors.fill: parent
            hoverEnabled: true
            enabled: at.enabled && root.busy === ""
            cursorShape: Qt.PointingHandCursor
            onClicked: at.activated()
        }
    }
}
