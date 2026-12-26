import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Widgets
import qs.components
import qs.config
import qs.modules.background
import qs.modules.bar
import qs.modules.lock
import qs.services

// The Atelier Settings app: a drawer out of the right edge (an Item inside DrawerHost, so no
// window, render thread or GL context of its own), edits settings.json live through the
// Settings singleton. Open with Super+, · `qs ipc call settings open <page>` ·
// the launcher ("settings") · the control center's gear.
// Layout follows desktop system-settings apps: a searchable sidebar of sections, each section's
// pages as tabs, one page at a time in a centred column; one accent colour for every control.
Item {
    id: win
    visible: false
    anchors.fill: parent     // fills the shared DrawerHost window

    signal requestOverlay(string name)
    signal closedSignal()
    property bool isLight: Atelier.isLight
    property bool animActive: false
    property real openedAt: 0
    // what the pages get as `win`: inside `AboutPage { win: win }` the right-hand `win` is the
    // page's own (still unset) property, not this window, so the pages got nothing
    readonly property Item pageHost: win

    property string page: "appearance"

    // A page is built the first time it is shown and then kept until Settings itself unloads,
    // so pending writes, revert timers and drafts survive switching pages. Building all ~25
    // pages on open made a cold open take ~450 ms (and started the Displays poll and the About
    // version checks even when you only wanted Appearance).
    component PageSlot: Loader {
        required property var entry           // a `pages` entry: { id, page: "File.qml", props }
        required property string current      // win.page (an inline component cannot see win)
        required property Item host
        readonly property bool shown: current === entry.id
        property bool seen: false
        onShownChanged: if (shown) seen = true
        Layout.fillWidth: true
        visible: shown
        active: shown || seen
        // built on first show (active), with the page's properties: the window + entry.props
        Component.onCompleted: setSource(Qt.resolvedUrl(entry.page), Object.assign({ win: host }, entry.props || {}))
    }

    // ── What is where ───────────────────────────────────────────────────────
    // The sidebar lists sections; a section's pages are the tabs under its title. A page's `id` is its
    // address (`settings:<id>`, `qs ipc call settings open <id>`), `keys` are extra search words.
    // Adding a page = one entry here + its file.
    readonly property var baseSections: [
        { id: "look", icon: "󰏘", label: "Appearance", pages: [
            { id: "appearance", page: "AppearancePage.qml", label: "Theme", sub: "Theme, wallpaper, corners, frame and glass",
              keys: "theme colour color wallpaper roundness corners rounding frame border thickness glass opacity blur transparency shadows edge spectrum 24-hour clock time shell dark light" },
            { id: "animations", page: "AnimationsPage.qml", label: "Animations", sub: "How the bar, drawers, pop-ups and wallpaper move",
              keys: "animations animation motion speed bouncy smooth overshoot reduce motion still drawers workspaces notifications pop-ups wallpaper transition wipe grow zoom spread login intro sign in squish" },
            { id: "widgets", page: "WidgetsPage.qml", label: "Desktop", sub: "The clock, text and cards on your wallpaper",
              keys: "desktop widget widgets studio cards clock date weather greeting tasks media music system pulse focus font shadow colour color accent icons glass frosted blur card size scale" } ] },
        { id: "panels", icon: "󰍜", label: "Bar & panels", pages: [
            { id: "bar", page: "BarPage.qml", label: "Bar", sub: "Position, design, sections and pinned apps",
              keys: "bar panel position workspaces tray clock pinned apps hover logo power title git privacy" },
            { id: "controlcenter", page: "ControlCenterPage.qml", label: "Control center", sub: "Layout, header and action buttons",
              keys: "control center quick settings toggles tiles icons cards list header shortcuts actions buttons record screenshot" },
            { id: "notifications", page: "NotificationsPage.qml", label: "Notifications", sub: "Pop-ups, history and status toasts",
              keys: "notifications pop-ups popups do not disturb dnd toasts status caps lock num lock keyboard layout sound output headphones vpn wireguard charger history position group" } ] },
        { id: "windows", icon: "󰖲", label: "Windows", pages: [
            { id: "windows", page: "WindowsPage.qml", label: "Look", sub: "Gaps, corners, transparency, blur, shadows and motion",
              keys: "windows gaps rounding corners hyprland opacity transparent translucent transparency solid blur vibrancy grain shadows dim unfocused animations open close pop in slide genie fade workspaces switch speed" },
            { id: "layout", page: "LayoutPage.qml", label: "Layout", sub: "Tiling or floating, and what goes with it",
              keys: "atelier traditional classic layout tiling tile dwindle master scrolling monocle split floating title bar buttons menu bar global menu dock shelf magnify trash downloads file manager bar position" } ] },
        { id: "screen", icon: "󰍺", label: "Display & sound", pages: [
            { id: "displays", page: "DisplaysPage.qml", label: "Displays", sub: "Monitors, night light and the volume pop-up",
              keys: "monitor monitors screen resolution refresh rate hz scale rotation rotate portrait mirror hdmi external vrr freesync position arrangement night light warmth schedule osd on-screen display volume brightness pop-up" },
            { id: "sound", page: "SoundPage.qml", label: "Sound", sub: "Output, microphone and app volumes",
              keys: "sound audio volume speaker headphones earphones output input microphone mic mute apps pipewire bluetooth" } ] },
        { id: "keys", icon: "󰌌", label: "Keyboard & mouse", pages: [
            { id: "input", page: "InputPage.qml", label: "Devices", sub: "Layouts, key repeat, pointer, touchpad and gestures",
              keys: "keyboard layout language repeat delay caps lock escape numlock mouse pointer speed sensitivity acceleration scroll natural touchpad trackpad tap click left-handed focus gestures swipe pinch" },
            { id: "shortcuts", page: "ShortcutsPage.qml", label: "Shortcuts", sub: "Change keys and add your own",
              keys: "shortcuts keybinds keybindings hotkeys keys bind rebind custom command" } ] },
        { id: "energy", icon: "󰂄", label: "Power & modes", pages: [
            { id: "power", page: "PowerPage.qml", label: "Power", sub: "Sleep, keep awake, battery alerts and screen time",
              keys: "power battery sleep suspend idle dim lock screen off caffeine awake low critical alerts screen time" },
            { id: "modes", page: "ModesPage.qml", label: "Modes", sub: "Normal, Programming, Game and Battery saver",
              keys: "modes performance game programming dev developer blur opacity opaque shadows animations tearing power profile do not disturb dnd caffeine awake widgets auto detect steam games mode" } ] },
        { id: "locklogin", icon: "󰌾", label: "Lock & login", pages: [
            { id: "lock", page: "LockPage.qml", label: "Lock screen", sub: "Its style, clock and notifications",
              keys: "lock screen themes styles notifications privacy" },
            { id: "login", page: "LoginPage.qml", label: "Login screen", sub: "Matches your lock screen; sync and boot options",
              keys: "login greeter greetd sddm boot quiet sync" } ] },
        { id: "apps", icon: "󰀻", label: "Apps", pages: [
            { id: "defaults", page: "DefaultAppsPage.qml", label: "Default apps", sub: "Which app opens what, web search, install and remove",
              keys: "default apps applications open with browser web email mail file manager folders text editor code images pictures photos viewer video player music audio pdf documents archives zip terminal mime xdg search engine google duckduckgo bing install installer uninstall remove software store packages package pacman aur yay paru download get" },
            { id: "tools", page: "ToolsPage.qml", label: "Tools", sub: "Screen recording, emoji and GIFs, focus timer",
              keys: "tools screen recording record fps sound folder emoji emoticon gif gifs giphy tenor skin tone timer pomodoro focus break stopwatch" },
            { id: "phone", page: "PhonePage.qml", label: "iPhone", sub: "Use your iPhone as a webcam",
              keys: "iphone phone camera webcam droidcam usb hotspot wifi" } ] },
        { id: "you", icon: "󰀄", label: "Profile & backup", pages: [
            { id: "profile", page: "AccountPage.qml", label: "Profile", sub: "Picture, name and greetings",
              keys: "profile picture photo avatar face image name display greeting account user login full computer hostname" },
            { id: "profiles", page: "ProfilesPage.qml", label: "Backup", sub: "Save, switch and back up your setup",
              keys: "profiles profile backup export import save restore docked laptop hot-plug automatic switch" } ] },
        { id: "system", icon: "󰋽", label: "System", pages: [
            { id: "about", page: "AboutPage.qml", label: "About", sub: "This laptop, updates and reset",
              keys: "about version files reset json hardware specs specifications laptop model computer cpu processor gpu graphics ram memory disk ssd battery health cycles display screen wifi bios updates pacman aur check" },
            { id: "storage", page: "StoragePage.qml", label: "Storage", sub: "Disk use, clean up and drives",
              keys: "storage disk space clean trash cache folders drives usb sd card eject" },
            { id: "plugins", page: "PluginsPage.qml", label: "Plugins", sub: "Add your own styles, widgets and pages",
              keys: "plugins extensions mods add-ons user custom load" } ] }
    ]
    // pages that plugins bring get a section of their own
    readonly property var sections: Plugins.settingsPages.length === 0 ? baseSections
        : baseSections.concat([{ id: "pluginpages", icon: "󰐱", label: "From plugins", pages: Plugins.settingsPages }])
    readonly property var basePages: baseSections.reduce((all, s) => all.concat(s.pages), [])   // (V4 has no flatMap)
    readonly property var pages: sections.reduce((all, s) => all.concat(s.pages), [])
    readonly property var section: sections.find(s => s.pages.some(p => p.id === page)) || sections[0]
    readonly property var current: pages.find(p => p.id === page) || pages[0]

    // sidebar search: finds pages by name, description and the settings on them
    property string query: ""
    readonly property var matches: {
        const words = query.trim().toLowerCase().split(/\s+/).filter(w => w);
        const out = [];
        for (const s of sections) for (const p of s.pages) {
            const hay = (s.label + " " + p.label + " " + p.sub + " " + p.keys).toLowerCase();
            if (!words.every(w => hay.includes(w))) continue;
            // best first: the page's name, then its description, then the settings on it
            const has = (t) => words.some(w => t.toLowerCase().includes(w));
            out.push({ id: p.id, icon: s.icon, label: p.label, sub: s.label, rank: has(p.label) ? 0 : has(p.sub) ? 1 : 2, n: out.length });
        }
        return out.sort((a, b) => a.rank - b.rank || a.n - b.n);
    }
    readonly property bool searching: query.trim() !== ""
    // sidebar rows: the sections, or the pages found
    readonly property var sideRows: searching ? matches
        : sections.map(s => ({ id: s.pages[0].id, section: s.id, icon: s.icon, label: s.label, sub: "" }))
    function stepTab(d) {
        const p = section.pages, i = p.findIndex(x => x.id === page);
        page = p[(i + d + p.length) % p.length].id;
    }

    readonly property var searchPresets: [
        { id: "https://duckduckgo.com/?q=", label: "DuckDuckGo" },
        { id: "https://www.google.com/search?q=", label: "Google" },
        { id: "https://www.bing.com/search?q=", label: "Bing" },
        { id: "custom", label: "Custom" }
    ]
    readonly property bool customSearch: !searchPresets.some(p => p.id === Settings.behavior.searchUrl)

    function toggle() { if (visible && animActive) close(); else open(); }
    function open(p) {
        // pages that were renamed or merged
        const old = { behavior: "appearance", general: "appearance", display: "power", atelier: "layout", classic: "layout",
                      installer: "defaults", widgetstudio: "widgets" };
        searchIn.text = "";
        if (p) page = old[p] || (pages.some(x => x.id === p) ? p : page);
        if (!animActive) openedAt = Date.now();
        visible = true;
        animActive = true;
        focusTimer.restart();
    }
    function close() {
        if (!animActive) return;
        animActive = false;
        closeTimer.restart();
        closedSignal();
    }
    Timer { id: focusTimer; interval: 40; onTriggered: keys.forceActiveFocus() }
    Timer { id: closeTimer; interval: Atelier.durClose + 40; onTriggered: if (!win.animActive) win.visible = false }

    // The drawer sits above every window and holds the keyboard, so a window that Settings
    // starts (photo picker, terminal for chfn/pacman, file manager) would open
    // behind it. Step aside as soon as a new window maps.
    Connections {
        target: Hyprland
        function onRawEvent(ev) { if (win.animActive && ev.name === "openwindow") win.close(); }
    }

    // ── helpers ─────────────────────────────────────────────────────────────
    readonly property var colorNames: ["accent", "blue", "sky", "teal", "green", "yellow", "peach", "red", "pink", "lavender"]
    function setPinned(i, key, val) {
        const a = Settings.bar.pinned.map(x => Object.assign({}, x));
        a[i][key] = val;
        Settings.bar.pinned = a;
    }
    function removePinned(i) { Settings.bar.pinned = Settings.bar.pinned.filter((x, k) => k !== i); }
    function addPinned() { Settings.bar.pinned = Settings.bar.pinned.concat([{ icon: "󰣆", color: "accent", cmd: "" }]); }

    property bool confirmReset: false
    Timer { id: resetTimer; interval: 4000; onTriggered: win.confirmReset = false }
    function armReset() { confirmReset = true; resetTimer.restart(); }

    function openPath(path) { Quickshell.execDetached(["xdg-open", path]); }

    // outside click closes (the drawer body below swallows its own clicks)
    MouseArea { anchors.fill: parent; onClicked: win.close() }

    EdgeDrawer {
        id: drawer
        edge: "right"
        open: win.animActive
        bodyWidth: Math.min(1000, win.width - Atelier.insetLeft - Atelier.insetRight - 120)
        bodyHeight: Math.min(780, win.height - Atelier.insetTop - Atelier.insetBottom - 2 * Atelier.fillet - 24)

    Item {
        id: keys
        anchors.fill: parent
        focus: true
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onWheel: (w) => w.accepted = false }   // no click-through to the closer
        // Esc closes; ignore auto-repeat and keys in the first moment (the opening key may still be held)
        Keys.onEscapePressed: (e) => { if (!e.isAutoRepeat && Date.now() - win.openedAt > 350) win.close(); }
        Keys.onPressed: (e) => {          // Ctrl+F jumps to search, Ctrl+Tab through the tabs
            if (!(e.modifiers & Qt.ControlModifier)) return;
            if (e.key === Qt.Key_F) { searchIn.forceActiveFocus(); e.accepted = true; }
            else if (e.key === Qt.Key_Tab) { win.stepTab(1); e.accepted = true; }          // Ctrl+Tab: next tab
            else if (e.key === Qt.Key_Backtab) { win.stepTab(-1); e.accepted = true; }
        }

        // ── Sidebar ─────────────────────────────────────────────────────────
        Rectangle {
            id: sidebar
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.margins: Atelier.space2
            width: 232
            radius: Atelier.radiusMd
            // one surface with the page: a faint tint, no box of its own (the boxed sidebar
            // inside a second panel was what made Settings read like a web dashboard)
            color: Qt.alpha(Atelier.crust, 0.22)
            border.width: 0

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: Atelier.space3
                anchors.topMargin: Atelier.space4
                spacing: 2

                // you: avatar-ish monogram + name, like the account row of a system app
                RowLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 6
                    Layout.bottomMargin: 12
                    spacing: 11
                    Avatar {
                        size: 38
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: win.page = "profile" }
                    }
                    ColumnLayout {
                        spacing: 0
                        Text { text: Atelier.userName; font.family: Atelier.fontUi; font.pixelSize: Atelier.fsXl; font.weight: Atelier.wStrong; color: Atelier.text }
                        Text { text: "Settings · " + Atelier.themeName; font.family: Atelier.fontUi; font.pixelSize: Atelier.fsMd; color: Atelier.subtext }
                    }
                }

                // search
                Rectangle {
                    Layout.fillWidth: true
                    Layout.bottomMargin: 8
                    implicitHeight: 34
                    radius: Atelier.radiusSm
                    color: Atelier.container
                    border.width: 1
                    border.color: searchIn.activeFocus ? Qt.alpha(Atelier.accent, 0.6) : "transparent"
                    Text {
                        anchors.left: parent.left; anchors.leftMargin: 11
                        anchors.verticalCenter: parent.verticalCenter
                        text: "󰍉"; font.family: Atelier.font; font.pixelSize: Atelier.fsBody; color: Atelier.subtext
                    }
                    TextInput {
                        id: searchIn
                        anchors.fill: parent
                        anchors.leftMargin: 32; anchors.rightMargin: 10
                        verticalAlignment: Text.AlignVCenter
                        font.family: Atelier.fontUi; font.pixelSize: Atelier.fsLg
                        color: Atelier.text
                        clip: true
                        selectByMouse: true
                        onTextChanged: win.query = text
                        Keys.onReturnPressed: if (win.searching && win.matches.length) { win.page = win.matches[0].id; text = ""; keys.forceActiveFocus(); }
                        Keys.onEscapePressed: (e) => { if (text) { text = ""; e.accepted = true; } else e.accepted = false; }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: !searchIn.text
                            text: "Search settings"
                            font: searchIn.font
                            color: Atelier.subtext
                            opacity: 0.7
                        }
                    }
                }

                // the page list scrolls when it is taller than the window
                Flickable {
                    id: sideScroll
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    contentWidth: width
                    contentHeight: sideCol.implicitHeight
                    boundsBehavior: Flickable.StopAtBounds
                    SmoothWheel { flickable: sideScroll }
                    // a soft fade at the bottom while more pages are hidden below (the list scrolls)
                    Rectangle {
                        parent: sideScroll
                        z: 10
                        anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
                        height: 30
                        visible: sideScroll.contentHeight > sideScroll.height + 1 && !sideScroll.atYEnd
                        gradient: Gradient {
                            GradientStop { position: 0; color: "transparent" }
                            GradientStop { position: 1; color: Qt.alpha(Atelier.crust, 0.9) }
                        }
                    }

                    ColumnLayout {
                        id: sideCol
                        width: sideScroll.width
                        spacing: 2

                        Repeater {
                            model: win.sideRows
                            ActionSurface {
                                id: srow
                                required property var modelData
                                readonly property bool on: win.searching ? win.page === modelData.id : win.section.id === modelData.section
                                accessibleLabel: modelData.label
                                checkable: true
                                checked: on
                                onActivated: {
                                    win.page = modelData.id;
                                    if (win.searching) { searchIn.text = ""; keys.forceActiveFocus(); }
                                }
                                Layout.fillWidth: true
                                implicitHeight: modelData.sub ? 48 : 40
                                radius: Atelier.radiusSm
                                color: on ? Atelier.selected : "transparent"
                                Behavior on color { CAnim {} }
                                StateLayer { mouseArea: ma }

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 10
                                    anchors.rightMargin: 10
                                    spacing: 11
                                    Text {
                                        Layout.preferredWidth: 18
                                        horizontalAlignment: Text.AlignHCenter
                                        text: srow.modelData.icon
                                        font.family: Atelier.font; font.pixelSize: Atelier.fsXl
                                        color: srow.on ? Atelier.selectedInk : Atelier.subtext1
                                        Behavior on color { CAnim {} }
                                    }
                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 0
                                        Text {
                                            Layout.fillWidth: true
                                            text: srow.modelData.label
                                            font.family: Atelier.fontUi; font.pixelSize: Atelier.fsBody
                                            font.weight: srow.on ? Atelier.wStrong : Atelier.wBody
                                            color: srow.on ? Atelier.selectedInk : Atelier.subtext1
                                            Behavior on color { CAnim {} }
                                            elide: Text.ElideRight
                                        }
                                        Text {        // search results: the section it is in
                                            visible: text !== ""
                                            Layout.fillWidth: true
                                            text: srow.modelData.sub
                                            font.family: Atelier.fontUi; font.pixelSize: Atelier.fsMd
                                            color: srow.on ? Qt.alpha(Atelier.selectedInk, 0.7) : Atelier.subtext
                                            elide: Text.ElideRight
                                        }
                                    }
                                }
                                MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: srow.activated() }
                            }
                        }
                        Text {
                            visible: win.searching && win.matches.length === 0
                            Layout.margins: 10
                            text: "No settings match"
                            font.family: Atelier.fontUi; font.pixelSize: Atelier.fsLg; color: Atelier.subtext
                        }
                    }
                }
                Text {
                    Layout.margins: 10
                    text: "Changes are saved automatically"
                    font.family: Atelier.fontUi
                    font.pixelSize: Atelier.fsSm
                    color: Atelier.subtext
                    opacity: 0.7
                }
            }
        }

        // ── Content ─────────────────────────────────────────────────────────
        Item {
            anchors.left: sidebar.right
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.bottom: parent.bottom

            ColumnLayout {
                anchors.fill: parent
                anchors.topMargin: 14
                spacing: 6

                // header bar: page title, close button
                Item {
                    Layout.fillWidth: true
                    implicitHeight: 66
                    ColumnLayout {
                        x: Math.max(28, (parent.width - pageCol.width) / 2)
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 2
                        Text { text: win.section.label; font.family: Atelier.fontUi; font.pixelSize: Atelier.fsTitle; font.weight: Atelier.wStrong; color: Atelier.text }
                        Text { text: win.current.sub; font.family: Atelier.fontUi; font.pixelSize: Atelier.fsLg; color: Atelier.subtext }
                    }
                    Rectangle {
                        anchors.right: parent.right; anchors.rightMargin: Atelier.space4
                        anchors.top: parent.top
                        implicitWidth: 28; implicitHeight: 28; radius: Atelier.radiusMd
                        color: closeMa.containsMouse ? Qt.alpha(Atelier.red, 0.2) : Atelier.container
                        Behavior on color { CAnim {} }
                        Text { anchors.centerIn: parent; text: "󰅖"; font.family: Atelier.font; font.pixelSize: Atelier.fsBody; color: closeMa.containsMouse ? Atelier.red : Atelier.subtext }
                        MouseArea { id: closeMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: win.close() }
                    }
                }

                // the section's pages
                Segmented {
                    visible: win.section.pages.length > 1
                    Layout.leftMargin: Math.max(28, (parent.width - pageCol.width) / 2)
                    Layout.bottomMargin: 8
                    implicitWidth: pageCol.width
                    stretch: true
                    barHeight: 38
                    model: win.section.pages.map(p => ({ id: p.id, label: p.label }))
                    current: win.page
                    onPicked: (id) => win.page = id
                }

                Flickable {
                    id: scroll
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    contentWidth: width
                    contentHeight: pageCol.implicitHeight + 36
                    boundsBehavior: Flickable.StopAtBounds
                    SmoothWheel { flickable: scroll }

                    // back to the top when switching pages
                    Connections { target: win; function onPageChanged() { scroll.contentY = 0; } }

                    ColumnLayout {
                        id: pageCol
                        // a centred, readable column (system settings apps clamp their content)
                        width: Math.min(scroll.width - 56, 720)
                        x: (scroll.width - width) / 2
                        spacing: 20


                        // every built-in page, from the `pages` list above (one entry = one page)
                        Repeater {
                            model: win.basePages
                            delegate: PageSlot {
                                required property var modelData
                                entry: modelData
                                current: win.page
                                host: pageHost
                            }
                        }
                        Repeater {
                            model: Plugins.settingsPages
                            delegate: Loader {
                                required property var modelData
                                Layout.fillWidth: true
                                visible: win.page === modelData.id
                                active: visible
                                source: "file://" + modelData.file
                                onLoaded: Plugins.attach(item, modelData.entry)
                                onStatusChanged: if (status === Loader.Error) Plugins.reportError(modelData.entry.plugin, modelData.entry.id + ": could not load " + modelData.file)
                            }
                        }
                    }
                }
            }
        }
    }
    }
}
