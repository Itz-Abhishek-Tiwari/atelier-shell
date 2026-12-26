import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.components
import qs.config
import qs.services

// Settings → Windows → Look: spacing, corners, transparency, blur, shadows and motion of app windows,
// all in one place. Hyprland applies them (hypr/atelier-mode.lua), in Normal mode.
ColumnLayout {
    id: winLook
    required property var win
    Layout.fillWidth: true
    spacing: 20

    readonly property var w: Settings.windows
    property bool fineTune: false
    readonly property bool blurOn: w.blur || Settings.appearance.shellBlur
    readonly property bool fine: fineTune && blurOn
    function resetBlur() {       // the defaults in config/Settings.qml
        const d = { blurSize: 9, blurPasses: 2, blurVibrancy: 0.17, blurNoise: 0.012, blurContrast: 0.95, blurBrightness: 0.90 };
        for (const k in d) Settings.windows[k] = d[k];
    }

    SettingCard {
        visible: Perf.mode !== "normal"
        SettingRow {
            label: Perf.label + " is on"
            description: "It has its own window look. What you set here shows in Normal mode"
            Chip { icon: "󰊗"; text: "Modes"; tint: Atelier.peach; interactive: true; implicitHeight: 30; onClicked: winLook.win.page = "modes" }
        }
    }

    SettingCard {
        title: "Spacing & corners"; icon: "󰖲"; tint: Atelier.sky
        SettingSlider { label: "Gap between windows"; from: 0; to: 20; step: 1; suffix: " px"; tint: Atelier.sky
            value: Settings.windows.gapsIn; onMoved: (v) => Settings.windows.gapsIn = v }
        SettingSlider { label: "Gap to screen edge"; from: 0; to: 30; step: 1; suffix: " px"; tint: Atelier.sky
            value: Settings.windows.gapsOut; onMoved: (v) => Settings.windows.gapsOut = v }
        SettingRow {
            visible: Settings.appearance.linkRounding
            label: "Window corner rounding"
            description: "Linked to the shell's roundness (Appearance → Theme), so corners line up with the frame"
            Chip { text: Settings.windowRounding + " px  ·  linked"; mono: true; tint: Atelier.sky; implicitHeight: 28 }
        }
        SettingSlider { visible: !Settings.appearance.linkRounding; label: "Window corner rounding"; from: 0; to: 28; step: 1; suffix: " px"; tint: Atelier.sky
            value: Settings.windows.rounding; onMoved: (v) => Settings.windows.rounding = v }
    }

    SettingCard {
        title: "Transparency"; icon: "󰂵"; tint: Atelier.sky
        SettingSlider { label: "Focused window opacity"; description: "Applies to every app"; from: 0.6; to: 1; step: 0.01; decimals: 2; tint: Atelier.sky
            value: winLook.w.activeOpacity; onMoved: (v) => Settings.windows.activeOpacity = v }
        SettingSlider { label: "Unfocused window opacity"; from: 0.5; to: 1; step: 0.01; decimals: 2; tint: Atelier.sky
            value: winLook.w.inactiveOpacity; onMoved: (v) => Settings.windows.inactiveOpacity = v }
        SettingSwitch { label: "Keep video, games and image apps solid"
            description: "Off: every app is see-through and blurred, including mpv, VLC, image viewers, Steam games, GIMP, Krita, Blender, OBS"
            tint: Atelier.sky; checked: winLook.w.solidApps; onToggled: (v) => Settings.windows.solidApps = v }
        SettingSwitch { label: "Keep fullscreen windows solid"; tint: Atelier.sky
            checked: winLook.w.solidFullscreen; onToggled: (v) => Settings.windows.solidFullscreen = v }
    }

    SettingCard {
        title: "Blur"; icon: "󰂵"; tint: Atelier.sky
        SettingSwitch { label: "Blur"; description: "Frosted glass behind see-through windows"; tint: Atelier.sky
            checked: winLook.w.blur; onToggled: (v) => Settings.windows.blur = v }
        SettingSwitch { visible: winLook.w.blur; label: "    Blur what's behind"
            description: winLook.w.blurBehind ? "Windows blur the windows under them. Uses noticeably more GPU"
                                              : "Off: windows show the blurred wallpaper only (cheap, looks the same for tiled windows)"
            tint: Atelier.sky; checked: winLook.w.blurBehind; onToggled: (v) => Settings.windows.blurBehind = v }
        SettingSwitch { visible: winLook.w.blur; label: "    Menus and tooltips"; description: "Blur behind app pop-ups too"; tint: Atelier.sky
            checked: winLook.w.blurPopups; onToggled: (v) => Settings.windows.blurPopups = v }
        SettingSlider { visible: winLook.w.blur || Settings.appearance.shellBlur; label: "    Strength"; description: "Shared by windows, the bar and drawers"; from: 2; to: 16; step: 1; tint: Atelier.sky
            value: winLook.w.blurSize; onMoved: (v) => Settings.windows.blurSize = Math.round(v) }
        SettingRow { visible: winLook.blurOn; label: "Fine-tune"; description: "Smoothness, colour, brightness, contrast and grain"
            RowLayout {
                spacing: 6
                Chip { visible: winLook.fineTune; icon: "󰑙"; text: "Reset"; tint: Atelier.subtext; interactive: true; implicitHeight: 30; onClicked: winLook.resetBlur() }
                Chip { icon: winLook.fineTune ? "󰅃" : "󰅀"; text: winLook.fineTune ? "Hide" : "Show"; tint: Atelier.accent; interactive: true; implicitHeight: 30
                    onClicked: winLook.fineTune = !winLook.fineTune }
            }
        }
        SettingSlider { visible: winLook.fine; label: "    Smoothness"; description: "More passes look softer"; from: 1; to: 4; step: 1; tint: Atelier.sky
            value: winLook.w.blurPasses; onMoved: (v) => Settings.windows.blurPasses = Math.round(v) }
        SettingSlider { visible: winLook.fine; label: "    Vibrancy"; description: "Colour of what shows through"; from: 0; to: 0.6; step: 0.01; decimals: 2; tint: Atelier.sky
            value: winLook.w.blurVibrancy; onMoved: (v) => Settings.windows.blurVibrancy = v }
        SettingSlider { visible: winLook.fine; label: "    Brightness"; from: 0.5; to: 1.3; step: 0.01; decimals: 2; tint: Atelier.sky
            value: winLook.w.blurBrightness; onMoved: (v) => Settings.windows.blurBrightness = v }
        SettingSlider { visible: winLook.fine; label: "    Contrast"; from: 0.5; to: 1.5; step: 0.01; decimals: 2; tint: Atelier.sky
            value: winLook.w.blurContrast; onMoved: (v) => Settings.windows.blurContrast = v }
        SettingSlider { visible: winLook.fine; label: "    Grain"; description: "A little noise hides colour banding"; from: 0; to: 0.08; step: 0.002; decimals: 3; tint: Atelier.sky
            value: winLook.w.blurNoise; onMoved: (v) => Settings.windows.blurNoise = v }
    }

    SettingCard {
        title: "Shadows & dimming"; icon: "󰘵"; tint: Atelier.sky
        SettingSwitch { label: "Shadows"; tint: Atelier.sky
            checked: winLook.w.shadow; onToggled: (v) => Settings.windows.shadow = v }
        SettingSwitch { label: "Dim unfocused windows"; tint: Atelier.sky
            checked: winLook.w.dimInactive; onToggled: (v) => Settings.windows.dimInactive = v }
        SettingSlider { visible: winLook.w.dimInactive; label: "    Dim amount"; from: 0.02; to: 0.4; step: 0.01; decimals: 2; tint: Atelier.sky
            value: winLook.w.dimStrength; onMoved: (v) => Settings.windows.dimStrength = v }
    }

    SettingCard {
        title: "Motion"; icon: "󰖲"; tint: Atelier.green
        SettingSwitch { label: "Window animations"; description: "Opening, closing, moving and switching workspaces"; tint: Atelier.green
            checked: Settings.windows.animations; onToggled: (v) => Settings.windows.animations = v }
        SettingSlider { visible: Settings.windows.animations; tint: Atelier.green
            label: "Speed"; description: "1.0 is the default; higher is faster"; from: 0.5; to: 2; step: 0.1; decimals: 1; suffix: "×"
            value: Settings.windows.animSpeed; onMoved: (v) => Settings.windows.animSpeed = v }
        SettingChoice { visible: Settings.windows.animations; tint: Atelier.green
            label: "Opening and closing"
            description: ({ popin: "Windows grow in from slightly smaller", slide: "Windows slide in from the nearest edge",
                            gnomed: "Windows unfold from their middle, like a genie", fade: "Windows only fade, nothing moves" })[Settings.windows.animWindows] || ""
            options: [{ id: "popin", label: "Pop in" }, { id: "slide", label: "Slide" }, { id: "gnomed", label: "Genie" }, { id: "fade", label: "Fade" }]
            value: Settings.windows.animWindows; onPicked: (id) => Settings.windows.animWindows = id }
        SettingChoice { visible: Settings.windows.animations; tint: Atelier.green
            label: "Switching workspaces"
            options: [{ id: "slide", label: "Slide" }, { id: "slidevert", label: "Slide up" }, { id: "slidefade", label: "Slide + fade" },
                      { id: "fade", label: "Fade" }, { id: "none", label: "None" }]
            value: Settings.windows.animWorkspaces; onPicked: (id) => Settings.windows.animWorkspaces = id }
    }
}
