pragma Singleton
import QtQuick
import Quickshell

// Every folder the shell reads or writes, in one place. Use these instead of building
// `Quickshell.env("HOME") + "/.config/…"` by hand, so moving a folder is a one-line change.
//
//   Paths.atelier + "/settings.json"     ~/.config/atelier/…   (your settings and state)
//   Paths.script("sysmon.py")            <shell>/scripts/…     (helper scripts)
//   Paths.bin("atelier-theme")           ~/.local/bin/…        (installed commands)
//   Paths.expand("~/Downloads")          "~" → your home folder
Singleton {
    readonly property string home: Quickshell.env("HOME") || ""
    readonly property string config: Quickshell.env("XDG_CONFIG_HOME") || home + "/.config"
    readonly property string cache: Quickshell.env("XDG_CACHE_HOME") || home + "/.cache"
    readonly property string runtime: Quickshell.env("XDG_RUNTIME_DIR") || "/tmp"
    readonly property string atelier: config + "/atelier"      // settings.json, theme.json, mode, host.lua …
    readonly property string hypr: config + "/hypr"            // atelier-settings.lua, wallpapers (wall/)
    readonly property string scripts: Quickshell.shellDir + "/scripts"
    readonly property string localBin: home + "/.local/bin"
    readonly property string pictures: Quickshell.env("XDG_PICTURES_DIR") || home + "/Pictures"

    function script(name: string): string { return scripts + "/" + name; }
    function bin(name: string): string { return localBin + "/" + name; }
    function expand(p: string): string { return p && p.startsWith("~") ? home + p.slice(1) : p; }
}
