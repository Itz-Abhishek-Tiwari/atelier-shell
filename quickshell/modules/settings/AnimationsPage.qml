import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.components
import qs.config
import qs.services

// Settings → Animations: every motion setting in one place.
//   Shell     Settings.motion (on/off, feel, drawers, press, workspaces, pop-ups, login intro) + general.animSpeed
//   Windows   Settings.windows.animations / animSpeed / animWindows / animWorkspaces, applied by
//             Hyprland (hypr/atelier-mode.lua M.normal_motion, Normal mode only)
//   Wallpaper Settings.appearance.wall* (modules/background/Background.qml)
ColumnLayout {
    id: page
    required property var win
    Layout.fillWidth: true
    spacing: 20

    readonly property var modeNames: ({ dev: "Programming", game: "Game", saver: "Battery saver" })

    // Programming / Game / Battery saver bring their own motion: say so instead of looking broken
    SettingCard {
        visible: Perf.mode !== "normal"
        title: "Mode"; icon: "󰊗"; tint: Atelier.peach
        SettingRow {
            label: (page.modeNames[Perf.mode] || "This") + " mode is on"
            description: Perf.saver ? "Nothing animates in Battery saver. These settings apply again in Normal mode"
                : "It uses its own quicker motion (Settings → Modes). Feel and the window styles below apply in Normal mode"
            Chip { icon: "󰊗"; text: "Modes"; tint: Atelier.peach; interactive: true; implicitHeight: 30; onClicked: page.win.page = "modes" }
        }
    }

    SettingCard {
        title: "Shell"; icon: "󰓅"; tint: Atelier.accent
        SettingSwitch { label: "Shell animations"; description: "Drawers, pop-ups, the bar and the control center. Off: everything changes instantly"
            checked: Settings.motion.shell; onToggled: (v) => Settings.motion.shell = v }
        SettingSlider { visible: Settings.motion.shell
            label: "Speed"; description: "1.0 is the default; higher is faster"; from: 0.5; to: 2; step: 0.1; decimals: 1; suffix: "×"
            value: Settings.general.animSpeed; onMoved: (v) => Settings.general.animSpeed = v }
        SettingChoice { visible: Settings.motion.shell
            label: "Feel"; description: Settings.motion.feel === "smooth" ? "Things glide in and stop, no overshoot"
                                                                     : "Things arrive with one soft overshoot, then settle"
            options: [{ id: "bouncy", label: "Bouncy" }, { id: "smooth", label: "Smooth" }]
            value: Settings.motion.feel === "smooth" ? "smooth" : "bouncy"; onPicked: (id) => Settings.motion.feel = id }
        SettingChoice { visible: Settings.motion.shell
            label: "Drawers open"
            description: ({ slide: "The panel slides all the way out of the frame", fade: "A short slide while the panel fades in",
                            rise: "The panel slides out and its contents follow a moment later" })[Settings.motion.drawers] || ""
            options: [{ id: "slide", label: "Slide" }, { id: "fade", label: "Fade" }, { id: "rise", label: "Rise" }]
            value: Settings.motion.drawers; onPicked: (id) => Settings.motion.drawers = id }
        SettingSwitch { visible: Settings.motion.shell
            label: "Buttons squish"; description: "Buttons shrink a little when pressed and grow on hover. Off: only their colour changes"
            checked: Settings.motion.press; onToggled: (v) => Settings.motion.press = v }
    }

    SettingCard {
        title: "Bar"; icon: "󰕮"; tint: Atelier.teal
        visible: Settings.motion.shell
        SettingChoice { label: "Workspace indicator"; tint: Atelier.teal
            description: ({ slide: "Glides to the workspace you switch to", stretch: "Stretches toward the new workspace, then pulls its tail in",
                            fade: "Jumps there and fades in" })[Settings.motion.workspaces] || ""
            options: [{ id: "slide", label: "Slide" }, { id: "stretch", label: "Stretch" }, { id: "fade", label: "Fade" }]
            value: Settings.motion.workspaces; onPicked: (id) => Settings.motion.workspaces = id }
    }

    SettingCard {
        title: "Windows"; icon: "󰖲"; tint: Atelier.green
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

    SettingCard {
        title: "Notifications"; icon: "󰂚"; tint: Atelier.yellow
        SettingChoice { label: "Pop-ups arrive"; tint: Atelier.yellow
            description: !Settings.motion.shell ? "Shell animations are off, so pop-ups appear at once" : "From the side they sit on"
            options: [{ id: "slide", label: "Slide" }, { id: "fade", label: "Fade" }, { id: "none", label: "Instantly" }]
            value: Settings.motion.notifications; onPicked: (id) => Settings.motion.notifications = id }
        SettingRow {
            label: "Try it"
            description: Notifs.dnd ? "Do Not Disturb is on, so it only shows up in the notification center" : "Sends a sample notification"
            Chip { icon: "󰂚"; text: "Send one"; tint: Atelier.yellow; interactive: true; implicitHeight: 30
                onClicked: Quickshell.execDetached(["notify-send", "-a", "Atelier", "-i", "preferences-system-notifications", "Animation preview", "This is how pop-ups arrive."]) }
        }
    }

    SettingCard {
        title: "Wallpaper"; icon: "󰸉"; tint: Atelier.blue
        SettingChoice { label: "Transition"; description: "How a new wallpaper appears"; tint: Atelier.blue
            options: [{ id: "none", label: "None" }, { id: "fade", label: "Fade" }, { id: "wipe", label: "Wipe" },
                      { id: "slide", label: "Slide" }, { id: "grow", label: "Grow" }, { id: "zoom", label: "Zoom" }, { id: "spread", label: "Spread" }]
            value: Settings.appearance.wallTransition; onPicked: (id) => Settings.appearance.wallTransition = id }
        SettingSwitch { label: "Surprise me"; description: "Pick a different style each time"; tint: Atelier.blue
            checked: Settings.appearance.wallTransition === "random"
            onToggled: (v) => Settings.appearance.wallTransition = v ? "random" : "fade" }
        SettingChoice { label: "Direction"; description: "Where wipe and slide come from"; tint: Atelier.blue
            visible: ["wipe", "slide", "random"].includes(Settings.appearance.wallTransition)
            options: [{ id: "left", label: "Left" }, { id: "right", label: "Right" }, { id: "top", label: "Top" }, { id: "bottom", label: "Bottom" }]
            value: Settings.appearance.wallDirection; onPicked: (id) => Settings.appearance.wallDirection = id }
        SettingSlider { label: "Duration"; tint: Atelier.blue
            visible: Settings.appearance.wallTransition !== "none"
            from: 200; to: 2000; step: 50; suffix: " ms"
            value: Settings.appearance.wallDuration; onMoved: (v) => Settings.appearance.wallDuration = v }
    }

    SettingCard {
        title: "Signing in"; icon: "󰍂"; tint: Atelier.mauve
        SettingSwitch { label: "Fade in the desktop"; tint: Atelier.mauve
            description: "After you sign in, the wallpaper and then the bar fade in out of black"
            checked: Settings.motion.loginIntro; onToggled: (v) => Settings.motion.loginIntro = v }
    }
}
