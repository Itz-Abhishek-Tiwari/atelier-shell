pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Atelier Music's design tokens: the shared Atelier design system (AtelierBase.qml, linked from
// quickshell/config; colours follow the system theme live) plus the app's own glass, which copies
// the shell's appearance settings so the window looks like part of the desktop. Add shared tokens
// to AtelierBase.qml, not here.
AtelierBase {
    id: root

    rounding: appearance.rounding ?? 14
    // window surface: the shell's glass (Hyprland blurs what is behind a translucent window)
    surface: Qt.alpha(isLight || appearance.glassTone === "base" ? c.base : c.crust, opaque ? 1 : glass)

    // ── The shell's own appearance settings (~/.config/atelier/settings.json): the same glass,
    //    glass tone and corner rounding as the bar and drawers.
    FileView {
        id: shellSettings
        path: Quickshell.env("HOME") + "/.config/atelier/settings.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
    }
    readonly property var shell: { try { return JSON.parse(shellSettings.text() || "{}"); } catch (e) { return {}; } }
    readonly property var appearance: shell.appearance || ({})
    readonly property real glass: {
        const a = appearance;
        const g = a.glassMatchWindows ? ((shell.windows || {}).activeOpacity ?? 0.9) : (a.glass ?? 0.88);
        return Math.max(0.6, Math.min(1, g));
    }
    // The shell's performance mode (~/.config/atelier/mode, written by services/Perf.qml).
    // Programming, Game and Battery saver turn the compositor blur off, so — like the shell's
    // own surfaces — the window goes fully opaque there.
    FileView {
        id: modeFile
        path: Quickshell.env("HOME") + "/.config/atelier/mode"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
    }
    readonly property string perfMode: { try { return JSON.parse(modeFile.text() || "{}").mode || "normal"; } catch (e) { return "normal"; } }
    readonly property bool opaque: perfMode !== "normal"

    // inset panels inside the window (sidebar, player bar): Settings' sidebar tint + hairline
    readonly property color panel: Qt.alpha(c.crust, isLight ? 0.10 : 0.32)
    readonly property int panelRadius: radiusMd          // follows Corner roundness like everything else
}
