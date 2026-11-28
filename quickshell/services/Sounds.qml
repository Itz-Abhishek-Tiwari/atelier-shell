pragma Singleton

import QtQuick
import Quickshell
import qs.config

// Soft UI sounds, off unless Settings → Sound → "UI sounds" is on. The freedesktop sound theme
// (already installed with the desktop) played through PipeWire (pw-play): no new packages.
// Quiet on purpose: never in Do Not Disturb, Game or Battery saver mode; volume ticks are
// throttled so holding a volume key doesn't machine-gun.
//   Sounds.play("volume") · "screenshot" · "plug" · "unplug"   (finished timers ring on their own)
Singleton {
    id: root
    readonly property bool enabled: Settings.behavior.uiSounds && !Notifs.dnd && Perf.mode !== "game" && !Perf.saver
    readonly property string dir: "/usr/share/sounds/freedesktop/stereo/"
    readonly property var files: ({
        volume: "audio-volume-change.oga",
        screenshot: "camera-shutter.oga",
        plug: "power-plug.oga",
        unplug: "power-unplug.oga"
    })
    property double _lastVolume: 0

    function play(name: string): void {
        if (!enabled || !files[name]) return;
        if (name === "volume") {
            const now = Date.now();
            if (now - _lastVolume < 120) return;
            _lastVolume = now;
        }
        Quickshell.execDetached(["sh", "-c", 'command -v pw-play >/dev/null && exec pw-play --volume 0.6 "$1"', "sh", dir + files[name]]);
    }
}
