// MaterialIcon.qml
import QtQuick
import qs.themes 1.0
import qs.services
import qs.Config

Item {
    id: root

    // ─── الخصائص الأساسية ────────────────────────────────────────
    property string name:  ""
    property string size:  "md"          // xs | sm | md | lg | xl
    property int    px:    -1
    property color  color: Theme.m3_onSurface

    property bool scaleWithFont: true

    // ─── Variable Font Axes ───────────────────────────────────────
    property bool filled: false
    readonly property int fill:  filled ? 1 : 0
    property int  weight: filled ? 500 : 400
    readonly property int grade: MaterialColors.isDark ? -25 : 0

    // ─── أنيميشن ─────────────────────────────────────────────────
    property bool animateColor: true
    property bool animateSize:  true

    // ─── جدول الأحجام ────────────────────────────────────────────
    readonly property var _sizeMap: ({
        "xs": 12,
        "sm": 14,
        "md": 16,
        "lg": 20,
        "xl": 24,
    })

    function _opsz(px) {
        if      (px <= 22) return 20
        else if (px <= 32) return 24
        else if (px <= 44) return 40
        else               return 48
    }

    // ─── الحجم المحسوب ────────────────────────────────────────────
    readonly property int _basePx: root.px > 0
        ? root.px
        : (root._sizeMap[root.size] ?? 16)

    readonly property int _scaledPx: root.scaleWithFont
        ? Math.round(root._basePx
            * (SettingsManager.fontSize / SettingsManager.fontSizeReference))
        : root._basePx

    readonly property int _autoOpsz: root._opsz(root._scaledPx)

    implicitWidth:  _scaledPx
    implicitHeight: _scaledPx

    // ─────────────────────────────────────────────────────────────
    FontLoader {
        id: materialSymbols
        source: Qt.resolvedUrl("../assets/fonts/material-design-icons/variablefont/MaterialSymbolsRounded[FILL,GRAD,opsz,wght].ttf")
    }

    Text {
        id: iconText

        anchors.centerIn: parent

        text:                root.name
        color:               root.color
        verticalAlignment:   Text.AlignVCenter
        horizontalAlignment: Text.AlignHCenter
        renderType:          Text.NativeRendering
        antialiasing:        true

        font.family:    materialSymbols.status === FontLoader.Ready
                        ? materialSymbols.name : ""
        font.pixelSize: root._scaledPx
        font.weight:    root.weight

        font.variableAxes: ({
            "FILL": root.fill,
            "GRAD": root.grade,
            "opsz": root._autoOpsz,
            "wght": root.weight
        })

        Behavior on color {
            enabled: root.animateColor && Appearance.anim.enabled
            ColorAnimation {
                duration:    Appearance.anim.durations.expressiveEffects
                easing.type: Easing.BezierSpline
            }
        }

        Behavior on font.pixelSize {
            enabled: root.animateSize && Appearance.anim.enabled
            NumberAnimation {
                duration:           Appearance.anim.durations.expressiveDefaultSpatial
                easing.type:        Easing.BezierSpline
                easing.bezierCurve: Appearance.anim.curves.expressiveDefaultSpatial
            }
        }
    }
}