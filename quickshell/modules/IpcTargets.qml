import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Services.Mpris
import qs.components
import qs.config
import qs.services

// Every `qs ipc call <target> <fn>` the shell answers (scripts, the CLI; keybinds via Shortcuts.qml), moved out
// of shell.qml so that file is only the layout. shell.qml passes in the objects these reach
// (the root for toggleOverlay/activeOverlay, and the drawers / popups by name), so the
// handlers read exactly as they did there.
// IPC handlers call toggleOverlay without centerY: it defaults to 0 (screen centre).
Scope {
    required property var cameraOverlay
    required property var emojiOverlay
    required property var gamesOverlay
    required property var launcherOverlay
    required property var lockScreen
    required property var mediaOverlay
    required property var osd
    required property var osk
    required property var screenshotTool
    required property var shellRoot
    required property var sysMonOverlay
    required property var timerOverlay
    required property var toastPopup
    required property var wallpaperOverlay
    required property var windowSwitcher

    // Keybinds and gestures run these same functions, without a process (modules/Shortcuts.qml)
    Shortcuts {
        targets: ({
            apps: appsIpc, camera: cameraIpc, clipboard: clipboardIpc, colorpicker: colorpickerIpc,
            controlcenter: controlcenterIpc, emoji: emojiIpc, games: gamesIpc, keybinds: keybindsIpc,
            keyboard: keyboardIpc, launcher: launcherIpc, media: mediaIpc, mode: modeIpc,
            nightlight: nightlightIpc, notifications: notificationsIpc, osd: osdIpc,
            overview: overviewIpc, ports: portsIpc, power: powerIpc, record: recordIpc,
            scratchpad: scratchpadIpc, screenshot: screenshotIpc, settings: settingsIpc,
            switcher: switcherIpc, sysmon: sysmonIpc, timers: timersIpc, wallpaper: wallpaperIpc,
            status: StatusToasts.ipc
        })
    }

    // Lazy drawers (components/LazyDrawer.qml):
    //   qs ipc call drawers toggle|open|close <name>   any drawer by its name in shell.qml (`list`)
    //   qs ipc call drawers status | warmAll | dropAll  (perf-audit skill)
    // The per-drawer targets below (`qs ipc call wifi toggle`) stay for keybinds and scripts.
    IpcHandler {
        target: "drawers"
        function list(): string { return Object.keys(shellRoot.lazyDrawers).sort().join("\n"); }
        function toggle(name: string): string {
            if (!shellRoot.lazyDrawers[name]) return "no drawer " + name + " (qs ipc call drawers list)";
            shellRoot.toggleOverlay(name); return "";
        }
        function open(name: string): string {
            if (!shellRoot.lazyDrawers[name]) return "no drawer " + name + " (qs ipc call drawers list)";
            if (shellRoot.activeOverlay !== name) shellRoot.toggleOverlay(name);
            return "";
        }
        function close(name: string): void { if (shellRoot.activeOverlay === name) shellRoot.closeAllOverlays(); }
        function status(): string {
            return Object.keys(shellRoot.lazyDrawers).map(k => k + (shellRoot.lazyDrawers[k].item ? (shellRoot.lazyDrawers[k].persistent ? " persistent" : " loaded") : " -")).join("\n");
        }
        function warmAll(): void { for (const k in shellRoot.lazyDrawers) shellRoot.lazyDrawers[k].prefetch(); }
        function dropAll(): void {
            for (const k in shellRoot.lazyDrawers) {
                const d = shellRoot.lazyDrawers[k];
                if (!d.shown && !d.hold) d.active = false;
            }
        }
    }
    IpcHandler {
        target: "wifi"
        function toggle() { shellRoot.toggleOverlay("wifi"); }
        function open() { if (shellRoot.activeOverlay !== "wifi") shellRoot.toggleOverlay("wifi"); }
        function close() { if (shellRoot.activeOverlay === "wifi") shellRoot.closeAllOverlays(); }
    }

    IpcHandler {
        target: "privacy"
        function toggle() { shellRoot.toggleOverlay("privacy"); }
        function open() { if (shellRoot.activeOverlay !== "privacy") shellRoot.toggleOverlay("privacy"); }
        function close() { if (shellRoot.activeOverlay === "privacy") shellRoot.closeAllOverlays(); }
    }

    IpcHandler {
        target: "bluetooth"
        function toggle() { shellRoot.toggleOverlay("bluetooth"); }
        function open() { if (shellRoot.activeOverlay !== "bluetooth") shellRoot.toggleOverlay("bluetooth"); }
        function close() { if (shellRoot.activeOverlay === "bluetooth") shellRoot.closeAllOverlays(); }
    }

    IpcHandler {
        id: powerIpc
        target: "power"
        function toggle() { shellRoot.toggleOverlay("power"); }
        function open() { if (shellRoot.activeOverlay !== "power") shellRoot.toggleOverlay("power"); }
        function close() { if (shellRoot.activeOverlay === "power") shellRoot.closeAllOverlays(); }
    }

    IpcHandler {
        id: launcherIpc
        target: "launcher"
        function search(query: string): void {
            if (shellRoot.activeOverlay !== "launcher") shellRoot.toggleOverlay("launcher");
            launcherOverlay.call("openWith", query);
        }
        function toggle() { shellRoot.toggleOverlay("launcher"); }
        function open() { if (shellRoot.activeOverlay !== "launcher") shellRoot.toggleOverlay("launcher"); }
        function close() { if (shellRoot.activeOverlay === "launcher") shellRoot.closeAllOverlays(); }
    }

    IpcHandler {
        id: clipboardIpc
        target: "clipboard"
        function toggle() { shellRoot.toggleOverlay("clipboard"); }
        function open() { if (shellRoot.activeOverlay !== "clipboard") shellRoot.toggleOverlay("clipboard"); }
        function close() { if (shellRoot.activeOverlay === "clipboard") shellRoot.closeAllOverlays(); }
    }

    IpcHandler {
        id: appsIpc
        target: "apps"
        function toggle(): void { shellRoot.toggleOverlay("apps"); }
        function open(): void { if (shellRoot.activeOverlay !== "apps") shellRoot.toggleOverlay("apps"); }
        function close(): void { if (shellRoot.activeOverlay === "apps") shellRoot.closeAllOverlays(); }
    }
    IpcHandler {
        target: "updates"
        function check(): void { Updates.check(); }
        function run(): void { Updates.run(); }
        function count(): int { return Updates.count; }
    }
    IpcHandler {
        id: sysmonIpc
        target: "sysmon"
        function toggle(): void { shellRoot.toggleOverlay("sysmon"); }
        function open(): void { if (shellRoot.activeOverlay !== "sysmon") shellRoot.toggleOverlay("sysmon"); }
        function close(): void { if (shellRoot.activeOverlay === "sysmon") shellRoot.closeAllOverlays(); }
        function tab(t: string): void {
            if (shellRoot.activeOverlay !== "sysmon") shellRoot.toggleOverlay("sysmon");
            sysMonOverlay.call("setTab", t);
        }
    }
    IpcHandler {
        id: portsIpc
        target: "ports"
        function toggle(): void { shellRoot.toggleOverlay("ports"); }
        function open(): void { if (shellRoot.activeOverlay !== "ports") shellRoot.toggleOverlay("ports"); }
        function close(): void { if (shellRoot.activeOverlay === "ports") shellRoot.closeAllOverlays(); }
    }
    IpcHandler {
        target: "software"
        function toggle(): void { shellRoot.toggleOverlay("software"); }
        function open(): void { if (shellRoot.activeOverlay !== "software") shellRoot.toggleOverlay("software"); }
        function close(): void { if (shellRoot.activeOverlay === "software") shellRoot.closeAllOverlays(); }
    }
    IpcHandler {
        id: scratchpadIpc
        target: "scratchpad"
        function toggle(): void { shellRoot.toggleOverlay("scratchpad"); }
        function open(): void { if (shellRoot.activeOverlay !== "scratchpad") shellRoot.toggleOverlay("scratchpad"); }
        function close(): void { if (shellRoot.activeOverlay === "scratchpad") shellRoot.closeAllOverlays(); }
        function get(): string { return Scratchpad.text; }
        function append(t: string): void { Scratchpad.append(t); }
        function clear(): void { Scratchpad.clear(); }
    }
    IpcHandler {
        id: timersIpc
        target: "timers"
        function toggle(): void { shellRoot.toggleOverlay("timers"); }
        function open(): void { if (shellRoot.activeOverlay !== "timers") shellRoot.toggleOverlay("timers"); }
        function close(): void { if (shellRoot.activeOverlay === "timers") shellRoot.closeAllOverlays(); }
        function tab(t: string): void {
            if (shellRoot.activeOverlay !== "timers") shellRoot.toggleOverlay("timers");
            timerOverlay.call("setTab", t);
        }
        // qs ipc call timers start "10m tea"  → returns the new timer's id (-1 = not understood)
        function start(spec: string): int {
            const m = spec.trim().match(/^(\S+)\s*(.*)$/);
            const id = m ? Timers.add(Timers.parse(m[1]), m[2]) : -1;
            if (id > 0) toastPopup.showToast("Timer started · " + m[1], "󱎫", Atelier.peach);
            return id;
        }
        function clear(): void { Timers.clearAll(); }
        function stopwatch(): void { Timers.swToggle(); }
        function pomodoro(): void { Timers.pomoToggle(); }
        function count(): int { return Timers.runningCount; }
    }
    IpcHandler {
        id: colorpickerIpc
        target: "colorpicker"
        function pick(): void { shellRoot.closeAllOverlays(); ColorPicker.pick(); }
        function toggle(): void { shellRoot.toggleOverlay("colors"); }
        function open(): void { if (shellRoot.activeOverlay !== "colors") shellRoot.toggleOverlay("colors"); }
        function close(): void { if (shellRoot.activeOverlay === "colors") shellRoot.closeAllOverlays(); }
        function last(): string { return ColorPicker.last; }
        function clear(): void { ColorPicker.clear(); }
    }
    IpcHandler {
        id: switcherIpc
        target: "switcher"
        function _go(d: int): void {
            if (shellRoot.activeOverlay !== "switcher") { shellRoot.closeAllOverlays(); shellRoot.activeOverlay = "switcher"; }
            windowSwitcher.call("step", d);
        }
        function next(): void { _go(1); }
        function prev(): void { _go(-1); }
        function commit(): void { windowSwitcher.call("commit"); }
        function cancel(): void { windowSwitcher.call("cancel"); }
        function recents(): void { shellRoot.toggleOverlay("recents"); }   // touch: close buttons, swipe up to close
    }
    IpcHandler {
        target: "git"
        function toggle() { shellRoot.toggleOverlay("git"); }
        function open() { if (shellRoot.activeOverlay !== "git") shellRoot.toggleOverlay("git"); }
        function close() { if (shellRoot.activeOverlay === "git") shellRoot.closeAllOverlays(); }
    }

    IpcHandler {
        target: "calendar"
        function toggle() { shellRoot.toggleOverlay("calendar"); }
        function open() { if (shellRoot.activeOverlay !== "calendar") shellRoot.toggleOverlay("calendar"); }
        function close() { if (shellRoot.activeOverlay === "calendar") shellRoot.closeAllOverlays(); }
    }

    IpcHandler {
        id: emojiIpc
        target: "emoji"
        function toggle(): void { shellRoot.toggleOverlay("emoji"); }
        function gifs(): void { shellRoot.toggleOverlay("gifs"); }
        function open(): void { if (shellRoot.activeOverlay !== "emoji") shellRoot.toggleOverlay("emoji"); }
        function close(): void { if (shellRoot.activeOverlay === "emoji" || shellRoot.activeOverlay === "gifs") shellRoot.closeAllOverlays(); }
        // `qs ipc call emoji search party` / `qs ipc call emoji searchGifs cat`
        function search(q: string): void { if (shellRoot.activeOverlay !== "emoji") shellRoot.toggleOverlay("emoji"); emojiOverlay.call("openSearch", "emoji", q); }
        function searchGifs(q: string): void { if (shellRoot.activeOverlay !== "gifs") shellRoot.toggleOverlay("gifs"); emojiOverlay.call("openSearch", "gifs", q); }
    }

    IpcHandler {
        id: keybindsIpc
        target: "keybinds"
        function toggle(): void { shellRoot.toggleOverlay("keybinds"); }
        function open(): void { if (shellRoot.activeOverlay !== "keybinds") shellRoot.toggleOverlay("keybinds"); }
        function close(): void { if (shellRoot.activeOverlay === "keybinds") shellRoot.closeAllOverlays(); }
    }

    IpcHandler {
        id: controlcenterIpc
        target: "controlcenter"
        function toggle(): void { shellRoot.toggleOverlay("controlcenter"); }
        function open(): void { if (shellRoot.activeOverlay !== "controlcenter") shellRoot.toggleOverlay("controlcenter"); }
        function close(): void { if (shellRoot.activeOverlay === "controlcenter") shellRoot.closeAllOverlays(); }
    }

    IpcHandler {
        id: overviewIpc
        target: "overview"
        function toggle(): void { shellRoot.toggleOverlay("overview"); }
        function open(): void { if (shellRoot.activeOverlay !== "overview") shellRoot.toggleOverlay("overview"); }
        function close(): void { if (shellRoot.activeOverlay === "overview") shellRoot.closeAllOverlays(); }
    }

    IpcHandler {
        id: gamesIpc
        target: "games"
        function toggle(): void { shellRoot.toggleOverlay("games"); }
        function open(): void { if (shellRoot.activeOverlay !== "games") shellRoot.toggleOverlay("games"); }
        function close(): void { if (shellRoot.activeOverlay === "games") shellRoot.closeAllOverlays(); }
        function search(q: string): void {
            if (shellRoot.activeOverlay !== "games") shellRoot.toggleOverlay("games");
            gamesOverlay.set("query", q);
        }
    }

    IpcHandler {
        id: keyboardIpc
        target: "keyboard"
        function toggle(): void { osk.toggle(); }
        function open(): void { osk.open(); }
        function close(): void { osk.close(); }
        // press a key as if tapped: shift | ctrl | alt | sup latch a modifier, anything else is a key name
        // (space, Return, a, 3 …), e.g. `keyboard tap sup` then `keyboard tap space`
        function tap(name: string): void {
            if (["shift", "ctrl", "alt", "sup", "caps"].includes(name)) osk.toggleMod(name);
            else osk.pressSym(name);
        }
    }

    IpcHandler {
        id: settingsIpc
        target: "settings"
        function toggle(): void { shellRoot.toggleOverlay("settings"); }
        function open(page: string): void { shellRoot.toggleOverlay("settings:" + page); }     // page: any id in SettingsApp.pages (appearance, bar, widgets, windows, tools, displays, power, …)
        function close(): void { if (shellRoot.activeOverlay === "settings") shellRoot.closeAllOverlays(); }
        function cycleLayout(): string {
            const l = Settings.cycleLayout();
            toastPopup.showToast("Layout: " + l.charAt(0).toUpperCase() + l.slice(1), "󰕰", Atelier.accent);
            return l;
        }
        // scripting: `qs ipc call settings set windows gapsOut 14` (value is JSON)
        function set(section: string, key: string, value: string): string {
            try { Settings[section][key] = JSON.parse(value); return "ok"; } catch (e) { return "error: " + e; }
        }
        function get(section: string, key: string): string {
            try { return JSON.stringify(Settings[section][key]); } catch (e) { return "error: " + e; }
        }
    }

    IpcHandler {
        target: "profiles"
        function list(): string { return Profiles.list.map(p => p.name).join("\n"); }
        function save(name: string): string { return Profiles.save(name) || "error: bad name"; }
        function apply(name: string): string {
            return Profiles.apply(name) ? "ok" : "error: no profile " + name;
        }
        function active(): string { return Profiles.active; }
    }
    // switching profile automatically (display plugged in / out) says so
    Connections {
        target: Profiles
        function onActiveChanged() { if (Profiles.ready && Profiles.active) toastPopup.showToast("Profile: " + Profiles.active, "󰆓", Atelier.accent); }
    }

    IpcHandler {
        target: "lock"
        function lock(): void { shellRoot.closeAllOverlays(); lockScreen.lock(); }
        function preview(): void { shellRoot.closeAllOverlays(); lockScreen.preview(); }   // try the design, no real lock
        // try a built-in style without switching to it: cupertino, hyper, harmony, oxygen, material, dot, atelier
        function previewStyle(style: string): void { shellRoot.closeAllOverlays(); lockScreen.previewStyle(style); }
        function isLocked(): bool { return lockScreen.isLocked; }
        function previewAuth(): void { shellRoot.closeAllOverlays(); lockScreen.previewAuth(); }
        function stopPreview(): void { lockScreen.stopPreview(); }
        // no unlock() on purpose: only the password can unlock
    }

    IpcHandler {
        target: "phonecam"
        function start(): void { PhoneCam.start("user"); }
        function stop(): void { PhoneCam.stop(); }
        function toggle(): void { PhoneCam.toggle(); }
        function status(): string { return PhoneCam.summary; }
    }

    IpcHandler {
        id: cameraIpc
        target: "camera"
        function toggle(): void { shellRoot.toggleOverlay("camera"); }
        function open(): void  { if (shellRoot.activeOverlay !== "camera") shellRoot.toggleOverlay("camera"); }
        function close(): void { if (shellRoot.activeOverlay === "camera") shellRoot.closeAllOverlays(); }
        function gallery(): void { open(); cameraOverlay.call("showGallery"); }
    }

    IpcHandler {
        target: "airdrop"
        function on(): void { AirDrop.setEnabled(true); }
        function off(): void { AirDrop.setEnabled(false); }
        function toggle(): void { AirDrop.toggle(); }
        function status(): string { return AirDrop.summary + (AirDrop.phase !== "idle" ? " · " + AirDrop.phase : ""); }
        function send(path: string): void { AirDrop.send([path]); }
        // several files, one path per line (scripts/airdrop-send.sh, the Dolphin service menu)
        function sendFiles(paths: string): void { AirDrop.send(paths.split("\n").filter(p => p !== "")); }
        function accept(): void { AirDrop.accept(false); }
        function decline(): void { AirDrop.decline(); }
        function cancel(): void { AirDrop.cancelSend(); }
        function sendTo(name: string): void { AirDrop.sendTo(name); }   // pick from the card's list
    }

    IpcHandler {
        id: screenshotIpc
        target: "screenshot"
        function region(): void { shellRoot.toggleOverlay("screenshot"); }
        function window(): void { shellRoot.toggleOverlay("screenshot-window"); }
        function screen(): void { shellRoot.toggleOverlay("screenshot-screen"); }   // instant, no picker
        function full(): void { shellRoot.toggleOverlay("screenshot-screen"); }
        function last(): string { return screenshotTool.lastPath; }
        function cancel(): void { screenshotTool.cancel(); }
    }

    IpcHandler {
        id: mediaIpc
        target: "media"
        function toggle(): void { shellRoot.toggleOverlay("media"); }
        function open(): void { if (shellRoot.activeOverlay !== "media") shellRoot.toggleOverlay("media"); }
        function close(): void { if (shellRoot.activeOverlay === "media") shellRoot.closeAllOverlays(); }
        // open on a tab: lyrics | output | recent | timer
        function tab(name: string): void { mediaOverlay.set("tab", name); if (shellRoot.activeOverlay !== "media") shellRoot.toggleOverlay("media"); }
    }

    IpcHandler {
        id: recordIpc
        target: "record"
        function toggle(): void { shellRoot.toggleOverlay("record"); }          // pick a region, or stop
        function region(): void { if (!Recorder.recording) shellRoot.toggleOverlay("record"); }
        function window(): void { if (!Recorder.recording) shellRoot.toggleOverlay("record-window"); }
        function screen(): void { if (!Recorder.recording) shellRoot.toggleOverlay("record-screen"); }
        function stop(): void { Recorder.stop(); }
        // short screen clip → GIF, copied to the clipboard (pick a region, press again to stop)
        function gif(): void { if (!Recorder.recording) { Recorder.gifNext = true; shellRoot.toggleOverlay("record"); } }
        function isRecording(): bool { return Recorder.recording; }
        function last(): string { return Recorder.lastPath; }
    }
    Connections {
        target: Recorder
        // the same preview card as a screenshot: thumbnail, open, folder, AirDrop, delete
        function onFinished(path, seconds) { screenshotTool.showRecording(path, seconds); }
        function onFailed(reason) { toastPopup.showToast(reason, "󰀦", Atelier.red); }
    }

    IpcHandler {
        id: nightlightIpc
        target: "nightlight"
        function toggle(): void { NightLight.toggle(); }
        function on(): void { NightLight.set(true); }
        function off(): void { NightLight.set(false); }
        function isOn(): bool { return NightLight.active; }
        function setTemperature(k: int): void { Settings.nightLight.temperature = Math.max(2500, Math.min(6000, k)); }
    }
    Timer { id: nightLightToasts; property bool ready: false; interval: 3000; running: true; onTriggered: ready = true }
    Connections {
        target: NightLight
        function onActiveChanged() {
            if (!nightLightToasts.ready) return;   // not on shell start
            if (!NightLight.available) { toastPopup.showToast("Install hyprsunset for night light", "󰀦", Atelier.red); return; }
            toastPopup.showToast(NightLight.active ? "Night light on · " + NightLight.temperature + " K" : "Night light off",
                                 NightLight.active ? "󰖔" : "󰖙", Atelier.peach);
        }
    }

    IpcHandler {
        id: osdIpc
        target: "osd"
        function brightnessUp(): void { osd.brightnessStep(0.05); }
        function brightnessDown(): void { osd.brightnessStep(-0.05); }
        function volumeUp(): void { Quickshell.execDetached(["wpctl", "set-volume", "-l", "1", "@DEFAULT_AUDIO_SINK@", "5%+"]); }
        function volumeDown(): void { Quickshell.execDetached(["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", "5%-"]); }
        function mute(): void { Quickshell.execDetached(["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "toggle"]); }
        function volume(): real { return osd.volume; }
        function brightness(): real { return SysState.brightness; }
        // same code paths the OSD sliders use when dragged
        function setVolume(v: real): void { osd.show("volume"); osd.setVolume(v); }
        function setBrightness(v: real): void { osd.setBrightness(v); }
    }

    IpcHandler {
        id: modeIpc
        target: "mode"
        function set(name: string): void { Perf.set(name); }
        function cycle(): void { Perf.cycle(); }
        function toggleGame(): void { Perf.toggleGame(); }
        function toggleDev(): void { Perf.toggleDev(); }
        function toggleSaver(): void { Perf.toggleSaver(); }
        function get(): string { return Perf.mode; }
    }

    Connections {
        target: Perf
        function onSwitched(mode, automatic) {
            const icon = mode === "game" ? "󰊗" : mode === "dev" ? "󰅩" : mode === "saver" ? "󰌪" : "󰍹";
            const clr = mode === "game" ? Atelier.peach : mode === "dev" ? Atelier.sapphire : mode === "saver" ? Atelier.yellow : Atelier.green;
            toastPopup.showToast((automatic ? "Auto: " : "") + Perf.label + (mode === "normal" ? " restored" : " on"), icon, clr);
        }
    }

    IpcHandler {
        id: notificationsIpc
        target: "notifications"
        function toggle(): void { shellRoot.toggleOverlay("notifications"); }
        function open(): void { if (shellRoot.activeOverlay !== "notifications") shellRoot.toggleOverlay("notifications"); }
        function close(): void { if (shellRoot.activeOverlay === "notifications") shellRoot.closeAllOverlays(); }
        function clear(): void { Notifs.clearAll(); }
        function toggleDnd(): void { Notifs.dnd = !Notifs.dnd; }
        function isDnd(): bool { return Notifs.dnd; }
        function count(): int { return Notifs.count; }
    }

    IpcHandler {
        target: "theme"
        function toggle(): void { shellRoot.toggleOverlay("theme"); }      // open/close the picker
        function mode(): void { SysState.toggleTheme(); }                  // light <-> dark
        function cycle(): void { SysState.toggleTheme(); }
        function apply(id: string): void { Quickshell.execDetached([Paths.bin("atelier-theme"), "apply", id]); }
        function current(): string { return Atelier.themeId; }
    }

    IpcHandler {
        id: wallpaperIpc
        target: "wallpaper"
        function set(path: string): void { Wallpaper.set(path); }
        function next(): void { Wallpaper.next(); }          // Super+Alt+Right
        function prev(): void { Wallpaper.prev(); }          // Super+Alt+Left
        function random(): void { Wallpaper.random(); }      // Super+Alt+I
        function toggle() { shellRoot.toggleOverlay("wallpaper"); }
        function open() { if (shellRoot.activeOverlay !== "wallpaper") shellRoot.toggleOverlay("wallpaper"); }
        function close() { if (shellRoot.activeOverlay === "wallpaper") shellRoot.closeAllOverlays(); }
        // open on the Wallhaven tab; a topic id (nature, space, …) or any search words
        function wallhaven(what: string): void {
            if (shellRoot.activeOverlay !== "wallpaper") shellRoot.toggleOverlay("wallpaper");
            const w = wallpaperOverlay.ensure();      // the Loader, not the drawer: build it first
            if (!w) return;
            const t = w.topics.find(x => x.id === what);
            w.whTopic = t ? t.id : "";
            w.whQuery = t ? "" : what;
            w.activeTab = "wallhaven";
            w.searchWallhaven(true);
        }
    }
}
