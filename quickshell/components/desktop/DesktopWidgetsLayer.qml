// DesktopWidgetsLayer.qml — تحسين الإقلاع بدون أي ملفات إضافية
// ✅ إضافة: دعم عرض الويدجت على الشاشة الرئيسية فقط أو على جميع الشاشات
//    عبر isPrimaryHost + SettingsManager.desktopWidgetsOnAllScreens
//    بنفس مبدأ isPrimaryHost المستخدَم أصلاً في DesktopIconsLayer.qml

import QtQuick
import QtQml
import qs.services
import qs.modules
import qs.themes
import qs.components.desktop
import qs.components.desktop.widgets
import qs.components.desktop.widgets.AppFolder

Item {
    id: root

    required property var hostPanel
    required property var editState

    // ✅ جديد — تُمرَّر من نافذة سطح المكتب المضيفة (Variants لكل شاشة)
    // القيمة الافتراضية true للحفاظ على السلوك القديم عند عدم تمريرها صراحةً
    property bool isPrimaryHost: true

    // ✅ جديد — الشرط النهائي لعرض الويدجت على هذه الشاشة تحديداً
    readonly property bool _shouldShowOnThisScreen:
        root.isPrimaryHost || SettingsManager.desktopWidgetsOnAllScreens

    anchors.fill: parent

    // ── نموذج موحّد: مسار الملف الأصلي + مفاتيح الشعاع/الشفافية (إن وُجدت) ──
    readonly property var widgetsModel: [
        { key: "battery", enabledKey: "desktopBatteryEnabled", file: "widgets/M3BatteryWidget.qml" },
        { key: "clock", enabledKey: "desktopClockEnabled", file: "widgets/M3ClockWidget.qml",
          radiusKey: "desktopClockRadius", opacityKey: "desktopClockOpacity" },
        { key: "weather", enabledKey: "desktopWeatherEnabled", file: "widgets/M3ClockWeatherWidget.qml" },
        { key: "calendar", enabledKey: "desktopCalendarEnabled", file: "widgets/M3CalendarWidget.qml",
          radiusKey: "desktopCalendarRadius", opacityKey: "desktopCalendarOpacity" },
        { key: "hijriCalendar", enabledKey: "desktopHijriCalendarEnabled", file: "widgets/M3HijriCalendarWidget.qml",
          radiusKey: "desktopHijriCalendarRadius", opacityKey: "desktopHijriCalendarOpacity" },
        { key: "music", enabledKey: "desktopMusicEnabled", file: "widgets/M3MusicWidget.qml",
          radiusKey: "desktopMusicRadius", opacityKey: "desktopMusicOpacity" },
        { key: "prayerTimes", enabledKey: "desktopPrayerTimesEnabled", file: "widgets/M3PrayerTimesWidget.qml",
          radiusKey: "desktopPrayerTimesRadius", opacityKey: "desktopPrayerTimesOpacity" },
        { key: "systemMonitor", enabledKey: "desktopSystemMonitorEnabled", file: "widgets/M3SystemMonitorWidget.qml",
          radiusKey: "desktopSystemMonitorRadius", opacityKey: "desktopSystemMonitorOpacity" },
        { key: "digitalClock_V2", enabledKey: "desktopDigitalClockV2Enabled", file: "widgets/Clock/DigitalClock_V2.qml",
          radiusKey: "desktopDigitalClockV2Radius", opacityKey: "desktopDigitalClockV2Opacity" },
        { key: "swissAnalogClock", enabledKey: "desktopSwissClockEnabled", file: "widgets/Clock/SwissAnalogClock.qml",
          radiusKey: "desktopSwissClockRadius", opacityKey: "desktopSwissClockOpacity" },
        { key: "swissAnalogClock_V2", enabledKey: "desktopSwissClockV2Enabled", file: "widgets/Clock/SwissAnalogClock_V2.qml",
          radiusKey: "desktopSwissClockV2Radius", opacityKey: "desktopSwissClockV2Opacity" },
        { key: "weatherWidget_V2", enabledKey: "desktopWeatherV2Enabled", minW: 350, minH: 438, file: "widgets/WeatherWidget_V2.qml",
          radiusKey: "desktopWeatherV2Radius", opacityKey: "desktopWeatherV2Opacity" },
        { key: "weatherWidget_V3", enabledKey: "desktopWeatherV3Enabled", minW: 441, minH: 358, file: "widgets/WeatherWidget_V3.qml",
          radiusKey: "desktopWeatherV3Radius", opacityKey: "desktopWeatherV3Opacity" },
        { key: "weatherWidget_V4", enabledKey: "desktopWeatherV4Enabled", file: "widgets/WeatherWidget_V4.qml",
          radiusKey: "desktopWeatherV4Radius", opacityKey: "desktopWeatherV4Opacity" },
        { key: "musicWidgetCircular", enabledKey: "desktopMusicWidgetCircularEnabled", file: "widgets/M3MusicWidgetCircular.qml" },
        { key: "vinylMusicWidget", enabledKey: "desktopVinylMusicWidgetEnabled", file: "widgets/VinylMusicWidget.qml" },
        { key: "weatherWidgetCompact", enabledKey: "desktopWeatherWidgetCompactEnabled", file: "widgets/WeatherWidgetCompact.qml" },
        { key: "appFolderWidget", enabledKey: "desktopAppFolderWidgetEnabled", file: "widgets/AppFolder/M3AppFolderWidget.qml" }
    ]

        Instantiator {
        model: root.widgetsModel

        delegate: DraggableSurface {
            id: surface
            required property var modelData

            parent: root.hostPanel.contentItem

            active: SettingsManager[modelData.enabledKey] && root._shouldShowOnThisScreen

            editState: root.editState
            widgetKey: modelData.key
            minWidth: modelData.minW ?? 0
            minHeight: modelData.minH ?? 0

            contentSource: Qt.resolvedUrl(modelData.file)

            onLoadedItemChanged: {
                if (!loadedItem) return

                if (modelData.radiusKey && ("widgetRadius" in loadedItem)) {
                    loadedItem.widgetRadius = Qt.binding(function () {
                        return SettingsManager[modelData.radiusKey]
                    })
                }

                if (modelData.opacityKey && ("widgetOpacity" in loadedItem)) {
                    loadedItem.widgetOpacity = Qt.binding(function () {
                        return SettingsManager[modelData.opacityKey]
                    })
                }
            }
        }
    }
}