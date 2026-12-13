pragma ComponentBehavior: Bound

import QtQuick

DesktopInteractivePanel {
    id: root

    enabled: true
    visibleWhen: true

    showOnAllScreens: false
    screenIndex: 0

    widgetWidth: 530
    widgetHeight: 360
    widgetScale: 1.0

    placement: "top-right"
    marginPreset: "custom"
    topMargin: 500
    rightMargin: 1160

    layerPreset: "bottom"
    aboveWindows: false
    focusable: true
    exclusiveZone: -1

    desktopMode: "static"

    widgetComponent: Component {
        M3ClockWidget {
            anchors.fill: parent
        }
    }
}