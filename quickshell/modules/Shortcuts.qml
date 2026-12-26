import QtQuick
import Quickshell
import Quickshell.Hyprland

// What Hyprland's keybinds and gestures call in the shell. They reach it as Wayland global shortcuts
// (~10 ms) instead of starting a `qs ipc call` process for every key press (~55 ms, 2026-12-26).
//
// Each entry is "<target> <function>" of an IpcHandler that takes no argument, so a shortcut and
// `qs ipc call <target> <function>` always do the same thing. In Lua: lib.shell("launcher toggle").
// setup/check-shortcuts.py fails when a keybind asks for one that isn't listed here.
Scope {
    id: root
    required property var targets       // IPC target name -> its IpcHandler (IpcTargets.qml)

    readonly property var names: [
        "apps toggle", "camera toggle", "clipboard toggle", "colorpicker pick", "controlcenter toggle",
        "emoji gifs", "emoji toggle", "games toggle", "keybinds toggle", "keyboard toggle",
        "launcher close", "launcher open", "launcher toggle", "media toggle",
        "mode toggleDev", "mode toggleGame", "mode toggleSaver", "nightlight toggle", "notifications toggle",
        "osd brightnessDown", "osd brightnessUp", "osd mute", "osd volumeDown", "osd volumeUp",
        "overview close", "overview open", "overview toggle", "ports toggle", "power toggle",
        "record gif", "record screen", "record toggle", "scratchpad toggle",
        "screenshot region", "screenshot screen", "screenshot window",
        "settings cycleLayout", "settings toggle", "status capsLock", "status numLock",
        "switcher next", "switcher prev", "sysmon toggle", "timers toggle",
        "wallpaper next", "wallpaper prev", "wallpaper random", "wallpaper toggle"
    ]

    function run(name) {
        const [target, fn] = name.split(" ");
        const handler = root.targets[target];
        if (!handler || typeof handler[fn] !== "function") { console.warn("Shortcuts: no", name); return; }
        handler[fn]();
    }

    Variants {
        model: root.names
        GlobalShortcut {
            required property string modelData
            appid: "atelier"
            name: modelData.replace(" ", "-")
            description: "Atelier: " + modelData
            onPressed: root.run(modelData)
        }
    }

    // Letting go of Alt picks the window in the Alt+Tab switcher. Its bind fires on release, and
    // Hyprland then reports the shortcut as released, not pressed. Harmless when no switcher is open.
    GlobalShortcut {
        appid: "atelier"
        name: "switcher-commit"
        onPressed: root.run("switcher commit")
        onReleased: root.run("switcher commit")
    }
}
