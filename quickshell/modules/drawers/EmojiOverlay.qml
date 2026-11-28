import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import qs.components
import qs.config
import "emoji"

// Emoji picker + GIF finder: one drawer out of the bottom edge with two tabs.
//   Emoji: search (names + CLDR keywords, "lol" finds 😂), categories, recent, skin tone.
//          Pick = copy, and type it into the window you were in (Settings.emoji.typeOnPick, wtype).
//          Shift+click / Shift+Enter = copy only and keep the drawer open (pick several).
//   GIFs:  GIPHY or Tenor (free API key in Settings → Tools), safe search, trending + recent.
//          Click = copy the link (Discord, Telegram, Slack… embed it); right-click = copy the GIF file.
// Data: scripts/emoji.py (Unicode emoji-test.txt + CLDR, cached) and scripts/gifs.py.
// Keys: type to search · arrows move · Enter pick · Tab switch tab · Esc clear / close
Item {
    id: root
    readonly property var _emojiGrid: emojiGrid
    readonly property var _gifDebounce: gifDebounce
    readonly property var _gifProc: gifProc
    readonly property var _root: root
    readonly property var _search: emojiHeader.searchItem
    visible: false
    anchors.fill: parent    // fills the shared DrawerHost window

    property bool isLight: Atelier.isLight
    property bool animActive: false
    property string tab: "emoji"          // emoji | gifs
    property real openedAt: 0
    signal closedSignal()
    signal toastRequested(string msg, string icon, color clr)

    readonly property string scripts: Quickshell.shellDir + "/scripts/"
    readonly property string query: emojiHeader.searchItem.text.trim().toLowerCase()

    // ── Open / close ────────────────────────────────────────────────────────
    function toggle(t) { if (visible && animActive && (!t || t === tab)) close(); else open(t); }
    function open(t) {
        if (t) tab = t;
        if (!animActive) { openedAt = Date.now(); emojiHeader.searchItem.text = ""; }
        visible = true;
        animActive = true;
        if (!emojiLoaded && !emojiProc.running) emojiProc.running = true;
        if (tab === "gifs") loadGifs();
        focusTimer.restart();
    }
    function close() {
        if (!animActive) return;
        animActive = false;
        closeTimer.restart();
        closedSignal();
    }
    function setTab(t) {
        if (tab === t) return;
        tab = t;
        emojiHeader.searchItem.text = "";
        if (t === "gifs") loadGifs();
        emojiHeader.searchItem.forceActiveFocus();
    }
    function openSearch(t, q) { open(t); emojiHeader.searchItem.text = q; }
    Timer { id: focusTimer; interval: 40; onTriggered: emojiHeader.searchItem.forceActiveFocus() }
    Timer { id: closeTimer; interval: Atelier.durClose + 40; onTriggered: if (!root.animActive) root.visible = false }

    // ── Emoji data ──────────────────────────────────────────────────────────
    property var groups: []
    property var emojis: []                 // [{e, n, g, k?, t?}]
    property bool emojiLoaded: false
    property string emojiError: ""
    property int group: -1                  // -1 = recent
    property var recent: []                 // base emoji, newest first

    Process {
        id: emojiProc
        command: [root.scripts + "emoji.py", "data"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const d = JSON.parse(text);
                    root.groups = d.groups || [];
                    root.emojis = d.items || [];
                    root.emojiError = d.error || "";
                    root.emojiLoaded = root.emojis.length > 0;
                    if (root.recent.length === 0 && root.group < 0) root.group = 0;
                } catch (e) { root.emojiError = "offline"; }
            }
        }
    }
    FileView {
        id: recentFile
        path: Quickshell.statePath("emoji-recent.json")
        printErrors: false
        onLoaded: { try { root.recent = JSON.parse(text()) || []; } catch (e) { root.recent = []; } }
    }

    readonly property var byEmoji: {
        const m = {};
        for (const it of emojis) m[it.e] = it;
        return m;
    }
    readonly property var shownEmoji: {
        if (tab !== "emoji") return [];
        const q = query;
        if (q) {
            const words = q.split(/\s+/);
            const hits = [];
            for (const it of emojis) {
                const hay = it.n + " " + (it.k || "");
                if (!words.every(w => hay.includes(w))) continue;
                // names that start with the query first, then names containing it, then keywords
                hits.push({ it: it, s: it.n.startsWith(q) ? 0 : it.n.includes(q) ? 1 : 2 });
            }
            hits.sort((a, b) => a.s - b.s);
            return hits.slice(0, 360).map(h => h.it);
        }
        if (group < 0) return recent.map(e => byEmoji[e]).filter(x => !!x);
        return emojis.filter(it => it.g === group);
    }
    // a sample emoji per category tab (fallback: the group's first emoji)
    readonly property var groupIcons: ({ Smileys: "😀", People: "👋", Nature: "🌿", Food: "🍔", Travel: "✈️",
                                         Activities: "⚽", Objects: "💡", Symbols: "❤️", Flags: "🏁" })

    readonly property var toneSwatches: ["✋", "✋🏻", "✋🏼", "✋🏽", "✋🏾", "✋🏿"]
    function glyph(it) {
        const t = Settings.emoji.tone;
        return it && t > 0 && it.t ? it.t[t - 1] : (it ? it.e : "");
    }

    // ── Picking an emoji ────────────────────────────────────────────────────
    property bool hasWtype: false
    Process {
        command: ["sh", "-c", "command -v wtype >/dev/null 2>&1"]
        running: true
        onExited: (code) => root.hasWtype = code === 0
    }
    property string pendingType: ""
    // type only after the drawer has let go of the keyboard and focus is back in the window
    Timer {
        id: typeTimer
        interval: Atelier.durClose + 160
        onTriggered: if (root.pendingType !== "") { Quickshell.execDetached(["wtype", "--", root.pendingType]); root.pendingType = ""; }
    }
    function pickEmoji(it, keepOpen) {
        if (!it) return;
        const g = glyph(it);
        recent = [it.e].concat(recent.filter(x => x !== it.e)).slice(0, 36);
        recentFile.setText(JSON.stringify(recent));
        Quickshell.execDetached(["wl-copy", "--", g]);
        if (keepOpen) { toastRequested(g + "  copied", "󰞅", Atelier.yellow); return; }
        if (Settings.emoji.typeOnPick && hasWtype) { pendingType = g; typeTimer.restart(); }
        else toastRequested(g + "  copied", "󰞅", Atelier.yellow);
        close();
    }

    // ── GIFs ────────────────────────────────────────────────────────────────
    property var gifs: []
    property string gifError: ""
    property string gifMode: "trending"     // trending | recent (when the search is empty)
    property var gifRecent: []
    property bool gifAgain: false
    property bool editingKey: false
    readonly property bool hasKey: Settings.emoji.gifKey !== ""
    readonly property var shownGifs: query === "" && gifMode === "recent" ? gifRecent : gifs

    FileView {
        id: gifRecentFile
        path: Quickshell.statePath("gif-recent.json")
        printErrors: false
        onLoaded: { try { root.gifRecent = JSON.parse(text()) || []; } catch (e) { root.gifRecent = []; } }
    }
    Process {
        id: gifProc
        environment: ({ ATELIER_GIF_PROVIDER: Settings.emoji.gifProvider, ATELIER_GIF_KEY: Settings.emoji.gifKey })
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const d = JSON.parse(text);
                    root.gifs = d.items || [];
                    root.gifError = d.error || "";
                } catch (e) { root.gifError = "offline"; }
                gifGrid.currentIndex = 0;
            }
        }
        onExited: if (root.gifAgain) { root.gifAgain = false; root.loadGifs(); }
    }
    Timer { id: gifDebounce; interval: 420; onTriggered: root.loadGifs() }
    function loadGifs() {
        if (!hasKey || tab !== "gifs") return;
        if (gifProc.running) { gifAgain = true; return; }
        const q = emojiHeader.searchItem.text.trim();
        if (q === "" && gifMode === "recent") return;
        gifProc.command = q ? [scripts + "gifs.py", "search", q] : [scripts + "gifs.py", "trending"];
        gifProc.running = true;
    }
    function rememberGif(g) {
        gifRecent = [g].concat(gifRecent.filter(x => x.id !== g.id)).slice(0, 36);
        gifRecentFile.setText(JSON.stringify(gifRecent));
    }
    function pickGif(g) {
        if (!g) return;
        rememberGif(g);
        Quickshell.execDetached(["wl-copy", "--", g.url]);
        toastRequested("GIF link copied · paste it in a chat", "󰵸", Atelier.pink);
        close();
    }
    Process {
        id: gifFileProc
        onExited: (code) => root.toastRequested(code === 0 ? "GIF copied as a file" : "Couldn't download the GIF",
                                                code === 0 ? "󰵸" : "󰅙", code === 0 ? Atelier.pink : Atelier.red)
    }
    function copyGifFile(g) {
        if (!g || gifFileProc.running) return;
        rememberGif(g);
        gifFileProc.command = ["sh", "-c", 'p=$("$1" fetch "$2") && [ -s "$p" ] && wl-copy --type image/gif < "$p"', "sh",
                               scripts + "gifs.py", g.gif];
        gifFileProc.running = true;
        close();
    }
    function openUrl(u) { Quickshell.execDetached(["xdg-open", u]); close(); }
    readonly property string keyUrl: Settings.emoji.gifProvider === "tenor"
        ? "https://console.cloud.google.com/apis/library/tenor.googleapis.com"
        : "https://developers.giphy.com/dashboard/"

    // ── Keyboard ────────────────────────────────────────────────────────────
    readonly property GridView activeGrid: tab === "emoji" ? emojiGrid : gifGrid
    function pickCurrent(keepOpen) {
        if (tab === "emoji") pickEmoji(shownEmoji[emojiGrid.currentIndex], keepOpen);
        else if (hasKey && !editingKey) pickGif(shownGifs[gifGrid.currentIndex]);
    }

    MouseArea { anchors.fill: parent; onClicked: root.close() }

    // ── Drawer ──────────────────────────────────────────────────────────────
    EdgeDrawer {
        id: drawer
        edge: "bottom"
        open: root.animActive
        bodyWidth: 620
        bodyHeight: Math.min(root.height * 0.7, 476)

        MouseArea { anchors.fill: parent }       // clicks inside never reach the closer

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Atelier.space4
            spacing: Atelier.space3

            // header: tabs · search · tone / key
            EmojiHeader {
                id: emojiHeader
                emojiGrid: _emojiGrid
                gifDebounce: _gifDebounce
                root: _root
            }

            // ── Emoji tab ───────────────────────────────────────────────────
            RowLayout {           // categories
                visible: root.tab === "emoji" && root.query === ""
                Layout.fillWidth: true
                spacing: Atelier.space1
                Repeater {
                    model: [{ g: -1, icon: "󰄉" }].concat(root.groups.map((name, i) => ({ g: i, name: name })))
                    Rectangle {
                        required property var modelData
                        readonly property bool on: root.group === modelData.g
                        Layout.fillWidth: true
                        implicitHeight: 32
                        radius: Atelier.radiusSm
                        color: on ? Qt.alpha(Atelier.yellow, 0.16) : "transparent"
                        StateLayer { mouseArea: cMa }
                        Behavior on color { CAnim {} }
                        Text {
                            anchors.centerIn: parent
                            text: modelData.g < 0 ? modelData.icon : (root.groupIcons[modelData.name] || "•")
                            font.family: modelData.g < 0 ? Atelier.font : Atelier.fontEmoji
                            font.pixelSize: modelData.g < 0 ? Atelier.fsXl : Atelier.iconMd
                            color: parent.on ? Atelier.yellow : Atelier.subtext
                            Behavior on color { CAnim {} }
                            opacity: parent.on || cMa.containsMouse ? 1 : 0.7
                        }
                        MouseArea {
                            id: cMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: { root.group = modelData.g; emojiGrid.currentIndex = 0; emojiGrid.positionViewAtBeginning(); }
                        }
                    }
                }
            }

            EmojiGrid {
                id: emojiGrid
                root: _root
                search: _search
            }

            // ── GIFs tab ────────────────────────────────────────────────────
            RowLayout {           // trending / recent
                visible: root.tab === "gifs" && root.hasKey && !root.editingKey && root.query === ""
                Layout.fillWidth: true
                spacing: 6
                Repeater {
                    model: [{ id: "trending", icon: "󰈸", label: "Trending" }, { id: "recent", icon: "󰄉", label: "Recent" }]
                    Chip {
                        required property var modelData
                        icon: modelData.icon
                        text: modelData.label
                        tint: root.gifMode === modelData.id ? Atelier.pink : Atelier.overlay1
                        interactive: true
                        implicitHeight: 28
                        onClicked: { root.gifMode = modelData.id; gifGrid.currentIndex = 0; root.loadGifs(); }
                    }
                }
                Item { Layout.fillWidth: true }
                Text {
                    text: "Powered by " + (Settings.emoji.gifProvider === "tenor" ? "Tenor" : "GIPHY")
                    font.family: Atelier.fontUi; font.pixelSize: Atelier.fsMicro; color: Atelier.subtext; opacity: 0.7
                }
            }

            GifGrid {
                id: gifGrid
                gifProc: _gifProc
                root: _root
            }

            // GIF setup: provider + key (first use, or the key button)
            GifSetup {
                root: _root
                search: _search
            }

            // footer: the emoji under the cursor, and the keys
            RowLayout {
                Layout.fillWidth: true
                spacing: 10
                readonly property var cur: root.tab === "emoji" ? root.shownEmoji[emojiGrid.currentIndex] : null
                Text {
                    visible: !!parent.cur
                    text: root.glyph(parent.cur)
                    font.family: Atelier.fontEmoji; font.pixelSize: Atelier.iconMd
                }
                Text {
                    Layout.fillWidth: true
                    text: parent.cur ? parent.cur.n : root.tab === "gifs" && root.hasKey && !root.editingKey
                        ? (gifGrid.currentIndex >= 0 && root.shownGifs[gifGrid.currentIndex] ? root.shownGifs[gifGrid.currentIndex].title : "") : ""
                    elide: Text.ElideRight
                    font.family: Atelier.fontUi; font.pixelSize: Atelier.fsMd; color: Atelier.text
                }
                Text {
                    text: root.tab === "emoji"
                        ? (Settings.emoji.typeOnPick && root.hasWtype ? "Enter type it" : "Enter copy") + "  ·  ⇧ copy, keep open  ·  Tab GIFs"
                        : "Click copy link  ·  Right-click copy GIF  ·  Tab emoji"
                    font.family: Atelier.fontUi; font.pixelSize: Atelier.fsMicro; color: Atelier.subtext; opacity: 0.6
                }
            }
        }
    }
}
