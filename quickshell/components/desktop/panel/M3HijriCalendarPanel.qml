pragma ComponentBehavior: Bound

import QtQuick

DesktopInteractivePanel {
    id: root

    enabled: true
    visibleWhen: true

    showOnAllScreens: false
    screenIndex: 0

    widgetWidth: 500
    widgetHeight: 380
    widgetScale: 1.0

    placement: "top-right"
    marginPreset: "custom"
    topMargin: 475
    rightMargin: 600

    layerPreset: "bottom"
    aboveWindows: false
    focusable: true
    exclusiveZone: -1

    desktopMode: "static"

    widgetComponent: Component {
        M3HijriCalendarWidget {
            anchors.fill: parent
        }
    }
}