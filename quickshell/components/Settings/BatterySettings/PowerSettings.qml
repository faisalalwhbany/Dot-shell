// PowerSettings.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import qs.themes 1.0
import qs.services
import qs.modules
import qs.components.Settings

Item {
    id: root
    Layout.fillWidth: true
    Layout.fillHeight: true

    readonly property color stateAccent: BatteryManager.isCritical ? Theme.m3_error
                                     : BatteryManager.isLow      ? Theme.m3_tertiary
                                     : Theme.m3_primary

    Flickable {
        id: scrollArea
        anchors.fill: parent
        contentWidth: width
        contentHeight: mainCol.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        flickableDirection: Flickable.VerticalFlick

        ScrollBar.vertical: ScrollBar {
            id: vBar
            policy: ScrollBar.AsNeeded
            width: 6
            contentItem: Rectangle {
                radius: 3
                color: Qt.alpha(Theme.m3_primary, vBar.pressed ? 0.65 : (vBar.hovered ? 0.42 : 0.22))
                Behavior on color { ColorAnimation { duration: 150 } }
            }
            background: Rectangle { color: "transparent" }
        }

        ColumnLayout {
            id: mainCol
            width: scrollArea.width
            spacing: 12

            Item { height: 6 }

            // =================================================================
            // 1) حالة البطارية البارزة (Hero Battery Card)
            // =================================================================
            ContentCard {
                cardTitle: Translations.t("bat_status")
                cardSubtitle: BatteryManager.timeRemainingText
                cardIcon: BatteryManager.isCharging ? "battery_charging_full" : "battery_full"
                cardBadge: BatteryManager.percentage + "%"
                elevated: true
                accentColor: root.stateAccent
                contentSpacing: 10

                Rectangle {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4; Layout.rightMargin: 4
                    height: 108
                    radius: 22
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop {
                            position: 0.0
                            color: BatteryManager.isCritical
                                   ? Qt.alpha(Theme.m3_errorContainer, 0.72)
                                   : (BatteryManager.isCharging
                                      ? Qt.alpha(Theme.m3_primaryContainer, 0.72)
                                      : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.6))
                        }
                        GradientStop {
                            position: 1.0
                            color: Qt.alpha(Theme.m3_tertiaryContainer, 0.35)
                        }
                    }
                    border.color: Qt.alpha(root.stateAccent, 0.38)
                    border.width: 1.5

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 16
                        spacing: 16

                        // حاوية Squircle لأيقونة البطارية
                        Rectangle {
                            width: 64; height: 64; radius: 22
                            color: Qt.alpha(root.stateAccent, 0.16)
                            border.color: Qt.alpha(root.stateAccent, 0.3)
                            border.width: 1

                            Image {
                                anchors.fill: parent
                                anchors.margins: 14
                                source: "image://icon/" + BatteryManager.batteryIcon
                                fillMode: Image.PreserveAspectFit
                                smooth: true
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 5

                            Text {
                                text: BatteryManager.isFullyCharged ? Translations.t("bat_full")
                                    : BatteryManager.isCharging     ? Translations.t("bat_charging")
                                    : BatteryManager.isCritical     ? Translations.t("bat_critical")
                                    : BatteryManager.isLow          ? Translations.t("bat_low")
                                    : Translations.t("bat_on_battery")
                                font.pixelSize: 18
                                font.weight: Font.Black
                                color: BatteryManager.isCritical ? Theme.m3_error : Theme.m3_onSurface
                            }

                            Text {
                                text: BatteryManager.timeRemainingText
                                font.pixelSize: 12
                                font.weight: Font.DemiBold
                                color: Theme.m3_onSurfaceVariant
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }

                            // شارة معدل استهلاك/شحن الطاقة بالواط
                            Rectangle {
                                visible: BatteryManager.batteryWatts > 0
                                height: 22
                                implicitWidth: wattRow.implicitWidth + 12
                                radius: 11
                                color: Qt.alpha(root.stateAccent, 0.16)

                                RowLayout {
                                    id: wattRow
                                    anchors.centerIn: parent
                                    spacing: 4
                                    MaterialSymbol {
                                        icon: BatteryManager.isCharging ? "bolt" : "speed"
                                        size: 13
                                        filled: true
                                        color: root.stateAccent
                                    }
                                    Text {
                                        text: (BatteryManager.isCharging
                                               ? Translations.t("bat_charge_speed")
                                               : Translations.t("bat_power_usage")) + ": " + BatteryManager.batteryWatts.toFixed(2) + " W"
                                        font.pixelSize: 10
                                        font.weight: Font.Black
                                        color: root.stateAccent
                                    }
                                }
                            }
                        }

                        // نسبة الشحن الكبيرة
                        Text {
                            text: BatteryManager.percentage + "%"
                            font.pixelSize: 36
                            font.weight: Font.Black
                            color: root.stateAccent
                        }
                    }
                }

                ProgressBar {
                    Layout.fillWidth: true
                    Layout.leftMargin: 8; Layout.rightMargin: 8
                    barHeight: 10
                    gapSize: 4
                    value: BatteryManager.percentage / 100
                    barColor: root.stateAccent
                    trackColor: Qt.alpha(root.stateAccent, 0.14)
                }
            }

            // =================================================================
            // 2) المعلومات التفصيلية للبطارية (Battery Telemetry)
            // =================================================================
            ContentCard {
                cardTitle: Translations.t("bat_details")
                cardIcon: "analytics"
                cardBadge: BatteryManager.healthSupported
                           ? (BatteryManager.batteryHealth.toFixed(0) + "%")
                           : (BatteryManager.batteryWhNow.toFixed(1) + " Wh")
                accentColor: Theme.m3_secondary
                contentSpacing: 8

                ExpandableCard {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4; Layout.rightMargin: 4
                    headerIcon:     "battery_saver"
                    headerTitle:    Translations.t("bat_detail_title")
                    headerSubtitle: BatteryManager.healthSupported
                        ? BatteryManager.batteryHealth.toFixed(0) + "% " + Translations.t("bat_health_suffix")
                        : BatteryManager.batteryWhNow.toFixed(1) + " Wh"
                    accentColor: Theme.m3_secondary

                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.leftMargin: 12; Layout.rightMargin: 12
                        Layout.bottomMargin: 8
                        spacing: 10

                        GridLayout {
                            Layout.fillWidth: true
                            columns: 2
                            rowSpacing: 8
                            columnSpacing: 8

                            Repeater {
                                model: [
                                    { labelKey: "bat_health",
                                      value: BatteryManager.batteryHealth.toFixed(1) + "%",
                                      icon: "favorite",
                                      color: BatteryManager.batteryHealth >= 80 ? Theme.m3_primary
                                           : BatteryManager.batteryHealth >= 60 ? Theme.m3_tertiary
                                           : Theme.m3_error },
                                    { labelKey: "bat_cycles",
                                      value: BatteryManager.batteryCycles > 0
                                          ? BatteryManager.batteryCycles + " " + Translations.t("bat_cycle_suffix")
                                          : "—",
                                      icon: "autorenew", color: Theme.m3_secondary },
                                    { labelKey: "bat_energy_now",
                                      value: BatteryManager.batteryWhNow.toFixed(1) + " Wh",
                                      icon: "battery_5_bar", color: Theme.m3_primary },
                                    { labelKey: "bat_energy_full",
                                      value: BatteryManager.batteryWhFull.toFixed(1) + " Wh",
                                      icon: "battery_full", color: Theme.m3_secondary },
                                    { labelKey: "bat_energy_design",
                                      value: BatteryManager.batteryWhDesign.toFixed(1) + " Wh",
                                      icon: "inventory_2", color: Theme.m3_tertiary },
                                    { labelKey: "bat_voltage",
                                      value: BatteryManager.batteryVoltage.toFixed(2) + " V",
                                      icon: "bolt", color: Theme.m3_primary },
                                    { labelKey: "bat_temp",
                                      value: BatteryManager.batteryTemp > 0
                                          ? BatteryManager.batteryTemp + "°C"
                                          : Translations.t("not_available"),
                                      icon: "thermostat",
                                      color: BatteryManager.batteryTemp <= 0
                                          ? Theme.m3_onSurfaceVariant
                                          : BatteryManager.batteryTemp >= 45 ? Theme.m3_error
                                          : BatteryManager.batteryTemp >= 35 ? Theme.m3_tertiary
                                          : Theme.m3_primary },
                                    { labelKey: "bat_tech",
                                      value: BatteryManager.batteryTech,
                                      icon: "science", color: Theme.m3_secondary }
                                ]
                                delegate: Rectangle {
                                    required property var modelData
                                    Layout.fillWidth: true
                                    Layout.preferredWidth: 1
                                    height: 68
                                    radius: 16
                                    color: Qt.alpha(modelData.color, 0.09)
                                    border.color: Qt.alpha(modelData.color, 0.22)
                                    border.width: 1

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: 12; anchors.rightMargin: 12
                                        spacing: 10

                                        Rectangle {
                                            width: 34; height: 34; radius: 11
                                            color: Qt.alpha(modelData.color, 0.16)
                                            MaterialSymbol {
                                                anchors.centerIn: parent
                                                icon: modelData.icon
                                                size: 17
                                                filled: true
                                                color: modelData.color
                                            }
                                        }

                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            spacing: 2
                                            Text {
                                                text: Translations.t(modelData.labelKey)
                                                font.pixelSize: 10
                                                font.weight: Font.Medium
                                                color: Theme.m3_onSurfaceVariant
                                                elide: Text.ElideRight
                                                Layout.fillWidth: true
                                            }
                                            Text {
                                                text: modelData.value
                                                font.pixelSize: 13
                                                font.weight: Font.Black
                                                color: Theme.m3_onSurface
                                                elide: Text.ElideRight
                                                Layout.fillWidth: true
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        // الصانع والموديل
                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: mfrCol.implicitHeight + 22
                            radius: 16
                            color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.5)
                            border.color: Qt.alpha(Theme.m3_outlineVariant, 0.28)
                            border.width: 1

                            ColumnLayout {
                                id: mfrCol
                                anchors.top: parent.top; anchors.left: parent.left; anchors.right: parent.right
                                anchors.margins: 12
                                spacing: 8

                                RowLayout {
                                    spacing: 6
                                    MaterialSymbol { icon: "info"; size: 15; filled: true; color: Theme.m3_primary }
                                    Text {
                                        text: Translations.t("bat_device_info")
                                        font.pixelSize: 12; font.weight: Font.Black
                                        color: Theme.m3_primary
                                    }
                                }

                                Rectangle { Layout.fillWidth: true; height: 1; color: Qt.alpha(Theme.m3_outlineVariant, 0.25) }

                                RowLayout {
                                    spacing: 10; Layout.fillWidth: true
                                    MaterialSymbol { icon: "factory"; size: 15; color: Theme.m3_onSurfaceVariant }
                                    Text {
                                        text: Translations.t("bat_manufacturer")
                                        font.pixelSize: 12; font.weight: Font.Medium
                                        color: Theme.m3_onSurfaceVariant; Layout.preferredWidth: 80
                                    }
                                    Text {
                                        text: BatteryManager.batteryMfr
                                        font.pixelSize: 12; font.weight: Font.Black
                                        color: Theme.m3_onSurface; Layout.fillWidth: true; elide: Text.ElideRight
                                    }
                                }

                                RowLayout {
                                    spacing: 10; Layout.fillWidth: true
                                    MaterialSymbol { icon: "tag"; size: 15; color: Theme.m3_onSurfaceVariant }
                                    Text {
                                        text: Translations.t("bat_model")
                                        font.pixelSize: 12; font.weight: Font.Medium
                                        color: Theme.m3_onSurfaceVariant; Layout.preferredWidth: 80
                                    }
                                    Text {
                                        text: BatteryManager.batteryModel
                                        font.pixelSize: 12; font.weight: Font.Black
                                        color: Theme.m3_onSurface; Layout.fillWidth: true; elide: Text.ElideRight
                                    }
                                }
                            }
                        }

                        // شريط صحة البطارية
                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: healthCol.implicitHeight + 22
                            radius: 16
                            color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.5)
                            border.color: Qt.alpha(Theme.m3_outlineVariant, 0.28)
                            border.width: 1

                            ColumnLayout {
                                id: healthCol
                                anchors.top: parent.top; anchors.left: parent.left; anchors.right: parent.right
                                anchors.margins: 12
                                spacing: 8

                                RowLayout {
                                    spacing: 6
                                    MaterialSymbol { icon: "favorite"; size: 15; filled: true; color: Theme.m3_primary }
                                    Text {
                                        text: Translations.t("bat_health")
                                        font.pixelSize: 12; font.weight: Font.Black
                                        color: Theme.m3_onSurface; Layout.fillWidth: true
                                    }
                                    Text {
                                        text: BatteryManager.batteryHealth.toFixed(1) + "%"
                                        font.pixelSize: 13; font.weight: Font.Black
                                        color: BatteryManager.batteryHealth >= 80 ? Theme.m3_primary
                                             : BatteryManager.batteryHealth >= 60 ? Theme.m3_tertiary : Theme.m3_error
                                    }
                                }

                                ProgressBar {
                                    Layout.fillWidth: true
                                    value: Math.min(BatteryManager.batteryHealth, 100) / 100
                                    barHeight: 8
                                    barColor: BatteryManager.batteryHealth >= 80 ? Theme.m3_primary
                                            : BatteryManager.batteryHealth >= 60 ? Theme.m3_tertiary
                                            : Theme.m3_error
                                }

                                Text {
                                    Layout.fillWidth: true; wrapMode: Text.WordWrap; font.pixelSize: 11
                                    text: BatteryManager.batteryHealth >= 90
                                        ? Translations.t("bat_health_excellent")
                                        : BatteryManager.batteryHealth >= 80
                                        ? Translations.t("bat_health_good")
                                        : BatteryManager.batteryHealth >= 60
                                        ? Translations.t("bat_health_fair")
                                        : BatteryManager.batteryHealth >= 40
                                        ? Translations.t("bat_health_poor")
                                        : Translations.t("bat_health_critical")
                                    color: Theme.m3_onSurfaceVariant
                                }
                            }
                        }
                    }
                }
            }

            // =================================================================
            // 3) وضع الطاقة (Power Profiles)
            // =================================================================
            ContentCard {
                cardTitle: Translations.t("bat_power_mode")
                cardIcon: "speed"
                cardBadge: BatteryManager.currentProfile
                visible: BatteryManager.profilesAvailable
                accentColor: Theme.m3_primary
                contentSpacing: 8

                RowLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4; Layout.rightMargin: 4
                    spacing: 10

                    Repeater {
                        model: [
                            { labelKey: "bat_mode_saver",    value: "power-saver", icon: "eco",    descKey: "bat_mode_saver_desc",    color: Theme.m3_tertiary  },
                            { labelKey: "bat_mode_balanced", value: "balanced",    icon: "balance", descKey: "bat_mode_balanced_desc", color: Theme.m3_secondary },
                            { labelKey: "bat_mode_perf",     value: "performance", icon: "bolt",   descKey: "bat_mode_perf_desc",     color: Theme.m3_error     }
                        ]
                        delegate: Rectangle {
                            required property var modelData
                            readonly property bool isSelected: BatteryManager.currentProfile === modelData.value

                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            height: 92
                            radius: profileBtnMouse.containsPress ? 14 : (isSelected ? 24 : 18)
                            scale: profileBtnMouse.containsPress ? 0.94 : 1.0

                            color: isSelected
                                ? Qt.alpha(modelData.color, 0.18)
                                : (profileBtnMouse.containsMouse
                                   ? Qt.alpha(Theme.m3_surfaceContainerHighest, 0.85)
                                   : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.5))
                            border.color: isSelected ? modelData.color : Qt.alpha(Theme.m3_outlineVariant, 0.3)
                            border.width: isSelected ? 1.5 : 1

                            Behavior on color        { ColorAnimation  { duration: 180 } }
                            Behavior on border.color { ColorAnimation  { duration: 180 } }
                            Behavior on radius       { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                            Behavior on scale        { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                            ColumnLayout {
                                anchors.centerIn: parent
                                width: parent.width - 16
                                spacing: 5

                                Rectangle {
                                    Layout.alignment: Qt.AlignHCenter
                                    width: 34; height: 34; radius: 12
                                    color: isSelected ? modelData.color : Qt.alpha(modelData.color, 0.15)

                                    MaterialSymbol {
                                        anchors.centerIn: parent
                                        icon: modelData.icon
                                        size: 19
                                        filled: isSelected
                                        color: isSelected ? Theme.m3_onPrimary : modelData.color
                                    }
                                }

                                Text {
                                    Layout.alignment: Qt.AlignHCenter
                                    text: Translations.t(modelData.labelKey)
                                    font.pixelSize: 13
                                    font.weight: isSelected ? Font.Black : Font.Bold
                                    color: isSelected ? modelData.color : Theme.m3_onSurface
                                    elide: Text.ElideRight
                                }

                                Text {
                                    Layout.alignment: Qt.AlignHCenter
                                    text: Translations.t(modelData.descKey)
                                    font.pixelSize: 10
                                    color: Theme.m3_onSurfaceVariant
                                    elide: Text.ElideRight
                                    Layout.fillWidth: true
                                    horizontalAlignment: Text.AlignHCenter
                                }
                            }

                            MouseArea {
                                id: profileBtnMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: BatteryManager.setProfile(modelData.value)
                            }
                        }
                    }
                }
            }

            // =================================================================
            // 4) إعدادات البطارية (نمط الشريط التقليدي)
            // =================================================================
            ContentCard {
                visible: SettingsManager.barStyle !== "island"
                cardTitle: Translations.t("bat_settings")
                cardIcon: "battery_std"
                accentColor: Theme.m3_primary
                contentSpacing: 8

                SwitchOption {
                    title:       Translations.t("bat_show_pct")
                    description: Translations.t("bat_show_pct_desc")
                    icon: "󰁹"; checked: SettingsManager.showBatteryPct
                    onToggled: function(v) { SettingsManager.showBatteryPct = v }
                }

                SwitchOption {
                    title:       Translations.t("bat_low_alert")
                    description: Translations.t("bat_low_alert_desc")
                    icon: "󰂃"; checked: SettingsManager.batteryLowAlert
                    onToggled: function(v) { SettingsManager.batteryLowAlert = v }
                }

                IslandSliderRow {
                    iconName: "battery_3_bar"
                    accent: Theme.m3_primary
                    label: Translations.t("bat_alert_level")
                    from: 10; to: 40
                    current: SettingsManager.batteryLowThreshold
                    active: SettingsManager.batteryLowAlert
                    onPicked: function(v) { SettingsManager.batteryLowThreshold = v }
                }

                SwitchOption {
                    title:       Translations.t("bat_critical_alert")
                    description: Translations.t("bat_critical_alert_desc")
                    icon: "󰂎"; checked: SettingsManager.batteryCriticalAlert
                    onToggled: function(v) { SettingsManager.batteryCriticalAlert = v }
                }
            }

            // =================================================================
            // 5) إعدادات البطارية (نمط الجزيرة الديناميكية)
            // =================================================================
            IslandBatterySettings {}

            // =================================================================
            // 6) توفير الطاقة التلقائي (Auto Power Saver)
            // =================================================================
            ContentCard {
                cardTitle: Translations.t("bat_auto_saver_card")
                cardIcon: "eco"
                cardBadge: SettingsManager.autoSaveMode ? (SettingsManager.autoSaveThreshold + "%") : ""
                accentColor: Theme.m3_tertiary
                collapsible: true
                contentSpacing: 8

                SwitchOption {
                    title:       Translations.t("bat_auto_saver")
                    description: Translations.t("bat_auto_saver_desc")
                    icon: "󰁻"; checked: SettingsManager.autoSaveMode
                    enabled: BatteryManager.profilesAvailable
                    onToggled: function(v) { SettingsManager.autoSaveMode = v }
                }

                IslandSliderRow {
                    iconName: "eco"
                    accent: Theme.m3_tertiary
                    label: Translations.t("bat_auto_saver_level")
                    from: 10; to: 40
                    current: SettingsManager.autoSaveThreshold
                    active: SettingsManager.autoSaveMode && BatteryManager.profilesAvailable
                    onPicked: function(v) { SettingsManager.autoSaveThreshold = v }
                }
            }

            // =================================================================
            // 7) إجراءات الأجهزة (Hardware Actions)
            // =================================================================
            ContentCard {
                cardTitle: Translations.t("bat_hw_actions")
                cardIcon: "settings_power"
                accentColor: Theme.m3_secondary
                collapsible: true
                contentSpacing: 8

                OptionsOption {
                    title:   Translations.t("bat_lid_action")
                    icon:    "󰌾"
                    options: [
                        Translations.t("action_suspend"),
                        Translations.t("action_screen_off"),
                        Translations.t("action_nothing")
                    ]
                    values:  ["suspend", "screenoff", "nothing"]
                    current: SettingsManager.lidCloseAction
                    onPicked: function(v) { SettingsManager.lidCloseAction = v }
                }

                OptionsOption {
                    title:   Translations.t("bat_power_btn_action")
                    icon:    "󰐥"
                    options: [
                        Translations.t("action_shutdown"),
                        Translations.t("action_suspend"),
                        Translations.t("action_show_menu"),
                        Translations.t("action_nothing")
                    ]
                    values:  ["shutdown", "suspend", "menu", "nothing"]
                    current: SettingsManager.powerBtnAction
                    onPicked: function(v) { SettingsManager.powerBtnAction = v }
                }
            }

            // =================================================================
            // 8) إجراءات سريعة (Quick Power Actions)
            // =================================================================
            ContentCard {
                cardTitle: Translations.t("bat_quick_actions")
                cardIcon: "power_settings_new"
                accentColor: Theme.m3_error
                collapsible: true
                contentSpacing: 8

                GridLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4; Layout.rightMargin: 4
                    columns: 2
                    rowSpacing: 8
                    columnSpacing: 8

                    Repeater {
                        model: [
                            { labelKey: "action_shutdown",  icon: "power_settings_new", args: ["systemctl", "poweroff"],  color: Theme.m3_error     },
                            { labelKey: "action_reboot",    icon: "restart_alt",        args: ["systemctl", "reboot"],    color: Theme.m3_tertiary  },
                            { labelKey: "action_suspend",   icon: "bedtime",            args: ["systemctl", "suspend"],   color: Theme.m3_secondary },
                            { labelKey: "action_hibernate", icon: "ac_unit",            args: ["systemctl", "hibernate"], color: Theme.m3_primary   }
                        ]
                        delegate: Rectangle {
                            required property var modelData
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            height: 52
                            radius: pwrMouse.containsPress ? 13 : 26
                            scale: pwrMouse.containsPress ? 0.95 : 1.0

                            color: pwrMouse.containsMouse
                                ? Qt.alpha(modelData.color, 0.2)
                                : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.5)
                            border.color: Qt.alpha(modelData.color, pwrMouse.containsMouse ? 0.45 : 0.28)
                            border.width: 1

                            Behavior on color  { ColorAnimation  { duration: 150 } }
                            Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                            Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                            RowLayout {
                                anchors.centerIn: parent
                                spacing: 10

                                Rectangle {
                                    width: 32; height: 32; radius: 11
                                    color: Qt.alpha(modelData.color, 0.16)
                                    MaterialSymbol {
                                        anchors.centerIn: parent
                                        icon: modelData.icon
                                        size: 18
                                        filled: true
                                        color: modelData.color
                                    }
                                }

                                Text {
                                    text: Translations.t(modelData.labelKey)
                                    font.pixelSize: 13
                                    font.weight: Font.Black
                                    color: Theme.m3_onSurface
                                }
                            }

                            MouseArea {
                                id: pwrMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: Quickshell.execDetached(modelData.args)
                            }
                        }
                    }
                }
            }

            Item { height: 24 }
        }
    }
}