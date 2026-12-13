// components/Settings/DesktopConfig.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import qs.themes 1.0
import qs.services
import qs.modules
import qs.components.desktop

Item {
    id: root
    Layout.fillWidth: true
    Layout.fillHeight: true

    // حساب عدد الويدجتات المفعلة في كل قسم لعرضها في شارات البطاقات
    readonly property int activeClocksCount:
        (SettingsManager.desktopDigitalClockV2Enabled ? 1 : 0) +
        (SettingsManager.desktopSwissClockEnabled ? 1 : 0) +
        (SettingsManager.desktopSwissClockV2Enabled ? 1 : 0) +
        (SettingsManager.desktopClockEnabled ? 1 : 0)

    readonly property int activeWeatherCount:
        (SettingsManager.desktopWeatherEnabled ? 1 : 0) +
        (SettingsManager.desktopWeatherWidgetCompactEnabled ? 1 : 0) +
        (SettingsManager.desktopWeatherV2Enabled ? 1 : 0) +
        (SettingsManager.desktopWeatherV3Enabled ? 1 : 0) +
        (SettingsManager.desktopWeatherV4Enabled ? 1 : 0)

    readonly property int activeCalendarCount:
        (SettingsManager.desktopCalendarEnabled ? 1 : 0) +
        (SettingsManager.desktopHijriCalendarEnabled ? 1 : 0) +
        (SettingsManager.desktopPrayerTimesEnabled ? 1 : 0)

    readonly property int activeSystemCount:
        (SettingsManager.desktopMusicWidgetCircularEnabled ? 1 : 0) +
        (SettingsManager.desktopAppFolderWidgetEnabled ? 1 : 0) +
        (SettingsManager.desktopVinylMusicWidgetEnabled ? 1 : 0) +
        (SettingsManager.desktopMusicEnabled ? 1 : 0) +
        (SettingsManager.desktopSystemMonitorEnabled ? 1 : 0) +
        (SettingsManager.desktopBatteryEnabled ? 1 : 0)

    Component {
        id: appearanceControlsComponent

        ColumnLayout {
            id: ctrlRoot

            property bool enabledState:        true
            property int  globalRadiusValue:   36
            property real globalOpacityValue:  0.88
            property int  currentRadiusValue:  -1
            property real currentOpacityValue: -1
            property var  setRadiusValue:  function(v) {}
            property var  setOpacityValue: function(v) {}
            property color accentColor: Theme.m3_primary

            readonly property bool useGlobalRadius:  currentRadiusValue  < 0
            readonly property bool useGlobalOpacity: currentOpacityValue < 0
            readonly property int  effectiveRadius:
                useGlobalRadius  ? globalRadiusValue  : currentRadiusValue
            readonly property real effectiveOpacity:
                useGlobalOpacity ? globalOpacityValue : currentOpacityValue

            Layout.fillWidth: true
            spacing: 8

            opacity: enabledState ? 1.0 : 0.38
            Behavior on opacity { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }

            // ─── حاوية استدارة الحواف (Corner Radius) ───
            Rectangle {
                Layout.fillWidth: true
                height: 76
                radius: 18
                color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.48)
                border.color: Qt.alpha(Theme.m3_outlineVariant, 0.25)
                border.width: 1

                ColumnLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 12
                    anchors.topMargin: 8
                    anchors.bottomMargin: 6
                    spacing: 4

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        Rectangle {
                            width: 28; height: 28; radius: 9
                            color: Qt.alpha(ctrlRoot.accentColor, 0.14)
                            MaterialSymbol {
                                anchors.centerIn: parent
                                icon: "rounded_corner"
                                size: 16
                                filled: true
                                color: ctrlRoot.accentColor
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0
                            Text {
                                text: Translations.t("desktopwidgetradius")
                                font.pixelSize: 12; font.weight: Font.Bold
                                color: Theme.m3_onSurface
                                elide: Text.ElideRight
                            }
                            Text {
                                text: ctrlRoot.useGlobalRadius
                                      ? Translations.t("desktopwidgetuseglobal")
                                      : Translations.t("desktopwidgetusecustom")
                                font.pixelSize: 10; color: Theme.m3_onSurfaceVariant
                                elide: Text.ElideRight
                            }
                        }

                        Rectangle {
                            height: 22; implicitWidth: rVal.implicitWidth + 12; radius: 11
                            color: Qt.alpha(ctrlRoot.accentColor, 0.15)
                            Text {
                                id: rVal; anchors.centerIn: parent
                                text: ctrlRoot.effectiveRadius + "px"
                                font.pixelSize: 10; font.weight: Font.Black
                                color: ctrlRoot.accentColor
                            }
                        }

                        Rectangle {
                            height: 26; implicitWidth: rMode.implicitWidth + 16
                            radius: rModeMouse.containsPress ? 8 : 13
                            scale: rModeMouse.containsPress ? 0.94 : 1.0
                            color: ctrlRoot.useGlobalRadius
                                   ? Qt.alpha(ctrlRoot.accentColor, 0.18)
                                   : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.9)
                            border.color: ctrlRoot.useGlobalRadius
                                          ? Qt.alpha(ctrlRoot.accentColor, 0.4)
                                          : Qt.alpha(Theme.m3_outlineVariant, 0.35)
                            border.width: 1

                            Behavior on color  { ColorAnimation  { duration: 160 } }
                            Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                            Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                            Text {
                                id: rMode; anchors.centerIn: parent
                                text: ctrlRoot.useGlobalRadius
                                      ? Translations.t("desktopwidgetglobal")
                                      : Translations.t("desktopwidgetcustom")
                                font.pixelSize: 10; font.weight: Font.Bold
                                color: ctrlRoot.useGlobalRadius
                                       ? ctrlRoot.accentColor : Theme.m3_onSurfaceVariant
                            }
                            MouseArea {
                                id: rModeMouse
                                anchors.fill: parent; enabled: ctrlRoot.enabledState
                                cursorShape: Qt.PointingHandCursor
                                onClicked: ctrlRoot.setRadiusValue(
                                    ctrlRoot.useGlobalRadius ? ctrlRoot.globalRadiusValue : -1)
                            }
                        }
                    }

                    StyleSlider {
                        size: "s"; Layout.fillWidth: true; Layout.preferredHeight: 30
                        from: 0; to: 48; stepSize: 1
                        value: ctrlRoot.effectiveRadius
                        enabled: ctrlRoot.enabledState && !ctrlRoot.useGlobalRadius
                        showToolTip: false; scrollEnabled: false
                        onUserMoved:    function(v) { ctrlRoot.setRadiusValue(Math.round(v)) }
                        onUserReleased: function(v) { ctrlRoot.setRadiusValue(Math.round(v)) }
                    }
                }
            }

            // ─── حاوية الشفافية (Opacity) ───
            Rectangle {
                Layout.fillWidth: true
                height: 76
                radius: 18
                color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.48)
                border.color: Qt.alpha(Theme.m3_outlineVariant, 0.25)
                border.width: 1

                ColumnLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 12
                    anchors.topMargin: 8
                    anchors.bottomMargin: 6
                    spacing: 4

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        Rectangle {
                            width: 28; height: 28; radius: 9
                            color: Qt.alpha(ctrlRoot.accentColor, 0.14)
                            MaterialSymbol {
                                anchors.centerIn: parent
                                icon: "opacity"
                                size: 16
                                filled: true
                                color: ctrlRoot.accentColor
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0
                            Text {
                                text: Translations.t("desktopwidgetopacity")
                                font.pixelSize: 12; font.weight: Font.Bold
                                color: Theme.m3_onSurface
                                elide: Text.ElideRight
                            }
                            Text {
                                text: ctrlRoot.useGlobalOpacity
                                      ? Translations.t("desktopwidgetuseglobal")
                                      : Translations.t("desktopwidgetusecustom")
                                font.pixelSize: 10; color: Theme.m3_onSurfaceVariant
                                elide: Text.ElideRight
                            }
                        }

                        Rectangle {
                            height: 22; implicitWidth: oVal.implicitWidth + 12; radius: 11
                            color: Qt.alpha(ctrlRoot.accentColor, 0.15)
                            Text {
                                id: oVal; anchors.centerIn: parent
                                text: Math.round(ctrlRoot.effectiveOpacity * 100) + "%"
                                font.pixelSize: 10; font.weight: Font.Black
                                color: ctrlRoot.accentColor
                            }
                        }

                        Rectangle {
                            height: 26; implicitWidth: oMode.implicitWidth + 16
                            radius: oModeMouse.containsPress ? 8 : 13
                            scale: oModeMouse.containsPress ? 0.94 : 1.0
                            color: ctrlRoot.useGlobalOpacity
                                   ? Qt.alpha(ctrlRoot.accentColor, 0.18)
                                   : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.9)
                            border.color: ctrlRoot.useGlobalOpacity
                                          ? Qt.alpha(ctrlRoot.accentColor, 0.4)
                                          : Qt.alpha(Theme.m3_outlineVariant, 0.35)
                            border.width: 1

                            Behavior on color  { ColorAnimation  { duration: 160 } }
                            Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                            Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                            Text {
                                id: oMode; anchors.centerIn: parent
                                text: ctrlRoot.useGlobalOpacity
                                      ? Translations.t("desktopwidgetglobal")
                                      : Translations.t("desktopwidgetcustom")
                                font.pixelSize: 10; font.weight: Font.Bold
                                color: ctrlRoot.useGlobalOpacity
                                       ? ctrlRoot.accentColor : Theme.m3_onSurfaceVariant
                            }
                            MouseArea {
                                id: oModeMouse
                                anchors.fill: parent; enabled: ctrlRoot.enabledState
                                cursorShape: Qt.PointingHandCursor
                                onClicked: ctrlRoot.setOpacityValue(
                                    ctrlRoot.useGlobalOpacity ? ctrlRoot.globalOpacityValue : -1)
                            }
                        }
                    }

                    StyleSlider {
                        size: "s"; Layout.fillWidth: true; Layout.preferredHeight: 30
                        from: 0.35; to: 1.0; stepSize: 0.01
                        value: ctrlRoot.effectiveOpacity
                        enabled: ctrlRoot.enabledState && !ctrlRoot.useGlobalOpacity
                        showToolTip: false; scrollEnabled: false
                        onUserMoved:    function(v) { ctrlRoot.setOpacityValue(v) }
                        onUserReleased: function(v) { ctrlRoot.setOpacityValue(v) }
                    }
                }
            }
        }
    }

    Flickable {
        id: scrollArea
        anchors.fill: parent
        contentWidth: width
        contentHeight: mainCol.implicitHeight + 12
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

            // ═══════════════════════════════════════════════════════════
            // 1. قسم أيقونات سطح المكتب
            // ═══════════════════════════════════════════════════════════
            DesktopIconsConfig {
                Layout.fillWidth: true
            }

            // ═══════════════════════════════════════════════════════════
            // 2. قسم الساعات
            // ═══════════════════════════════════════════════════════════
            ContentCard {
                cardTitle: Translations.t("desktop_section_clocks")
                cardIcon: "schedule"
                cardBadge: root.activeClocksCount > 0 ? root.activeClocksCount + "/4" : ""
                accentColor: Theme.m3_primary
                collapsible: true
                contentSpacing: 6

                ExpandableCard {
                    Layout.fillWidth: true
                    headerIcon:     "schedule"
                    headerTitle:    Translations.t("desktopcarddigitalclockv2")
                    headerSubtitle: Translations.t("desktop_widget_digital_clock_v2_desc")
                    headerBadge:    SettingsManager.desktopDigitalClockV2Enabled
                                    ? Translations.t("desktop_widget_enabled_short") : ""
                    accentColor:    Theme.m3_primary

                    SwitchOption {
                        title:       Translations.t("desktop_widget_enabled")
                        description: Translations.t("desktop_widget_digital_clock_v2_desc")
                        checked: SettingsManager.desktopDigitalClockV2Enabled
                        onToggled: function(v) { SettingsManager.desktopDigitalClockV2Enabled = v }
                    }
                    Loader {
                        Layout.fillWidth: true
                        sourceComponent: appearanceControlsComponent
                        onLoaded: {
                            item.accentColor         = Theme.m3_primary
                            item.enabledState        = Qt.binding(() => SettingsManager.desktopDigitalClockV2Enabled)
                            item.globalRadiusValue   = Qt.binding(() => SettingsManager.desktopWidgetRadius)
                            item.globalOpacityValue  = Qt.binding(() => SettingsManager.desktopWidgetOpacity)
                            item.currentRadiusValue  = Qt.binding(() => SettingsManager.desktopDigitalClockV2Radius)
                            item.currentOpacityValue = Qt.binding(() => SettingsManager.desktopDigitalClockV2Opacity)
                            item.setRadiusValue  = function(v) { SettingsManager.desktopDigitalClockV2Radius  = v }
                            item.setOpacityValue = function(v) { SettingsManager.desktopDigitalClockV2Opacity = v }
                        }
                    }
                }

                ExpandableCard {
                    Layout.fillWidth: true
                    headerIcon:     "timer"
                    headerTitle:    Translations.t("desktopcardswissclock")
                    headerSubtitle: Translations.t("desktop_widget_swiss_clock_desc")
                    headerBadge:    SettingsManager.desktopSwissClockEnabled
                                    ? Translations.t("desktop_widget_enabled_short") : ""
                    accentColor:    Theme.m3_primary

                    SwitchOption {
                        title:       Translations.t("desktop_widget_enabled")
                        description: Translations.t("desktop_widget_swiss_clock_desc")
                        checked: SettingsManager.desktopSwissClockEnabled
                        onToggled: function(v) { SettingsManager.desktopSwissClockEnabled = v }
                    }
                    Loader {
                        Layout.fillWidth: true
                        sourceComponent: appearanceControlsComponent
                        onLoaded: {
                            item.accentColor         = Theme.m3_primary
                            item.enabledState        = Qt.binding(() => SettingsManager.desktopSwissClockEnabled)
                            item.globalRadiusValue   = Qt.binding(() => SettingsManager.desktopWidgetRadius)
                            item.globalOpacityValue  = Qt.binding(() => SettingsManager.desktopWidgetOpacity)
                            item.currentRadiusValue  = Qt.binding(() => SettingsManager.desktopSwissClockRadius)
                            item.currentOpacityValue = Qt.binding(() => SettingsManager.desktopSwissClockOpacity)
                            item.setRadiusValue  = function(v) { SettingsManager.desktopSwissClockRadius  = v }
                            item.setOpacityValue = function(v) { SettingsManager.desktopSwissClockOpacity = v }
                        }
                    }
                }

                ExpandableCard {
                    Layout.fillWidth: true
                    headerIcon:     "watch_later"
                    headerTitle:    Translations.t("desktopcardswissclockv2")
                    headerSubtitle: Translations.t("desktop_widget_swiss_clock_v2_desc")
                    headerBadge:    SettingsManager.desktopSwissClockV2Enabled
                                    ? Translations.t("desktop_widget_enabled_short") : ""
                    accentColor:    Theme.m3_primary

                    SwitchOption {
                        title:       Translations.t("desktop_widget_enabled")
                        description: Translations.t("desktop_widget_swiss_clock_v2_desc")
                        checked: SettingsManager.desktopSwissClockV2Enabled
                        onToggled: function(v) { SettingsManager.desktopSwissClockV2Enabled = v }
                    }
                    Loader {
                        Layout.fillWidth: true
                        sourceComponent: appearanceControlsComponent
                        onLoaded: {
                            item.accentColor         = Theme.m3_primary
                            item.enabledState        = Qt.binding(() => SettingsManager.desktopSwissClockV2Enabled)
                            item.globalRadiusValue   = Qt.binding(() => SettingsManager.desktopWidgetRadius)
                            item.globalOpacityValue  = Qt.binding(() => SettingsManager.desktopWidgetOpacity)
                            item.currentRadiusValue  = Qt.binding(() => SettingsManager.desktopSwissClockV2Radius)
                            item.currentOpacityValue = Qt.binding(() => SettingsManager.desktopSwissClockV2Opacity)
                            item.setRadiusValue  = function(v) { SettingsManager.desktopSwissClockV2Radius  = v }
                            item.setOpacityValue = function(v) { SettingsManager.desktopSwissClockV2Opacity = v }
                        }
                    }
                }

                ExpandableCard {
                    Layout.fillWidth: true
                    headerIcon:     "access_time"
                    headerTitle:    Translations.t("desktopcardclock")
                    headerSubtitle: Translations.t("desktop_widget_clock_desc")
                    headerBadge:    SettingsManager.desktopClockEnabled
                                    ? Translations.t("desktop_widget_enabled_short") : ""
                    accentColor:    Theme.m3_primary

                    SwitchOption {
                        title:       Translations.t("desktop_widget_enabled")
                        description: Translations.t("desktop_widget_clock_desc")
                        checked: SettingsManager.desktopClockEnabled
                        onToggled: function(v) { SettingsManager.desktopClockEnabled = v }
                    }
                    Loader {
                        Layout.fillWidth: true
                        sourceComponent: appearanceControlsComponent
                        onLoaded: {
                            item.accentColor         = Theme.m3_primary
                            item.enabledState        = Qt.binding(() => SettingsManager.desktopClockEnabled)
                            item.globalRadiusValue   = Qt.binding(() => SettingsManager.desktopWidgetRadius)
                            item.globalOpacityValue  = Qt.binding(() => SettingsManager.desktopWidgetOpacity)
                            item.currentRadiusValue  = Qt.binding(() => SettingsManager.desktopClockRadius)
                            item.currentOpacityValue = Qt.binding(() => SettingsManager.desktopClockOpacity)
                            item.setRadiusValue  = function(v) { SettingsManager.desktopClockRadius  = v }
                            item.setOpacityValue = function(v) { SettingsManager.desktopClockOpacity = v }
                        }
                    }
                }
            }

            // ═══════════════════════════════════════════════════════════
            // 3. قسم الطقس
            // ═══════════════════════════════════════════════════════════
            ContentCard {
                cardTitle: Translations.t("desktop_section_weather")
                cardIcon: "partly_cloudy_day"
                cardBadge: root.activeWeatherCount > 0 ? root.activeWeatherCount + "/5" : ""
                accentColor: Theme.m3_tertiary
                collapsible: true
                contentSpacing: 6

                ExpandableCard {
                    Layout.fillWidth: true
                    headerIcon:     "sunny"
                    headerTitle:    Translations.t("desktopcardweather")
                    headerSubtitle: Translations.t("desktop_widget_weather_desc")
                    headerBadge:    SettingsManager.desktopWeatherEnabled
                                    ? Translations.t("desktop_widget_enabled_short") : ""
                    accentColor:    Theme.m3_tertiary

                    SwitchOption {
                        title:       Translations.t("desktop_widget_enabled")
                        description: Translations.t("desktop_widget_weather_desc")
                        checked: SettingsManager.desktopWeatherEnabled
                        onToggled: function(v) { SettingsManager.desktopWeatherEnabled = v }
                    }
                    Loader {
                        Layout.fillWidth: true
                        sourceComponent: appearanceControlsComponent
                        onLoaded: {
                            item.accentColor         = Theme.m3_tertiary
                            item.enabledState        = Qt.binding(() => SettingsManager.desktopWeatherEnabled)
                            item.globalRadiusValue   = Qt.binding(() => SettingsManager.desktopWidgetRadius)
                            item.globalOpacityValue  = Qt.binding(() => SettingsManager.desktopWidgetOpacity)
                            item.currentRadiusValue  = Qt.binding(() => SettingsManager.desktopWeatherRadius)
                            item.currentOpacityValue = Qt.binding(() => SettingsManager.desktopWeatherOpacity)
                            item.setRadiusValue  = function(v) { SettingsManager.desktopWeatherRadius  = v }
                            item.setOpacityValue = function(v) { SettingsManager.desktopWeatherOpacity = v }
                        }
                    }
                }

                ExpandableCard {
                    Layout.fillWidth: true
                    headerIcon:     "thermostat"
                    headerTitle:    Translations.t("weatherWidgetCompact")
                    headerSubtitle: Translations.t("desktop_widget_weather_desc")
                    headerBadge:    SettingsManager.desktopWeatherWidgetCompactEnabled
                                    ? Translations.t("desktop_widget_enabled_short") : ""
                    accentColor:    Theme.m3_tertiary

                    SwitchOption {
                        title:       Translations.t("desktop_widget_enabled")
                        description: Translations.t("desktop_widget_weather_desc")
                        checked: SettingsManager.desktopWeatherWidgetCompactEnabled
                        onToggled: function(v) { SettingsManager.desktopWeatherWidgetCompactEnabled = v }
                    }
                    Loader {
                        Layout.fillWidth: true
                        sourceComponent: appearanceControlsComponent
                        onLoaded: {
                            item.accentColor         = Theme.m3_tertiary
                            item.enabledState        = Qt.binding(() => SettingsManager.desktopWeatherWidgetCompactEnabled)
                            item.globalRadiusValue   = Qt.binding(() => SettingsManager.desktopWidgetRadius)
                            item.globalOpacityValue  = Qt.binding(() => SettingsManager.desktopWidgetOpacity)
                            item.currentRadiusValue  = Qt.binding(() => SettingsManager.desktopWeatherRadius)
                            item.currentOpacityValue = Qt.binding(() => SettingsManager.desktopWeatherOpacity)
                            item.setRadiusValue  = function(v) { SettingsManager.desktopWeatherRadius  = v }
                            item.setOpacityValue = function(v) { SettingsManager.desktopWeatherOpacity = v }
                        }
                    }
                }

                ExpandableCard {
                    Layout.fillWidth: true
                    headerIcon:     "cloud"
                    headerTitle:    Translations.t("desktopcardweatherv2")
                    headerSubtitle: Translations.t("desktop_widget_weather_v2_desc")
                    headerBadge:    SettingsManager.desktopWeatherV2Enabled
                                    ? Translations.t("desktop_widget_enabled_short") : ""
                    accentColor:    Theme.m3_tertiary

                    SwitchOption {
                        title:       Translations.t("desktop_widget_enabled")
                        description: Translations.t("desktop_widget_weather_v2_desc")
                        checked: SettingsManager.desktopWeatherV2Enabled
                        onToggled: function(v) { SettingsManager.desktopWeatherV2Enabled = v }
                    }
                    Loader {
                        Layout.fillWidth: true
                        sourceComponent: appearanceControlsComponent
                        onLoaded: {
                            item.accentColor         = Theme.m3_tertiary
                            item.enabledState        = Qt.binding(() => SettingsManager.desktopWeatherV2Enabled)
                            item.globalRadiusValue   = Qt.binding(() => SettingsManager.desktopWidgetRadius)
                            item.globalOpacityValue  = Qt.binding(() => SettingsManager.desktopWidgetOpacity)
                            item.currentRadiusValue  = Qt.binding(() => SettingsManager.desktopWeatherV2Radius)
                            item.currentOpacityValue = Qt.binding(() => SettingsManager.desktopWeatherV2Opacity)
                            item.setRadiusValue  = function(v) { SettingsManager.desktopWeatherV2Radius  = v }
                            item.setOpacityValue = function(v) { SettingsManager.desktopWeatherV2Opacity = v }
                        }
                    }
                }

                ExpandableCard {
                    Layout.fillWidth: true
                    headerIcon:     "air"
                    headerTitle:    Translations.t("desktopcardweatherv3")
                    headerSubtitle: Translations.t("desktop_widget_weather_v3_desc")
                    headerBadge:    SettingsManager.desktopWeatherV3Enabled
                                    ? Translations.t("desktop_widget_enabled_short") : ""
                    accentColor:    Theme.m3_tertiary

                    SwitchOption {
                        title:       Translations.t("desktop_widget_enabled")
                        description: Translations.t("desktop_widget_weather_v3_desc")
                        checked: SettingsManager.desktopWeatherV3Enabled
                        onToggled: function(v) { SettingsManager.desktopWeatherV3Enabled = v }
                    }
                    Loader {
                        Layout.fillWidth: true
                        sourceComponent: appearanceControlsComponent
                        onLoaded: {
                            item.accentColor         = Theme.m3_tertiary
                            item.enabledState        = Qt.binding(() => SettingsManager.desktopWeatherV3Enabled)
                            item.globalRadiusValue   = Qt.binding(() => SettingsManager.desktopWidgetRadius)
                            item.globalOpacityValue  = Qt.binding(() => SettingsManager.desktopWidgetOpacity)
                            item.currentRadiusValue  = Qt.binding(() => SettingsManager.desktopWeatherV3Radius)
                            item.currentOpacityValue = Qt.binding(() => SettingsManager.desktopWeatherV3Opacity)
                            item.setRadiusValue  = function(v) { SettingsManager.desktopWeatherV3Radius  = v }
                            item.setOpacityValue = function(v) { SettingsManager.desktopWeatherV3Opacity = v }
                        }
                    }
                }

                ExpandableCard {
                    Layout.fillWidth: true
                    headerIcon:     "water_drop"
                    headerTitle:    Translations.t("desktopcardweatherv4")
                    headerSubtitle: Translations.t("desktop_widget_weather_v4_desc")
                    headerBadge:    SettingsManager.desktopWeatherV4Enabled
                                    ? Translations.t("desktop_widget_enabled_short") : ""
                    accentColor:    Theme.m3_tertiary

                    SwitchOption {
                        title:       Translations.t("desktop_widget_enabled")
                        description: Translations.t("desktop_widget_weather_v4_desc")
                        checked: SettingsManager.desktopWeatherV4Enabled
                        onToggled: function(v) { SettingsManager.desktopWeatherV4Enabled = v }
                    }
                    Loader {
                        Layout.fillWidth: true
                        sourceComponent: appearanceControlsComponent
                        onLoaded: {
                            item.accentColor         = Theme.m3_tertiary
                            item.enabledState        = Qt.binding(() => SettingsManager.desktopWeatherV4Enabled)
                            item.globalRadiusValue   = Qt.binding(() => SettingsManager.desktopWidgetRadius)
                            item.globalOpacityValue  = Qt.binding(() => SettingsManager.desktopWidgetOpacity)
                            item.currentRadiusValue  = Qt.binding(() => SettingsManager.desktopWeatherV4Radius)
                            item.currentOpacityValue = Qt.binding(() => SettingsManager.desktopWeatherV4Opacity)
                            item.setRadiusValue  = function(v) { SettingsManager.desktopWeatherV4Radius  = v }
                            item.setOpacityValue = function(v) { SettingsManager.desktopWeatherV4Opacity = v }
                        }
                    }
                }
            }

            // ═══════════════════════════════════════════════════════════
            // 4. قسم التقويم والصلاة
            // ═══════════════════════════════════════════════════════════
            ContentCard {
                cardTitle: Translations.t("desktop_section_calendar")
                cardIcon: "calendar_month"
                cardBadge: root.activeCalendarCount > 0 ? root.activeCalendarCount + "/3" : ""
                accentColor: Theme.m3_secondary
                collapsible: true
                contentSpacing: 6

                ExpandableCard {
                    Layout.fillWidth: true
                    headerIcon:     "calendar_today"
                    headerTitle:    Translations.t("desktopcardcalendar")
                    headerSubtitle: Translations.t("desktop_widget_calendar_desc")
                    headerBadge:    SettingsManager.desktopCalendarEnabled
                                    ? Translations.t("desktop_widget_enabled_short") : ""
                    accentColor:    Theme.m3_secondary

                    SwitchOption {
                        title:       Translations.t("desktop_widget_enabled")
                        description: Translations.t("desktop_widget_calendar_desc")
                        checked: SettingsManager.desktopCalendarEnabled
                        onToggled: function(v) { SettingsManager.desktopCalendarEnabled = v }
                    }
                    Loader {
                        Layout.fillWidth: true
                        sourceComponent: appearanceControlsComponent
                        onLoaded: {
                            item.accentColor         = Theme.m3_secondary
                            item.enabledState        = Qt.binding(() => SettingsManager.desktopCalendarEnabled)
                            item.globalRadiusValue   = Qt.binding(() => SettingsManager.desktopWidgetRadius)
                            item.globalOpacityValue  = Qt.binding(() => SettingsManager.desktopWidgetOpacity)
                            item.currentRadiusValue  = Qt.binding(() => SettingsManager.desktopCalendarRadius)
                            item.currentOpacityValue = Qt.binding(() => SettingsManager.desktopCalendarOpacity)
                            item.setRadiusValue  = function(v) { SettingsManager.desktopCalendarRadius  = v }
                            item.setOpacityValue = function(v) { SettingsManager.desktopCalendarOpacity = v }
                        }
                    }
                }

                ExpandableCard {
                    Layout.fillWidth: true
                    headerIcon:     "dark_mode"
                    headerTitle:    Translations.t("desktopcardhijricalendar")
                    headerSubtitle: Translations.t("desktop_widget_hijri_calendar_desc")
                    headerBadge:    SettingsManager.desktopHijriCalendarEnabled
                                    ? Translations.t("desktop_widget_enabled_short") : ""
                    accentColor:    Theme.m3_secondary

                    SwitchOption {
                        title:       Translations.t("desktop_widget_enabled")
                        description: Translations.t("desktop_widget_hijri_calendar_desc")
                        checked: SettingsManager.desktopHijriCalendarEnabled
                        onToggled: function(v) { SettingsManager.desktopHijriCalendarEnabled = v }
                    }
                    Loader {
                        Layout.fillWidth: true
                        sourceComponent: appearanceControlsComponent
                        onLoaded: {
                            item.accentColor         = Theme.m3_secondary
                            item.enabledState        = Qt.binding(() => SettingsManager.desktopHijriCalendarEnabled)
                            item.globalRadiusValue   = Qt.binding(() => SettingsManager.desktopWidgetRadius)
                            item.globalOpacityValue  = Qt.binding(() => SettingsManager.desktopWidgetOpacity)
                            item.currentRadiusValue  = Qt.binding(() => SettingsManager.desktopHijriCalendarRadius)
                            item.currentOpacityValue = Qt.binding(() => SettingsManager.desktopHijriCalendarOpacity)
                            item.setRadiusValue  = function(v) { SettingsManager.desktopHijriCalendarRadius  = v }
                            item.setOpacityValue = function(v) { SettingsManager.desktopHijriCalendarOpacity = v }
                        }
                    }
                }

                ExpandableCard {
                    Layout.fillWidth: true
                    headerIcon:     "mosque"
                    headerTitle:    Translations.t("desktopcardprayertimes")
                    headerSubtitle: Translations.t("desktop_widget_prayer_times_desc")
                    headerBadge:    SettingsManager.desktopPrayerTimesEnabled
                                    ? Translations.t("desktop_widget_enabled_short") : ""
                    accentColor:    Theme.m3_secondary

                    SwitchOption {
                        title:       Translations.t("desktop_widget_enabled")
                        description: Translations.t("desktop_widget_prayer_times_desc")
                        checked: SettingsManager.desktopPrayerTimesEnabled
                        onToggled: function(v) { SettingsManager.desktopPrayerTimesEnabled = v }
                    }
                    Loader {
                        Layout.fillWidth: true
                        sourceComponent: appearanceControlsComponent
                        onLoaded: {
                            item.accentColor         = Theme.m3_secondary
                            item.enabledState        = Qt.binding(() => SettingsManager.desktopPrayerTimesEnabled)
                            item.globalRadiusValue   = Qt.binding(() => SettingsManager.desktopWidgetRadius)
                            item.globalOpacityValue  = Qt.binding(() => SettingsManager.desktopWidgetOpacity)
                            item.currentRadiusValue  = Qt.binding(() => SettingsManager.desktopPrayerTimesRadius)
                            item.currentOpacityValue = Qt.binding(() => SettingsManager.desktopPrayerTimesOpacity)
                            item.setRadiusValue  = function(v) { SettingsManager.desktopPrayerTimesRadius  = v }
                            item.setOpacityValue = function(v) { SettingsManager.desktopPrayerTimesOpacity = v }
                        }
                    }
                }
            }

            // ═══════════════════════════════════════════════════════════
            // 5. قسم النظام والموسيقى
            // ═══════════════════════════════════════════════════════════
            ContentCard {
                cardTitle: Translations.t("desktop_section_system")
                cardIcon: "widgets"
                cardBadge: root.activeSystemCount > 0 ? root.activeSystemCount + "/6" : ""
                accentColor: Theme.m3_primary
                collapsible: true
                contentSpacing: 6

                ExpandableCard {
                    Layout.fillWidth: true
                    headerIcon:     "album"
                    headerTitle:    Translations.t("desktopMusicWidgetCircularEnabled")
                    headerSubtitle: Translations.t("desktop_widget_music_desc")
                    headerBadge:    SettingsManager.desktopMusicWidgetCircularEnabled
                                    ? Translations.t("desktop_widget_enabled_short") : ""
                    accentColor:    Theme.m3_primary

                    SwitchOption {
                        title:       Translations.t("desktop_widget_enabled")
                        description: Translations.t("desktop_widget_music_desc")
                        checked: SettingsManager.desktopMusicWidgetCircularEnabled
                        onToggled: function(v) { SettingsManager.desktopMusicWidgetCircularEnabled = v }
                    }
                    Loader {
                        Layout.fillWidth: true
                        sourceComponent: appearanceControlsComponent
                        onLoaded: {
                            item.accentColor         = Theme.m3_primary
                            item.enabledState        = Qt.binding(() => SettingsManager.desktopMusicWidgetCircularEnabled)
                            item.globalRadiusValue   = Qt.binding(() => SettingsManager.desktopWidgetRadius)
                            item.globalOpacityValue  = Qt.binding(() => SettingsManager.desktopWidgetOpacity)
                            item.currentRadiusValue  = Qt.binding(() => SettingsManager.desktopMusicRadius)
                            item.currentOpacityValue = Qt.binding(() => SettingsManager.desktopMusicOpacity)
                            item.setRadiusValue  = function(v) { SettingsManager.desktopMusicRadius  = v }
                            item.setOpacityValue = function(v) { SettingsManager.desktopMusicOpacity = v }
                        }
                    }
                }

                ExpandableCard {
                    Layout.fillWidth: true
                    headerIcon:     "folder_special"
                    headerTitle:    Translations.t("desktopAppFolderWidgetEnabled")
                    headerSubtitle: Translations.t("desktop_AppFolderWidget_desc")
                    headerBadge:    SettingsManager.desktopAppFolderWidgetEnabled
                                    ? Translations.t("desktop_widget_enabled_short") : ""
                    accentColor:    Theme.m3_primary

                    SwitchOption {
                        title:       Translations.t("desktop_AppFolderWidget_Enabled")
                        description: Translations.t("desktop_AppFolderWidget_desc")
                        checked: SettingsManager.desktopAppFolderWidgetEnabled
                        onToggled: function(v) { SettingsManager.desktopAppFolderWidgetEnabled = v }
                    }
                    Loader {
                        Layout.fillWidth: true
                        sourceComponent: appearanceControlsComponent
                        onLoaded: {
                            item.accentColor         = Theme.m3_primary
                            item.enabledState        = Qt.binding(() => SettingsManager.desktopAppFolderWidgetEnabled)
                            item.globalRadiusValue   = Qt.binding(() => SettingsManager.desktopWidgetRadius)
                            item.globalOpacityValue  = Qt.binding(() => SettingsManager.desktopWidgetOpacity)
                            item.currentRadiusValue  = Qt.binding(() => SettingsManager.desktopMusicRadius)
                            item.currentOpacityValue = Qt.binding(() => SettingsManager.desktopMusicOpacity)
                            item.setRadiusValue  = function(v) { SettingsManager.desktopMusicRadius  = v }
                            item.setOpacityValue = function(v) { SettingsManager.desktopMusicOpacity = v }
                        }
                    }
                }

                ExpandableCard {
                    Layout.fillWidth: true
                    headerIcon:     "radio"
                    headerTitle:    Translations.t("desktopVinylMusicWidgetEnabled")
                    headerSubtitle: Translations.t("desktop_widget_music_desc")
                    headerBadge:    SettingsManager.desktopVinylMusicWidgetEnabled
                                    ? Translations.t("desktop_widget_enabled_short") : ""
                    accentColor:    Theme.m3_primary

                    SwitchOption {
                        title:       Translations.t("desktop_widget_enabled")
                        description: Translations.t("desktop_widget_music_desc")
                        checked: SettingsManager.desktopVinylMusicWidgetEnabled
                        onToggled: function(v) { SettingsManager.desktopVinylMusicWidgetEnabled = v }
                    }
                    Loader {
                        Layout.fillWidth: true
                        sourceComponent: appearanceControlsComponent
                        onLoaded: {
                            item.accentColor         = Theme.m3_primary
                            item.enabledState        = Qt.binding(() => SettingsManager.desktopVinylMusicWidgetEnabled)
                            item.globalRadiusValue   = Qt.binding(() => SettingsManager.desktopWidgetRadius)
                            item.globalOpacityValue  = Qt.binding(() => SettingsManager.desktopWidgetOpacity)
                            item.currentRadiusValue  = Qt.binding(() => SettingsManager.desktopMusicRadius)
                            item.currentOpacityValue = Qt.binding(() => SettingsManager.desktopMusicOpacity)
                            item.setRadiusValue  = function(v) { SettingsManager.desktopMusicRadius  = v }
                            item.setOpacityValue = function(v) { SettingsManager.desktopMusicOpacity = v }
                        }
                    }
                }

                ExpandableCard {
                    Layout.fillWidth: true
                    headerIcon:     "music_note"
                    headerTitle:    Translations.t("desktopcardmusic")
                    headerSubtitle: Translations.t("desktop_widget_music_desc")
                    headerBadge:    SettingsManager.desktopMusicEnabled
                                    ? Translations.t("desktop_widget_enabled_short") : ""
                    accentColor:    Theme.m3_primary

                    SwitchOption {
                        title:       Translations.t("desktop_widget_enabled")
                        description: Translations.t("desktop_widget_music_desc")
                        checked: SettingsManager.desktopMusicEnabled
                        onToggled: function(v) { SettingsManager.desktopMusicEnabled = v }
                    }
                    Loader {
                        Layout.fillWidth: true
                        sourceComponent: appearanceControlsComponent
                        onLoaded: {
                            item.accentColor         = Theme.m3_primary
                            item.enabledState        = Qt.binding(() => SettingsManager.desktopMusicEnabled)
                            item.globalRadiusValue   = Qt.binding(() => SettingsManager.desktopWidgetRadius)
                            item.globalOpacityValue  = Qt.binding(() => SettingsManager.desktopWidgetOpacity)
                            item.currentRadiusValue  = Qt.binding(() => SettingsManager.desktopMusicRadius)
                            item.currentOpacityValue = Qt.binding(() => SettingsManager.desktopMusicOpacity)
                            item.setRadiusValue  = function(v) { SettingsManager.desktopMusicRadius  = v }
                            item.setOpacityValue = function(v) { SettingsManager.desktopMusicOpacity = v }
                        }
                    }
                }

                ExpandableCard {
                    Layout.fillWidth: true
                    headerIcon:     "monitoring"
                    headerTitle:    Translations.t("desktopcardsystemmonitor")
                    headerSubtitle: Translations.t("desktop_widget_system_monitor_desc")
                    headerBadge:    SettingsManager.desktopSystemMonitorEnabled
                                    ? Translations.t("desktop_widget_enabled_short") : ""
                    accentColor:    Theme.m3_primary

                    SwitchOption {
                        title:       Translations.t("desktop_widget_enabled")
                        description: Translations.t("desktop_widget_system_monitor_desc")
                        checked: SettingsManager.desktopSystemMonitorEnabled
                        onToggled: function(v) { SettingsManager.desktopSystemMonitorEnabled = v }
                    }
                    Loader {
                        Layout.fillWidth: true
                        sourceComponent: appearanceControlsComponent
                        onLoaded: {
                            item.accentColor         = Theme.m3_primary
                            item.enabledState        = Qt.binding(() => SettingsManager.desktopSystemMonitorEnabled)
                            item.globalRadiusValue   = Qt.binding(() => SettingsManager.desktopWidgetRadius)
                            item.globalOpacityValue  = Qt.binding(() => SettingsManager.desktopWidgetOpacity)
                            item.currentRadiusValue  = Qt.binding(() => SettingsManager.desktopSystemMonitorRadius)
                            item.currentOpacityValue = Qt.binding(() => SettingsManager.desktopSystemMonitorOpacity)
                            item.setRadiusValue  = function(v) { SettingsManager.desktopSystemMonitorRadius  = v }
                            item.setOpacityValue = function(v) { SettingsManager.desktopSystemMonitorOpacity = v }
                        }
                    }
                }

                ExpandableCard {
                    Layout.fillWidth: true
                    headerIcon:     "battery_charging_full"
                    headerTitle:    Translations.t("desktopcardbattery")
                    headerSubtitle: Translations.t("desktop_widget_battery_desc")
                    headerBadge:    SettingsManager.desktopBatteryEnabled
                                    ? Translations.t("desktop_widget_enabled_short") : ""
                    accentColor:    Theme.m3_primary

                    SwitchOption {
                        title:       Translations.t("desktop_widget_enabled")
                        description: Translations.t("desktop_widget_battery_desc")
                        checked: SettingsManager.desktopBatteryEnabled
                        onToggled: function(v) { SettingsManager.desktopBatteryEnabled = v }
                    }
                    Loader {
                        Layout.fillWidth: true
                        sourceComponent: appearanceControlsComponent
                        onLoaded: {
                            item.accentColor         = Theme.m3_primary
                            item.enabledState        = Qt.binding(() => SettingsManager.desktopBatteryEnabled)
                            item.globalRadiusValue   = Qt.binding(() => SettingsManager.desktopWidgetRadius)
                            item.globalOpacityValue  = Qt.binding(() => SettingsManager.desktopWidgetOpacity)
                            item.currentRadiusValue  = Qt.binding(() => SettingsManager.desktopBatteryRadius)
                            item.currentOpacityValue = Qt.binding(() => SettingsManager.desktopBatteryOpacity)
                            item.setRadiusValue  = function(v) { SettingsManager.desktopBatteryRadius  = v }
                            item.setOpacityValue = function(v) { SettingsManager.desktopBatteryOpacity = v }
                        }
                    }
                }
            }

            Item { height: 22 }
        }
    }
}