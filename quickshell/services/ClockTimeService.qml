// ClockTimeService.qml
pragma Singleton

import QtQuick
import Quickshell
import qs.services
import qs.modules

Singleton {
    id: root

    // ─────────────────────────────────────────────
    // الوقت الحالي
    // ─────────────────────────────────────────────
    property date now: new Date()

    // ─────────────────────────────────────────────
    // القيم الخام
    // ─────────────────────────────────────────────
    readonly property int year: now.getFullYear()
    readonly property int month: now.getMonth()
    readonly property int dayOfMonth: now.getDate()
    readonly property int dayOfWeek: now.getDay()

    readonly property int hour24: now.getHours()
    readonly property int hour12: hour24 % 12 === 0 ? 12 : hour24 % 12
    readonly property int minute: now.getMinutes()
    readonly property int second: now.getSeconds()
    readonly property int millisecond: now.getMilliseconds()

    readonly property bool isPm: hour24 >= 12
    readonly property bool isAm: !isPm
    readonly property string amPm: isPm ? "PM" : "AM"

    // ─────────────────────────────────────────────
    // الاعتماد على SettingsManager مباشرة
    // ─────────────────────────────────────────────
    readonly property bool use24Hour: SettingsManager.clock24h
    property bool showAmPm: true //SettingsManager.clockShowAmPm  // ✅ خاصية التحكم بعرض AM/PM

    // النمط يتأثر بكلا الإعدادين:
    // - في وضع 24h: AM/PM لا معنى له أصلاً
    // - في وضع 12h: يمكن إخفاؤه عبر showAmPm
    readonly property string clockPattern: use24Hour ? "HH:mm" : (showAmPm ? "hh:mm AP" : "hh:mm")
    readonly property string datePattern: SettingsManager.dateFormat

    // ─────────────────────────────────────────────
    // زوايا الحركة للساعة التناظرية
    // ─────────────────────────────────────────────
    readonly property real sweepSecond: second + millisecond / 1000.0
    readonly property real sweepMinute: minute + sweepSecond / 60.0
    readonly property real sweepHour: hour12 + sweepMinute / 60.0

    // ─────────────────────────────────────────────
    // أجزاء الوقت
    // ─────────────────────────────────────────────
    readonly property string hour24Text: Qt.formatTime(now, "HH")
    readonly property string hour12Text: hour12 < 10 ? "0" + hour12 : hour12.toString()
    readonly property string minuteText: Qt.formatTime(now, "mm")
    readonly property string secondText: Qt.formatTime(now, "ss")

    // ─────────────────────────────────────────────
    // صيغ جاهزة أساسية
    // ─────────────────────────────────────────────
    readonly property string time24: Qt.formatTime(now, "HH:mm")
    readonly property string time24WithSeconds: Qt.formatTime(now, "HH:mm:ss")
    readonly property string time12: Qt.formatTime(now, "hh:mm AP")
    readonly property string time12WithSeconds: Qt.formatTime(now, "hh:mm:ss AP")

    // ─────────────────────────────────────────────
    // صيغ العرض العامة المرتبطة بالإعدادات
    // ─────────────────────────────────────────────
    readonly property string displayTime: Qt.formatTime(now, clockPattern)
    readonly property string displayDate: Qt.formatDate(now, datePattern)

    // ─────────────────────────────────────────────
    // صيغ خاصة بالويدجتات
    // ─────────────────────────────────────────────
    readonly property string digitalHourText: use24Hour ? hour24Text : hour12Text
    readonly property string digitalMinuteText: Qt.formatTime(now, "mm")

    // ✅ amPmVisible: القيمة الفعلية المعروضة بعد مراعاة كلا الإعدادين
    readonly property string amPmVisible: (!use24Hour && showAmPm) ? amPm : ""

    readonly property string digitalTimeStacked: {
        if (use24Hour)
            return digitalHourText + "\n" + digitalMinuteText
        if (showAmPm)
            return digitalHourText + "\n" + digitalMinuteText /*+ "\n" + amPm*/
        return digitalHourText + "\n" + digitalMinuteText
    }

    readonly property string bigHour: digitalHourText
    readonly property string bigMinute: digitalMinuteText

    readonly property string dayName: Qt.formatDate(now, "dddd")
    readonly property string shortDayName: Qt.formatDate(now, "ddd")
    readonly property string dateStr: Qt.formatDate(now, "d MMMM yyyy")
    readonly property string shortDateStr: Qt.formatDate(now, "dd/MM/yyyy")
    readonly property string monthName: Qt.formatDate(now, "MMMM")
    readonly property string yearText: Qt.formatDate(now, "yyyy")

    readonly property string widgetDateLine: Qt.formatDate(now, "dddd · d MMM")
    readonly property string dashboardDateLine: Qt.formatDate(now, "ddd · d MMM")
    readonly property string clockBadgeText: displayTime
    readonly property string dateBadgeText: displayDate

    // ─────────────────────────────────────────────
    // دوال عامة للتنسيق
    // ─────────────────────────────────────────────
    function formatTime(pattern) { return Qt.formatTime(now, pattern) }
    function formatDate(pattern) { return Qt.formatDate(now, pattern) }
    function formatDateTime(pattern) { return Qt.formatDateTime(now, pattern) }

    // ─────────────────────────────────────────────
    // دوال مساعدة للويدجتات
    // ─────────────────────────────────────────────
    function formattedTime() { return Qt.formatTime(now, clockPattern) }
    function formattedDate() { return Qt.formatDate(now, datePattern) }
    function hourTextForCurrentMode() { return use24Hour ? hour24Text : hour12Text }
    function minuteTextValue() { return Qt.formatTime(now, "mm") }
    function secondTextValue() { return Qt.formatTime(now, "ss") }

    // ✅ timeStacked يراعي showAmPm
    function timeStacked() {
        const h = hourTextForCurrentMode()
        const m = minuteTextValue()
        if (use24Hour) return h + "\n" + m
        if (showAmPm)  return h + "\n" + m + "\n" + amPm
        return h + "\n" + m
    }

    function isSameDay(dateObj) {
        return dateObj
            && dateObj.getFullYear() === year
            && dateObj.getMonth()    === month
            && dateObj.getDate()     === dayOfMonth
    }

    // ─────────────────────────────────────────────
    // التحديث المركزي
    // ─────────────────────────────────────────────
    Timer {
        interval: 16
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.now = new Date()
    }
}