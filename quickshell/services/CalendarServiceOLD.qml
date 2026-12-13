// CalendarModel.qml
pragma Singleton

import QtQuick
import Quickshell

Singleton {
    id: root

    // ── الحالة الأساسية ───────────────────────────────────────
    readonly property date today:        new Date()
    property      date    displayDate:   new Date()
    property      int     selectedDay:   today.getDate()
    property      int     slideDir:      1

    // ── دوال حسابية خالصة ────────────────────────────────────
    function daysInMonth(month, year):  int  { return new Date(year, month + 1, 0).getDate() }
    function firstDayOfMonth(month, year): int { return new Date(year, month, 1).getDay()    }

    // ── خصائص مشتقة (computed) ───────────────────────────────
    readonly property int  currentMonth: displayDate.getMonth()
    readonly property int  currentYear:  displayDate.getFullYear()
    readonly property int  totalDays:    daysInMonth(currentMonth, currentYear)
    readonly property int  startOffset:  firstDayOfMonth(currentMonth, currentYear)

    readonly property string monthName:
        displayDate.toLocaleDateString(Qt.locale("ar_SA"), "MMMM")

    readonly property string todayFormatted:
        today.toLocaleDateString(Qt.locale("ar_SA"), "dddd، d MMMM")

    // ── التنقل بين الأشهر ────────────────────────────────────
    function goNext() {
        slideDir = 1
        _advance(1)
    }

    function goPrev() {
        slideDir = -1
        _advance(-1)
    }

    function goToday() {
        slideDir = 0
        displayDate  = new Date()
        selectedDay  = today.getDate()
    }

    function selectDay(day: int) {
        selectedDay = day
    }

    // ── تحقق من اليوم ────────────────────────────────────────
    function isToday(day: int): bool {
        return day === today.getDate()
            && currentMonth === today.getMonth()
            && currentYear  === today.getFullYear()
    }

    function isSelected(day: int): bool {
        return day === selectedDay
    }

    // ── داخلي ─────────────────────────────────────────────────
    function _advance(delta: int) {
        displayDate = new Date(currentYear, currentMonth + delta, 1)
        selectedDay = -1
    }
}