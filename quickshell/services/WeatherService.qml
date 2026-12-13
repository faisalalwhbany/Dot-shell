// WeatherService.qml
pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: weatherService

    // ===== Config =====
    property string city: "Rabigh"
    property string countryCode: "SA"
    property int refreshMinutes: 15

    // ===== General State =====
    property bool loading: true
    property string errorText: ""

    // ===== Current Weather =====
    property int tempNow: 0
    property int feelsLike: 0
    property string desc: ""
    property int humidity: 0
    property string wind: ""
    property string precip: ""
    property string weatherState: "clear"
    property int weatherCode: -1
    property bool isDay: true

    // ===== Location =====
    property string resolvedCityName: city
    property string resolvedCountryCode: countryCode

    // ===== Sunrise / Sunset =====
    property string sunrise: ""
    property string sunset: ""

    // ===== Compatibility layer =====
    readonly property string weatherText: desc !== "" ? desc : "Loading weather..."
    readonly property int temperature: tempNow
    readonly property int windSpeed: parseInt(String(wind).replace(/[^0-9\-]/g, "")) || 0
    readonly property string weatherEmoji: emojiFromCode(weatherCode, isDay)
    readonly property int tempHigh: forecastDays.length > 0 ? (forecastDays[0].maxTemp || 0) : 0
    readonly property int tempLow: forecastDays.length > 0 ? (forecastDays[0].minTemp || 0) : 0

    // ===== Hourly =====
    property var hourlyTemps: []
    property var hourlyRain: []
    property var hourlyWind: []
    property var hourlyLabels: []
    property var hourlyCodes: []
    property var hourlyIsDay: []
    property var hourlyEmojis: []

    // ===== 7-day forecast =====
    property var forecastDays: []

    // ===== Helpers =====
    function resolveState(text) {
        const s = String(text || "").toLowerCase()
        if (s.includes("clear") || s.includes("sun") || s.includes("sunny")) return "clear"
        if (s.includes("thunder") || s.includes("storm")) return "stormy"
        if (s.includes("rain") || s.includes("drizzle") || s.includes("shower")) return "rainy"
        if (s.includes("snow") || s.includes("ice") || s.includes("blizzard")) return "snowy"
        if (s.includes("cloud") || s.includes("overcast")) return "cloudy"
        if (s.includes("fog") || s.includes("mist")) return "foggy"
        return "other"
    }

    function emojiFromCode(code, isDaytime) {
        switch (code) {
        case 0:
            return isDaytime ? "☀️" : "🌙"
        case 1:
            return isDaytime ? "🌤️" : "🌙"
        case 2:
            return isDaytime ? "⛅" : "☁️"
        case 3:
            return "☁️"
        case 45:
        case 48:
            return "🌫️"
        case 51:
        case 53:
        case 55:
            return "🌦️"
        case 56:
        case 57:
            return "🌧️"
        case 61:
        case 63:
        case 65:
            return "🌧️"
        case 66:
        case 67:
            return "🌧️"
        case 71:
        case 73:
        case 75:
        case 77:
            return "❄️"
        case 80:
        case 81:
        case 82:
            return "🌦️"
        case 85:
        case 86:
            return "🌨️"
        case 95:
        case 96:
        case 99:
            return "⛈️"
        default:
            return isDaytime ? "🌤️" : "🌙"
        }
    }

    function weatherMeta(code) {
        switch (code) {
        case 0:  return { text: "Clear sky",        state: "clear" }
        case 1:  return { text: "Mainly clear",     state: "clear" }
        case 2:  return { text: "Partly cloudy",    state: "cloudy" }
        case 3:  return { text: "Cloudy",           state: "cloudy" }
        case 45:
        case 48: return { text: "Fog",              state: "foggy" }
        case 51:
        case 53:
        case 55: return { text: "Drizzle",          state: "rainy" }
        case 56:
        case 57: return { text: "Freezing drizzle", state: "rainy" }
        case 61:
        case 63:
        case 65: return { text: "Rain",             state: "rainy" }
        case 66:
        case 67: return { text: "Freezing rain",    state: "rainy" }
        case 71:
        case 73:
        case 75:
        case 77: return { text: "Snow",             state: "snowy" }
        case 80:
        case 81:
        case 82: return { text: "Rain showers",     state: "rainy" }
        case 85:
        case 86: return { text: "Snow showers",     state: "snowy" }
        case 95:
        case 96:
        case 99: return { text: "Thunderstorm",     state: "stormy" }
        default: return { text: "Unknown",          state: "other" }
        }
    }

    function hourLabel(hour24) {
        if (hour24 === 0) return "12 ص"
        if (hour24 < 12) return hour24 + " ص"
        if (hour24 === 12) return "12 م"
        return (hour24 - 12) + " م"
    }

    function formatSunTime(isoStr) {
        if (!isoStr) return ""
        const d = new Date(isoStr)
        const h = d.getHours()
        const m = String(d.getMinutes()).padStart(2, "0")
        return (h % 12 || 12) + ":" + m + (h < 12 ? " ص" : " م")
    }

    function applyCurrentFromOpenMeteo(data) {
        if (!data.current)
            throw new Error("Invalid current payload")

        const meta = weatherMeta(data.current.weather_code)

        weatherCode  = data.current.weather_code
        tempNow      = Math.round(data.current.temperature_2m || 0)
        feelsLike    = Math.round(data.current.apparent_temperature || 0)
        humidity     = Math.round(data.current.relative_humidity_2m || 0)
        wind         = Math.round(data.current.wind_speed_10m || 0) + " km/h"
        isDay        = (data.current.is_day ?? 1) === 1
        desc         = meta.text
        weatherState = meta.state
    }

    function applyDailyFromOpenMeteo(data) {
        if (!data.daily)
            throw new Error("Invalid daily payload")

        const times = data.daily.time || []
        const maxs = data.daily.temperature_2m_max || []
        const mins = data.daily.temperature_2m_min || []
        const codes = data.daily.weather_code || []
        const sunrises = data.daily.sunrise || []
        const sunsets = data.daily.sunset || []

        sunrise = formatSunTime(sunrises[0])
        sunset = formatSunTime(sunsets[0])

        const dayNamesAr = ["الأحد", "الاثنين", "الثلاثاء", "الأربعاء", "الخميس", "الجمعة", "السبت"]
        const today = new Date()
        let days = []

        for (let i = 0; i < times.length && i < 7; i++) {
            const date = new Date(today)
            date.setDate(today.getDate() + i)

            const dayName = i === 0 ? "اليوم"
                          : i === 1 ? "الغد"
                          : dayNamesAr[date.getDay()]

            const code = codes[i] ?? -1
            const meta = weatherMeta(code)

            days.push({
                day: dayName,
                maxTemp: Math.round(maxs[i] || 0),
                minTemp: Math.round(mins[i] || 0),
                desc: meta.text,
                state: meta.state,
                code: code,
                isDay: true,
                emoji: emojiFromCode(code, true)
            })
        }

        forecastDays = days
    }

    function applyHourlyFromOpenMeteo(data) {
        if (!data.hourly)
            throw new Error("Invalid hourly payload")

        const times = data.hourly.time || []
        const temps = data.hourly.temperature_2m || []
        const rain = data.hourly.precipitation_probability || []
        const winds = data.hourly.wind_speed_10m || []
        const codes = data.hourly.weather_code || []
        const isDayArr = data.hourly.is_day || []

        let outTemps = []
        let outRain = []
        let outWind = []
        let outLabels = []
        let outCodes = []
        let outIsDay = []
        let outEmojis = []

        for (let i = 0; i < times.length && outTemps.length < 8; i += 3) {
            const iso = String(times[i] || "")
            const hour = parseInt(iso.slice(11, 13)) || 0
            const code = codes[i] ?? -1
            const isDaytime = (isDayArr[i] ?? (hour >= 6 && hour < 18 ? 1 : 0)) === 1

            outLabels.push(hourLabel(hour))
            outTemps.push(Math.round(temps[i] || 0))
            outRain.push(Math.round(rain[i] || 0))
            outWind.push(Math.round(winds[i] || 0))
            outCodes.push(code)
            outIsDay.push(isDaytime)
            outEmojis.push(emojiFromCode(code, isDaytime))
        }

        hourlyTemps = outTemps
        hourlyRain = outRain
        hourlyWind = outWind
        hourlyLabels = outLabels
        hourlyCodes = outCodes
        hourlyIsDay = outIsDay
        hourlyEmojis = outEmojis
    }

    function updateFromJson(raw) {
        const data = JSON.parse(raw)

        applyCurrentFromOpenMeteo(data)
        applyDailyFromOpenMeteo(data)
        applyHourlyFromOpenMeteo(data)

        loading = false
        errorText = ""
    }

    function refresh() {
        loading = true
        errorText = ""
        weatherProc.running = false
        weatherProc.running = true
    }

    Timer {
        interval: Math.max(1, weatherService.refreshMinutes) * 60 * 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: weatherService.refresh()
    }

    Process {
        id: weatherProc

        command: [
            "bash", "-lc",
            "CITY=" + JSON.stringify(weatherService.city) + "; " +
            "COUNTRY=" + JSON.stringify(weatherService.countryCode) + "; " +
            "GEO=$(curl -fsSL --get 'https://geocoding-api.open-meteo.com/v1/search' " +
            "--data-urlencode \"name=$CITY\" " +
            "--data-urlencode \"count=1\" " +
            "--data-urlencode \"language=en\" " +
            "--data-urlencode \"format=json\"); " +

            "LAT=$(printf '%s' \"$GEO\" | python3 -c 'import sys, json; d=json.load(sys.stdin); r=d.get(\"results\") or [{}]; print(r[0].get(\"latitude\", \"\"))'); " +
            "LON=$(printf '%s' \"$GEO\" | python3 -c 'import sys, json; d=json.load(sys.stdin); r=d.get(\"results\") or [{}]; print(r[0].get(\"longitude\", \"\"))'); " +
            "NAME=$(printf '%s' \"$GEO\" | python3 -c 'import sys, json; d=json.load(sys.stdin); r=d.get(\"results\") or [{}]; print(r[0].get(\"name\", " + JSON.stringify(weatherService.city) + "))'); " +
            "CC=$(printf '%s' \"$GEO\" | python3 -c 'import sys, json; d=json.load(sys.stdin); r=d.get(\"results\") or [{}]; print(r[0].get(\"country_code\", " + JSON.stringify(weatherService.countryCode) + "))'); " +

            "[ -z \"$LAT\" ] && exit 1; " +
            "printf '%s\\n' \"$NAME|$CC\"; " +

            "curl -fsSL --get 'https://api.open-meteo.com/v1/forecast' " +
            "--data-urlencode \"latitude=$LAT\" " +
            "--data-urlencode \"longitude=$LON\" " +
            "--data-urlencode 'current=temperature_2m,apparent_temperature,relative_humidity_2m,weather_code,wind_speed_10m,is_day' " +
            "--data-urlencode 'hourly=temperature_2m,precipitation_probability,wind_speed_10m,weather_code,is_day' " +
            "--data-urlencode 'daily=weather_code,temperature_2m_max,temperature_2m_min,sunrise,sunset' " +
            "--data-urlencode 'forecast_days=7' " +
            "--data-urlencode 'timezone=auto'"
        ]

        stdout: SplitParser {
            onRead: data => {
                try {
                    const txt = String(data).trim()
                    const nl = txt.indexOf("\n")

                    if (nl > 0) {
                        const header = txt.slice(0, nl).split("|")
                        if (header.length >= 2) {
                            weatherService.resolvedCityName = header[0]
                            weatherService.resolvedCountryCode = header[1]
                        }
                        weatherService.updateFromJson(txt.slice(nl + 1))
                    } else if (txt.startsWith("{")) {
                        weatherService.updateFromJson(txt)
                    }
                } catch (e) {
                    weatherService.loading = false
                    weatherService.errorText = "Weather parse error"
                    console.warn("WeatherService parse error:", e)
                }
            }
        }

        onExited: exitCode => {
            if (exitCode !== 0) {
                weatherService.loading = false
                weatherService.errorText = "Weather unavailable"
                weatherService.desc = "Weather unavailable"
            }
        }
    }
}