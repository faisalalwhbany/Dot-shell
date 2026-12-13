// WeatherWidgetCompact.qml
// M3 Expressive — Responsive cookie-blob widget
// Emoji: no background container, no animation (static)
pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.themes 1.0
import qs.modules.RoundedPolygon
import qs.modules
//import "../../../modules/RoundedPolygon/material-shapes.js" as MaterialShapes

M3WidgetSurface {
    id: rootSurface

    property real size: 260

    width:  size
    height: size
    color:             "transparent"
    border.width:      0
    backgroundGradient: "transparent"
    radius:            0

    // ── Responsive scale tokens ───────────────────────────────────────
    readonly property real blobSize:        size
    readonly property real contentPad:      size * 0.13
    readonly property real contentWidth:    size - contentPad * 2
    readonly property real emojiFontSize:   size * 0.26       // أكبر بدون حاوية
    readonly property real tempFontSize:    size * 0.20
    readonly property real bodyFontSize:    size * 0.051
    readonly property real labelFontSize:   size * 0.046
    readonly property real tinyFontSize:    size * 0.040
    readonly property real pillHeight:      size * 0.095
    readonly property real pillRadius:      pillHeight / 2
    readonly property real spacing1:        size * 0.008
    readonly property real spacing2:        size * 0.020

    // ── M3 colour tokens ──────────────────────────────────────────────
    readonly property color onBg:        Theme.m3_onSurface
    readonly property color onBgVar:     Theme.m3_onSurfaceVariant
    readonly property color primaryCol:  Theme.m3_primary
    readonly property color priContCol:  Theme.m3_primaryContainer
    readonly property color tertiaryCol: Theme.m3_tertiary
    readonly property color outlineVar:  Theme.m3_outlineVariant

    function deg(v)      { return WeatherService.loading ? "--°" : (String(Math.round(v)) + "°") }
    function safe(v, fb) { return (v === undefined || v === null || v === "") ? fb : String(v) }

    // ── Background blob ───────────────────────────────────────────────
    ShapeCanvas {
        anchors.centerIn: parent
        width:  rootSurface.blobSize
        height: rootSurface.blobSize
        color:  Theme.m3_surfaceContainer
        z: -1
        roundedPolygon: IconShapeRegistry.getPolygon("cookie12Sided") //MaterialShapes.getCookie12Sided()
    }

    ShapeCanvas {
        anchors.centerIn: parent
        width:  rootSurface.blobSize
        height: rootSurface.blobSize
        color: Qt.rgba(
            Theme.m3_primaryContainer.r,
            Theme.m3_primaryContainer.g,
            Theme.m3_primaryContainer.b,
            0.22)
        z: -1
        roundedPolygon: IconShapeRegistry.getPolygon("cookie12Sided") //MaterialShapes.getCookie12Sided()
    }

    // ── Press + entrance ──────────────────────────────────────────────
    property bool _pressed: false

    Item {
        id: contentLayer
        anchors.fill: parent
        opacity: 0
        scale: rootSurface._pressed ? 0.96 : 1.0

        Behavior on scale {
            NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
        }

        Component.onCompleted: enterAnim.start()

        SequentialAnimation {
            id: enterAnim
            ParallelAnimation {
                NumberAnimation {
                    target: contentLayer; property: "scale"
                    from: 0.82; to: 1.0
                    duration: 520
                    easing.type: Easing.OutBack; easing.overshoot: 1.15
                }
                NumberAnimation {
                    target: contentLayer; property: "opacity"
                    from: 0.0; to: 1.0
                    duration: 320; easing.type: Easing.OutCubic
                }
            }
        }

        // ── Content column ────────────────────────────────────────────
        ColumnLayout {
            anchors.centerIn: parent
            width:   rootSurface.contentWidth
            spacing: 0

            // ── 1. Emoji — بدون خلفية، بدون أنيميشن ──────────────────
            Text {
                Layout.alignment:    Qt.AlignHCenter
                Layout.bottomMargin: rootSurface.spacing2
                text:        rootSurface.safe(WeatherService.weatherEmoji, "🌤️")
                font.pixelSize: rootSurface.emojiFontSize
                renderType:  Text.QtRendering
            }

            // ── 2. Temperature ────────────────────────────────────────
            Text {
                Layout.alignment:   Qt.AlignHCenter
                text:               rootSurface.deg(WeatherService.tempNow)
                color:              rootSurface.onBg
                font.pixelSize:     rootSurface.tempFontSize
                font.weight:        Font.Light
                font.letterSpacing: -(rootSurface.size * 0.007)
            }

            Item { Layout.preferredHeight: rootSurface.spacing1 }

            // ── 3. Description ────────────────────────────────────────
            Text {
                Layout.alignment:    Qt.AlignHCenter
                Layout.maximumWidth: rootSurface.contentWidth
                text: WeatherService.loading
                    ? "جاري التحميل..."
                    : rootSurface.safe(WeatherService.weatherText, "--")
                color:          rootSurface.onBgVar
                font.pixelSize: rootSurface.bodyFontSize
                font.weight:    Font.Medium
                elide:          Text.ElideRight
                wrapMode:       Text.NoWrap
            }

            Item { Layout.preferredHeight: rootSurface.spacing2 }

            // ── 4. High · Low pills ───────────────────────────────────
            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                spacing: rootSurface.spacing2

                Rectangle {
                    height: rootSurface.pillHeight
                    width:  hiLbl.implicitWidth + rootSurface.size * 0.055
                    radius: rootSurface.pillRadius
                    color:  Qt.rgba(rootSurface.tertiaryCol.r, rootSurface.tertiaryCol.g, rootSurface.tertiaryCol.b, 0.18)
                    Text {
                        id: hiLbl
                        anchors.centerIn: parent
                        text:  "▲ " + rootSurface.deg(WeatherService.tempHigh)
                        color: rootSurface.tertiaryCol
                        font.pixelSize: rootSurface.labelFontSize
                        font.weight:    Font.DemiBold
                    }
                }

                Text {
                    text: "·"; color: rootSurface.outlineVar
                    font.pixelSize: rootSurface.labelFontSize
                }

                Rectangle {
                    height: rootSurface.pillHeight
                    width:  loLbl.implicitWidth + rootSurface.size * 0.055
                    radius: rootSurface.pillRadius
                    color:  Qt.rgba(rootSurface.outlineVar.r, rootSurface.outlineVar.g, rootSurface.outlineVar.b, 0.20)
                    Text {
                        id: loLbl
                        anchors.centerIn: parent
                        text:  "▼ " + rootSurface.deg(WeatherService.tempLow)
                        color: rootSurface.onBgVar
                        font.pixelSize: rootSurface.labelFontSize
                        font.weight:    Font.Medium
                    }
                }
            }

            Item { Layout.preferredHeight: rootSurface.spacing2 }

            // ── 5. City + feels-like ──────────────────────────────────
            ColumnLayout {
                Layout.alignment: Qt.AlignHCenter
                spacing: rootSurface.spacing1

                Text {
                    Layout.alignment:    Qt.AlignHCenter
                    Layout.maximumWidth: rootSurface.contentWidth
                    text: WeatherService.loading
                        ? "..."
                        : rootSurface.safe(WeatherService.resolvedCityName, "--")
                    color:              rootSurface.primaryCol
                    font.pixelSize:     rootSurface.labelFontSize
                    font.weight:        Font.DemiBold
                    font.letterSpacing: 0.3
                    elide:    Text.ElideRight
                    wrapMode: Text.NoWrap
                }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text:    "المحسوسة " + rootSurface.deg(WeatherService.feelsLike)
                    color:   rootSurface.onBgVar
                    font.pixelSize: rootSurface.tinyFontSize
                    opacity: 0.80
                }
            }
        }

        // ── Shimmer ───────────────────────────────────────────────────
        Item {
            anchors.fill: parent
            visible: WeatherService.loading
            clip: true

            Rectangle {
                id: shimmerBar
                width:  parent.width
                height: parent.height * 0.45
                gradient: Gradient {
                    orientation: Gradient.Vertical
                    GradientStop { position: 0.0; color: "transparent" }
                    GradientStop { position: 0.5; color: Qt.rgba(rootSurface.onBg.r, rootSurface.onBg.g, rootSurface.onBg.b, 0.07) }
                    GradientStop { position: 1.0; color: "transparent" }
                }
                SequentialAnimation on y {
                    running: WeatherService.loading; loops: Animation.Infinite
                    NumberAnimation { from: -shimmerBar.height; to: parent.height; duration: 1400; easing.type: Easing.InOutSine }
                    PauseAnimation  { duration: 250 }
                }
            }
        }
    }

    /*MouseArea {
        anchors.fill: parent
        cursorShape:  Qt.PointingHandCursor
        onPressed:    rootSurface._pressed = true
        onReleased:   rootSurface._pressed = false
        onCanceled:   rootSurface._pressed = false
    }*/
}