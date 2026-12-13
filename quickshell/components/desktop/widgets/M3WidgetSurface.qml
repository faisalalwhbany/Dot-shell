// M3WidgetSurface.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell.Widgets
import qs.themes 1.0
import qs.services

ClippingRectangle {
    id: root

    default property alias contentData: contentItem.data
    property var backgroundGradient: defaultGradient

    property real shadowBlurAmount: 1.8
    property real shadowYOffset: 8
    property color shadowTint: Qt.rgba(0, 0, 0, 0.15)

    // -1 = استخدم الإعداد العام
    property int  widgetRadius:  -1
    property real widgetOpacity: -1

    readonly property int effectiveRadius:
        widgetRadius >= 0
            ? widgetRadius
            : (SettingsManager.desktopWidgetRadius > 0
               ? SettingsManager.desktopWidgetRadius
               : 28)

    readonly property real effectiveOpacity:
        widgetOpacity >= 0
            ? widgetOpacity
            : (SettingsManager.desktopWidgetOpacity > 0
               ? SettingsManager.desktopWidgetOpacity
               : 0.88)

    width: 390
    height: 240
    radius: effectiveRadius
    color: Qt.alpha(Theme.m3_surfaceContainerHighest, effectiveOpacity)
    border.width: 1
    border.color: Qt.alpha(Theme.m3_outlineVariant, 0.24 * effectiveOpacity)
    antialiasing: true
    clip: true

    layer.enabled: true
    layer.effect: MultiEffect {
        shadowEnabled: true
        shadowBlur: root.shadowBlurAmount
        shadowVerticalOffset: root.shadowYOffset
        shadowColor: Qt.rgba(
            root.shadowTint.r,
            root.shadowTint.g,
            root.shadowTint.b,
            root.shadowTint.a * Math.max(0.35, root.effectiveOpacity)
        )
    }

    Gradient {
        id: defaultGradient
        GradientStop {
            position: 0.0
            color: Qt.alpha(Theme.m3_primary, 0.12 * root.effectiveOpacity)
        }
        GradientStop {
            position: 0.55
            color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.05 * root.effectiveOpacity)
        }
        GradientStop {
            position: 1.0
            color: Qt.alpha(Theme.m3_tertiary, 0.08 * root.effectiveOpacity)
        }
    }

    Rectangle {
        id: backgroundOverlay
        anchors.fill: parent
        radius: root.effectiveRadius
        color: "transparent"
        gradient: (root.backgroundGradient && root.backgroundGradient !== "transparent")
                  ? root.backgroundGradient
                  : null
    }

    Item {
        id: contentItem
        anchors.fill: parent
    }
}