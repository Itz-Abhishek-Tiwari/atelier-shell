import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.components
import qs.config
import qs.services

// Settings → Default apps: which app opens links, folders, text, pictures, videos, music, PDFs
// and archives, plus the terminal. Backed by scripts/default-apps.py, which reads the installed
// .desktop files and writes ~/.config/mimeapps.list (xdg-open, GTK, Qt and Electron apps follow it).
// The terminal is Settings.behavior.terminal (Super+T, the launcher's $ command).
ColumnLayout {
    id: page
    property var win                 // the Settings window (search presets), set by SettingsApp
    Layout.fillWidth: true
    spacing: 20

    property var cats: []
    property string expanded: ""
    property bool loaded: false

    readonly property var hints: ({
        browser: "Links from every app, and web pages on disk",
        mail: "Email links (mailto:)",
        files: "Folders, and Super+E",
        text: "Plain text, code, config and log files",
        image: "PNG, JPEG, WebP, GIF, SVG…",
        video: "MP4, MKV, WebM, MOV…",
        audio: "MP3, FLAC, Ogg, WAV, M4A…",
        pdf: "PDF and EPUB",
        archive: "ZIP, TAR, 7z, RAR…",
        document: "Word and OpenDocument text (DOCX, DOC, ODT, RTF)",
        sheet: "Excel and OpenDocument sheets (XLSX, XLS, ODS)",
        slides: "PowerPoint and OpenDocument slides (PPTX, PPT, ODP)",
        terminal: "Super+T, the launcher's $ command, and apps that run in a terminal"
    })

    function cat(id) { return cats.find(c => c.id === id) || null; }
    function iconUrl(icon) {
        if (!icon) return Quickshell.iconPath("application-x-executable", true);
        return icon.startsWith("/") ? "file://" + icon : Quickshell.iconPath(icon, "application-x-executable");
    }
    function refresh() { listProc.running = true; }
    function choose(cid, appId) {
        page.expanded = "";
        setProc.cid = cid;
        setProc.command = ["python3", Paths.script("default-apps.py"), "set", cid, appId];
        setProc.running = true;
        if (cid === "files") Settings.rememberFiles(appId);   // per layout (Settings.setLayout)
    }

    onVisibleChanged: if (visible) refresh()

    Process {
        id: listProc
        command: ["python3", Paths.script("default-apps.py"), "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { page.cats = JSON.parse(text); page.loaded = true; } catch (e) { console.warn("default-apps:", e); }
            }
        }
    }
    Process {
        id: setProc
        property string cid: ""
        stdout: StdioCollector {
            // `set terminal` prints the command to run; the shell owns settings.json
            onStreamFinished: if (setProc.cid === "terminal" && text.trim() !== "") Settings.behavior.terminal = text.trim()
        }
        onExited: page.refresh()
    }

    // finding, installing and removing apps is the Software drawer's job
    readonly property bool shown: !!win && win.visible && win.page === "defaults"
    onShownChanged: if (shown) Packages.ensureReady()
    SettingCard {
        title: "Install & remove"
        SettingRow {
            label: "Software"
            description: "Search the Arch repos and the AUR, install apps, and remove the ones you installed"
                + (Packages.installed.length ? " · " + Packages.installed.filter(p => p.app !== "").length + " installed" : "")
            Chip { icon: "󰏓"; text: "Open Software"; tint: Atelier.accent; interactive: true; implicitHeight: 32
                   onClicked: page.win.requestOverlay("software") }
        }
    }

    SettingCard {
        title: "Internet"
        CategoryRow { cid: "browser" }
        CategoryRow { cid: "mail" }
    }
    SettingCard {
        title: "Files & documents"
        CategoryRow { cid: "files" }
        CategoryRow { cid: "text" }
        CategoryRow { cid: "pdf" }
        CategoryRow { cid: "archive" }
    }
    SettingCard {
        title: "Office"
        CategoryRow { cid: "document" }
        CategoryRow { cid: "sheet" }
        CategoryRow { cid: "slides" }
    }
    SettingCard {
        title: "Media"
        CategoryRow { cid: "image" }
        CategoryRow { cid: "video" }
        CategoryRow { cid: "audio" }
    }
    SettingCard {
        title: "Terminal"
        CategoryRow { cid: "terminal" }
    }

    Text {
        Layout.fillWidth: true
        Layout.leftMargin: 4
        wrapMode: Text.Wrap
        text: "Saved in ~/.config/mimeapps.list, which every app's \"Open with\" follows. Only installed apps that can open the type are listed."
        font.family: Atelier.fontUi; font.pixelSize: Atelier.fsMd; color: Atelier.subtext
    }

    // one category: the current app on the right; tap to list the alternatives below
    component CategoryRow: ColumnLayout {
        id: cr
        property string cid: ""
        readonly property var c: page.cat(cid)
        readonly property bool open: page.expanded === cid
        readonly property var current: c ? (c.apps.find(a => a.id === c.current) || null) : null

        Layout.fillWidth: true
        spacing: 0

        Rectangle {
            visible: cr.y > 1
            Layout.fillWidth: true
            implicitHeight: 1
            color: Atelier.outline
        }

        SettingRow {
            label: cr.c ? cr.c.label : ""   // no glyph in the title: no other Settings page has one
            description: cr.c && cr.c.mixed ? "Some of these types open in another app. Pick one to use it for all."
                                             : (page.hints[cr.cid] || "")

            Rectangle {
                implicitWidth: pill.implicitWidth + 20
                implicitHeight: 32
                radius: Atelier.radiusMd
                color: pillMa.containsMouse || cr.open ? Atelier.containerHigh : "transparent"
                border.width: 1
                border.color: cr.open ? Qt.alpha(Atelier.accent, 0.5) : Atelier.outline
                Behavior on color { CAnim {} }

                RowLayout {
                    id: pill
                    anchors.centerIn: parent
                    spacing: Atelier.space2
                    Image {
                        visible: !!cr.current
                        Layout.preferredWidth: 18; Layout.preferredHeight: 18
                        sourceSize: Qt.size(36, 36)
                        source: cr.current ? page.iconUrl(cr.current.icon) : ""
                        asynchronous: true
                    }
                    Text {
                        text: !page.loaded ? "…" : cr.current ? cr.current.name
                            : (cr.c && cr.c.currentName ? cr.c.currentName : "Not set")
                        font.family: Atelier.fontUi; font.pixelSize: Atelier.fsLg; font.weight: Atelier.wLabel
                        color: cr.current || (cr.c && cr.c.currentName) ? Atelier.text : Atelier.peach
                        Behavior on color { CAnim {} }
                        Layout.maximumWidth: 200
                        elide: Text.ElideRight
                    }
                    Text {
                        text: cr.open ? "󰅃" : "󰅀"
                        font.family: Atelier.font; font.pixelSize: Atelier.fsBody; color: Atelier.subtext
                    }
                }
                MouseArea {
                    id: pillMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    enabled: !!cr.c
                    onClicked: page.expanded = cr.open ? "" : cr.cid
                }
            }
        }

        // the alternatives
        Flow {
            visible: cr.open
            Layout.fillWidth: true
            Layout.bottomMargin: 14
            spacing: Atelier.space2

            Text {
                visible: cr.c && cr.c.apps.length === 0
                text: "No installed app can open these. Install one (see the README's app list)."
                font.family: Atelier.fontUi; font.pixelSize: Atelier.fsLg; color: Atelier.subtext
            }

            Repeater {
                model: cr.open && cr.c ? cr.c.apps : []
                Rectangle {
                    id: opt
                    required property var modelData
                    readonly property bool on: cr.c && modelData.id === cr.c.current && !cr.c.mixed
                    implicitWidth: optRow.implicitWidth + 22
                    implicitHeight: 34
                    radius: Atelier.radiusLg
                    color: on ? Atelier.selected : (optMa.containsMouse ? Atelier.containerHigh : Atelier.surface)
                    border.width: 1
                    border.color: on ? "transparent" : Atelier.outline
                    Behavior on color { CAnim {} }
                    scale: Atelier.zoom(optMa.pressed ? 0.94 : 1)
                    Behavior on scale { Anim { type: "fastSpatial" } }

                    RowLayout {
                        id: optRow
                        anchors.centerIn: parent
                        spacing: Atelier.space2
                        Image {
                            Layout.preferredWidth: 18; Layout.preferredHeight: 18
                            sourceSize: Qt.size(36, 36)
                            source: page.iconUrl(opt.modelData.icon)
                            asynchronous: true
                        }
                        Text {
                            text: opt.modelData.name
                            font.family: Atelier.fontUi; font.pixelSize: Atelier.fsLg; font.weight: Atelier.wLabel
                            color: opt.on ? Atelier.selectedInk : Atelier.text
                            Behavior on color { CAnim {} }
                        }
                        Text {
                            visible: opt.on
                            text: "󰄬"
                            font.family: Atelier.font; font.pixelSize: Atelier.fsLg; color: Atelier.selectedInk
                        }
                    }
                    MouseArea {
                        id: optMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: page.choose(cr.cid, opt.modelData.id)
                    }
                }
            }
        }
    }

    // Web search (was inline in SettingsApp.qml)
    SettingCard {
        title: "Web search"; icon: "󰒓"
        SettingChoice { label: "Web search"; description: "The launcher's ? search"
            options: win.searchPresets
            value: win.customSearch ? "custom" : Settings.behavior.searchUrl
            onPicked: (id) => { if (id !== "custom") Settings.behavior.searchUrl = id; else if (!win.customSearch) Settings.behavior.searchUrl = "https://"; } }
        SettingField { visible: win.customSearch; label: "Search URL"; description: "Your query is added at the end"; fieldWidth: 300
            placeholder: "https://example.com/search?q="
            text: Settings.behavior.searchUrl; onCommitted: (t) => Settings.behavior.searchUrl = t.trim() || "https://duckduckgo.com/?q=" }
    }
}
