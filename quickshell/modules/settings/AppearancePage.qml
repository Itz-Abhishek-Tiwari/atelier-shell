import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import qs.components
import qs.config
import qs.services

// Settings → Appearance.
ColumnLayout {
    required property var win
    Layout.fillWidth: true
    spacing: 20

    // hero: a live miniature of your desktop + the theme
    SettingCard {
        Item {
            Layout.fillWidth: true
            implicitHeight: 196
            RowLayout {
                anchors.fill: parent
                anchors.topMargin: 14
                anchors.bottomMargin: 14
                spacing: 22

                ClippingRectangle {
                    id: mini
                    Layout.preferredWidth: 280
                    Layout.preferredHeight: 166
                    radius: Atelier.radiusSm
                    color: Atelier.base
                    // screen px → preview px, exaggerated a little so thin things stay visible
                    readonly property real k: width / 1920 * 1.7
                    readonly property string edge: Settings.appearance.barPosition
                    readonly property real fr: Math.max(2, Settings.appearance.frame * k)
                    readonly property real bw: Math.max(7, Settings.appearance.barWidth * k)
                    readonly property real gap: Math.max(2, Settings.windows.gapsOut * k)
                    readonly property real inL: (edge === "left" ? bw : fr) + gap
                    readonly property real inR: (edge === "right" ? bw : fr) + gap
                    readonly property real inT: (edge === "top" ? bw : fr) + gap
                    readonly property real inB: (edge === "bottom" ? bw : fr) + gap

                    Image {
                        anchors.fill: parent
                        source: win && win.visible && Wallpaper.current ? "file://" + Wallpaper.current : ""
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        sourceSize.width: 560
                    }
                    // the frame
                    Rectangle { anchors.fill: parent; color: "transparent"; border.width: mini.fr; border.color: Atelier.surface }
                    // the bar
                    Rectangle {
                        color: Atelier.surface
                        x: mini.edge === "right" ? mini.width - mini.bw : 0
                        y: mini.edge === "bottom" ? mini.height - mini.bw : 0
                        width: mini.edge === "left" || mini.edge === "right" ? mini.bw : mini.width
                        height: mini.edge === "top" || mini.edge === "bottom" ? mini.bw : mini.height
                        Rectangle {   // logo + workspace dots
                            readonly property bool v: mini.edge === "left" || mini.edge === "right"
                            x: v ? (parent.width - width) / 2 : 6
                            y: v ? 6 : (parent.height - height) / 2
                            width: v ? 4 : 16; height: v ? 16 : 4; radius: 2
                            color: Atelier.accent
                        }
                    }
                    // two windows, with your corners and gaps
                    Repeater {
                        model: 2
                        Rectangle {
                            required property int index
                            readonly property real aw: mini.width - mini.inL - mini.inR
                            readonly property real g: Math.max(2, Settings.windows.gapsIn * mini.k)
                            x: mini.inL + (index === 0 ? 0 : aw * 0.58 + g / 2)
                            y: mini.inT
                            width: index === 0 ? aw * 0.58 - g / 2 : aw * 0.42 - g / 2
                            height: mini.height - mini.inT - mini.inB
                            radius: Settings.windowRounding * mini.k
                            color: Qt.alpha(Atelier.base, Settings.windows.activeOpacity)
                            border.width: 1
                            border.color: index === 0 ? Qt.alpha(Atelier.accent, 0.7) : Atelier.outline
                            Column {
                                x: 8; y: 9; spacing: Atelier.space1
                                Repeater {
                                    model: 4
                                    Rectangle { required property int index; width: [44, 30, 52, 24][index]; height: 3; radius: 1.5; color: Atelier.inkDim }
                                }
                            }
                        }
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    spacing: 6
                    Text { text: Atelier.themeName; font.family: Atelier.fontUi; font.pixelSize: Atelier.fsTitle; font.weight: Atelier.wStrong; color: Atelier.text }
                    Text {
                        Layout.fillWidth: true
                        text: (Atelier.isLight ? "Light" : "Dark") + " theme · the shell, Hyprland, terminals, VS Code, GTK and Qt apps follow it"
                        font.family: Atelier.fontUi; font.pixelSize: Atelier.fsMd; color: Atelier.subtext; wrapMode: Text.Wrap
                    }
                    Row {
                        Layout.topMargin: 6
                        spacing: 6
                        Repeater {
                            model: ["accent", "red", "peach", "yellow", "green", "teal", "blue", "mauve", "pink"]
                            Rectangle {
                                required property string modelData
                                width: 18; height: 18; radius: 9
                                color: Atelier[modelData]
                                border.width: modelData === "accent" ? 2 : 0
                                border.color: Atelier.text
                            }
                        }
                    }
                    Item { Layout.fillHeight: true }
                    Flow {
                        Layout.fillWidth: true
                        spacing: Atelier.space2
                        Chip { icon: "󰏘"; text: "Change theme"; tint: Atelier.accent; interactive: true; implicitHeight: 32; onClicked: win.requestOverlay("theme") }
                        Chip { icon: "󰸉"; text: "Wallpaper"; tint: Atelier.accent; interactive: true; implicitHeight: 32; onClicked: win.requestOverlay("wallpaper") }
                        Chip { icon: Atelier.isLight ? "󰖔" : "󰖨"; text: Atelier.isLight ? "Dark" : "Light"; tint: Atelier.accent; interactive: true; implicitHeight: 32; onClicked: SysState.toggleTheme() }
                    }
                }
            }
        }
    }

    SettingCard {
        title: "Corners"; icon: "󰝤"; tint: Atelier.accent
        SettingSlider { label: "Corner roundness"; description: "The frame, bar pop-ups and drawers"; from: 0; to: 36; step: 2; suffix: " px"
            value: Settings.appearance.rounding; onMoved: (v) => Settings.appearance.rounding = v }
        SettingSwitch {
            label: "Match window corners"
            description: Settings.appearance.linkRounding
                ? "Windows use " + Settings.windowRounding + " px — concentric with the frame, so the corners line up"
                : "Windows have their own roundness (Windows → Look)"
            checked: Settings.appearance.linkRounding; onToggled: (v) => Settings.appearance.linkRounding = v }
    }

    SettingCard {
        title: "Frame & clock"; icon: "󰹑"; tint: Atelier.blue
        SettingSlider { label: "Border thickness"; description: "The frame around the screen"; from: 4; to: 20; step: 1; suffix: " px"; tint: Atelier.blue
            value: Settings.appearance.frame; onMoved: (v) => Settings.appearance.frame = v }
        SettingSwitch { label: "24-hour clock"; description: "Bar, widgets, control center and lock screen"
            checked: Settings.general.clock24; onToggled: (v) => Settings.general.clock24 = v }
    }

    SettingCard {
        title: "Bar & drawers"; icon: "󰂵"; tint: Atelier.sky
        SettingSwitch { label: "Match window opacity"; description: Settings.appearance.glassMatchWindows
                ? "The bar and drawers use the focused window opacity (" + Math.round(Settings.windows.activeOpacity * 100) + "%), so their blur looks the same"
                : "The bar and drawers have their own opacity"
            checked: Settings.appearance.glassMatchWindows; onToggled: (v) => Settings.appearance.glassMatchWindows = v }
        SettingSlider { visible: !Settings.appearance.glassMatchWindows; label: "    Opacity"; description: "How solid the bar and drawers are"; from: 0.6; to: 1; step: 0.02; decimals: 2
            value: Settings.appearance.glass; onMoved: (v) => Settings.appearance.glass = v }
        SettingChoice { visible: !Atelier.isLight; label: "Colour"; description: "Deep is the theme's darkest shade; Base is the background most apps use, and lets more blur show"
            options: [{ id: "deep", label: "Deep" }, { id: "base", label: "Base" }]
            value: Settings.appearance.glassTone; onPicked: (id) => Settings.appearance.glassTone = id }
        SettingSwitch { label: "Blur"; description: "Frosted glass behind the bar and drawers. Its strength is shared with windows (Windows → Look)"
            checked: Settings.appearance.shellBlur; onToggled: (v) => Settings.appearance.shellBlur = v }
        SettingSwitch { label: "Shadows"; description: "Under the drawers and along the frame"
            checked: Settings.appearance.shellShadow; onToggled: (v) => Settings.appearance.shellShadow = v }
        SettingSwitch { label: "Edge spectrum"; description: "A soft audio visualizer along the bottom edge while music plays (Normal mode, nothing fullscreen)"
            checked: Settings.appearance.edgeSpectrum; onToggled: (v) => Settings.appearance.edgeSpectrum = v }
    }
}
