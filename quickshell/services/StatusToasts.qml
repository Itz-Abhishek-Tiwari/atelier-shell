pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Services.Pipewire
import qs.config

// Short toasts when something changes on its own (Settings → Notifications → Status toasts).
// The charger one lives in Battery.qml. Nothing here polls:
//  - Caps Lock / Num Lock: a pass-through keybind (hypr/conf/keybinds.lua) calls
//    `status capsLock|numLock`; we then read the LED state once from `hyprctl devices`
//  - keyboard layout: Hyprland's `activelayout` event (only with more than one layout)
//  - audio output: PipeWire's default sink changing (plugging headphones, a Bluetooth headset)
//  - VPN: `ip monitor link` wakes us on any link change; one `ip -d link` then looks for
//    wireguard / tun interfaces that are up
Singleton {
    id: root

    signal toast(string msg, string icon, color clr)

    readonly property var cfg: Settings.notifications
    // events in the first seconds after login describe the start-up state, not a change
    property bool settled: false
    Timer { interval: 6000; running: true; onTriggered: root.settled = true }

    // ── Caps Lock / Num Lock ────────────────────────────────────────────────
    property string lockKey: ""         // "caps" | "num": the key just pressed
    readonly property alias ipc: statusIpc     // modules/Shortcuts.qml calls it too
    IpcHandler {
        id: statusIpc
        target: "status"
        // called by the Caps_Lock / Num_Lock binds; the LED flips just after the key event
        function lock(key: string): void {
            if (!root.cfg.toastLocks || (key !== "caps" && key !== "num")) return;
            root.lockKey = key;
            lockRead.restart();
        }
        function capsLock(): void { lock("caps"); }
        function numLock(): void { lock("num"); }
    }
    Timer { id: lockRead; interval: 120; onTriggered: lockProc.running = true }
    Process {
        id: lockProc
        command: ["hyprctl", "devices", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                let kbs = [];
                try { kbs = JSON.parse(text).keyboards || []; } catch (e) { return; }
                // the LED state is shared, but read it from the main keyboard when Hyprland marks one
                const k = kbs.find(x => x.main) || kbs.find(x => x.capsLock || x.numLock) || kbs[0];
                if (!k) return;
                if (root.lockKey === "caps")
                    root.toast(k.capsLock ? "Caps Lock on" : "Caps Lock off", "󰪛", k.capsLock ? Atelier.yellow : Atelier.subtext);
                else if (root.lockKey === "num")
                    root.toast(k.numLock ? "Num Lock on" : "Num Lock off", "󰎠", k.numLock ? Atelier.blue : Atelier.subtext);
            }
        }
    }

    // ── Keyboard layout ─────────────────────────────────────────────────────
    property string lastLayout: ""
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name !== "activelayout") return;
            // data: "<keyboard>,<layout name>"; the layout name itself may contain commas
            const name = event.data.slice(event.data.indexOf(",") + 1);
            if (!name || name === root.lastLayout) return;
            root.lastLayout = name;
            if (root.settled && root.cfg.toastLayout && Settings.input.kbLayout.includes(","))
                root.toast(name, "󰌌", Atelier.accent);
        }
    }

    // ── Audio output ────────────────────────────────────────────────────────
    readonly property var sink: Pipewire.defaultAudioSink
    PwObjectTracker { objects: root.sink ? [root.sink] : [] }
    property int lastSinkId: -1
    // the default sink briefly goes null while devices change; announce where it settles
    onSinkChanged: sinkSettle.restart()
    Timer {
        id: sinkSettle
        interval: 600
        onTriggered: {
            const s = root.sink;
            if (!s || s.id === root.lastSinkId) return;
            const first = root.lastSinkId < 0;
            root.lastSinkId = s.id;
            if (first || !root.settled || !root.cfg.toastAudio) return;
            root.toast(s.description || s.nickname || s.name, "󰓃", Atelier.teal);
        }
    }

    // ── VPN ─────────────────────────────────────────────────────────────────
    property var vpns: null             // names of the VPN interfaces that are up
    Process {
        running: root.cfg.toastVpn
        command: ["ip", "-o", "monitor", "link"]
        stdout: SplitParser { onRead: vpnCheck.restart() }
        onRunningChanged: if (running) vpnProc.running = true   // learn the current state
    }
    Timer { id: vpnCheck; interval: 700; onTriggered: vpnProc.running = true }
    Process {
        id: vpnProc
        command: ["ip", "-j", "-d", "link", "show"]
        stdout: StdioCollector {
            onStreamFinished: {
                let links = [];
                try { links = JSON.parse(text); } catch (e) { return; }
                const up = links.filter(l => {
                    const kind = l.linkinfo ? l.linkinfo.info_kind : "";
                    return (kind === "wireguard" || kind === "tun") && (l.flags || []).includes("UP");
                }).map(l => l.ifname);
                const was = root.vpns;
                root.vpns = up;
                if (!was || !root.settled || !root.cfg.toastVpn) return;
                const added = up.filter(n => !was.includes(n));
                const gone = was.filter(n => !up.includes(n));
                if (added.length) root.toast("VPN connected · " + added.join(", "), "󰖂", Atelier.green);
                else if (gone.length && up.length === 0) root.toast("VPN disconnected", "󰖂", Atelier.subtext);
            }
        }
    }
}
