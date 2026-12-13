// WallpaperAutoChangeCard.qml
import QtQuick
import QtQuick.Layouts
import qs.themes 1.0
import qs.services
import qs.modules
import qs.components.Settings

ContentCard {
    cardTitle: Translations.t("wp_auto_title")
    cardIcon: "autorenew"
    cardBadge: SettingsManager.wallpaperAutoChange ? "ON" : "OFF"
    accentColor: Theme.m3_secondary
    collapsible: true
    contentSpacing: 8

    SwitchOption {
        title: Translations.t("wp_auto_change")
        description: Translations.t("wp_auto_change_desc")
        icon: "󰑐"
        checked: SettingsManager.wallpaperAutoChange
        onToggled: function(v) { SettingsManager.wallpaperAutoChange = v }
    }

    OptionsOption {
        title: Translations.t("wp_auto_interval")
        icon: "󰔟"
        enabled: SettingsManager.wallpaperAutoChange
        options: [
            Translations.t("wp_interval_5m"),
            Translations.t("wp_interval_15m"),
            Translations.t("wp_interval_30m"),
            Translations.t("wp_interval_1h"),
            Translations.t("wp_interval_1d")
        ]
        values: ["300000", "900000", "1800000", "3600000", "86400000"]
        current: SettingsManager.wallpaperAutoInterval || "1800000"
        onPicked: function(v) { SettingsManager.wallpaperAutoInterval = v }
    }

    SwitchOption {
        title: Translations.t("wp_auto_shuffle")
        description: Translations.t("wp_auto_shuffle_desc")
        icon: "󰒏"
        enabled: SettingsManager.wallpaperAutoChange
        checked: SettingsManager.wallpaperShuffle
        onToggled: function(v) { SettingsManager.wallpaperShuffle = v }
    }
}