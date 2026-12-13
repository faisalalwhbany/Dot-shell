// Appearance.qml
pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.services


Singleton {
    id: root

    readonly property Rounding  rounding:  Rounding  {}
    readonly property Spacing   spacing:   Spacing   {}
    readonly property FontSize  fontSize:  FontSize  {}
    readonly property Anim      anim:      Anim      {}
    readonly property Shape     shape:     Shape     {}
    readonly property Motion    motion:    Motion    {}
    readonly property Elevation elevation: Elevation {}

    // خصائص Animations.qml المدمجة مباشرةً على root
    readonly property bool blurEnabled:  SettingsManager.blur
    readonly property real blurStrength: SettingsManager.blurStrength

    readonly property int instant: 0
    readonly property int fast:    anim.enabled ? 120  : 0
    readonly property int normal:  anim.enabled ? 200  : 0
    readonly property int slow:    anim.enabled ? 320  : 0
    readonly property int page:    anim.enabled ? 280  : 0
    readonly property int spring:  anim.enabled ? 400  : 0

    readonly property int easingStandard:   Easing.OutCubic
    readonly property int easingEmphasized: Easing.OutQuint
    readonly property int easingDecelerate: Easing.OutQuart
    readonly property int easingAccelerate: Easing.InQuart
    readonly property int easingSpring:     Easing.OutBack
    readonly property int easingBounce:     Easing.OutBounce

    readonly property real pressScale:  anim.enabled ? 0.96 : 1.0
    readonly property real hoverScale:  anim.enabled ? 1.02 : 1.0
    readonly property real activeScale: anim.enabled ? 0.94 : 1.0

    FontLoader {
        id: ios_bold
        source: Qt.resolvedUrl("../assets/fonts/ios/Primary_Bold.otf")
    }
    FontLoader {
        id: ios15
        source: Qt.resolvedUrl("../assets/fonts/ios/IphoneAr.ttf")
    }
    readonly property string fontchang: ios_bold.font.family
    readonly property string font_Ios15: ios15.font.family


    // ══════════════════════════════════════════════════════════════
    // Scale Factor
    // ══════════════════════════════════════════════════════════════
    readonly property real scaleFactor:
        SettingsManager.fontSize / SettingsManager.fontSizeReference

    function scaled(px) {
        return Math.round(px * root.scaleFactor)
    }


    // ══════════════════════════════════════════════════════════════
    // Rounding
    // ══════════════════════════════════════════════════════════════
    component Rounding: QtObject {
        readonly property int none:           0
        readonly property int extraSmall:     4
        readonly property int small:          8
        readonly property int medium:         12
        readonly property int normal:         12
        readonly property int large:          16
        readonly property int largeIncreased: 20
        readonly property int extraLarge:     28
        readonly property int huge:           24
        readonly property int full:           1000
    }


    // ══════════════════════════════════════════════════════════════
    // Shape
    // ══════════════════════════════════════════════════════════════
    component Shape: QtObject {
        readonly property int iconButtonIdle:    16
        readonly property int iconButtonHover:   28
        readonly property int iconButtonPressed: 12
        readonly property int iconButtonActive:  1000

        readonly property int pillIdle:    16
        readonly property int pillHover:   28
        readonly property int pillPressed: 12
        readonly property int pillActive:  28

        readonly property int buttonIdle:    16
        readonly property int buttonHover:   20
        readonly property int buttonPressed: 28
        readonly property int buttonActive:  28

        readonly property int cardIdle:    12
        readonly property int cardHover:   16
        readonly property int cardPressed: 8
        readonly property int cardActive:  16
    }


    // ══════════════════════════════════════════════════════════════
    // Spacing
    // ══════════════════════════════════════════════════════════════
    component Spacing: QtObject {
        readonly property int small:      4
        readonly property int normal:     8
        readonly property int large:      12
        readonly property int extraLarge: 16
        readonly property int huge:       24
    }


    // ══════════════════════════════════════════════════════════════
    // FontSize
    // ══════════════════════════════════════════════════════════════
    component FontSize: QtObject {
        readonly property int small:      12
        readonly property int normal:     14
        readonly property int large:      16
        readonly property int extraLarge: 20
        readonly property int huge:       24
    }


    // ══════════════════════════════════════════════════════════════
    // Anim — Curves + Durations + enabled (يشمل powerSaveMode من Animations.qml)
    // ══════════════════════════════════════════════════════════════
    component AnimCurves: QtObject {
        readonly property list<real> standard:             [0.2, 0, 0, 1, 1, 1]
        readonly property list<real> standardAccel:        [0.3, 0, 1, 1, 1, 1]
        readonly property list<real> standardDecel:        [0, 0, 0, 1, 1, 1]
        readonly property list<real> emphasized:           [0.05, 0, 2/15, 0.06, 1/6, 0.4, 5/24, 0.82, 0.25, 1, 1, 1]
        readonly property list<real> emphasizedAccel:      [0.3, 0, 0.8, 0.15, 1, 1]
        readonly property list<real> emphasizedDecel:      [0.05, 0.7, 0.1, 1, 1, 1]
        readonly property list<real> expressiveFastSpatial:    [0.42, 1.67, 0.21, 0.9,  1, 1]
        readonly property list<real> expressiveDefaultSpatial: [0.38, 1.21, 0.22, 1.0,  1, 1]
        readonly property list<real> expressiveEffects:        [0.34, 0.8,  0.34, 1.0,  1, 1]
    }

    component AnimDurations: QtObject {
        readonly property int quick:      150
        readonly property int normal:     300
        readonly property int slow:       500
        readonly property int extraSlow:  1000
        readonly property int expressiveFastSpatial:    350
        readonly property int expressiveDefaultSpatial: 500
        readonly property int expressiveEffects:        200
    }

    component Anim: QtObject {
        readonly property AnimCurves    curves:    AnimCurves    {}
        readonly property AnimDurations durations: AnimDurations {}
        // دمج شرط powerSaveMode من Animations.qml
        readonly property bool enabled:
            SettingsManager.animations &&
            !SettingsManager.reduceMotion &&
            !SettingsManager.powerSaveMode
    }


    // ══════════════════════════════════════════════════════════════
    // Motion Tokens
    // ══════════════════════════════════════════════════════════════
    component MotionToken: QtObject {
        property int        duration: 300
        property list<real> curve:    [0.2, 0, 0, 1, 1, 1]
    }

    component Motion: QtObject {
        readonly property bool enabled:
            SettingsManager.animations &&
            !SettingsManager.reduceMotion &&
            !SettingsManager.powerSaveMode

        readonly property MotionToken fastSpatial: MotionToken {
            duration: 350
            curve:    [0.42, 1.67, 0.21, 0.9, 1, 1]
        }
        readonly property MotionToken defaultSpatial: MotionToken {
            duration: 500
            curve:    [0.38, 1.21, 0.22, 1.0, 1, 1]
        }
        readonly property MotionToken slowSpatial: MotionToken {
            duration: 700
            curve:    [0.0,  1.2,  0.2,  1.0, 1, 1]
        }
        readonly property MotionToken fastEffect: MotionToken {
            duration: 150
            curve:    [0.34, 0.8, 0.34, 1.0, 1, 1]
        }
        readonly property MotionToken defaultEffect: MotionToken {
            duration: 220
            curve:    [0.34, 0.8, 0.34, 1.0, 1, 1]
        }
        readonly property MotionToken slowEffect: MotionToken {
            duration: 350
            curve:    [0.34, 0.8, 0.34, 1.0, 1, 1]
        }
    }


    // ══════════════════════════════════════════════════════════════
    // Behaviors الجاهزة
    // ══════════════════════════════════════════════════════════════

    component ColorFast: ColorAnimation {
        duration: Appearance.motion.fastEffect.duration
    }
    component ColorDefault: ColorAnimation {
        duration: Appearance.motion.defaultEffect.duration
    }
    component ColorSlow: ColorAnimation {
        duration: Appearance.motion.slowEffect.duration
    }

    component NumberFast: NumberAnimation {
        duration: Appearance.motion.fastEffect.duration
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Appearance.motion.fastEffect.curve
    }
    component NumberDefault: NumberAnimation {
        duration: Appearance.motion.defaultEffect.duration
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Appearance.motion.defaultEffect.curve
    }
    component NumberSpatialFast: NumberAnimation {
        duration: Appearance.motion.fastSpatial.duration
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Appearance.motion.fastSpatial.curve
    }
    component NumberSpatialDefault: NumberAnimation {
        duration: Appearance.motion.defaultSpatial.duration
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Appearance.motion.defaultSpatial.curve
    }
    component NumberSpatialSlow: NumberAnimation {
        duration: Appearance.motion.slowSpatial.duration
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Appearance.motion.slowSpatial.curve
    }


    // ══════════════════════════════════════════════════════════════
    // Elevation
    // ══════════════════════════════════════════════════════════════
    component Elevation: QtObject {
        readonly property real level0: 0.0
        readonly property real level1: 0.05
        readonly property real level2: 0.08
        readonly property real level3: 0.11
        readonly property real level4: 0.12
        readonly property real level5: 0.14
    }
}