pragma Singleton

import QtQuick
import Quickshell
import qs.themes 1.0

Singleton {
    id: root

    readonly property var monthNames: [
        "محرم", "صفر", "ربيع الأول", "ربيع الآخر",
        "جمادى الأولى", "جمادى الآخرة", "رجب", "شعبان",
        "رمضان", "شوال", "ذو القعدة", "ذو الحجة"
    ]

    readonly property var monthShort: [
        "محرم", "صفر", "ربيع١", "ربيع٢",
        "جمادى١", "جمادى٢", "رجب", "شعبان",
        "رمضان", "شوال", "ذو القعدة", "ذو الحجة"
    ]

    readonly property var dayNames: [
        "الأحد", "الإثنين", "الثلاثاء", "الأربعاء", "الخميس", "الجمعة", "السبت"
    ]

    readonly property var dayLetters: ["ح", "ن", "ث", "ر", "خ", "ج", "س"]

    property int slideDir: 0

    readonly property var _todayHijri: _toHijri(new Date())
    readonly property int todayDay: _todayHijri.d
    readonly property int todayMonth: _todayHijri.m - 1
    readonly property int todayYear: _todayHijri.y

    property int displayMonth: todayMonth
    property int currentYear: todayYear

    property int selectedDay: todayDay
    property int selectedMonth: todayMonth
    property int selectedYear: todayYear

    signal displayDateChanged()

    function _toHijri(date) {
        const Y = date.getFullYear()
        const M = date.getMonth() + 1
        const D = date.getDate()
        const jd = Math.trunc((1461 * (Y + 4800 + Math.trunc((M - 14) / 12))) / 4)
                 + Math.trunc((367 * (M - 2 - 12 * Math.trunc((M - 14) / 12))) / 12)
                 - Math.trunc((3 * Math.trunc((Y + 4900 + Math.trunc((M - 14) / 12)) / 100)) / 4)
                 + D - 32075

        let l = jd - 1948440 + 10632
        const n = Math.trunc((l - 1) / 10631)
        l = l - 10631 * n + 354
        const j = Math.trunc((10985 - l) / 5316) * Math.trunc(50 * l / 17719)
                + Math.trunc(l / 5670) * Math.trunc(43 * l / 15238)
        l = l - Math.trunc((30 - j) / 15) * Math.trunc(17719 * j / 50)
            - Math.trunc(j / 16) * Math.trunc(15238 * j / 43) + 29
        const month = Math.trunc(24 * l / 709)
        const day = l - Math.trunc(709 * month / 24)
        const year = 30 * n + j - 30
        return { y: year, m: month, d: day }
    }

    function _toGregorian(hy, hm, hd) {
        const jd = Math.trunc((11 * hy + 3) / 30)
                 + 354 * hy + 30 * hm
                 - Math.trunc((hm - 1) / 2) + hd + 1948440 - 385

        let l = jd + 68569
        const n = Math.trunc(4 * l / 146097)
        l = l - Math.trunc((146097 * n + 3) / 4)
        let y = Math.trunc(4000 * (l + 1) / 1461001)
        l = l - Math.trunc(1461 * y / 4) + 31
        let m = Math.trunc(80 * l / 2447)
        const d = l - Math.trunc(2447 * m / 80)
        l = Math.trunc(m / 11)
        m = m + 2 - 12 * l
        y = 100 * (n - 49) + y + l
        return new Date(y, m - 1, d)
    }

    function daysInHijriMonth(hy, hm) {
        if (hm % 2 === 1)
            return 30
        if (hm === 12)
            return ((11 * hy + 14) % 30) < 11 ? 30 : 29
        return 29
    }

    function firstWeekdayOfMonth(hy, hm) {
        return _toGregorian(hy, hm, 1).getDay()
    }

    function isToday(d, m, y) {
        return d === todayDay && m === todayMonth && y === todayYear
    }

    function selectedWeekday(y, m, d) {
        return _toGregorian(y, m + 1, d).getDay()
    }

    function monthLabel(m, y) {
        return monthNames[m] + " " + String(y)
    }

    function getCellData(hy, hm, idx) {
        const hm1 = hm + 1
        const firstWd = firstWeekdayOfMonth(hy, hm1)
        const daysThis = daysInHijriMonth(hy, hm1)
        const cellDay = idx - firstWd + 1

        if (cellDay < 1) {
            const prevHm1 = hm1 === 1 ? 12 : hm1 - 1
            const prevHy = hm1 === 1 ? hy - 1 : hy
            const prevDays = daysInHijriMonth(prevHy, prevHm1)
            return { day: prevDays + cellDay, month: prevHm1 - 1, year: prevHy, isCurrentMonth: false, monthOffset: -1 }
        } else if (cellDay > daysThis) {
            const nextHm1 = hm1 === 12 ? 1 : hm1 + 1
            const nextHy = hm1 === 12 ? hy + 1 : hy
            return { day: cellDay - daysThis, month: nextHm1 - 1, year: nextHy, isCurrentMonth: false, monthOffset: 1 }
        }

        return { day: cellDay, month: hm, year: hy, isCurrentMonth: true, monthOffset: 0 }
    }

    function goPrev() {
        slideDir = -1
        if (displayMonth === 0) {
            displayMonth = 11
            currentYear -= 1
        } else {
            displayMonth -= 1
        }
        displayDateChanged()
    }

    function goNext() {
        slideDir = 1
        if (displayMonth === 11) {
            displayMonth = 0
            currentYear += 1
        } else {
            displayMonth += 1
        }
        displayDateChanged()
    }

    function goToday() {
        const h = _toHijri(new Date())
        const newM = h.m - 1
        const newY = h.y
        if (newM !== displayMonth || newY !== currentYear) {
            slideDir = (newY > currentYear || (newY === currentYear && newM > displayMonth)) ? 1 : -1
            displayMonth = newM
            currentYear = newY
            displayDateChanged()
        }
        selectedDay = h.d
        selectedMonth = newM
        selectedYear = newY
    }
}