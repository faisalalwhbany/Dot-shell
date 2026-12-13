// M3PrayerTimesPanel.qml
pragma ComponentBehavior: Bound

import QtQuick
import qs.services

DesktopDisplayPanel {
    id: root

    property string cityName: "Rabigh"
    property double latitude: 22.79946
    property double longitude: 39.03325

    property int method: 4
    property string timezone: "Asia/Riyadh"
    property string tune: ""
    property int refreshMinutes: 30

    enabled: true
    visibleWhen: true

    showOnAllScreens: true
    screenIndex: 0

    widgetWidth: 520
    widgetHeight: 310
    widgetScale: 1.0

    placement: "top-right"
    marginPreset: "custom"
    topMargin: 445
    rightMargin: 34

    layerPreset: "bottom"
    aboveWindows: false
    focusable: false
    exclusiveZone: -1

    desktopMode: "static"

    animated: true
    animationDuration: 260

    Component.onCompleted: {
        PrayerTimesService.cityName = root.cityName
        PrayerTimesService.latitude = root.latitude
        PrayerTimesService.longitude = root.longitude
        PrayerTimesService.method = root.method
        PrayerTimesService.timezone = root.timezone
        PrayerTimesService.tune = root.tune
        PrayerTimesService.refreshMinutes = root.refreshMinutes
        PrayerTimesService.refresh()
    }

    widgetComponent: Component {
        M3PrayerTimesWidget {
            anchors.fill: parent
            prayerService: PrayerTimesService
        }
    }
}