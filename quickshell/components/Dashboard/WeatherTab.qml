// WeatherTab.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import QtQuick.Controls
import qs.themes 1.0
import qs.services


Item {
    id: weatherRoot
    anchors.fill: parent

    property int activeTab: 0

    readonly property var stateMap: ({
        "clear":  { icon: "󰖙", color: Theme.m3_tertiary           },
        "cloudy": { icon: "󰖐", color: Theme.m3_onSurfaceVariant    },
        "rainy":  { icon: "󰖗", color: Theme.m3_secondary           },
        "snowy":  { icon: "󰼶", color: Theme.m3_onTertiaryContainer },
        "stormy": { icon: "󰖓", color: Theme.m3_error               },
        "other":  { icon: "󰖕", color: Theme.m3_primary             }
    })

    function iconFor(state)  { return stateMap[state]?.icon  ?? "󰖕" }
    function colorFor(state) { return stateMap[state]?.color ?? Theme.m3_primary }

    // ✅ بيانات وهمية تُعرض فوراً قبل وصول البيانات الحقيقية
    readonly property var placeholderDays: [
        { day: "السبت",   state: "other", maxTemp: "--", minTemp: "--" },
        { day: "الأحد",   state: "other", maxTemp: "--", minTemp: "--" },
        { day: "الإثنين", state: "other", maxTemp: "--", minTemp: "--" },
        { day: "الثلاثاء",state: "other", maxTemp: "--", minTemp: "--" },
        { day: "الأربعاء",state: "other", maxTemp: "--", minTemp: "--" },
        { day: "الخميس",  state: "other", maxTemp: "--", minTemp: "--" },
        { day: "الجمعة",  state: "other", maxTemp: "--", minTemp: "--" },
    ]

    // ✅ يستخدم البيانات الحقيقية إذا وُجدت، وإلا الوهمية
    readonly property var displayDays: WeatherService.forecastDays.length > 0
        ? WeatherService.forecastDays
        : placeholderDays

    readonly property bool isLoading: WeatherService.forecastDays.length === 0

    ScrollView {
        id: scroll
        anchors.fill: parent
        clip: true
        ScrollBar.vertical.policy: ScrollBar.AsNeeded

        ColumnLayout {
            id:      rootCol
            width:   scroll.width
            spacing: 0

            // ==================== Hero Card ====================
            Item {
                Layout.fillWidth:   true
                Layout.leftMargin:  16; Layout.rightMargin: 16
                Layout.topMargin:   16
                height: 160

                Rectangle {
                    anchors.fill: parent
                    radius: 36
                    color: "transparent"

                    layer.enabled: true
                    layer.effect: MultiEffect {
                        shadowEnabled:          true
                        shadowColor:            Qt.rgba(0, 0, 0, 0.20)
                        shadowBlur:             0.9
                        shadowVerticalOffset:   6
                        shadowHorizontalOffset: 0
                    }
                }

                Rectangle {
                    anchors.fill: parent
                    radius: 36
                    clip:   false

                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop {
                            position: 0.0; color: Theme.m3_primaryContainer
                            Behavior on color { ColorAnimation { duration: 800; easing.type: Easing.InOutCubic } }
                        }
                        GradientStop {
                            position: 1.0; color: Qt.darker(Theme.m3_primaryContainer, 1.4)
                            Behavior on color { ColorAnimation { duration: 800; easing.type: Easing.InOutCubic } }
                        }
                    }

                    Rectangle {
                        anchors.fill: parent; radius: parent.radius
                        gradient: Gradient {
                            GradientStop { position: 0.0; color: Qt.rgba(1,1,1,0.08) }
                            GradientStop { position: 1.0; color: Qt.rgba(0,0,0,0.15) }
                        }
                    }

                    Rectangle {
                        anchors.fill: parent; anchors.margins: 1
                        radius: parent.radius - 1; color: "transparent"
                        border.color: Qt.alpha("#ffffff", 0.15); border.width: 1
                    }

                    RowLayout {
                        anchors {
                            fill: parent
                            leftMargin: 28; rightMargin: 20
                            topMargin: 20;  bottomMargin: 16
                        }
                        spacing: 0

                        ColumnLayout {
                            Layout.fillWidth: true; spacing: 2

                            RowLayout {
                                spacing: 6
                                Text { text: "󰍍"; font.pixelSize: 14; color: Qt.alpha(Theme.m3_onPrimaryContainer, 0.75) }
                                Text {
                                    text: WeatherService.city
                                    font.pixelSize: 14; font.weight: Font.Bold
                                    color: Qt.alpha(Theme.m3_onPrimaryContainer, 0.90)
                                }
                            }

                            Text {
                                text: WeatherService.tempNow !== "" ? WeatherService.tempNow + "°" : "--°"
                                font.pixelSize: 72; font.weight: Font.Black
                                color: Theme.m3_onPrimaryContainer; lineHeight: 0.9
                                Behavior on text {
                                    SequentialAnimation {
                                        NumberAnimation { target: parent; property: "opacity"; to: 0;   duration: 120 }
                                        PropertyAction  { }
                                        NumberAnimation { target: parent; property: "opacity"; to: 1.0; duration: 200 }
                                    }
                                }
                            }

                            Text {
                                text: WeatherService.desc !== "" ? WeatherService.desc : "جاري التحميل..."
                                font.pixelSize: 16; font.weight: Font.Medium
                                color: Qt.alpha(Theme.m3_onPrimaryContainer, 0.90)
                            }
                        }

                        Item {
                            Layout.preferredWidth: 110; Layout.fillHeight: true

                            Text {
                                id: heroIcon
                                anchors.centerIn: parent
                                text: weatherRoot.iconFor(WeatherService.weatherState)
                                font.pixelSize: 90
                                color: Theme.m3_onPrimaryContainer; opacity: 0.95

                                Behavior on text {
                                    SequentialAnimation {
                                        NumberAnimation { target: heroIcon; property: "opacity"; to: 0;    duration: 160 }
                                        NumberAnimation { target: heroIcon; property: "scale";   to: 0.70; duration: 120 }
                                        PropertyAction  { }
                                        ParallelAnimation {
                                            NumberAnimation { target: heroIcon; property: "opacity"; to: 0.95; duration: 280 }
                                            NumberAnimation {
                                                target: heroIcon; property: "scale"; to: 1.0
                                                duration: 360; easing.type: Easing.OutBack; easing.overshoot: 0.5
                                            }
                                        }
                                    }
                                }

                                SequentialAnimation on y {
                                    running: true; loops: Animation.Infinite
                                    NumberAnimation { to: -8; duration: 2000; easing.type: Easing.InOutSine }
                                    NumberAnimation { to:  8; duration: 2000; easing.type: Easing.InOutSine }
                                }
                            }
                        }
                    }

                    Text {
                        anchors.right: parent.right; anchors.bottom: parent.bottom
                        anchors.rightMargin: 16;     anchors.bottomMargin: 12
                        text: "󰔟 " + Qt.formatTime(new Date(), "hh:mm")
                        font.pixelSize: 11; font.weight: Font.Medium
                        color: Qt.alpha(Theme.m3_onPrimaryContainer, 0.45)
                    }
                }
            }

            // ==================== بطاقات التفاصيل ====================
            RowLayout {
                Layout.fillWidth:   true
                Layout.leftMargin:  16; Layout.rightMargin: 16
                Layout.topMargin:   16
                spacing: 12

                Repeater {
                    model: [
                        { icon: "󰖝", label: "الرطوبة", value: WeatherService.humidity !== "" ? WeatherService.humidity + "%" : "--",
                          bg: Theme.m3_secondaryContainer, fg: Theme.m3_onSecondaryContainer, ic: Theme.m3_secondary },
                        { icon: "󰩙", label: "الرياح",  value: WeatherService.wind !== "" ? WeatherService.wind : "--",
                          bg: Theme.m3_tertiaryContainer,  fg: Theme.m3_onTertiaryContainer,  ic: Theme.m3_tertiary  },
                        { icon: "󰸉", label: "الأمطار", value: WeatherService.precip !== "" ? WeatherService.precip : "--",
                          bg: Theme.m3_primaryContainer,   fg: Theme.m3_onPrimaryContainer,   ic: Theme.m3_primary   }
                    ]

                    delegate: Rectangle {
                        Layout.fillWidth: true; height: 86; radius: 24
                        color: infoHover.containsMouse
                               ? Qt.alpha(modelData.bg, 0.95)
                               : Qt.alpha(modelData.bg, 0.75)
                        border.color: Qt.alpha(modelData.ic, 0.15); border.width: 1
                        Behavior on color { ColorAnimation { duration: 200 } }
                        scale: infoHover.pressed ? 0.92 : (infoHover.containsMouse ? 1.04 : 1.0)
                        Behavior on scale { NumberAnimation { duration: 250; easing.type: Easing.OutBack; easing.overshoot: 1.5 } }

                        Rectangle {
                            anchors.fill: parent; anchors.margins: 1; radius: parent.radius - 1
                            color: "transparent"; border.color: Qt.alpha("#ffffff", 0.1); border.width: 1
                        }

                        layer.enabled: true
                        layer.effect: MultiEffect {
                            shadowEnabled: true; shadowColor: Qt.rgba(0,0,0,0.06)
                            shadowBlur: 0.8; shadowVerticalOffset: 3
                        }

                        MouseArea { id: infoHover; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.ArrowCursor }

                        ColumnLayout {
                            anchors.centerIn: parent; spacing: 4
                            Text { Layout.alignment: Qt.AlignHCenter; text: modelData.icon; font.pixelSize: 24; color: modelData.ic }
                            Text { Layout.alignment: Qt.AlignHCenter; text: modelData.value; font.pixelSize: 14; font.weight: Font.Bold; color: modelData.fg }
                            Text { Layout.alignment: Qt.AlignHCenter; text: modelData.label; font.pixelSize: 11; color: Qt.alpha(modelData.fg, 0.65) }
                        }
                    }
                }
            }

            // ==================== التبويبات ====================
            RowLayout {
                Layout.fillWidth:    true
                Layout.leftMargin:   16; Layout.rightMargin:  16
                Layout.topMargin:    24; Layout.bottomMargin:  8
                layoutDirection:     Qt.RightToLeft; spacing: 8

                Repeater {
                    model: ["درجة الحرارة", "الأمطار", "الرياح"]
                    delegate: Rectangle {
                        readonly property bool isActive: weatherRoot.activeTab === index
                        height: 36; width: tabText.implicitWidth + 32; radius: 18
                        color: isActive ? Theme.m3_primaryContainer : "transparent"
                        border.color: isActive ? "transparent" : Qt.alpha(Theme.m3_outline, 0.2)
                        border.width: 1
                        Behavior on color { ColorAnimation { duration: 250 } }

                        Text {
                            id: tabText; anchors.centerIn: parent
                            text: modelData; font.pixelSize: 13
                            font.weight: isActive ? Font.Bold : Font.Medium
                            color: isActive ? Theme.m3_onPrimaryContainer : Qt.alpha(Theme.m3_onSurface, 0.7)
                            Behavior on color { ColorAnimation { duration: 200 } }
                        }
                        MouseArea {
                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                            onClicked: weatherRoot.activeTab = index
                        }
                    }
                }
            }

            // ==================== المخطط ====================
            Rectangle {
                Layout.fillWidth:   true
                Layout.leftMargin:  16; Layout.rightMargin: 16
                height: 190; radius: 28
                color: Theme.m3_surfaceContainerLow
                border.color: Qt.alpha(Theme.m3_outlineVariant, 0.3); border.width: 1
                clip: true

                // ✅ shimmer تظهر عند التحميل بدل المخطط الفارغ
                Rectangle {
                    anchors.fill: parent
                    visible:      weatherRoot.isLoading
                    radius:       parent.radius
                    color:        "transparent"

                    Rectangle {
                        id:      shimmerBar
                        width:   parent.width * 0.4
                        height:  parent.height
                        radius:  parent.parent.radius
                        opacity: 0.12
                        color:   Theme.m3_primary

                        NumberAnimation on x {
                            from:     -shimmerBar.width
                            to:       parent.parent.width
                            duration: 1400
                            loops:    Animation.Infinite
                            easing.type: Easing.InOutSine
                            running: weatherRoot.isLoading
                        }
                    }
                }

                Canvas {
                    id: chartCanvas
                    anchors.fill:         parent
                    anchors.margins:      20
                    anchors.bottomMargin: 28
                    visible:              !weatherRoot.isLoading

                    readonly property var rawData: {
                        switch (weatherRoot.activeTab) {
                            case 1:  return WeatherService.hourlyRain
                            case 2:  return WeatherService.hourlyWind
                            default: return WeatherService.hourlyTemps
                        }
                    }

                    readonly property var chartData: {
                        const src = rawData || []
                        if (src.length === 0) return []
                        if (src.length <= 8)  return src
                        let out = []; const step = Math.floor((src.length - 1) / 7)
                        for (let i = 0; i < src.length && out.length < 8; i += step) out.push(src[i])
                        return out
                    }

                    readonly property var chartLabels: {
                        const labels = WeatherService.hourlyLabels || []
                        const data   = chartData
                        if (labels.length === 0 || data.length === 0) return []
                        let out = []
                        const step = Math.floor((labels.length - 1) / Math.max(data.length - 1, 1)) || 1
                        for (let i = 0; out.length < data.length && i < labels.length; i += step) out.push(labels[i])
                        return out
                    }

                    readonly property string lineColor: String(Theme.m3_primary)

                    onChartDataChanged: requestPaint()
                    onWidthChanged:     requestPaint()
                    onHeightChanged:    requestPaint()

                    Connections {
                        target: Theme
                        function onM3_primaryChanged()   { chartCanvas.requestPaint() }
                        function onM3_onSurfaceChanged() { chartCanvas.requestPaint() }
                    }

                    onPaint: {
                        const ctx  = getContext("2d")
                        const data = chartData
                        ctx.clearRect(0, 0, width, height)
                        if (!data || data.length < 2) return

                        const padT = 24, padB = 4, padL = 10, padR = 10
                        const W    = width  - padL - padR
                        const H    = height - padT - padB
                        const minV = Math.min(...data) - 1
                        const maxV = Math.max(...data) + 1
                        const rng  = maxV - minV || 1

                        const pts = data.map((v, i) => ({
                            x: padL + (i / (data.length - 1)) * W,
                            y: padT + (1 - (v - minV) / rng) * H
                        }))

                        const grad = ctx.createLinearGradient(0, padT, 0, padT + H)
                        grad.addColorStop(0, Qt.alpha(Theme.m3_primary, 0.35).toString())
                        grad.addColorStop(1, Qt.alpha(Theme.m3_primary, 0.00).toString())
                        ctx.beginPath()
                        ctx.moveTo(pts[0].x, pts[0].y)
                        for (let i = 1; i < pts.length; i++) {
                            const cpx = (pts[i-1].x + pts[i].x) / 2
                            ctx.bezierCurveTo(cpx, pts[i-1].y, cpx, pts[i].y, pts[i].x, pts[i].y)
                        }
                        ctx.lineTo(pts[pts.length-1].x, padT + H)
                        ctx.lineTo(pts[0].x, padT + H)
                        ctx.closePath()
                        ctx.fillStyle = grad; ctx.fill()

                        ctx.beginPath()
                        ctx.moveTo(pts[0].x, pts[0].y)
                        for (let i = 1; i < pts.length; i++) {
                            const cpx = (pts[i-1].x + pts[i].x) / 2
                            ctx.bezierCurveTo(cpx, pts[i-1].y, cpx, pts[i].y, pts[i].x, pts[i].y)
                        }
                        ctx.strokeStyle = lineColor; ctx.lineWidth = 3; ctx.lineJoin = "round"; ctx.stroke()

                        for (let i = 0; i < pts.length; i++) {
                            ctx.beginPath(); ctx.arc(pts[i].x, pts[i].y, 7, 0, Math.PI * 2)
                            ctx.fillStyle = Qt.alpha(Theme.m3_primary, 0.25).toString(); ctx.fill()
                            ctx.beginPath(); ctx.arc(pts[i].x, pts[i].y, 4, 0, Math.PI * 2)
                            ctx.fillStyle   = lineColor; ctx.fill()
                            ctx.strokeStyle = Qt.alpha(Theme.m3_surfaceContainerLow, 0.8).toString()
                            ctx.lineWidth   = 1.5; ctx.stroke()
                        }

                        ctx.fillStyle    = String(Theme.m3_onSurface)
                        ctx.font         = "bold 12px sans-serif"
                        ctx.textAlign    = "center"; ctx.textBaseline = "bottom"
                        for (let i = 0; i < pts.length; i++)
                            ctx.fillText(Math.round(data[i]), pts[i].x, pts[i].y - 10)

                        const labels = chartLabels
                        ctx.fillStyle    = Qt.alpha(Theme.m3_onSurfaceVariant, 0.8).toString()
                        ctx.font         = "11px sans-serif"; ctx.textBaseline = "top"
                        for (let i = 0; i < pts.length && i < labels.length; i++)
                            ctx.fillText(labels[i], pts[i].x, padT + H + 10)
                    }
                }
            }

            // ==================== عنوان الأسبوع ====================
            RowLayout {
                Layout.fillWidth:   true
                Layout.leftMargin:  20; Layout.rightMargin: 20
                Layout.topMargin:   24
                layoutDirection:    Qt.RightToLeft; spacing: 8

                Text { text: "󰖐"; font.pixelSize: 16; color: Theme.m3_primary }
                Text { text: "توقعات الأسبوع"; font.pixelSize: 15; font.weight: Font.Bold; color: Theme.m3_onSurface }
                Item { Layout.fillWidth: true }
                Text {
                    text: WeatherService.city
                    font.pixelSize: 12; font.weight: Font.Medium
                    color: Qt.alpha(Theme.m3_onSurfaceVariant, 0.60)
                }
            }

            // ==================== بطاقات الأيام ====================
            RowLayout {
                Layout.fillWidth:    true
                Layout.leftMargin:   16; Layout.rightMargin:  16
                Layout.topMargin:    12; Layout.bottomMargin: 24
                spacing: 8

                Repeater {
                    // ✅ يعرض الـ placeholder فوراً ثم يستبدلها بالبيانات الحقيقية
                    model: weatherRoot.displayDays

                    delegate: Rectangle {
                        id: dayCard
                        Layout.fillWidth: true; height: 122; radius: 24

                        // ✅ حالة التحميل
                        readonly property bool loading: weatherRoot.isLoading

                        color: index === 0
                               ? Qt.alpha(Theme.m3_primaryContainer, loading ? 0.5 : 0.95)
                               : (hovMouse.containsMouse
                                  ? Qt.alpha(Theme.m3_surfaceContainerHighest, 0.95)
                                  : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.85))
                        border.color: index === 0
                                      ? Qt.alpha(Theme.m3_primary, loading ? 0.15 : 0.45)
                                      : Qt.alpha(Theme.m3_outline, 0.15)
                        border.width: index === 0 ? 1.5 : 1

                        Behavior on color       { ColorAnimation { duration: 400 } }
                        Behavior on border.color{ ColorAnimation { duration: 400 } }

                        scale: hovMouse.pressed ? 0.92 : (hovMouse.containsMouse && index !== 0 ? 1.05 : 1.0)
                        Behavior on scale { NumberAnimation { duration: 250; easing.type: Easing.OutBack; easing.overshoot: 1.5 } }

                        Rectangle {
                            anchors.fill: parent; anchors.margins: 1; radius: parent.radius - 1
                            color: "transparent"; border.color: Qt.alpha("#ffffff", 0.1); border.width: 1
                        }

                        layer.enabled: true
                        layer.effect: MultiEffect {
                            shadowEnabled: true
                            shadowColor: index === 0 ? Qt.alpha(Theme.m3_primary, 0.25) : Qt.rgba(0,0,0,0.05)
                            shadowBlur: 0.8; shadowVerticalOffset: 3
                        }

                        MouseArea { id: hovMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor }

                        // ✅ shimmer على كل بطاقة عند التحميل
                        Rectangle {
                            anchors.fill: parent
                            visible:      dayCard.loading
                            radius:       parent.radius
                            color:        "transparent"
                            clip:         true

                            Rectangle {
                                id:      dayShimmer
                                width:   parent.width * 0.5
                                height:  parent.height
                                opacity: 0.10
                                color:   Theme.m3_primary

                                NumberAnimation on x {
                                    from:     -dayShimmer.width
                                    to:       parent.parent.width
                                    duration: 1200 + index * 80
                                    loops:    Animation.Infinite
                                    easing.type: Easing.InOutSine
                                    running: dayCard.loading
                                }
                            }
                        }

                        ColumnLayout {
                            anchors.centerIn: parent; spacing: 5
                            opacity: dayCard.loading ? 0.35 : 1.0
                            Behavior on opacity { NumberAnimation { duration: 400 } }

                            Text {
                                Layout.alignment: Qt.AlignHCenter
                                text: modelData.day; font.pixelSize: 12
                                font.weight: index === 0 ? Font.Bold : Font.Medium
                                color: index === 0 ? Theme.m3_primary : Qt.alpha(Theme.m3_onSurface, 0.7)
                            }

                            Rectangle {
                                Layout.alignment: Qt.AlignHCenter; Layout.preferredWidth: 28
                                height: 1
                                color: index === 0
                                       ? Qt.alpha(Theme.m3_primary, 0.30)
                                       : Qt.alpha(Theme.m3_outlineVariant, 0.40)
                            }

                            Rectangle {
                                Layout.alignment: Qt.AlignHCenter
                                width: 38; height: 38; radius: 19
                                color: index === 0
                                       ? Qt.alpha(Theme.m3_primary, 0.15)
                                       : Qt.alpha(weatherRoot.colorFor(modelData.state), 0.12)
                                Text {
                                    anchors.centerIn: parent
                                    text: weatherRoot.iconFor(modelData.state); font.pixelSize: 20
                                    color: index === 0 ? Theme.m3_primary : weatherRoot.colorFor(modelData.state)
                                }
                            }

                            Text {
                                Layout.alignment: Qt.AlignHCenter
                                text: modelData.maxTemp + "°"; font.pixelSize: 16; font.weight: Font.Bold
                                color: index === 0 ? Theme.m3_onPrimaryContainer : Theme.m3_onSurface
                            }

                            Text {
                                Layout.alignment: Qt.AlignHCenter
                                text: modelData.minTemp + "°"; font.pixelSize: 11
                                color: Qt.alpha(
                                    index === 0 ? Theme.m3_onPrimaryContainer : Theme.m3_onSurface,
                                    0.45)
                            }
                        }
                    }
                }
            }

            Item { height: 20 }
        }
    }
}
