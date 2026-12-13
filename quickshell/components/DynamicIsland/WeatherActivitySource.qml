// WeatherActivitySource.qml
// يربط WeatherService (Open-Meteo) بسجل الأنشطة.
// يستمع لـ onLoadingChanged لأن hasData تشترط !loading،
// بينما تتغير باقي الإشارات قبل أن يصبح loading = false.

import QtQuick
import qs.services

QtObject {
    id: source

    required property var registry
    readonly property string activityId: "weather.current"
    readonly property string alertActivityId: "weather.alert"
    readonly property string heatActivityId: "weather.heat"

    property bool alwaysVisible: true
    property int glanceDuration: 10000
    property int hourlySlots: 6
    property int dailySlots: 5
    property real heatThreshold: 45

    readonly property bool hasData: !WeatherService.loading && WeatherService.errorText === ""
    readonly property bool isSevere: hasData && WeatherService.weatherState === "stormy"
    readonly property bool isExtremeHeat: hasData && WeatherService.tempNow >= source.heatThreshold && !isSevere

    // الساعات: تبدأ من الفترة الحالية (الخدمة تجلب اليوم من 00:00 بخطوة 3 ساعات)
    function buildHourlyBrief() {
        const labels = WeatherService.hourlyLabels ?? []
        const temps  = WeatherService.hourlyTemps ?? []
        const emojis = WeatherService.hourlyEmojis ?? []
        const rain   = WeatherService.hourlyRain ?? []
        const total  = Math.min(labels.length, temps.length)
        const start  = Math.min(Math.floor(new Date().getHours() / 3), Math.max(0, total - 1))
        const out = []
        for (let i = start; i < total && out.length < source.hourlySlots; i++)
            out.push({
                label: labels[i],
                temp: temps[i],
                emoji: emojis[i] ?? "🌡️",
                rain: rain[i] ?? 0,
                isNow: i === start
            })
        return out
    }

    // الأيام: من WeatherService.forecastDays
    function buildDailyBrief() {
        const days = WeatherService.forecastDays ?? []
        const out = []
        for (let i = 0; i < days.length && out.length < source.dailySlots; i++)
            out.push({
                label: days[i].day,
                high: days[i].maxTemp,
                low: days[i].minTemp,
                emoji: days[i].emoji,
                condition: days[i].desc
            })
        return out
    }

    function buildMeta() {
        return {
            alert: false,
            icon: WeatherService.weatherEmoji,
            condition: WeatherService.weatherState,
            temp: WeatherService.tempNow,
            feelsLike: WeatherService.feelsLike,
            high: WeatherService.tempHigh,
            low: WeatherService.tempLow,
            humidity: WeatherService.humidity,
            wind: WeatherService.windSpeed,
            sunrise: WeatherService.sunrise,
            sunset: WeatherService.sunset,
            city: WeatherService.resolvedCityName,
            hourly: source.buildHourlyBrief(),
            daily: source.buildDailyBrief()
        }
    }

    function publishGlance() {
        if (!source.hasData) return
        registry.publish({
            id: source.activityId,
            kind: "weather",
            persistent: false,
            priority: source.alwaysVisible ? 8 : 30,
            dismissible: true,
            title: WeatherService.desc,
            subtitle: WeatherService.tempNow + "°",
            progress: 0,
            meta: source.buildMeta()
        })
        if (source.alwaysVisible) glanceTimer.stop()
        else glanceTimer.restart()
    }

    property Timer glanceTimer: Timer {
        interval: source.glanceDuration
        onTriggered: source.registry.end(source.activityId)
    }

    onAlwaysVisibleChanged: {
        if (source.alwaysVisible) source.publishGlance()
        else glanceTimer.restart()
    }

    property Connections weatherConn: Connections {
        target: WeatherService
        function onLoadingChanged()      { source.publishGlance() }
        function onTempNowChanged()      { source.publishGlance() }
        function onDescChanged()         { source.publishGlance() }
        function onHumidityChanged()     { source.publishGlance() }
        function onWindChanged()         { source.publishGlance() }
        function onHourlyTempsChanged()  { source.publishGlance() }
        function onForecastDaysChanged() { source.publishGlance() }
        function onErrorTextChanged() {
            if (WeatherService.errorText !== "") source.registry.end(source.activityId)
        }
    }

    // ── عاصفة: تنبيه مستمر ──
    readonly property var alertSnapshot: source.isSevere ? {
        id: source.alertActivityId,
        kind: "weather",
        persistent: true,
        priority: 92,
        dismissible: false,
        title: "تنبيه: " + WeatherService.desc,
        subtitle: WeatherService.resolvedCityName + " — " + WeatherService.tempNow + "°",
        progress: 0,
        meta: { alert: true, icon: WeatherService.weatherEmoji }
    } : null

    onAlertSnapshotChanged: {
        if (alertSnapshot) registry.publish(alertSnapshot)
        else registry.end(alertActivityId)
    }

    // ── حر شديد: تنبيه قابل للإغلاق ──
    readonly property var heatSnapshot: source.isExtremeHeat ? {
        id: source.heatActivityId,
        kind: "weather",
        persistent: true,
        priority: 80,
        dismissible: true,
        title: "حرارة مرتفعة جداً",
        subtitle: WeatherService.resolvedCityName + " — " + WeatherService.tempNow + "° · اشرب الماء وتجنّب الشمس",
        progress: 0,
        meta: { alert: true, icon: "☀" }
    } : null

    onHeatSnapshotChanged: {
        if (heatSnapshot) registry.publish(heatSnapshot)
        else registry.end(heatActivityId)
    }

    Component.onCompleted: {
        publishGlance()
        if (alertSnapshot) registry.publish(alertSnapshot)
        if (heatSnapshot) registry.publish(heatSnapshot)
    }
}