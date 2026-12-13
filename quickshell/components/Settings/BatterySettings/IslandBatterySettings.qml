// IslandBatterySettings.qml
import QtQuick
import QtQuick.Layouts
import qs.themes 1.0
import qs.services
import qs.modules
import qs.components.Settings

ColumnLayout {
    id: root

    Layout.fillWidth: true
    spacing: 12
    visible: SettingsManager.barStyle === "island"

    function tr(key, fallback) {
        const v = Translations.t(key)
        return (!v || v === key) ? fallback : v
    }

    // ── 1. تنبيهات البطارية في الجزيرة ──
    ContentCard {
        cardTitle: root.tr("bat_island_settings", "تنبيهات البطارية في الجزيرة")
        cardIcon: "battery_alert"
        cardBadge: SettingsManager.batteryLowThreshold + "% / " + SettingsManager.batteryFullThreshold + "%"
        accentColor: Theme.m3_tertiary
        contentSpacing: 8

        SwitchOption {
            title:       Translations.t("bat_low_alert")
            description: Translations.t("bat_low_alert_desc")
            icon: "󰂃"
            checked: SettingsManager.batteryLowAlert
            onToggled: function(v) { SettingsManager.batteryLowAlert = v }
        }

        IslandSliderRow {
            iconName: "battery_3_bar"
            accent: Theme.m3_tertiary
            label: Translations.t("bat_alert_level")
            from: 10; to: 50
            current: SettingsManager.batteryLowThreshold
            active: SettingsManager.batteryLowAlert
            onPicked: function(v) {
                SettingsManager.batteryLowThreshold = v
                if (SettingsManager.batteryCriticalThreshold >= v)
                    SettingsManager.batteryCriticalThreshold = Math.max(3, v - 1)
            }
        }

        SwitchOption {
            title:       Translations.t("bat_critical_alert")
            description: Translations.t("bat_critical_alert_desc")
            icon: "󰂎"
            checked: SettingsManager.batteryCriticalAlert
            onToggled: function(v) { SettingsManager.batteryCriticalAlert = v }
        }

        IslandSliderRow {
            iconName: "battery_alert"
            accent: Theme.m3_error
            label: root.tr("bat_critical_level", "حد البطارية الحرجة")
            from: 3; to: 20
            current: SettingsManager.batteryCriticalThreshold
            active: SettingsManager.batteryCriticalAlert
            onPicked: function(v) {
                SettingsManager.batteryCriticalThreshold =
                    Math.min(v, SettingsManager.batteryLowThreshold - 1)
            }
        }

        SwitchOption {
            title:       root.tr("bat_full_alert", "تنبيه اكتمال الشحن")
            description: root.tr("bat_full_alert_desc", "إشعار عند وصول الشحن إلى الحد المحدد لفصل الشاحن")
            icon: "󰂄"
            checked: SettingsManager.batteryFullAlert
            onToggled: function(v) { SettingsManager.batteryFullAlert = v }
        }

        IslandSliderRow {
            iconName: "battery_full"
            accent: Theme.m3_primary
            label: root.tr("bat_full_level", "حد اكتمال الشحن")
            from: 50; to: 100
            current: SettingsManager.batteryFullThreshold
            active: SettingsManager.batteryFullAlert
            onPicked: function(v) { SettingsManager.batteryFullThreshold = v }
        }
    }

    // ── 2. توصيل / فصل الشاحن وطريقة التنبيه ──
    ContentCard {
        cardTitle: root.tr("bat_plug_card", "الشاحن وطريقة التنبيه")
        cardIcon: "power"
        accentColor: Theme.m3_secondary
        collapsible: true
        contentSpacing: 8

        SwitchOption {
            title:       root.tr("bat_plug_alert", "تنبيه توصيل الشاحن")
            description: root.tr("bat_plug_alert_desc", "صوت وتنبيه في الجزيرة عند توصيل الشاحن")
            icon: "󰚥"
            checked: SettingsManager.batteryPlugAlert
            onToggled: function(v) { SettingsManager.batteryPlugAlert = v }
        }

        SwitchOption {
            title:       root.tr("bat_unplug_alert", "تنبيه فصل الشاحن")
            description: root.tr("bat_unplug_alert_desc", "صوت وتنبيه في الجزيرة عند فصل الشاحن")
            icon: "󰚦"
            checked: SettingsManager.batteryUnplugAlert
            onToggled: function(v) { SettingsManager.batteryUnplugAlert = v }
        }

        SwitchOption {
            title:       root.tr("bat_alert_notify", "إظهاره في الإشعارات")
            description: root.tr("bat_alert_notify_desc", "يظهر التنبيه في كبسولات الإشعارات ويُحفظ في السجل")
            icon: "󰂚"
            checked: SettingsManager.batteryAlertNotify
            onToggled: function(v) { SettingsManager.batteryAlertNotify = v }
        }

        SwitchOption {
            title:       root.tr("bat_alert_sound", "صوت التنبيه")
            description: root.tr("bat_alert_sound_desc", "تشغيل صوت النظام عند كل تنبيه")
            icon: "󰕾"
            checked: SettingsManager.batteryAlertSound
            onToggled: function(v) { SettingsManager.batteryAlertSound = v }
        }
    }

    // ── 3. ملفات أصوات التنبيهات ──
    ContentCard {
        cardTitle: root.tr("bat_sound_files", "أصوات التنبيهات")
        cardIcon: "music_note"
        cardBadge: SettingsManager.batteryAlertSound ? "ON" : "MUTED"
        accentColor: Theme.m3_primary
        collapsible: true
        contentSpacing: 8
        opacity: SettingsManager.batteryAlertSound ? 1.0 : 0.48
        Behavior on opacity { NumberAnimation { duration: 220 } }

        IslandSoundFileRow {
            iconName: "battery_3_bar"
            accent: Theme.m3_tertiary
            label: root.tr("bat_sound_low", "انخفاض البطارية")
            defaultName: "dialog-warning"
            path: SettingsManager.batteryLowSoundFile
            onChanged: function(p) { SettingsManager.batteryLowSoundFile = p }
        }

        IslandSoundFileRow {
            iconName: "battery_alert"
            accent: Theme.m3_error
            label: root.tr("bat_sound_critical", "البطارية الحرجة")
            defaultName: "dialog-error"
            path: SettingsManager.batteryCriticalSoundFile
            onChanged: function(p) { SettingsManager.batteryCriticalSoundFile = p }
        }

        IslandSoundFileRow {
            iconName: "battery_full"
            accent: Theme.m3_primary
            label: root.tr("bat_sound_full", "اكتمال الشحن")
            defaultName: "complete"
            path: SettingsManager.batteryFullSoundFile
            onChanged: function(p) { SettingsManager.batteryFullSoundFile = p }
        }

        IslandSoundFileRow {
            iconName: "power"
            accent: Theme.m3_secondary
            label: root.tr("bat_sound_plug", "توصيل الشاحن")
            defaultName: "power-plug"
            path: SettingsManager.batteryPlugSoundFile
            onChanged: function(p) { SettingsManager.batteryPlugSoundFile = p }
        }

        IslandSoundFileRow {
            iconName: "power_off"
            accent: Theme.m3_secondary
            label: root.tr("bat_sound_unplug", "فصل الشاحن")
            defaultName: "power-unplug"
            path: SettingsManager.batteryUnplugSoundFile
            onChanged: function(p) { SettingsManager.batteryUnplugSoundFile = p }
        }
    }
}