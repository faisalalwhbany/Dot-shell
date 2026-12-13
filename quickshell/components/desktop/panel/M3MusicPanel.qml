// M3MusicPanel.qml
pragma ComponentBehavior: Bound

import QtQuick

DesktopInteractivePanel {
    id: root

    enabled: true
    visibleWhen: true

    showOnAllScreens: false
    screenIndex: 0

    widgetWidth: 520
    widgetHeight: 260
    widgetScale: 1.0

    placement: "bottom-right"
    marginPreset: "custom"
    bottomMargin: 234
    rightMargin: 34

    layerPreset: "bottom"
    aboveWindows: false
    focusable: true
    exclusiveZone: -1

    desktopMode: "static"

    widgetComponent: Component {
        M3MusicWidget {
            anchors.fill: parent
        }
    }
}