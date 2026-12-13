// M3ClockWeatherPanel.qml
pragma ComponentBehavior: Bound

import QtQuick

DesktopDisplayPanel {
    id: root

    property bool expanded: true

    enabled: true
    visibleWhen: true

    showOnAllScreens: true
    screenIndex: 0

    widgetWidth: 520
    widgetHeight: 350
    widgetScale: 1.0

    placement: "top-right"
    marginPreset: "custom"
    topMargin: 75
    rightMargin: 34

    layerPreset: "bottom"
    aboveWindows: false
    focusable: false
    exclusiveZone: -1

    desktopMode: "static"

    animated: true
    animationDuration: 260

    widgetComponent: Component {
        M3ClockWeatherWidget {
            anchors.fill: parent
            expanded: root.expanded
        }
    }
}