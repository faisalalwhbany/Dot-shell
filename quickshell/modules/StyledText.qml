// StyledText.qml
import QtQuick
import qs.themes 1.0
import qs.services
import qs.Config

Text {
    id: root

    property string role:               "body"
    property string size:               "md"
    property string emphasis:           "normal"
    property int    customWeight:       -1
    property real   colorOpacity:       1.0
    property bool   animateColor:       true
    property bool   uppercase:          false
    property string fontFamilyOverride: ""

    FontLoader {
        id: robotoFlex
        source: Qt.resolvedUrl("../assets/fonts/roboto/RobotoFlex-Variable.ttf")
    }
    FontLoader {
        id: robotoStatic
        source: Qt.resolvedUrl("../assets/fonts/roboto/Roboto-Regular.ttf")
    }
    FontLoader {
        id: interFont
        source: Qt.resolvedUrl("../assets/fonts/inter/InterVariable.ttf")
    }
    FontLoader {
        id: firaCode
        source: Qt.resolvedUrl("../assets/fonts/nerd-fonts/FiraCodeNerdFont-Regular.ttf")
    }
    FontLoader {
        id: _overrideLoader
        source: {
            if (root.fontFamilyOverride === "firacode")
                return Qt.resolvedUrl("../assets/fonts/nerd-fonts/FiraCodeNerdFont-Regular.ttf")
            if (root.fontFamilyOverride === "inter")
                return Qt.resolvedUrl("../assets/fonts/inter/InterVariable.ttf")
            if (root.fontFamilyOverride === "roboto")
                return Qt.resolvedUrl("../assets/fonts/roboto/RobotoFlex-Variable.ttf")
            return ""
        }
    }

    readonly property real _scaledSize: {
        const base = {
            "sm": Appearance.fontSize.small,
            "md": Appearance.fontSize.normal,
            "lg": Appearance.fontSize.large,
            "xl": Appearance.fontSize.extraLarge,
        }[root.size] ?? Appearance.fontSize.normal
        return Math.round(base * (SettingsManager.fontSize / SettingsManager.fontSizeReference))
    }

    readonly property real _tracking:
        (root.size === "sm" ? 0.5 :
         root.size === "lg" ? 0.0 :
         root.size === "xl" ? -0.016 : 0.018) * root._scaledSize
        + SettingsManager.textLetterSpacing

    readonly property int _computedWeight: {
        if (root.customWeight !== -1)                  return root.customWeight
        if (SettingsManager.fontFamily === "firacode")  return Font.Normal
        const userRoles = ["body", "caption", "label"]
        if (userRoles.includes(root.role)
                && SettingsManager.fontWeight !== -1)
            return SettingsManager.fontWeight
        return root.emphasis === "emphasized" ? Font.DemiBold : Font.Normal
    }

    // ✅ FIX: binding مباشر فقط — بدون onChanged handlers
    property real _animPixelSize: root._scaledSize
    property int  _animWeight:    root._computedWeight

    font.family: {
        if (root.fontFamilyOverride !== ""
                && _overrideLoader.status === FontLoader.Ready)
            return _overrideLoader.font.family
        if (SettingsManager.fontFamily === "firacode"
                && firaCode.status === FontLoader.Ready)
            return firaCode.font.family
        if (SettingsManager.fontFamily === "inter"
                && interFont.status === FontLoader.Ready)
            return interFont.font.family
        return robotoFlex.status === FontLoader.Ready
            ? robotoFlex.font.family
            : robotoStatic.font.family
    }

    font.pixelSize: root._animPixelSize
    font.weight:    root._animWeight

    font.letterSpacing:  root._tracking
    font.capitalization: root.uppercase ? Font.AllUppercase : Font.MixedCase

    font.variableAxes: (robotoFlex.status === FontLoader.Ready
                        && root.fontFamilyOverride === ""
                        && SettingsManager.fontFamily !== "inter"
                        && SettingsManager.fontFamily !== "firacode")
        ? ({ "opsz": Math.max(8, Math.min(144, root._scaledSize)) })
        : ({})

    color: root.colorOpacity < 1.0
        ? Qt.alpha(Theme.m3_onSurface, root.colorOpacity)
        : Theme.m3_onSurface

    renderType:   Text.NativeRendering
    textFormat:   Text.PlainText
    antialiasing: true

    Behavior on _animPixelSize {
        enabled: Appearance.anim.enabled
        NumberAnimation {
            duration:           Appearance.anim.durations.expressiveDefaultSpatial
            easing.type:        Easing.BezierSpline
            easing.bezierCurve: Appearance.anim.curves.expressiveDefaultSpatial
        }
    }

    Behavior on color {
        enabled: root.animateColor
                 && SettingsManager.textAnimateColor
                 && Appearance.anim.enabled
        ColorAnimation {
            duration:    Appearance.anim.durations.expressiveEffects
            easing.type: Easing.BezierSpline
        }
    }

    Behavior on opacity {
        enabled: Appearance.anim.enabled
        NumberAnimation {
            duration:    Appearance.anim.durations.quick
            easing.type: Easing.OutCubic
        }
    }

    Behavior on _animWeight {
        enabled: Appearance.anim.enabled
        NumberAnimation {
            duration:    Appearance.anim.durations.expressiveEffects
            easing.type: Easing.OutCubic
        }
    }
}