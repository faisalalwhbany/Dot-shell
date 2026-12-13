import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import qs.themes 1.0

Rectangle {
    id: root
    width: 520
    height: 310
    radius: 36 
    color: Qt.alpha(Theme.m3_surfaceContainerLowest, 0.35) 
    border.width: 1
    border.color: Qt.alpha("white", 0.28) 
    antialiasing: true
    clip: true

    property QtObject prayerService
    property string cityName: prayerService ? prayerService.cityName : "Rabigh"

    readonly property date now: new Date()
    readonly property string gregorianDate: Qt.formatDate(now, "dddd · d MMMM yyyy")
    readonly property string hijriDate: prayerService ? prayerService.hijriDate : ""
    readonly property bool loading: prayerService ? prayerService.loading : true
    readonly property string errorText: prayerService ? prayerService.errorText : ""

    readonly property var prayerNames: ({
        "Fajr": "الفجر",
        "Sunrise": "الشروق",
        "Dhuhr": "الظهر",
        "Asr": "العصر",
        "Maghrib": "المغرب",
        "Isha": "العشاء"
    })

    readonly property var prayerIcons: ({
        "Fajr": "🌙",
        "Sunrise": "🌅",
        "Dhuhr": "☀",
        "Asr": "🌤",
        "Maghrib": "🌇",
        "Isha": "🌃"
    })

    readonly property var prayerOrder: [
        "Fajr", "Sunrise", "Dhuhr", "Asr", "Maghrib", "Isha"
    ]

    readonly property var prayerTimes: prayerService ? prayerService.timingsMap : ({})

    property string nextPrayer: ""
    property string nextPrayerTime: ""
    property int minutesToNext: 0

    function prayerAccent(name) {
        switch (name) {
        case "Fajr":    return Theme.m3_primaryContainer
        case "Sunrise": return Theme.m3_tertiaryContainer
        case "Dhuhr":   return Theme.m3_tertiaryContainer
        case "Asr":     return Theme.m3_secondaryContainer
        case "Maghrib": return Theme.m3_errorContainer
        case "Isha":    return Theme.m3_primaryContainer
        default:        return Theme.m3_surfaceContainerHigh
        }
    }

    function prayerOnAccent(name) {
        switch (name) {
        case "Fajr":    return Theme.m3_onPrimaryContainer
        case "Sunrise": return Theme.m3_onTertiaryContainer
        case "Dhuhr":   return Theme.m3_onTertiaryContainer
        case "Asr":     return Theme.m3_onSecondaryContainer
        case "Maghrib": return Theme.m3_onErrorContainer
        case "Isha":    return Theme.m3_onPrimaryContainer
        default:        return Theme.m3_onSurface
        }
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

        if (ap === "AM" && h === 12)
            h = 0
        else if (ap === "PM" && h !== 12)
            h += 12

        return h * 60 + m
    }

    function findNextPrayer() {
        var nowMinutes = root.now.getHours() * 60 + root.now.getMinutes()

        for (var i = 0; i < prayerOrder.length; i++) {
            var name = prayerOrder[i]
            var t = prayerTimes[name]
            var prayerMinutes = parse12HourTime(t)

            if (prayerMinutes >= 0 && prayerMinutes > nowMinutes) {
                root.nextPrayer = name
                root.nextPrayerTime = t
                root.minutesToNext = prayerMinutes - nowMinutes
                return
            }
        }

        var fajrTime = prayerTimes["Fajr"]
        var fajrMinutes = parse12HourTime(fajrTime)
        if (fajrMinutes >= 0) {
            root.nextPrayer = "Fajr"
            root.nextPrayerTime = fajrTime
            root.minutesToNext = (24 * 60 - nowMinutes) + fajrMinutes
            return
        }

        root.nextPrayer = ""
        root.nextPrayerTime = ""
        root.minutesToNext = 0
    }

    function isPastPrayer(name) {
        if (!root.nextPrayer)
            return false

        var nextIdx = prayerOrder.indexOf(root.nextPrayer)
        var myIdx = prayerOrder.indexOf(name)

        if (nextIdx === -1 || myIdx === -1)
            return false

        if (root.nextPrayer === "Fajr") {
            var nowMinutes = root.now.getHours() * 60 + root.now.getMinutes()
            var fajrMinutes = parse12HourTime(prayerTimes["Fajr"])
            if (fajrMinutes >= 0 && nowMinutes > fajrMinutes)
                return myIdx < nextIdx
            return myIdx > nextIdx
        }

        return myIdx < nextIdx
    }

    function refreshDerivedState() {
        findNextPrayer()
    }

    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: {
            root.nowChanged()
            root.refreshDerivedState()
        }
    }

    Connections {
        target: prayerService
        function onFajrChanged() { root.refreshDerivedState() }
        function onSunriseChanged() { root.refreshDerivedState() }
        function onDhuhrChanged() { root.refreshDerivedState() }
        function onAsrChanged() { root.refreshDerivedState() }
        function onMaghribChanged() { root.refreshDerivedState() }
        function onIshaChanged() { root.refreshDerivedState() }
    }

    Component.onCompleted: refreshDerivedState()

    // ── تأثير السائل الخلفي الملون والعميق (Liquid Canvas Backdrop) ──
    Rectangle {
        anchors.fill: parent
        radius: parent.radius
        color: "transparent"
        gradient: Gradient {
            GradientStop { 
                position: 0.0
                color: root.nextPrayer ? Qt.alpha(root.prayerAccent(root.nextPrayer), 0.28) : Qt.alpha(Theme.m3_primary, 0.24) 
            }
            GradientStop { position: 0.45; color: Qt.alpha(Theme.m3_surface, 0.05) }
            GradientStop { position: 1.0; color: Qt.alpha(Theme.m3_tertiary, 0.18) }
        }
    }

    // ── حواف التوهج والإنعكاسات الضوئية للزجاج (Specularity Lines) ──
    Rectangle {
        width: parent.width * 0.90
        height: 1.5
        anchors.top: parent.top
        anchors.topMargin: 1
        anchors.horizontalCenter: parent.horizontalCenter
        color: Qt.alpha("white", 0.45)
    }

    // الظل الزجاجي الداخلي لإعطاء عمق (Inner Bevel) - [تم إصلاح الخطأ هنا]
    Rectangle {
        anchors.fill: parent
        anchors.margins: 1
        radius: parent.radius - 1
        color: "transparent"
        border.width: 1
        border.color: Qt.alpha("white", 0.08)
    }

    // ── محتوى واجهة المستخدم ──
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 18
        spacing: 14

        RowLayout {
            Layout.fillWidth: true
            spacing: 12

            // كارت التاريخ والمدينة الكريستالي
            Rectangle {
                Layout.fillWidth: true
                height: 68
                radius: 22
                color: Qt.alpha("white", 0.07)
                border.width: 1
                border.color: Qt.alpha("white", 0.18)

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 2

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 4
                        Text {
                            text: "📍 " + root.cityName
                            font.pixelSize: 11
                            font.weight: Font.Black
                            color: Theme.m3_primary
                        }
                        Item { Layout.fillWidth: true }
                        Text {
                            text: root.hijriDate.length > 0 ? root.hijriDate : "—"
                            font.pixelSize: 15
                            font.weight: Font.Black
                            color: Theme.m3_onSurface
                        }
                    }

                    Text {
                        text: root.gregorianDate
                        font.pixelSize: 11
                        font.weight: Font.Medium
                        color: Qt.alpha(Theme.m3_onSurface, 0.65)
                        horizontalAlignment: Text.AlignRight
                        Layout.fillWidth: true
                    }
                }
            }

            // كارت الصلاة القادمة زجاجي سائل ومضيء (Glowing Liquid Glass Hero)
            Rectangle {
                width: 190
                height: 68
                radius: 22
                color: root.nextPrayer
                       ? Qt.alpha(root.prayerAccent(root.nextPrayer), 0.55)
                       : Qt.alpha(Theme.m3_primaryContainer, 0.55)
                border.width: 1
                border.color: Qt.alpha("white", 0.35) 

                Rectangle {
                    anchors.fill: parent
                    radius: parent.radius
                    color: "transparent"
                    gradient: Gradient {
                        orientation: Gradient.Diagonal
                        GradientStop { position: 0.0; color: Qt.alpha("white", 0.25) }
                        GradientStop { position: 0.35; color: "transparent" }
                    }
                }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 0

                    RowLayout {
                        Layout.fillWidth: true
                        Text {
                            text: root.nextPrayer ? root.prayerIcons[root.nextPrayer] : "🕌"
                            font.pixelSize: 14
                        }
                        Item { Layout.fillWidth: true }
                        Text {
                            text: root.nextPrayer
                                  ? "الأذان القادم: " + (root.prayerNames[root.nextPrayer] || root.nextPrayer)
                                  : "الأذان القادم: —"
                            font.pixelSize: 11
                            font.weight: Font.Black
                            color: root.nextPrayer ? root.prayerOnAccent(root.nextPrayer) : Theme.m3_onPrimaryContainer
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.topMargin: -2
                        
                        Text {
                            text: {
                                if (root.minutesToNext <= 0) return ""
                                var h = Math.floor(root.minutesToNext / 60)
                                var m = root.minutesToNext % 60
                                return h > 0 ? `-${h}س ${m}د` : `-${m}د`
                            }
                            font.pixelSize: 11
                            font.weight: Font.Black
                            color: root.nextPrayer ? root.prayerOnAccent(root.nextPrayer) : Theme.m3_onPrimaryContainer
                            opacity: 0.90
                        }

                        Item { Layout.fillWidth: true }

                        Text {
                            text: root.nextPrayerTime.length > 0 ? root.nextPrayerTime : "—"
                            font.pixelSize: 20
                            font.weight: Font.Black
                            color: root.nextPrayer ? root.prayerOnAccent(root.nextPrayer) : Theme.m3_onPrimaryContainer
                        }
                    }
                }
            }
        }

        // لوحة مواقيت الصلوات الزجاجية المحفورة (Frosted Grid Plate)
        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: 26
            color: Qt.alpha("white", 0.04)
            border.width: 1
            border.color: Qt.alpha("white", 0.12)

            GridLayout {
                anchors.fill: parent
                anchors.margins: 10
                columns: 3
                rowSpacing: 10
                columnSpacing: 10

                Repeater {
                    model: root.prayerOrder

                    delegate: Rectangle {
                        required property string modelData

                        property bool isNext: modelData === root.nextPrayer
                        property bool isPast: root.isPastPrayer(modelData)

                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        radius: 18

                        color: isNext
                               ? Qt.alpha(root.prayerAccent(modelData), 0.40)
                               : isPast
                                 ? Qt.alpha("white", 0.02)
                                 : Qt.alpha("white", 0.08)

                        border.width: isNext ? 1.5 : 1
                        border.color: isNext
                                      ? Qt.alpha("white", 0.50)
                                      : Qt.alpha("white", 0.10)

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 10
                            spacing: 2

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 4

                                Rectangle {
                                    width: 5; height: 5; radius: 2.5
                                    color: "white"
                                    visible: isNext
                                }

                                Item { Layout.fillWidth: true }

                                Text {
                                    text: root.prayerNames[modelData] || modelData
                                    font.pixelSize: 12
                                    font.weight: isNext ? Font.Black : Font.Bold
                                    color: isNext
                                           ? root.prayerOnAccent(modelData)
                                           : isPast
                                             ? Qt.alpha(Theme.m3_onSurface, 0.35)
                                             : Theme.m3_onSurface
                                }
                                
                                Text {
                                    text: root.prayerIcons[modelData] || "🕌"
                                    font.pixelSize: 12
                                    opacity: isPast ? 0.3 : 0.9
                                }
                            }

                            Text {
                                text: root.loading ? "••:••" : (root.prayerTimes[modelData] || "—")
                                font.pixelSize: 16
                                font.weight: isNext ? Font.Black : Font.DemiBold
                                font.letterSpacing: -0.2
                                color: isNext
                                       ? root.prayerOnAccent(modelData)
                                       : isPast
                                         ? Qt.alpha(Theme.m3_onSurface, 0.35)
                                         : Qt.alpha(Theme.m3_onSurface, 0.90)
                                horizontalAlignment: Text.AlignRight
                                Layout.fillWidth: true
                            }
                        }
                    }
                }
            }
        }

        Text {
            visible: root.errorText.length > 0
            text: root.errorText
            color: Theme.m3_error
            font.pixelSize: 11
            font.weight: Font.Bold
            horizontalAlignment: Text.AlignRight
            Layout.fillWidth: true
            elide: Text.ElideRight
        }
    }

    // ── كرات الـ Fluid Blobs الزيتية الخلفية التي تذوب تحت الزجاج ──
    Rectangle {
        width: 150; height: 150; radius: 75
        anchors.right: parent.right; anchors.bottom: parent.bottom
        anchors.rightMargin: -25; anchors.bottomMargin: -35
        color: root.nextPrayer ? Qt.alpha(root.prayerAccent(root.nextPrayer), 0.35) : Qt.alpha(Theme.m3_tertiaryContainer, 0.30)
    }

    Rectangle {
        width: 110; height: 110; radius: 55
        anchors.left: parent.left; anchors.top: parent.top
        anchors.leftMargin: -30; anchors.topMargin: -30
        color: Qt.alpha(Theme.m3_primaryContainer, 0.25)
    }
}