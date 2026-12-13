// WeatherActivityRenderer.qml
// عارض نشاط الطقس — Material 3 Expressive (حجم ممتد ثابت)

import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import qs.themes 1.0
import qs.modules
import qs.services

QtObject {
    id: renderer

    // حجم ثابت يتسع لقائمة الأيام الخمسة
    property size expandedSize: Qt.size(520, 520)

    // ── تحويل الإيموجي/الوصف إلى أيقونة Material Symbols ──
    function mapWeatherIcon(rawIcon, conditionText) {
        const s = String(rawIcon ?? "").trim()
        const c = String(conditionText ?? "").toLowerCase()

        if (s.length > 2 && /^[a-z0-9_]+$/.test(s)) return s

        if (s.includes("⚠")) return "warning"
        if (s.includes("⛈") || s.includes("🌩") || s.includes("⚡")) return "thunderstorm"
        if (s.includes("🌧") || s.includes("🌦") || s.includes("☔") || s.includes("💧")) return "rainy"
        if (s.includes("❄") || s.includes("🌨") || s.includes("☃")) return "weather_snowy"
        if (s.includes("🌫") || s.includes("🌁")) return "foggy"
        if (s.includes("💨") || s.includes("🌪")) return "air"
        if (s.includes("⛅") || s.includes("🌤") || s.includes("🌥")) return "partly_cloudy_day"
        if (s.includes("☁")) return "cloud"
        if (s.includes("🌙") || s.includes("🌌")) return "bedtime"
        if (s.includes("☀") || s.includes("🌞") || s.includes("🌅")) return "clear_day"

        if (c.includes("رعد") || c.includes("عاصف") || c.includes("thunder") || c.includes("storm")) return "thunderstorm"
        if (c.includes("مطر") || c.includes("أمطار") || c.includes("زخات") || c.includes("rain") || c.includes("drizzle")) return "rainy"
        if (c.includes("ثلج") || c.includes("ثلوج") || c.includes("snow")) return "weather_snowy"
        if (c.includes("ضباب") || c.includes("غبار") || c.includes("عوالق") || c.includes("fog") || c.includes("mist") || c.includes("dust")) return "foggy"
        if (c.includes("رياح") || c.includes("wind")) return "air"
        if (c.includes("جزئي") || c.includes("partly")) return "partly_cloudy_day"
        if (c.includes("غائم") || c.includes("غيوم") || c.includes("cloud") || c.includes("overcast")) return "cloud"
        if (c.includes("ليل") || c.includes("night")) return "bedtime"
        if (c.includes("صافي") || c.includes("مشمس") || c.includes("clear") || c.includes("sunny")) return "clear_day"

        return "device_thermostat"
    }

    // ── لون النغمة حسب الحالة ──
    function toneFor(icon, conditionText, temp) {
        const m = renderer.mapWeatherIcon(icon, conditionText)
        if (m === "thunderstorm" || m === "warning") return Theme.m3_error
        if (Number(temp) >= 42) return Theme.m3_error
        if (m === "clear_day") return Theme.m3_tertiary
        return Theme.m3_primary
    }

    // ── نصيحة ذكية ──
    function tipFor(meta, conditionText) {
        const m = renderer.mapWeatherIcon(meta?.icon, conditionText)
        const t = Number(meta?.temp ?? 25)
        const h = Number(meta?.humidity ?? 0)
        const w = Number(meta?.wind ?? 0)

        if (m === "thunderstorm") return { icon: "home", text: "يفضّل البقاء في الداخل" }
        if (m === "rainy") return { icon: "umbrella", text: "خذ المظلة معك" }
        if (m === "weather_snowy") return { icon: "ac_unit", text: "البس ملابس دافئة" }
        if (m === "foggy") return { icon: "visibility_off", text: "الرؤية منخفضة، انتبه أثناء القيادة" }
        if (t >= 40) return { icon: "water_drop", text: "اشرب الماء وتجنّب الشمس المباشرة" }
        if (w >= 35) return { icon: "air", text: "رياح قوية، ثبّت الأغراض الخفيفة" }
        if (h >= 75) return { icon: "humidity_high", text: "الجو رطب، قد تشعر بحرارة أكثر" }
        if (t <= 12) return { icon: "styler", text: "الجو بارد، خذ سترة" }
        if (m === "clear_day" && t >= 30) return { icon: "wb_sunny", text: "استخدم واقي الشمس عند الخروج" }
        return { icon: "check_circle", text: "أجواء مناسبة للخروج" }
    }

    // ── حبّة الأيقونة ──
    property Component weatherTile: Component {
        Item {
            id: tile

            property real tileSize: 36
            property string icon: "device_thermostat"
            property string conditionText: ""
            property bool isAlert: false
            property bool elevated: false
            property bool floating: false
            property color tone: Theme.m3_primary

            implicitWidth: tileSize
            implicitHeight: tileSize

            readonly property color toneBg: tile.isAlert
                ? Theme.m3_errorContainer
                : Qt.alpha(tile.tone, 0.18)
            readonly property color toneBorder: tile.isAlert
                ? Qt.alpha(Theme.m3_error, 0.6)
                : Qt.alpha(tile.tone, 0.35)

            Rectangle {
                id: shape
                anchors.fill: parent
                radius: tile.tileSize * 0.44
                color: tile.toneBg
                border.width: 1.5
                border.color: tile.toneBorder

                layer.enabled: tile.elevated
                layer.effect: MultiEffect {
                    shadowEnabled: true
                    shadowColor: Qt.alpha(tile.isAlert ? Theme.m3_error : tile.tone, 0.3)
                    shadowBlur: 1.0
                    shadowVerticalOffset: 4
                }

                Behavior on color { ColorAnimation { duration: 300; easing.type: Easing.OutCubic } }
                Behavior on border.color { ColorAnimation { duration: 300; easing.type: Easing.OutCubic } }

                SequentialAnimation on scale {
                    running: tile.isAlert
                    loops: Animation.Infinite
                    NumberAnimation { to: 1.08; duration: 600; easing.type: Easing.OutBack }
                    NumberAnimation { to: 1.00; duration: 600; easing.type: Easing.InBack }
                }
            }

            MaterialSymbol {
                id: sym
                anchors.horizontalCenter: parent.horizontalCenter
                y: (parent.height - height) / 2
                icon: tile.isAlert ? "warning" : renderer.mapWeatherIcon(tile.icon, tile.conditionText)
                size: Math.round(tile.tileSize * 0.56)
                filled: true
                iconWeight: 500
                animateChange: true
                color: tile.isAlert ? Theme.m3_onErrorContainer : tile.tone

                SequentialAnimation on y {
                    running: tile.floating && !tile.isAlert
                    loops: Animation.Infinite
                    NumberAnimation { to: (tile.height - sym.height) / 2 - 3; duration: 1800; easing.type: Easing.InOutSine }
                    NumberAnimation { to: (tile.height - sym.height) / 2 + 3; duration: 1800; easing.type: Easing.InOutSine }
                }
            }
        }
    }

    // ── وسم حَبّي ──
    property Component chip: Component {
        Rectangle {
            id: chipRoot
            property string icon: ""
            property string label: ""
            property color tone: Theme.m3_primary

            implicitWidth: chipRow.implicitWidth + 16
            implicitHeight: 26
            radius: 13
            color: Qt.alpha(chipRoot.tone, 0.14)
            border.width: 1
            border.color: Qt.alpha(chipRoot.tone, 0.25)

            Behavior on color { ColorAnimation { duration: 250 } }

            RowLayout {
                id: chipRow
                anchors.centerIn: parent
                spacing: 3
                MaterialSymbol {
                    icon: chipRoot.icon
                    size: 14
                    iconWeight: 600
                    color: chipRoot.tone
                }
                Text {
                    text: chipRoot.label
                    color: chipRoot.tone
                    font.pixelSize: 11
                    font.weight: Font.Bold
                }
            }
        }
    }

    // ── بطاقة إحصائية مع شريط تقدّم ──
    property Component statCard: Component {
        Rectangle {
            id: sc
            property string icon: ""
            property string label: ""
            property string valueText: ""
            property real fraction: 0
            property color tone: Theme.m3_primary

            implicitHeight: 48
            radius: 18
            color: Qt.alpha(Theme.m3_surfaceContainerHigh, 0.65)
            border.width: 1
            border.color: Qt.alpha(Theme.m3_onSurface, 0.08)

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 10
                anchors.rightMargin: 10
                spacing: 8

                Rectangle {
                    Layout.preferredWidth: 28
                    Layout.preferredHeight: 28
                    radius: 11
                    color: Qt.alpha(sc.tone, 0.18)
                    MaterialSymbol {
                        anchors.centerIn: parent
                        icon: sc.icon
                        size: 16
                        filled: true
                        color: sc.tone
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 3
                    RowLayout {
                        Layout.fillWidth: true
                        Text {
                            text: sc.label
                            color: Theme.m3_onSurfaceVariant
                            font.pixelSize: 10
                            Layout.fillWidth: true
                        }
                        Text {
                            text: sc.valueText
                            color: Theme.m3_onSurface
                            font.pixelSize: 12
                            font.weight: Font.Bold
                        }
                    }
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 4
                        radius: 2
                        color: Qt.alpha(sc.tone, 0.18)
                        Rectangle {
                            height: parent.height
                            radius: 2
                            color: sc.tone
                            width: parent.width * Math.max(0, Math.min(1, sc.fraction))
                            Behavior on width { NumberAnimation { duration: 600; easing.type: Easing.OutCubic } }
                        }
                    }
                }
            }
        }
    }

    // ── مضغوط ──
    property Component compact: Component {
        RowLayout {
            id: compactRoot
            property var activity: null
            readonly property bool isAlert: activity?.meta?.alert ?? false
            readonly property color tone: renderer.toneFor(activity?.meta?.icon, activity?.title, activity?.meta?.temp)
            anchors.fill: parent
            anchors.leftMargin: 12
            anchors.rightMargin: 14
            spacing: 10

            Loader {
                Layout.preferredWidth: 28
                Layout.preferredHeight: 28
                Layout.alignment: Qt.AlignVCenter
                sourceComponent: renderer.weatherTile
                onLoaded: {
                    item.tileSize = 28
                    item.icon = Qt.binding(() => compactRoot.activity?.meta?.icon ?? "device_thermostat")
                    item.conditionText = Qt.binding(() => compactRoot.activity?.title ?? "")
                    item.isAlert = Qt.binding(() => compactRoot.isAlert)
                    item.tone = Qt.binding(() => compactRoot.tone)
                }
            }
            Text {
                Layout.fillWidth: true
                text: compactRoot.activity?.title ?? ""
                color: compactRoot.isAlert ? Theme.m3_error : Theme.m3_onSurface
                font.pixelSize: 13
                font.weight: compactRoot.isAlert ? Font.Bold : Font.DemiBold
                elide: Text.ElideRight
            }
            Text {
                visible: !compactRoot.isAlert && activity?.meta?.high !== undefined && activity?.meta?.low !== undefined
                text: Math.round(activity?.meta?.high ?? 0) + "° / " + Math.round(activity?.meta?.low ?? 0) + "°"
                color: Theme.m3_onSurfaceVariant
                font.pixelSize: 11
                Layout.alignment: Qt.AlignVCenter
            }
            Text {
                visible: !compactRoot.isAlert
                text: compactRoot.activity?.subtitle ?? ""
                color: compactRoot.tone
                font.pixelSize: 14
                font.weight: Font.Bold
                Layout.alignment: Qt.AlignVCenter
            }
        }
    }

    // ── حبّة صغيرة ──
    property Component bead: Component {
        Item {
            id: beadRoot
            property var activity: null
            readonly property bool isAlert: activity?.meta?.alert ?? false
            anchors.fill: parent

            Loader {
                anchors.centerIn: parent
                sourceComponent: renderer.weatherTile
                onLoaded: {
                    item.tileSize = Math.min(beadRoot.width, beadRoot.height) - 2
                    item.icon = Qt.binding(() => beadRoot.isAlert ? "warning" : (beadRoot.activity?.meta?.icon ?? "device_thermostat"))
                    item.conditionText = Qt.binding(() => beadRoot.activity?.title ?? "")
                    item.isAlert = Qt.binding(() => beadRoot.isAlert)
                    item.tone = Qt.binding(() => renderer.toneFor(beadRoot.activity?.meta?.icon, beadRoot.activity?.title, beadRoot.activity?.meta?.temp))
                }
            }
        }
    }

    // ── ممتد ──
    property Component expanded: Component {
        ColumnLayout {
            id: expandedRoot
            property var activity: null
            property bool showDaily: false

            readonly property var meta: activity?.meta ?? ({})
            readonly property bool isAlert: meta.alert ?? false
            readonly property color tone: renderer.toneFor(meta.icon, activity?.title, meta.temp)
            readonly property var tip: renderer.tipFor(meta, activity?.title)
            readonly property bool hasRange: meta.high !== undefined && meta.low !== undefined && Number(meta.high) > Number(meta.low)
            readonly property real rangeFrac: hasRange
                ? Math.max(0, Math.min(1, (Number(meta.temp ?? meta.low) - Number(meta.low)) / (Number(meta.high) - Number(meta.low))))
                : 0

            readonly property var hourlyList: meta.hourly ?? []
            readonly property bool hasHourly: hourlyList.length > 0
            readonly property var dailyList: meta.daily ?? []
            readonly property bool hasDaily: dailyList.length > 0
            readonly property real weekMin: dailyList.length ? Math.min.apply(null, dailyList.map(d => d.low)) : 0
            readonly property real weekMax: dailyList.length ? Math.max.apply(null, dailyList.map(d => d.high)) : 1

            readonly property bool dailyActive: hasDaily && (showDaily || !hasHourly)
            readonly property bool hourlyActive: hasHourly && !dailyActive

            anchors.fill: parent
            anchors.margins: 16
            spacing: 10

            // ─── العرض الطبيعي ───
            ColumnLayout {
                visible: !expandedRoot.isAlert
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 10

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 14

                    Loader {
                        Layout.preferredWidth: 64
                        Layout.preferredHeight: 64
                        Layout.alignment: Qt.AlignVCenter
                        sourceComponent: renderer.weatherTile
                        onLoaded: {
                            item.tileSize = 64
                            item.elevated = true
                            item.floating = true
                            item.icon = Qt.binding(() => expandedRoot.meta.icon ?? "device_thermostat")
                            item.conditionText = Qt.binding(() => expandedRoot.activity?.title ?? "")
                            item.tone = Qt.binding(() => expandedRoot.tone)
                            item.isAlert = false
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 3

                        Text {
                            id: bigTemp
                            text: expandedRoot.activity?.subtitle ?? ""
                            color: Theme.m3_onSurface
                            font.pixelSize: 44
                            font.weight: Font.Black
                            font.letterSpacing: -1

                            onTextChanged: popAnim.restart()
                            SequentialAnimation {
                                id: popAnim
                                NumberAnimation { target: bigTemp; property: "scale"; to: 1.08; duration: 140; easing.type: Easing.OutCubic }
                                NumberAnimation { target: bigTemp; property: "scale"; to: 1.0; duration: 260; easing.type: Easing.OutBack }
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 4
                            MaterialSymbol {
                                visible: (expandedRoot.meta.city ?? "") !== ""
                                icon: "location_on"
                                size: 14
                                filled: true
                                color: expandedRoot.tone
                            }
                            Text {
                                text: (expandedRoot.meta.city ? expandedRoot.meta.city + " — " : "") + (expandedRoot.activity?.title ?? "")
                                color: Theme.m3_onSurfaceVariant
                                font.pixelSize: 13
                                font.weight: Font.Medium
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }
                        }

                        RowLayout {
                            spacing: 6
                            visible: expandedRoot.meta.feelsLike !== undefined
                            Loader {
                                sourceComponent: renderer.chip
                                onLoaded: {
                                    item.icon = "thermostat"
                                    item.tone = Theme.m3_onSurfaceVariant
                                    item.label = Qt.binding(() => "الإحساس " + Math.round(expandedRoot.meta.feelsLike ?? 0) + "°")
                                }
                            }
                        }
                    }

                    // ─── زر التحديث ───
                    Rectangle {
                        id: refreshBtn
                        Layout.preferredWidth: 34
                        Layout.preferredHeight: 34
                        Layout.alignment: Qt.AlignTop

                        readonly property bool busy: WeatherService.loading
                        readonly property bool failed: WeatherService.errorText !== ""
                        readonly property color btnTone: failed ? Theme.m3_error : expandedRoot.tone

                        radius: refreshMouse.pressed ? 11 : 17
                        color: refreshMouse.containsMouse
                               ? Qt.alpha(btnTone, 0.26)
                               : Qt.alpha(btnTone, 0.14)
                        border.width: 1
                        border.color: Qt.alpha(btnTone, 0.3)
                        scale: refreshMouse.pressed ? 0.9 : (refreshMouse.containsMouse ? 1.06 : 1.0)
                        opacity: busy ? 0.85 : 1.0

                        Behavior on radius { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
                        Behavior on color { ColorAnimation { duration: 180 } }
                        Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                        Behavior on opacity { NumberAnimation { duration: 200 } }

                        MaterialSymbol {
                            id: refreshIcon
                            anchors.centerIn: parent
                            icon: refreshBtn.failed ? "sync_problem" : "refresh"
                            size: 18
                            iconWeight: 600
                            color: refreshBtn.btnTone
                            Behavior on color { ColorAnimation { duration: 200 } }

                            SequentialAnimation {
                                running: refreshBtn.busy
                                loops: Animation.Infinite
                                alwaysRunToEnd: true
                                NumberAnimation {
                                    target: refreshIcon
                                    property: "rotation"
                                    from: 0
                                    to: 360
                                    duration: 1100
                                    easing.type: Easing.InOutSine
                                }
                            }
                        }

                        SequentialAnimation {
                            id: doneBounce
                            NumberAnimation { target: refreshIcon; property: "scale"; to: 1.3; duration: 120; easing.type: Easing.OutCubic }
                            NumberAnimation { target: refreshIcon; property: "scale"; to: 1.0; duration: 260; easing.type: Easing.OutBack }
                        }
                        Connections {
                            target: WeatherService
                            function onLoadingChanged() {
                                if (!WeatherService.loading && WeatherService.errorText === "")
                                    doneBounce.restart()
                            }
                        }

                        MouseArea {
                            id: refreshMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: refreshBtn.busy ? Qt.BusyCursor : Qt.PointingHandCursor
                            onClicked: if (!refreshBtn.busy) WeatherService.refresh()
                        }
                    }
                }

                // ─── نطاق الحرارة ───
                RowLayout {
                    Layout.fillWidth: true
                    visible: expandedRoot.hasRange
                    spacing: 8

                    Text {
                        text: Math.round(expandedRoot.meta.low ?? 0) + "°"
                        color: Theme.m3_tertiary
                        font.pixelSize: 12
                        font.weight: Font.Bold
                    }
                    Rectangle {
                        id: track
                        Layout.fillWidth: true
                        Layout.preferredHeight: 16
                        color: "transparent"

                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width
                            height: 8
                            radius: 4
                            color: Qt.alpha(Theme.m3_onSurface, 0.1)

                            Rectangle {
                                anchors.fill: parent
                                radius: 4
                                gradient: Gradient {
                                    orientation: Gradient.Horizontal
                                    GradientStop { position: 0.0; color: Theme.m3_tertiary }
                                    GradientStop { position: 1.0; color: Theme.m3_error }
                                }
                                opacity: 0.55
                            }
                        }
                        Rectangle {
                            width: 16; height: 16; radius: 8
                            anchors.verticalCenter: parent.verticalCenter
                            x: (track.width - width) * expandedRoot.rangeFrac
                            color: Theme.m3_surface
                            border.width: 3
                            border.color: expandedRoot.tone
                            Behavior on x { NumberAnimation { duration: 700; easing.type: Easing.OutBack } }
                        }
                    }
                    Text {
                        text: Math.round(expandedRoot.meta.high ?? 0) + "°"
                        color: Theme.m3_error
                        font.pixelSize: 12
                        font.weight: Font.Bold
                    }
                }

                // ─── الرطوبة والرياح ───
                RowLayout {
                    Layout.fillWidth: true
                    visible: expandedRoot.meta.humidity !== undefined || expandedRoot.meta.wind !== undefined
                    spacing: 8

                    Loader {
                        Layout.fillWidth: true
                        visible: expandedRoot.meta.humidity !== undefined
                        sourceComponent: renderer.statCard
                        onLoaded: {
                            item.icon = "water_drop"
                            item.label = "الرطوبة"
                            item.tone = Theme.m3_primary
                            item.valueText = Qt.binding(() => Math.round(expandedRoot.meta.humidity ?? 0) + "%")
                            item.fraction = Qt.binding(() => Number(expandedRoot.meta.humidity ?? 0) / 100)
                        }
                    }
                    Loader {
                        Layout.fillWidth: true
                        visible: expandedRoot.meta.wind !== undefined
                        sourceComponent: renderer.statCard
                        onLoaded: {
                            item.icon = "air"
                            item.label = "الرياح"
                            item.tone = Theme.m3_tertiary
                            item.valueText = Qt.binding(() => Math.round(expandedRoot.meta.wind ?? 0) + " كم/س")
                            item.fraction = Qt.binding(() => Number(expandedRoot.meta.wind ?? 0) / 60)
                        }
                    }
                }

                // ─── النصيحة ───
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 32
                    radius: 16
                    color: Qt.alpha(expandedRoot.tone, 0.12)
                    border.width: 1
                    border.color: Qt.alpha(expandedRoot.tone, 0.22)
                    Behavior on color { ColorAnimation { duration: 300 } }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 12
                        spacing: 8
                        MaterialSymbol {
                            icon: expandedRoot.tip.icon
                            size: 16
                            filled: true
                            color: expandedRoot.tone
                        }
                        Text {
                            Layout.fillWidth: true
                            text: expandedRoot.tip.text
                            color: Theme.m3_onSurface
                            font.pixelSize: 12
                            font.weight: Font.Medium
                            elide: Text.ElideRight
                        }
                    }
                }

                // ─── مبدّل: الأيام / الساعات ───
                Rectangle {
                    id: switcher
                    Layout.fillWidth: true
                    Layout.preferredHeight: 34
                    visible: expandedRoot.hasDaily && expandedRoot.hasHourly
                    radius: 17
                    color: Qt.alpha(Theme.m3_surfaceContainerHigh, 0.65)

                    Rectangle {
                        id: indicator
                        width: parent.width / 2 - 4
                        height: parent.height - 6
                        y: 3
                        radius: height / 2
                        color: Qt.alpha(expandedRoot.tone, 0.25)
                        border.width: 1
                        border.color: Qt.alpha(expandedRoot.tone, 0.35)
                        x: expandedRoot.showDaily ? 3 : parent.width / 2 + 1

                        Behavior on x {
                            SpringAnimation { spring: 4.0; damping: 0.32; epsilon: 0.25 }
                        }
                        Behavior on color { ColorAnimation { duration: 300 } }

                        transform: Scale {
                            origin.x: indicator.width / 2
                            origin.y: indicator.height / 2
                            xScale: 1.0 + Math.min(0.18, Math.abs(indicator.x - (expandedRoot.showDaily ? 3 : switcher.width / 2 + 1)) / switcher.width)
                        }
                    }

                    RowLayout {
                        anchors.fill: parent
                        spacing: 0
                        Repeater {
                            model: [
                                { t: "الأيام", d: true, i: "calendar_month" },
                                { t: "الساعات", d: false, i: "schedule" }
                            ]
                            delegate: Item {
                                id: tabItem
                                required property var modelData
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                readonly property bool selected: expandedRoot.showDaily === modelData.d

                                onSelectedChanged: if (selected) iconPop.restart()

                                RowLayout {
                                    anchors.centerIn: parent
                                    spacing: 4
                                    scale: tabMouse.pressed ? 0.94 : 1.0
                                    Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

                                    MaterialSymbol {
                                        id: tabIcon
                                        icon: tabItem.modelData.i
                                        size: 15
                                        filled: tabItem.selected
                                        color: tabItem.selected ? expandedRoot.tone : Theme.m3_onSurfaceVariant
                                        Behavior on color { ColorAnimation { duration: 220 } }

                                        SequentialAnimation {
                                            id: iconPop
                                            NumberAnimation { target: tabIcon; property: "scale"; to: 1.35; duration: 120; easing.type: Easing.OutCubic }
                                            NumberAnimation { target: tabIcon; property: "scale"; to: 1.0; duration: 280; easing.type: Easing.OutBack }
                                        }
                                    }
                                    Text {
                                        text: tabItem.modelData.t
                                        font.pixelSize: 12
                                        font.weight: tabItem.selected ? Font.Bold : Font.Medium
                                        color: tabItem.selected ? expandedRoot.tone : Theme.m3_onSurfaceVariant
                                        Behavior on color { ColorAnimation { duration: 220 } }
                                    }
                                }
                                MouseArea {
                                    id: tabMouse
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: expandedRoot.showDaily = tabItem.modelData.d
                                }
                            }
                        }
                    }
                }

                // ─── حاوية المحتوى: تملأ المساحة المتبقية، والعناصر بأحجام ثابتة متوسّطة ───
                Item {
                    id: pages
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true

                    // ═════ الأيام ═════
                    ColumnLayout {
                        id: dailyPage
                        width: parent.width
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 4

                        readonly property bool active: expandedRoot.dailyActive
                        visible: opacity > 0.01
                        opacity: active ? 1 : 0
                        x: active ? 0 : -28
                        scale: active ? 1 : 0.96

                        Behavior on opacity { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
                        Behavior on x { NumberAnimation { duration: 340; easing.type: Easing.OutCubic } }
                        Behavior on scale { NumberAnimation { duration: 340; easing.type: Easing.OutCubic } }

                        Repeater {
                            model: expandedRoot.dailyList
                            delegate: Rectangle {
                                id: dRow
                                required property var modelData
                                required property int index
                                readonly property real span: Math.max(1, expandedRoot.weekMax - expandedRoot.weekMin)

                                Layout.fillWidth: true
                                Layout.preferredHeight: 28
                                radius: 14
                                color: index === 0 ? Qt.alpha(expandedRoot.tone, 0.16) : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.55)

                                property real enter: 0
                                transform: Translate { x: (1 - dRow.enter) * -18 }

                                SequentialAnimation {
                                    id: dIn
                                    ScriptAction { script: { dRow.enter = 0; barScale.xScale = 0 } }
                                    PauseAnimation { duration: 60 * dRow.index }
                                    ParallelAnimation {
                                        NumberAnimation { target: dRow; property: "enter"; to: 1; duration: 320; easing.type: Easing.OutCubic }
                                        NumberAnimation { target: barScale; property: "xScale"; to: 1; duration: 520; easing.type: Easing.OutBack }
                                    }
                                }
                                Connections {
                                    target: dailyPage
                                    function onActiveChanged() { if (dailyPage.active) dIn.restart() }
                                }
                                Component.onCompleted: if (dailyPage.active) dIn.start()

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 12
                                    anchors.rightMargin: 12
                                    spacing: 8
                                    opacity: dRow.enter

                                    Text {
                                        Layout.preferredWidth: 58
                                        text: modelData.label ?? ""
                                        color: dRow.index === 0 ? expandedRoot.tone : Theme.m3_onSurface
                                        font.pixelSize: 12
                                        font.weight: Font.DemiBold
                                        elide: Text.ElideRight
                                    }
                                    MaterialSymbol {
                                        icon: renderer.mapWeatherIcon(modelData.emoji, modelData.condition ?? "")
                                        size: 18
                                        filled: true
                                        color: expandedRoot.tone
                                    }
                                    Text {
                                        Layout.preferredWidth: 28
                                        horizontalAlignment: Text.AlignRight
                                        text: Math.round(modelData.low) + "°"
                                        color: Theme.m3_onSurfaceVariant
                                        font.pixelSize: 12
                                    }
                                    Rectangle {
                                        id: dTrack
                                        Layout.fillWidth: true
                                        Layout.preferredHeight: 6
                                        Layout.alignment: Qt.AlignVCenter
                                        radius: 3
                                        color: Qt.alpha(Theme.m3_onSurface, 0.1)
                                        Rectangle {
                                            height: parent.height
                                            radius: 3
                                            x: dTrack.width * (modelData.low - expandedRoot.weekMin) / dRow.span
                                            width: Math.max(8, dTrack.width * (modelData.high - modelData.low) / dRow.span)
                                            gradient: Gradient {
                                                orientation: Gradient.Horizontal
                                                GradientStop { position: 0.0; color: Theme.m3_tertiary }
                                                GradientStop { position: 1.0; color: Theme.m3_error }
                                            }
                                            transform: Scale {
                                                id: barScale
                                                origin.x: 0
                                                xScale: 1
                                            }
                                        }
                                    }
                                    Text {
                                        Layout.preferredWidth: 28
                                        text: Math.round(modelData.high) + "°"
                                        color: Theme.m3_onSurface
                                        font.pixelSize: 12
                                        font.weight: Font.Bold
                                    }
                                }
                            }
                        }
                    }

                    // ═════ الساعات ═════
                    RowLayout {
                        id: hourlyPage
                        width: parent.width
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 6

                        readonly property bool active: expandedRoot.hourlyActive
                        visible: opacity > 0.01
                        opacity: active ? 1 : 0
                        x: active ? 0 : 28
                        scale: active ? 1 : 0.96

                        Behavior on opacity { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
                        Behavior on x { NumberAnimation { duration: 340; easing.type: Easing.OutCubic } }
                        Behavior on scale { NumberAnimation { duration: 340; easing.type: Easing.OutCubic } }

                        Repeater {
                            model: expandedRoot.hourlyList
                            delegate: Rectangle {
                                id: hCard
                                required property var modelData
                                required property int index
                                readonly property bool isNow: modelData.isNow === true
                                readonly property real tFrac: expandedRoot.hasRange
                                    ? Math.max(0.08, Math.min(1, (Number(modelData.temp) - Number(expandedRoot.meta.low)) / (Number(expandedRoot.meta.high) - Number(expandedRoot.meta.low))))
                                    : 0.5

                                Layout.fillWidth: true
                                Layout.preferredHeight: 135
                                radius: 22
                                color: isNow ? Qt.alpha(expandedRoot.tone, 0.2) : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.65)
                                border.width: 1
                                border.color: isNow ? Qt.alpha(expandedRoot.tone, 0.45) : Qt.alpha(Theme.m3_onSurface, 0.08)

                                property real enter: 0
                                opacity: enter
                                scale: 0.8 + 0.2 * enter
                                transform: Translate { y: (1 - hCard.enter) * 14 }

                                SequentialAnimation {
                                    id: enterAnim
                                    ScriptAction { script: { hCard.enter = 0; tempBar.w = 0 } }
                                    PauseAnimation { duration: 55 * hCard.index }
                                    ParallelAnimation {
                                        NumberAnimation { target: hCard; property: "enter"; to: 1; duration: 380; easing.type: Easing.OutBack }
                                        NumberAnimation { target: tempBar; property: "w"; to: 1; duration: 600; easing.type: Easing.OutCubic }
                                    }
                                }
                                Connections {
                                    target: hourlyPage
                                    function onActiveChanged() { if (hourlyPage.active) enterAnim.restart() }
                                }
                                Component.onCompleted: if (hourlyPage.active) enterAnim.start()

                                ColumnLayout {
                                    anchors.fill: parent
                                    anchors.topMargin: 10
                                    anchors.bottomMargin: 10
                                    spacing: 4

                                    Text {
                                        Layout.alignment: Qt.AlignHCenter
                                        text: hCard.isNow ? "الآن" : (modelData.label ?? "")
                                        color: hCard.isNow ? expandedRoot.tone : Theme.m3_onSurfaceVariant
                                        font.pixelSize: 10
                                        font.weight: hCard.isNow ? Font.Bold : Font.Medium
                                    }
                                    MaterialSymbol {
                                        Layout.alignment: Qt.AlignHCenter
                                        icon: renderer.mapWeatherIcon(modelData.emoji ?? modelData.icon, modelData.condition ?? "")
                                        size: 22
                                        filled: true
                                        color: expandedRoot.tone
                                    }
                                    Text {
                                        Layout.alignment: Qt.AlignHCenter
                                        text: Math.round(modelData.temp ?? 0) + "°"
                                        color: Theme.m3_onSurface
                                        font.pixelSize: 14
                                        font.weight: Font.Bold
                                    }
                                    Item { Layout.fillHeight: true }
                                    Rectangle {
                                        Layout.alignment: Qt.AlignHCenter
                                        Layout.preferredWidth: 20
                                        Layout.preferredHeight: 3
                                        radius: 1.5
                                        color: Qt.alpha(expandedRoot.tone, 0.2)
                                        Rectangle {
                                            id: tempBar
                                            property real w: 1
                                            height: parent.height
                                            radius: 1.5
                                            color: expandedRoot.tone
                                            width: parent.width * hCard.tFrac * w
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // ─── التنبيه ───
            Rectangle {
                visible: expandedRoot.isAlert
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: 22
                color: Qt.alpha(Theme.m3_errorContainer, 0.85)
                border.width: 1.5
                border.color: Qt.alpha(Theme.m3_error, 0.45)

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 16
                    spacing: 10

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 12

                        Loader {
                            Layout.preferredWidth: 42
                            Layout.preferredHeight: 42
                            sourceComponent: renderer.weatherTile
                            onLoaded: {
                                item.tileSize = 42
                                item.elevated = true
                                item.icon = "warning"
                                item.isAlert = true
                            }
                        }
                        Text {
                            text: expandedRoot.activity?.title ?? "تنبيه جوي"
                            color: Theme.m3_onErrorContainer
                            font.pixelSize: 16
                            font.weight: Font.Bold
                            wrapMode: Text.WordWrap
                            Layout.fillWidth: true
                        }
                    }
                    Text {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        text: expandedRoot.activity?.subtitle ?? ""
                        color: Theme.m3_onErrorContainer
                        font.pixelSize: 13
                        wrapMode: Text.WordWrap
                        elide: Text.ElideRight
                    }
                }
            }
        }
    }
}