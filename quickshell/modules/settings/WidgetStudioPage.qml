import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config

// Controls for the independent card widgets. The original Desktop page stays unchanged.
ColumnLayout {
    property var win                 // the Settings window, set by SettingsApp (unused here)
    Layout.fillWidth: true
    spacing: 20

    SettingCard {
        title: "Widget Studio"
        SettingRow { label: "Separate from Desktop"; description: "These cards have their own controls. Your existing clock and text stay unchanged." }
        SettingSwitch {
            label: "Show desktop cards"
            description: "Clock, weather, system pulse and a focus tile"
            checked: Settings.widgets.cardsEnabled
            onToggled: (value) => Settings.widgets.cardsEnabled = value
        }
        SettingSlider {
            enabled: Settings.widgets.cardsEnabled; opacity: enabled ? 1 : 0.5
            label: "Card size"; from: 0.8; to: 1.3; step: 0.05; decimals: 2; suffix: "×"
            value: Settings.widgets.cardsScale
            onMoved: (value) => Settings.widgets.cardsScale = value
        }
    }

    SettingCard {
        title: "Cards"
        enabled: Settings.widgets.cardsEnabled; opacity: enabled ? 1 : 0.5
        SettingSwitch {
            label: "Weather"
            description: "Current conditions from your existing weather location"
            checked: Settings.widgets.cardsWeather
            onToggled: (value) => Settings.widgets.cardsWeather = value
        }
        SettingSwitch {
            label: "System pulse"
            description: "Live CPU and memory use"
            checked: Settings.widgets.cardsSystem
            onToggled: (value) => Settings.widgets.cardsSystem = value
        }
        SettingSwitch {
            label: "Focus and music"
            description: "Shows the playing track, or a quiet focus prompt"
            checked: Settings.widgets.cardsFocus
            onToggled: (value) => Settings.widgets.cardsFocus = value
        }
    }

    SettingCard {
        title: "Placement"
        enabled: Settings.widgets.cardsEnabled; opacity: enabled ? 1 : 0.5
        SettingRow {
            label: "Position"
            description: "Cards sit in the upper-right corner, separate from the original Desktop widget."
        }
    }
}
