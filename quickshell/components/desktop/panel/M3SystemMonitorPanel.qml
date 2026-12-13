pragma ComponentBehavior: Bound

import QtQuick

DesktopInteractivePanel {
    id: root

    enabled: true
    visibleWhen: true

    showOnAllScreens: false
    screenIndex: 0

    widgetWidth: 500
    widgetHeight: 200
    widgetScale: 1.0

    placement: "bottom-right"
    marginPreset: "custom"
    bottomMargin: 150
    rightMargin: 600

    layerPreset: "bottom"
    aboveWindows: false
    focusable: true
    exclusiveZone: -1

    desktopMode: "static"

    widgetComponent: Component {
        M3SystemMonitorWidget {
            anchors.fill: parent
        }
    }
}