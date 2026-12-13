pragma Singleton

import QtQuick
import Quickshell

Singleton {
    id: root

    readonly property date today: new Date()
    readonly property int todayDay: today.getDate()
    readonly property int todayMonth: today.getMonth()
    readonly property int todayYear: today.getFullYear()

    property int displayMonth: todayMonth
    property int currentYear: todayYear
    property int selectedDay: todayDay
    property int selectedMonth: todayMonth
    property int selectedYear: todayYear
    property int slideDir: 0

    readonly property date displayDate: new Date(currentYear, displayMonth, 1)
    readonly property string monthName: monthNames[displayMonth]
    readonly property int startOffset: firstWeekday(currentYear, displayMonth)
    readonly property int totalDays: daysInMonth(currentYear, displayMonth)

    readonly property var monthNames: [
        "January", "February", "March", "April", "May", "June",
        "July", "August", "September", "October", "November", "December"
    ]
    readonly property var monthShort: [
        "Jan", "Feb", "Mar", "Apr", "May", "Jun",
        "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"
    ]
    readonly property var dayLetters: ["S", "M", "T", "W", "T", "F", "S"]
    readonly property var dayNames: ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"]

    function firstWeekday(year, month) {
        return new Date(year, month, 1).getDay()
    }

    function daysInMonth(year, month) {
        return new Date(year, month + 1, 0).getDate()
    }

    function previousMonth(month) {
        return month === 0 ? 11 : month - 1
    }

    function nextMonth(month) {
        return month === 11 ? 0 : month + 1
    }

    function previousYear(year, month) {
        return month === 0 ? year - 1 : year
    }

    function nextYear(year, month) {
        return month === 11 ? year + 1 : year
    }

    function selectedWeekday(year, month, day) {
        return new Date(year, month, day).getDay()
    }

    function isToday(day, month, year) {
        return day === todayDay && month === todayMonth && year === todayYear
    }

    function isCurrentMonth(month, year) {
        return month === todayMonth && year === todayYear
    }

    function monthLabel(month, year) {
        return monthNames[month] + " " + year
    }

    function shortDate(month, day, year) {
        return monthShort[month] + " " + day + ", " + year
    }

    function isTodayInDisplay(day) {
        return isToday(day, displayMonth, currentYear)
    }

    function isSelected(day) {
        return day === selectedDay && displayMonth === selectedMonth && currentYear === selectedYear
    }

    function selectDay(day) {
        selectedDay = day
        selectedMonth = displayMonth
        selectedYear = currentYear
    }

    function goPrev() {
        slideDir = -1
        currentYear = previousYear(currentYear, displayMonth)
        displayMonth = previousMonth(displayMonth)
    }

    function goNext() {
        slideDir = 1
        currentYear = nextYear(currentYear, displayMonth)
        displayMonth = nextMonth(displayMonth)
    }

    function goToday() {
        slideDir = displayMonth === todayMonth && currentYear === todayYear ? 0 : (new Date(currentYear, displayMonth, 1) > new Date(todayYear, todayMonth, 1) ? -1 : 1)
        displayMonth = todayMonth
        currentYear = todayYear
        selectedDay = todayDay
        selectedMonth = todayMonth
        selectedYear = todayYear
    }

    function getCellData(displayYear, month, index) {
        let firstDay = firstWeekday(displayYear, month)
        let currentDays = daysInMonth(displayYear, month)
        let previousMonthValue = previousMonth(month)
        let previousYearValue = previousYear(displayYear, month)
        let previousDays = daysInMonth(previousYearValue, previousMonthValue)

        if (index < firstDay) {
            return {
                day: previousDays - firstDay + index + 1,
                isCurrentMonth: false,
                monthOffset: -1,
                month: previousMonthValue,
                year: previousYearValue
            }
        }

        if (index < firstDay + currentDays) {
            return {
                day: index - firstDay + 1,
                isCurrentMonth: true,
                monthOffset: 0,
                month: month,
                year: displayYear
            }
        }

        return {
            day: index - firstDay - currentDays + 1,
            isCurrentMonth: false,
            monthOffset: 1,
            month: nextMonth(month),
            year: nextYear(displayYear, month)
        }
    }
}