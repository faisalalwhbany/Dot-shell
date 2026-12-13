pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    // ── إعدادات الموقع والحساب ──
    property string cityName: "Rabigh"
    property double latitude: 22.79946
    property double longitude: 39.03325
    property int method: 4 // أم القرى
    property string timezone: "Asia/Riyadh"
    property string tune: ""
    property int refreshMinutes: 30

    // ── تفضيلات المستخدم التفاعلية ──
    property bool use24Hour: false
    property bool notificationsEnabled: true
    property string cachePath: "/tmp/nucleus_prayer_cache.json"

    // ── إعدادات الإقامة (بالدقائق لكل صلاة) ──
    readonly property var iqamahOffsets: ({
        "Fajr": 20,
        "Sunrise": 0,
        "Dhuhr": 15,
        "Asr": 15,
        "Maghrib": 10,
        "Isha": 20
    })

    // ── حالة الخدمة ──
    property bool loading: false
    property string errorText: ""
    property string lastUpdated: ""

    // ── التاريخ الهجري والميلادي ──
    property string hijriDate: ""
    property string hijriDay: ""
    property string hijriMonth: ""
    property string hijriYear: ""
    property string hijriWeekday: ""

    // ── أوقات الصلوات الأساسية (12 ساعة) ──
    property string fajr: ""
    property string sunrise: ""
    property string dhuhr: ""
    property string asr: ""
    property string maghrib: ""
    property string isha: ""

    // ── أوقات إسلامية إضافية (السحر / منتصف الليل / الإمساك) ──
    property string imsak: ""
    property string midnight: ""
    property string lastThird: ""

    // ── حالة الصلاة القادمة والحالية والتقدم ──
    property string currentPrayer: ""
    property string nextPrayer: ""
    property string nextPrayerTime: ""
    property int minutesToNext: 0
    property int secondsToNext: 0
    property double progressToNext: 0.0 // من 0.0 إلى 1.0
    property string remainingText: ""

    // ── حالة الإقامة ──
    property bool inIqamahWindow: false
    property int iqamahMinutesRemaining: 0
    property string iqamahRemainingText: ""

    readonly property var prayerOrder: ["Fajr", "Sunrise", "Dhuhr", "Asr", "Maghrib", "Isha"]
    readonly property var prayerNames: ({
        "Fajr": "الفجر",
        "Sunrise": "الشروق",
        "Dhuhr": "الظهر",
        "Asr": "العصر",
        "Maghrib": "المغرب",
        "Isha": "العشاء"
    })
    readonly property var prayerIcons: ({
        "Fajr": "wb_twilight",
        "Sunrise": "wb_sunny",
        "Dhuhr": "light_mode",
        "Asr": "routine",
        "Maghrib": "wb_twilight",
        "Isha": "bedtime"
    })

    readonly property var timingsMap: ({
        "Fajr": fajr,
        "Sunrise": sunrise,
        "Dhuhr": dhuhr,
        "Asr": asr,
        "Maghrib": maghrib,
        "Isha": isha
    })

    readonly property var prayerDisplayModel: buildPrayerDisplayModel()

    // متغير داخلي لمنع تكرار الإشعار في نفس الدقيقة
    property string _lastNotifiedKey: ""

    function endpointUrl() {
        var url = "https://api.aladhan.com/v1/timings?latitude=" + encodeURIComponent(latitude)
                + "&longitude=" + encodeURIComponent(longitude)
                + "&method=" + encodeURIComponent(method)
                + "&timezonestring=" + encodeURIComponent(timezone)
        if (tune.length > 0)
            url += "&tune=" + encodeURIComponent(tune)
        return url
    }

    function cleanTime(value) {
        if (!value || typeof value !== "string")
            return ""

        var match = value.match(/(\d{1,2}):(\d{2})/)
        if (!match)
            return value

        var hour = parseInt(match[1])
        var minute = match[2]
        var suffix = hour >= 12 ? "PM" : "AM"
        hour = hour % 12
        if (hour === 0)
            hour = 12
        return hour + ":" + minute + " " + suffix
    }

    function to24Hour(time12) {
        if (!time12 || typeof time12 !== "string")
            return ""

        var match = time12.match(/(\d{1,2}):(\d{2})\s*(AM|PM)/i)
        if (!match)
            return time12

        var hours = parseInt(match[1])
        var minutes = match[2]
        var period = match[3].toUpperCase()

        if (period === "AM") {
            if (hours === 12)
                hours = 0
        } else if (hours !== 12) {
            hours += 12
        }

        return (hours < 10 ? "0" + hours : String(hours)) + ":" + minutes
    }

    function formatTimeForUser(time12) {
        if (!time12) return ""
        return use24Hour ? to24Hour(time12) : time12
    }

    function parse12HourTime(timeString) {
        if (!timeString || typeof timeString !== "string")
            return -1

        var match = timeString.match(/(\d{1,2}):(\d{2})\s*(AM|PM)/i)
        if (!match)
            return -1

        var h = parseInt(match[1])
        var m = parseInt(match[2])
        var ap = match[3].toUpperCase()

        if (ap === "AM") {
            if (h === 12)
                h = 0
        } else if (ap === "PM") {
            if (h !== 12)
                h += 12
        }

        return h * 60 + m
    }

    function minutesTo12Hour(totalMinutes) {
        var norm = ((totalMinutes % 1440) + 1440) % 1440
        var h24 = Math.floor(norm / 60)
        var m = Math.floor(norm % 60)
        var suffix = h24 >= 12 ? "PM" : "AM"
        var h12 = h24 % 12
        if (h12 === 0) h12 = 12
        var mStr = m < 10 ? "0" + m : String(m)
        return h12 + ":" + mStr + " " + suffix
    }

    function computeNightTimes() {
        var maghribMin = parse12HourTime(maghrib)
        var fajrMin = parse12HourTime(fajr)
        if (maghribMin < 0 || fajrMin < 0) return

        var nightDuration = (1440 - maghribMin) + fajrMin
        var midMin = maghribMin + Math.floor(nightDuration / 2)
        var lastThirdMin = maghribMin + Math.floor((nightDuration * 2) / 3)
        var imsakMin = fajrMin - 10

        midnight = minutesTo12Hour(midMin)
        lastThird = minutesTo12Hour(lastThirdMin)
        if (!imsak) imsak = minutesTo12Hour(imsakMin)
    }

    function buildHijriString(hijri) {
        if (!hijri)
            return ""

        var day = hijri.day
        var monthAr = hijri.month ? (hijri.month.ar || hijri.month.en) : ""
        var year = hijri.year
        return day + " " + monthAr + " " + year + " هـ"
    }

    function buildPrayerDisplayModel() {
        return prayerOrder.map(function(name) {
            var raw12 = timingsMap[name] || ""
            var raw24 = to24Hour(raw12)
            return {
                key: name,
                name: prayerNames[name],
                icon: prayerIcons[name],
                time12: raw12,
                time24: raw24,
                displayTime: use24Hour ? raw24 : raw12,
                iqamahOffset: iqamahOffsets[name] || 0
            }
        })
    }

    function formatRemainingTime(totalMinutes) {
        if (totalMinutes <= 0)
            return "الآن"
        var h = Math.floor(totalMinutes / 60)
        var m = totalMinutes % 60
        return h > 0 ? (h + "h " + m + "m") : (m + "m")
    }

    function sendNotification(title, body, urgency) {
        if (!notificationsEnabled) return
        notifyProc.command = [
            "notify-send",
            "-a", "مواقيت الصلاة",
            "-u", urgency || "normal",
            "-i", "mosque",
            title,
            body
        ]
        notifyProc.running = true
    }

    function toggleFormat() {
        use24Hour = !use24Hour
    }

    function toggleNotifications() {
        notificationsEnabled = !notificationsEnabled
    }

    function resetStateWithError(message) {
        loading = false
        errorText = message
    }

    function refreshDerivedState() {
        var now = new Date()
        var nowMinutes = now.getHours() * 60 + now.getMinutes()
        var nowSeconds = nowMinutes * 60 + now.getSeconds()

        var foundNextIdx = -1
        for (var i = 0; i < prayerOrder.length; i++) {
            var name = prayerOrder[i]
            var prayerMinutes = parse12HourTime(timingsMap[name])
            if (prayerMinutes >= 0 && prayerMinutes > nowMinutes) {
                foundNextIdx = i
                break
            }
        }

        var nextName = ""
        var prevName = ""
        var nextMins = 0
        var prevMins = 0

        if (foundNextIdx >= 0) {
            nextName = prayerOrder[foundNextIdx]
            nextMins = parse12HourTime(timingsMap[nextName])
            if (foundNextIdx > 0) {
                prevName = prayerOrder[foundNextIdx - 1]
                prevMins = parse12HourTime(timingsMap[prevName])
            } else {
                prevName = "Isha"
                var ishaM = parse12HourTime(timingsMap["Isha"])
                prevMins = ishaM >= 0 ? ishaM - 1440 : 0
            }
        } else {
            var fajrMinutes = parse12HourTime(timingsMap["Fajr"])
            if (fajrMinutes < 0) {
                nextPrayer = ""
                currentPrayer = ""
                nextPrayerTime = ""
                minutesToNext = 0
                progressToNext = 0
                remainingText = ""
                inIqamahWindow = false
                return
            }
            nextName = "Fajr"
            nextMins = fajrMinutes + 1440
            prevName = "Isha"
            prevMins = parse12HourTime(timingsMap["Isha"])
        }

        currentPrayer = prevName
        nextPrayer = nextName
        nextPrayerTime = formatTimeForUser(timingsMap[nextName])
        minutesToNext = nextMins - nowMinutes
        secondsToNext = (nextMins * 60) - nowSeconds
        remainingText = formatRemainingTime(minutesToNext)

        // حساب نسبة التقدم بين الصلاة السابقة والقادمة
        var totalSpanSeconds = (nextMins - prevMins) * 60
        var elapsedSeconds = nowSeconds - (prevMins * 60)
        if (totalSpanSeconds > 0) {
            progressToNext = Math.max(0.0, Math.min(1.0, elapsedSeconds / totalSpanSeconds))
        } else {
            progressToNext = 0.0
        }

        // فحص نافذة الإقامة للصلاة الحالية
        var iqamahWait = iqamahOffsets[prevName] || 0
        var elapsedMinutesSincePrev = nowMinutes - prevMins
        if (iqamahWait > 0 && elapsedMinutesSincePrev >= 0 && elapsedMinutesSincePrev < iqamahWait) {
            inIqamahWindow = true
            iqamahMinutesRemaining = iqamahWait - elapsedMinutesSincePrev
            iqamahRemainingText = "الإقامة بعد " + iqamahMinutesRemaining + " د"
        } else {
            inIqamahWindow = false
            iqamahMinutesRemaining = 0
            iqamahRemainingText = ""
        }

        // إشعارات الأذان والاقتراب
        var notifyTag = nextName + "_" + minutesToNext + "_" + now.getDate()
        if (_lastNotifiedKey !== notifyTag) {
            if (minutesToNext === 10 && nextName !== "Sunrise") {
                _lastNotifiedKey = notifyTag
                sendNotification("اقترب موعد صلاة " + prayerNames[nextName], "متبقي 10 دقائق على الأذان (" + nextPrayerTime + ")", "normal")
            } else if (minutesToNext === 1) {
                _lastNotifiedKey = notifyTag
                sendNotification("أذان " + prayerNames[nextName], "يحين بعد دقيقة واحدة في " + cityName, "critical")
            }
        }
    }

    function isPastPrayer(name) {
        if (!nextPrayer)
            return false

        var nextIdx = prayerOrder.indexOf(nextPrayer)
        var myIdx = prayerOrder.indexOf(name)
        if (nextIdx === -1 || myIdx === -1)
            return false

        if (nextPrayer === "Fajr") {
            var now = new Date()
            var nowMinutes = now.getHours() * 60 + now.getMinutes()
            var fajrMinutes = parse12HourTime(timingsMap["Fajr"])
            if (fajrMinutes >= 0 && nowMinutes < fajrMinutes)
                return false
            return true
        }

        return myIdx < nextIdx
    }

    function applyResponse(responseText, fromCache) {
        try {
            var json = JSON.parse(responseText)
            if (!json || !json.data) {
                if (!fromCache) resetStateWithError("Invalid prayer response")
                return
            }

            var timings = json.data.timings
            var hijri = json.data.date && json.data.date.hijri ? json.data.date.hijri : null

            fajr = cleanTime(timings.Fajr)
            sunrise = cleanTime(timings.Sunrise)
            dhuhr = cleanTime(timings.Dhuhr)
            asr = cleanTime(timings.Asr)
            maghrib = cleanTime(timings.Maghrib)
            isha = cleanTime(timings.Isha)
            imsak = cleanTime(timings.Imsak)

            computeNightTimes()

            hijriDay = hijri ? hijri.day : ""
            hijriMonth = hijri && hijri.month ? (hijri.month.ar || hijri.month.en) : ""
            hijriYear = hijri ? hijri.year : ""
            hijriWeekday = hijri && hijri.weekday ? (hijri.weekday.ar || "") : ""
            hijriDate = buildHijriString(hijri)

            var now = new Date()
            lastUpdated = (now.getHours() < 10 ? "0" : "") + now.getHours() + ":"
                        + (now.getMinutes() < 10 ? "0" : "") + now.getMinutes()

            refreshDerivedState()
            errorText = ""
            loading = false

            if (!fromCache) {
                cacheWriter.command = ["sh", "-c", "cat > " + root.cachePath + " << 'EOF'\n" + responseText + "\nEOF"]
                cacheWriter.running = true
            }
        } catch (e) {
            if (!fromCache) resetStateWithError("Failed to parse AlAdhan response")
        }
    }

    function refresh() {
        if (request.running)
            return
        loading = true
        errorText = ""
        request.command = ["curl", "-sL", "--max-time", "10", root.endpointUrl()]
        request.running = true
    }

    Process {
        id: cacheReader
        command: ["cat", root.cachePath]
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                if (text && text.trim().length > 0 && root.fajr === "") {
                    root.applyResponse(text, true)
                }
            }
        }
    }

    Process {
        id: cacheWriter
        running: false
    }

    Process {
        id: notifyProc
        running: false
    }

    Process {
        id: request
        command: ["curl", "-sL", "--max-time", "10", root.endpointUrl()]
        running: false

        stdout: StdioCollector {
            onStreamFinished: {
                if (text && text.trim().length > 0) {
                    root.applyResponse(text, false)
                } else {
                    root.resetStateWithError("Network timeout or empty response")
                }
            }
        }
    }

    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: root.refreshDerivedState()
    }

    Timer {
        interval: root.refreshMinutes * 60 * 1000
        running: true
        repeat: true
        onTriggered: root.refresh()
    }

    Component.onCompleted: {
        cacheReader.running = true
        root.refresh()
    }
}