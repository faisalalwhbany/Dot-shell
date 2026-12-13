import QtQuick
import QtQuick.Layouts
import qs.themes 1.0
import qs.services

BarPill {
    id: brightnessRoot

    readonly property var activeMonitor: Brightness.monitors.length > 0 ? Brightness.monitors[0] : null
    readonly property int brightnessValue: Math.round((activeMonitor?.brightness ?? 0) * 100)

    isActive:     true
    implicitWidth: 85

    onScrolled: (delta) => {
        if (!activeMonitor) return
        activeMonitor.setBrightness(activeMonitor.brightness + (delta > 0 ? 0.05 : -0.05))
    }

    RowLayout {
        anchors.centerIn: parent
        spacing: 6

        Text {
            text:           brightnessRoot.brightnessValue > 70 ? "󰃠" : brightnessRoot.brightnessValue > 30 ? "󰃟" : "󰃞"
            font.pixelSize: 16
            color:          brightnessRoot.derivedFg
        }

        Text {
            text:           brightnessRoot.brightnessValue + "%"
            font.pixelSize: 12
            font.weight:    Font.Bold
            color:          brightnessRoot.derivedFg
        }
    }
}
