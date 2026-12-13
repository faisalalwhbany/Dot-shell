// WallpaperColorsCard.qml
import QtQuick
import QtQuick.Layouts
import qs.themes 1.0
import qs.services
import qs.modules
import qs.components.Settings

ContentCard {
    cardTitle: Translations.t("wp_colors_title")
    cardIcon: "palette"
    cardBadge: SettingsManager.autoTheme ? "Matugen" : ""
    accentColor: Theme.m3_primary
    contentSpacing: 8

    SwitchOption {
        title: Translations.t("wp_colors_auto")
        description: Translations.t("wp_colors_auto_desc")
        icon: "󰉔"
        checked: SettingsManager.autoTheme
        onToggled: function(v) { SettingsManager.autoTheme = v }
    }

    SwitchOption {
        title: Translations.t("wp_colors_dark")
        description: Translations.t("wp_colors_dark_desc")
        icon: "󰔎"
        enabled: SettingsManager.autoTheme
        checked: SettingsManager.darkMode
        onToggled: function(v) { SettingsManager.darkMode = v; WallpaperService.reapplyTheme() }
    }

    VerticalOptions {
        title: Translations.t("wp_colors_scheme")
        icon: "󰏘"
        enabled: SettingsManager.autoTheme
        options: [
            "Tonal Spot", "Vibrant", "Expressive", "Monochrome",
            "Neutral", "Fidelity", "Content", "Rainbow", "Fruit Salad"
        ]
        values: [
            "scheme-tonal-spot", "scheme-vibrant", "scheme-expressive", "scheme-monochrome",
            "scheme-neutral", "scheme-fidelity", "scheme-content", "scheme-rainbow", "scheme-fruit-salad"
        ]
        current: SettingsManager.colorScheme
        onPicked: function(v) {
            SettingsManager.colorScheme = v
            WallpaperService.reapplyTheme()
        }
    }

    Item { height: 6 }
    PalettePicker {}
}