// StyledIcon.qml
import QtQuick
import qs.themes 1.0
import qs.services


Text {
    id: root

    property string size:         "md"   // xs | sm | md | lg | xl
    property real   colorOpacity: 1.0

    FontLoader {
        id: nerdFont
        source: Qt.resolvedUrl("../assets/fonts/nerd-fonts/FiraCodeNerdFont-Regular.ttf")
    }

    // ─────────────────────────────────────────
    // الحجم — M3 Expressive icon sizing
    // ─────────────────────────────────────────
    font.pixelSize: {
        const scale = { xs: 12, sm: 14, md: 16, lg: 20, xl: 24 }
        const base  = scale[root.size] ?? 16
        return Math.round(base * (SettingsManager.fontSize / SettingsManager.fontSizeReference))
    }

    font.family: nerdFont.status === FontLoader.Ready
        ? nerdFont.font.family
        : font.family

    // ─────────────────────────────────────────
    // اللون — متسق مع StyledText
    // الافتراضي: m3_onSurface تماماً كـ StyledText
    // ─────────────────────────────────────────
    color: root.colorOpacity < 1.0
        ? Qt.alpha(Theme.m3_onSurface, root.colorOpacity)
        : Theme.m3_onSurface

    renderType:   Text.NativeRendering
    textFormat:   Text.PlainText
    antialiasing: true

    // ─────────────────────────────────────────
    // Animations — متسقة مع StyledText
    // ─────────────────────────────────────────
    Behavior on color {
        enabled: SettingsManager.textAnimateColor && !SettingsManager.reduceMotion
        ColorAnimation { duration: 200; easing.type: Easing.OutCubic }
    }

    Behavior on font.pixelSize {
        enabled: SettingsManager.animations && !SettingsManager.reduceMotion
        NumberAnimation {
            duration:           250
            easing.type:        Easing.BezierSpline
            easing.bezierCurve: [0.34, 1.56, 0.64, 1.0]
        }
    }

    Behavior on opacity {
        enabled: SettingsManager.animations && !SettingsManager.reduceMotion
        NumberAnimation { duration: 150; easing.type: Easing.OutCubic }
    }
}