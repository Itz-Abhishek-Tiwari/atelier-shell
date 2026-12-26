//@ pragma UseQApplication
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Services.Mpris
import qs.components
import qs.config
import qs.modules
import qs.modules.background
import qs.modules.bar
import qs.modules.desktop
import qs.modules.drawers
import qs.modules.keyboard
import qs.modules.lock
import qs.modules.osd
import qs.modules.screenshot
import qs.modules.settings
import qs.modules.spectrum
import qs.services

ShellRoot {
    id: shellRoot

    // light/dark, from the shared Atelier tokens
    readonly property bool isLight: Atelier.isLight

    // --- Centralized Mutual Exclusivity Panel Controller ---
    property string activeOverlay: "" // "" | "wifi" | "bluetooth" | "power" | "launcher" | "apps" | "calendar" | "wallpaper" | "clipboard" | "controlcenter" | "theme"

    // Last known centerY of the triggering icon (screen-space Y), used to position overlays
    property real lastCenterY: 0

    // Open on hover (Settings → Bar → Behaviour): the open drawer was opened by hovering its bar
    // icon. It closes when the pointer leaves it and its icon; clicking the icon pins it.
    property bool hoverMode: false
    property string barHover: ""          // bar item under the pointer (Waybar.hoverTarget)
    property var barZones: []             // where the hover icons are along the bar (Waybar.zones())

    // Keep the existing layer surface on its output when Quickshell reloads.
    PersistentProperties {
        id: drawerPlacement
        reloadableId: "atelier-drawer-placement"
        property string outputName: ""
    }
    readonly property ShellScreen drawerScreen: Quickshell.screens.find(s => s.name === drawerPlacement.outputName)
        ?? Quickshell.screens[0] ?? null

    function placeDrawer(screen) {
        const target = screen || focusedScreen;
        if (target) drawerPlacement.outputName = target.name;
    }

    readonly property ShellScreen focusedScreen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name)
        ?? Quickshell.screens[0] ?? null

    function hoverOverlay(name, centerY, screen) {
        if (!Settings.bar.openOnHover || (activeOverlay === name && (!screen || screen === drawerScreen))) return;
        if (activeOverlay !== "" && !hoverMode) return;   // never replace a drawer you clicked open
        const prev = activeOverlay;
        if (prev === "") closeAllOverlays();
        hoverMode = true;          // BEFORE opening: a moment of full-screen input mask would steal the pointer from the bar
        // Switching between bar drawers: open the new one FIRST, then drop the old one instantly.
        // Never go through closeAllOverlays() here: it clears hoverMode for a moment, the host's
        // bar strip loses the pointer, and the leave timer closes the new drawer (close → reopen).
        openOverlay(name, centerY, screen || drawerScreen);
        if (prev !== name && prev !== "" && lazyDrawers[prev]) lazyDrawers[prev].hideNow();
    }
    property string edgeHover: ""         // "media" while the pointer is on the top-edge sensor

    // every lazy drawer by name (the `drawers` IPC target)
    readonly property var lazyDrawers: {
        const m = {};
        for (const d of drawerLayer.children) if (d.name) m[d.name] = d;
        return m;
    }

    // Drawers are built on demand (components/LazyDrawer.qml). The bar's hover icons prefetch
    // theirs as soon as the pointer reaches them, so the hover-open itself never waits.
    function prefetch(name) {
        const d = lazyDrawers[name];
        if (d) d.prefetch();
    }

    function toggleOverlay(name, centerY, screen) {
        // the on-screen keyboard is independent: it stays open while other overlays come and go
        if (name === "keyboard") { osk.toggle(); return; }
        // Settings on a given page ("settings:<page>"): switch page if it is already open
        if (name.startsWith("settings:")) {
            if (activeOverlay !== "settings") {
                placeDrawer(screen);
                closeAllOverlays();
                activeOverlay = "settings";
            }
            hoverMode = false;
            settingsApp.open(name.slice(9));
            return;
        }
        // Recents: the window switcher in touch mode (close buttons, swipe up to close)
        if (name === "recents") {
            if (activeOverlay === "switcher") { windowSwitcher.call("cancel"); return; }
            closeAllOverlays();
            if (osk.shown) osk.close();      // it would sit over the app list
            activeOverlay = "switcher";
            windowSwitcher.call("recents");
            return;
        }
        // screen recording: stop if running, otherwise pick what to record (same picker)
        if (name.startsWith("record")) {
            if (Recorder.recording) { Recorder.stop(); return; }
            const wait = activeOverlay !== "" ? Atelier.durClose + 80 : 0;
            closeAllOverlays();
            screenshotTool.record(name === "record-screen" ? "screen" : name === "record-window" ? "window" : "region", wait);
            return;
        }
        // screenshots: an open drawer stays on screen and ends up in the shot. The picker freezes
        // the screen first; only then are drawers closed, behind the frozen frame (onFrozen below).
        if (name.startsWith("screenshot")) {
            if (name === "screenshot-screen") screenshotTool.full(0);
            else screenshotTool.open(name === "screenshot-window" ? "window" : "region", 0);
            return;
        }
        const targetScreen = screen || focusedScreen;
        const sameScreen = targetScreen === drawerScreen;
        // emoji ⇄ GIFs are two tabs of one drawer: switch tab instead of closing and reopening
        if ((name === "emoji" || name === "gifs") && (activeOverlay === "emoji" || activeOverlay === "gifs")
                && activeOverlay !== name && sameScreen) {
            activeOverlay = name;
            emojiOverlay.call("setTab", name);
            return;
        }
        // clicking the icon of a hover-opened drawer pins it (instead of closing it)
        if (hoverMode && activeOverlay === name && sameScreen) { hoverMode = false; return; }
        if (activeOverlay === name && sameScreen) {
            closeAllOverlays();
        } else {
            closeAllOverlays();
            openOverlay(name, centerY, targetScreen);
        }
    }

    function openOverlay(name, centerY, screen) {
        placeDrawer(screen);
        shellRoot.lastCenterY = centerY || 0;
        activeOverlay = name;
        if (name === "emoji" || name === "gifs") emojiOverlay.open(name);        // two tabs of one drawer
        else if (name === "wifi" || name === "bluetooth" || name === "calendar" || name === "privacy" || name === "git")  // placed by their bar icon
            lazyDrawers[name].open(shellRoot.lastCenterY);
        else if (lazyDrawers[name]) lazyDrawers[name].open();
        else console.warn("openOverlay: no drawer", name);
        // keep the keyboard stacked above whatever just opened (it types into overlays too)
        if (osk.shown) oskRaise.restart();
    }

    function closeAllOverlays() {
        activeOverlay = "";
        hoverMode = false;
        for (const k in lazyDrawers) lazyDrawers[k].close();   // only built drawers do anything
    }

    // 0. Wallpaper, drawn by the shell (crossfades on change; replaces hyprpaper)
    Variants {
        model: Quickshell.screens
        Background {
            required property ShellScreen modelData
            screen: modelData
        }
    }

    // 1. Caelestia-style frame: the left bar + a thin rounded border around each screen
    Variants {
        model: Quickshell.screens

        Frame {
            id: frame
            required property ShellScreen modelData
            screen: modelData
            onEdgeHovered: if (shellRoot.activeOverlay === "") osd.show(osd.focusKind, frame.screen)
            // music drawer from the top edge: hover opens it (only while a player exists), click pins/toggles
            onTopHovered: if (Mpris.players.values.length > 0) shellRoot.hoverOverlay("media", 0, frame.screen)
            onTopClicked: shellRoot.toggleOverlay("media", 0, frame.screen)
            onOpenOverlay: (name) => shellRoot.toggleOverlay(name, frame.screen.height / 2, frame.screen)
            onOpenApps: shellRoot.toggleOverlay("apps", 0, frame.screen)
            onTopHoverChanged: shellRoot.edgeHover = topHover ? "media" : ""

            Waybar {
                id: waybar
                activeOverlay: shellRoot.activeOverlay
                onOpenWifi: (centerY) => shellRoot.toggleOverlay("wifi", centerY, frame.screen)
                onOpenBluetooth: (centerY) => shellRoot.toggleOverlay("bluetooth", centerY, frame.screen)
                onOpenPower: shellRoot.toggleOverlay("power", 0, frame.screen)
                // bar logo → app grid (Super+Space is search), or the search launcher (Settings → bar.logoOpens)
                onOpenLauncher: shellRoot.toggleOverlay(Settings.bar.logoOpens === "launcher" ? "launcher" : "apps", 0, frame.screen)
                onOpenCalendar: (centerY) => shellRoot.toggleOverlay("calendar", centerY, frame.screen)
                onOpenPrivacy: (centerY) => shellRoot.toggleOverlay("privacy", centerY, frame.screen)
                onOpenGit: (centerY) => shellRoot.toggleOverlay("git", centerY, frame.screen)
                onOpenWallpaper: shellRoot.toggleOverlay("wallpaper", 0, frame.screen)
                onOpenControlCenter: shellRoot.toggleOverlay("controlcenter", 0, frame.screen)
                onOpenNotifications: shellRoot.toggleOverlay("notifications", 0, frame.screen)
                onOpenMedia: shellRoot.toggleOverlay("media", 0, frame.screen)
                onHoverOpen: (name, centerY) => { shellRoot.barZones = zones(); shellRoot.hoverOverlay(name, centerY, frame.screen); }
                onHoverTargetChanged: {
                    shellRoot.barHover = hoverTarget;
                    shellRoot.prefetch(hoverTarget);   // build its drawer in the background before the hover opens it
                }
            }
        }
    }



    // On-screen keyboard (Super+/): types into the focused window via wtype, never takes focus itself
    OnScreenKeyboard { id: osk }
    Timer { id: oskRaise; interval: 150; onTriggered: osk.raise() }

    // Lock screen (iPhone-style; real WlSessionLock + PAM)
    LockScreen { id: lockScreen }
    // screen time stops counting while locked (also brings the tracker up at start)
    Binding { target: ScreenTime; property: "locked"; value: lockScreen.locked }

    // Screenshot tool (freeze → pick region/window/screen → save + copy + preview)
    ScreenshotOverlay {
        id: screenshotTool
        onToastRequested: (msg, icon, clr) => toastPopup.showToast(msg, icon, clr)
        // the picker now shows the frozen screen (drawers included): close the live drawers
        // behind it, so they neither take the keyboard from the picker nor stay open afterwards
        onFrozen: if (shellRoot.activeOverlay !== "") shellRoot.closeAllOverlays()
    }



    // Desktop Bento Widgets Suite (Clock, System Health, Media, Quick Apps, Daily Focus)
    DesktopWidgets {
        id: desktopWidgets
        onRequestOverlay: (name) => shellRoot.toggleOverlay(name, 0, desktopWidgets.screen)
    }

    // Independent card widgets configured from Settings → Appearance → Desktop.
    DesktopCards {}

    // User plugins' desktop widgets (docs/guide/plugins.md)
    PluginWidgets {}

    // audio spectrum along the bottom edge while music plays (its own thin window, only then)
    EdgeSpectrum {}

    // Each monitor has a fixed layer surface. Move the shared drawer content between
    // those surfaces so a mapped Wayland window never has to change its screen.
    readonly property var drawerHost: drawerHosts.instances.find(host => host.modelData === drawerScreen) ?? null
    readonly property bool drawerVisible: {
        for (const name in lazyDrawers) if (lazyDrawers[name].shown) return true;
        return false;
    }

    Variants {
        id: drawerHosts
        model: Quickshell.screens

        DrawerHost {
            required property ShellScreen modelData
            readonly property bool selected: modelData === shellRoot.drawerScreen
            screen: modelData
            hostingContent: selected
            activeOverlay: selected ? shellRoot.activeOverlay : ""
            drawerVisible: selected && shellRoot.drawerVisible
            popupRequested: selected && (osd.shown || notificationPopups.hasPopups || toastPopup.requested || airDropPopup.showing)
            osdItem: selected && osd.visible ? osd.inputItem : null
            notifItem: selected && notificationPopups.visible ? notificationPopups.inputItem : null
            airdropItem: selected && airDropPopup.visible ? airDropPopup.inputItem : null
            hoverMode: selected && shellRoot.hoverMode
            panelOnly: selected && activeOverlay === "launcher" && (launcherOverlay.item?.showAnswer ?? false)
            barHover: shellRoot.barHover
            hoverBody: selected ? shellRoot.lazyDrawers[shellRoot.activeOverlay]?.bodyItem ?? null : null
            barZones: shellRoot.barZones
            edgeHover: shellRoot.edgeHover
            onHoverLeft: if (selected) shellRoot.closeAllOverlays()
            onHoverSwitch: (name, centerY) => shellRoot.hoverOverlay(name, centerY, modelData)
            onHoverPin: shellRoot.hoverMode = false
        }
    }

    Item {
        id: drawerLayer
        parent: shellRoot.drawerHost?.contentItem ?? null
        anchors.fill: parent
        // every LazyDrawer here is a drawer: `name` is what toggleOverlay/IPC/activeOverlay use
        // (setup/check-drawers.py checks the names used elsewhere against these). When one closes
        // itself (Esc, click outside), it stops being the active overlay.
        Component.onCompleted: {
            for (const d of children) {
                if (!d.name) continue;
                const drawer = d;
                drawer.closed.connect(() => {
                    if (shellRoot.activeOverlay === drawer.name || drawer.aliases.indexOf(shellRoot.activeOverlay) >= 0)
                        shellRoot.activeOverlay = "";
                });
            }
        }

        // Desktop overview (Super+Tab)
        LazyDrawer {
            id: overviewOverlay
            name: "overview"
            sourceComponent: Component {
                OverviewOverlay {
                }
            }
        }

        // Game library, bottom drawer (Super+G)
        LazyDrawer {
            id: gamesOverlay
            name: "games"
            sourceComponent: Component {
                GamesOverlay {
                }
            }
        }

        // Theme picker (system-wide themes via `atelier-theme`)
        LazyDrawer {
            id: themeOverlay
            name: "theme"
            sourceComponent: Component {
                ThemeOverlay {
                    onToastRequested: (msg, icon, clr) => toastPopup.showToast(msg, icon, clr)
                }
            }
        }
        // Control center: toggles, sliders, notification history (music lives in the top-edge drawer)
        LazyDrawer {
            id: controlCenter
            name: "controlcenter"
            persistent: true
            sourceComponent: Component {
                ControlCenter {
                    onRequestOverlay: (name) => shellRoot.toggleOverlay(name, 0, shellRoot.drawerScreen)
                }
            }
        }
        // Notification history: its own drawer on the left edge, apart from the control center
        LazyDrawer {
            id: notificationCenter
            name: "notifications"
            sourceComponent: Component {
                NotificationCenter {
                }
            }
        }
        // 2. Native Quickshell Overlays (Mutually Exclusive Slide-Out Drawers)
        LazyDrawer {
            id: wifiOverlay
            name: "wifi"
            sourceComponent: Component {
                WifiOverlay {
                    onToastRequested: (msg, icon, clr) => toastPopup.showToast(msg, icon, clr)
                }
            }
        }
        LazyDrawer {
            id: bluetoothOverlay
            name: "bluetooth"
            sourceComponent: Component {
                BluetoothOverlay {
                    onToastRequested: (msg, icon, clr) => toastPopup.showToast(msg, icon, clr)
                }
            }
        }
        LazyDrawer {
            id: privacyOverlay
            name: "privacy"
            sourceComponent: Component {
                PrivacyOverlay {
                }
            }
        }
        LazyDrawer {
            id: powerOverlay
            name: "power"
            sourceComponent: Component {
                PowerOverlay {
                }
            }
        }
        LazyDrawer {
            id: launcherOverlay
            name: "launcher"
            persistent: true
            sourceComponent: Component {
                LauncherOverlay {
                    onRequestOverlay: (name) => shellRoot.toggleOverlay(name, 0, shellRoot.drawerScreen)
                    onToastRequested: (msg, icon, clr) => toastPopup.showToast(msg, icon, clr)
                }
            }
        }
        // App grid (bar logo, Super+D)
        LazyDrawer {
            id: appsOverlay
            name: "apps"
            persistent: true
            sourceComponent: Component {
                AppsOverlay {
                }
            }
        }
        // Camera (Super+Shift+C): top drawer under the webcam; camera only on while it's open
        LazyDrawer {
            id: cameraOverlay
            name: "camera"
            sourceComponent: Component {
                CameraOverlay {
                }
            }
        }
        LazyDrawer {
            id: clipboardOverlay
            name: "clipboard"
            sourceComponent: Component {
                ClipboardOverlay {
                    onItemCopied: (msg) => toastPopup.showToast(msg, "󰅌", Atelier.blue)
                }
            }
        }
        // Music drawer (top edge: hover the middle of the top edge, Super+M)
        LazyDrawer {
            id: mediaOverlay
            name: "media"
            persistent: true
            hold: item !== null && item.sleepAt > 0   // its sleep timer keeps running
            sourceComponent: Component {
                MediaOverlay {
                }
            }
        }
        LazyDrawer {
            id: keybindsOverlay
            name: "keybinds"
            sourceComponent: Component {
                KeybindsOverlay {
                }
            }
        }
        LazyDrawer {
            id: sysMonOverlay
            name: "sysmon"
            sourceComponent: Component {
                SysMonOverlay {
                }
            }
        }
        LazyDrawer {
            id: scratchpadOverlay
            name: "scratchpad"
            sourceComponent: Component {
                ScratchpadOverlay {
                }
            }
        }
        LazyDrawer {
            id: timerOverlay
            name: "timers"
            sourceComponent: Component {
                TimerOverlay {
                }
            }
        }
        LazyDrawer {
            id: portsOverlay
            name: "ports"
            sourceComponent: Component {
                PortsOverlay {
                }
            }
        }
        LazyDrawer {
            id: softwareOverlay
            name: "software"
            sourceComponent: Component {
                SoftwareOverlay {
                }
            }
        }
        LazyDrawer {
            id: colorPickerOverlay
            name: "colors"
            sourceComponent: Component {
                ColorPickerOverlay {
                }
            }
        }
        LazyDrawer {
            id: windowSwitcher
            name: "switcher"
            persistent: true
            sourceComponent: Component {
                WindowSwitcher {
                }
            }
        }
        LazyDrawer {
            id: gitOverlay
            name: "git"
            sourceComponent: Component {
                GitOverlay {
                }
            }
        }
        LazyDrawer {
            id: calendarOverlay
            name: "calendar"
            sourceComponent: Component {
                CalendarOverlay {
                }
            }
        }
        LazyDrawer {
            id: wallpaperOverlay
            name: "wallpaper"
            hold: item !== null && item.batchRunning === true     // a closed picker finishes its downloads
            sourceComponent: Component {
                WallpaperOverlay {
                    onWallpaperApplied: (name) => toastPopup.showToast("Wallpaper: " + name, "󰸉", Atelier.accent)
                    onToastRequested: (msg, icon, clr) => toastPopup.showToast(msg, icon, clr)
                }
            }
        }
        // Emoji picker + GIF finder (bottom edge; Super+; / Super+Shift+;)
        LazyDrawer {
            id: emojiOverlay
            name: "emoji"
            aliases: ["gifs"]          // the GIF tab of the same drawer
            sourceComponent: Component {
                EmojiOverlay {
                    onToastRequested: (msg, icon, clr) => toastPopup.showToast(msg, icon, clr)
                }
            }
        }
        // Settings (right-edge drawer; edits settings.json live)
        LazyDrawer {
            id: settingsApp
            name: "settings"
            sourceComponent: Component {
                SettingsApp {
                    onRequestOverlay: (name) => shellRoot.toggleOverlay(name, 0, shellRoot.drawerScreen)
                }
            }
        }
        // Notification pop-ups (the shell is the notification daemon — see Notifs.qml)
        NotificationPopups { id: notificationPopups }
        // AirDrop requests / transfers (services/AirDrop.qml, owly)
        AirDropPopup { id: airDropPopup }

        // Volume / brightness OSD (one slider that updates in place)
        Osd {
            id: osd
            onOpening: (screen) => {
                if (shellRoot.activeOverlay === "")
                    shellRoot.placeDrawer(screen);
            }
            suppressed: shellRoot.activeOverlay === "controlcenter" || shellRoot.activeOverlay === "notifications"
        }
        ToastPopup {
            id: toastPopup
        }
    }

    // Background services that must run from login (singletons only start when first used):
    // battery alerts, idle & sleep (writes hypridle's config), update checks, plugged-in drives
    readonly property var _services: [Battery, Idle, Updates, Drives, Timers, ColorPicker, StatusToasts]
    Connections {
        target: StatusToasts
        function onToast(msg, icon, clr) { toastPopup.showToast(msg, icon, clr); }
    }
    Connections {
        target: Battery
        function onToast(msg, icon, clr) { toastPopup.showToast(msg, icon, clr); }
    }
    Connections {
        target: Drives
        function onToast(msg, icon, clr) { toastPopup.showToast(msg, icon, clr); }
    }
    Connections {
        target: Timers
        function onToast(msg, icon, clr) { toastPopup.showToast(msg, icon, clr); }
    }
    Connections {
        target: ColorPicker
        function onToast(msg, icon, clr) { toastPopup.showToast(msg, icon, clr); }
    }

    // 3. IPC: every `qs ipc call` target lives in modules/IpcTargets.qml
    IpcTargets {
        cameraOverlay: cameraOverlay
        emojiOverlay: emojiOverlay
        gamesOverlay: gamesOverlay
        launcherOverlay: launcherOverlay
        lockScreen: lockScreen
        mediaOverlay: mediaOverlay
        osd: osd
        osk: osk
        screenshotTool: screenshotTool
        shellRoot: shellRoot
        sysMonOverlay: sysMonOverlay
        timerOverlay: timerOverlay
        toastPopup: toastPopup
        wallpaperOverlay: wallpaperOverlay
        windowSwitcher: windowSwitcher
    }
}
