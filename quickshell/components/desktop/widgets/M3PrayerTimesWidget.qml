// M3PrayerTimesWidget.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import qs.themes 1.0
import qs.services
import qs.modules
import qs.Config

M3WidgetSurface {
    id: root

    width: 520
    height: 310

    property QtObject prayerService: PrayerTimesService
    property string cityName: prayerService ? prayerService.cityName : "Rabigh"

    readonly property date now: new Date()
    readonly property string gregorianDate: Qt.formatDate(now, "dddd · d MMMM yyyy")
    readonly property string hijriDate: prayerService ? prayerService.hijriDate : ""
    readonly property string lastThird: prayerService ? prayerService.formatTimeForUser(prayerService.lastThird) : ""
    readonly property bool loading: prayerService ? prayerService.loading : true
    readonly property string errorText: prayerService ? prayerService.errorText : ""

    readonly property var prayerNames: prayerService ? prayerService.prayerNames : ({})
    readonly property var prayerIcons: prayerService ? prayerService.prayerIcons : ({})
    readonly property var prayerOrder: prayerService ? prayerService.prayerOrder : []
    readonly property var prayerTimes: prayerService ? prayerService.timingsMap : ({})

    readonly property string currentPrayer: prayerService ? prayerService.currentPrayer : ""
    readonly property string nextPrayer: prayerService ? prayerService.nextPrayer : ""
    readonly property string nextPrayerTime: prayerService ? prayerService.nextPrayerTime : ""
    readonly property int minutesToNext: prayerService ? prayerService.minutesToNext : 0
    readonly property double progressToNext: prayerService ? prayerService.progressToNext : 0.0
    readonly property bool inIqamahWindow: prayerService ? prayerService.inIqamahWindow : false
    readonly property string iqamahRemainingText: prayerService ? prayerService.iqamahRemainingText : ""

    readonly property string activeKey: root.inIqamahWindow && root.currentPrayer ? root.currentPrayer : root.nextPrayer
    readonly property color activeAccent: root.activeKey ? root.prayerAccent(root.activeKey) : Theme.m3_primaryContainer
    readonly property color activeOnAccent: root.activeKey ? root.prayerOnAccent(root.activeKey) : Theme.m3_onPrimaryContainer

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

    function formattedPrayerTime(key) {
        if (!prayerService) return "—"
        var raw = root.prayerTimes[key] || ""
        if (!raw) return "—"
        return typeof prayerService.formatTimeForUser === "function"
               ? prayerService.formatTimeForUser(raw)
               : raw
    }

    // ── كرات الـ Blobs الخلفية مع حركة عضوية (Expressive Motion) ──
    Rectangle {
        width: 160
        height: 160
        radius: 80
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.rightMargin: -40
        anchors.bottomMargin: -40
        color: Qt.alpha(root.activeAccent, 0.25)

        Behavior on color { ColorAnimation { duration: 800; easing.type: Easing.OutCubic } }

        SequentialAnimation on anchors.bottomMargin {
            loops: Animation.Infinite
            NumberAnimation { to: -20; duration: 5000; easing.type: Easing.InOutSine }
            NumberAnimation { to: -40; duration: 5000; easing.type: Easing.InOutSine }
        }
    }

    Rectangle {
        width: 100
        height: 100
        radius: 50
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.leftMargin: -25
        anchors.topMargin: -25
        color: Qt.alpha(Theme.m3_primaryContainer, 0.15)

        SequentialAnimation on anchors.leftMargin {
            loops: Animation.Infinite
            NumberAnimation { to: -15; duration: 4000; easing.type: Easing.InOutSine }
            NumberAnimation { to: -25; duration: 4000; easing.type: Easing.InOutSine }
        }
    }

    // ── تدرج لوني عميق للخلفية يتفاعل مع الصلاة القادمة ──
    Rectangle {
        anchors.fill: parent
        radius: parent.radius
        color: "transparent"
        gradient: Gradient {
            GradientStop {
                position: 0.0
                color: Qt.alpha(root.activeAccent, 0.18)
                Behavior on color { ColorAnimation { duration: 600 } }
            }
            GradientStop { position: 0.50; color: "transparent" }
            GradientStop { position: 1.0; color: Qt.alpha(Theme.m3_tertiary, 0.08) }
        }
    }

    // ── انعكاس إضاءة علوي خفيف للزجاج (Glassmorphism Highlight) ──
    Rectangle {
        width: parent.width * 0.85
        height: 1.5
        anchors.top: parent.top
        anchors.topMargin: 1
        anchors.horizontalCenter: parent.horizontalCenter
        color: Qt.alpha("white", 0.35)
    }

    // ── المحتوى الرئيسي ──
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 18
        spacing: 14

        RowLayout {
            Layout.fillWidth: true
            spacing: 14

            // ── 1. كارت الموقع والتاريخ الهجري/الميلادي + الثلث الأخير ──
            Rectangle {
                Layout.fillWidth: true
                height: 72
                radius: 24
                color: Qt.alpha(Theme.m3_surfaceContainerLow, 0.40)
                border.width: 1
                border.color: Qt.alpha(Theme.m3_outlineVariant, 0.25)

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 14
                    spacing: 4

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6

                        RowLayout {
                            spacing: 4
                            MaterialSymbol {
                                icon: root.loading ? "refresh" : "location_on"
                                size: 15
                                filled: true
                                color: Theme.m3_primary

                                RotationAnimator on rotation {
                                    from: 0
                                    to: 360
                                    duration: 800
                                    loops: Animation.Infinite
                                    running: root.loading
                                }
                            }

                            Text {
                                text: root.cityName
                                font.pixelSize: 12
                                font.weight: Font.Bold
                                color: Theme.m3_primary
                            }
                        }

                        // كبسولة تبديل 12h / 24h السريعة
                        Rectangle {
                            Layout.preferredHeight: 18
                            Layout.preferredWidth: 30
                            radius: 9
                            color: Qt.alpha(Theme.m3_primary, 0.14)

                            Text {
                                anchors.centerIn: parent
                                text: (prayerService && prayerService.use24Hour) ? "24h" : "12h"
                                font.pixelSize: 9
                                font.weight: Font.Bold
                                color: Theme.m3_primary
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: if (prayerService) prayerService.toggleFormat()
                            }
                        }

                        Item { Layout.fillWidth: true }

                        Text {
                            text: root.hijriDate.length > 0 ? root.hijriDate : "—"
                            font.pixelSize: 15
                            font.weight: Font.Black
                            color: Theme.m3_onSurface
                            elide: Text.ElideRight
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6

                        // عرض الثلث الأخير من الليل إن توفر
                        RowLayout {
                            visible: root.lastThird.length > 0
                            spacing: 3
                            MaterialSymbol {
                                icon: "auto_awesome"
                                size: 12
                                filled: true
                                color: Theme.m3_tertiary
                            }
                            Text {
                                text: "الثلث الأخير: " + root.lastThird
                                font.pixelSize: 11
                                font.weight: Font.Bold
                                color: Theme.m3_tertiary
                            }
                        }

                        Item { Layout.fillWidth: true }

                        Text {
                            text: root.gregorianDate
                            font.pixelSize: 11
                            font.weight: Font.DemiBold
                            color: Qt.alpha(Theme.m3_onSurface, 0.65)
                            horizontalAlignment: Text.AlignRight
                        }
                    }
                }

                // النقر بالزر الأيمن يحدث البيانات
                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.RightButton
                    onClicked: if (prayerService) prayerService.refresh()
                }
            }

            // ── 2. كارت الصلاة القادمة / الإقامة (Hero Card) ──
            Rectangle {
                width: 205
                height: 72
                radius: 24
                clip: true
                color: Qt.alpha(root.activeAccent, 0.85)
                border.width: 1.5
                border.color: Qt.alpha(root.activeOnAccent, 0.25)

                Behavior on color { ColorAnimation { duration: 500; easing.type: Easing.OutQuart } }

                // تدرج داخلي لإعطاء لمعان
                Rectangle {
                    anchors.fill: parent
                    radius: parent.radius
                    color: "transparent"
                    gradient: Gradient {
                        orientation: Gradient.Diagonal
                        GradientStop { position: 0.0; color: Qt.alpha("white", 0.25) }
                        GradientStop { position: 0.70; color: "transparent" }
                    }
                }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 13
                    spacing: 2

                    RowLayout {
                        Layout.fillWidth: true

                        MaterialSymbol {
                            icon: root.inIqamahWindow
                                  ? "notifications_active"
                                  : (root.activeKey ? (root.prayerIcons[root.activeKey] || "mosque") : "mosque")
                            size: 17
                            filled: true
                            color: root.activeOnAccent
                        }

                        Item { Layout.fillWidth: true }

                        Text {
                            text: root.inIqamahWindow
                                  ? ("إقامة " + (root.prayerNames[root.currentPrayer] || ""))
                                  : (root.nextPrayer ? root.prayerNames[root.nextPrayer] : "—")
                            font.pixelSize: 12
                            font.weight: Font.Black
                            color: root.activeOnAccent
                            opacity: 0.95
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true

                        Text {
                            text: {
                                if (root.inIqamahWindow) return root.iqamahRemainingText
                                if (root.minutesToNext <= 0) return "الآن"
                                var h = Math.floor(root.minutesToNext / 60)
                                var m = root.minutesToNext % 60
                                return h > 0 ? `-${h}س ${m}د` : `-${m}د`
                            }
                            font.pixelSize: 12
                            font.weight: Font.Black
                            color: root.activeOnAccent
                            opacity: 0.85
                        }

                        Item { Layout.fillWidth: true }

                        Text {
                            text: root.inIqamahWindow
                                  ? root.formattedPrayerTime(root.currentPrayer)
                                  : (root.nextPrayerTime.length > 0 ? root.nextPrayerTime : "—")
                            font.pixelSize: 20
                            font.weight: Font.Black
                            color: root.activeOnAccent
                        }
                    }
                }

                // شريط تقدم سفلي رفيع يعكس progressToNext
                /*Rectangle {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    height: 3.5
                    color: Qt.alpha(root.activeOnAccent, 0.15)

                    Rectangle {
                        width: parent.width * Math.max(0.05, Math.min(1.0, root.progressToNext))
                        height: parent.height
                        color: Qt.alpha(root.activeOnAccent, 0.75)

                        Behavior on width {
                            NumberAnimation { duration: 400; easing.type: Easing.OutCubic }
                        }
                    }
                }*/

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: if (prayerService) prayerService.toggleFormat()
                }
            }
        }

        // ── 3. لوحة مواقيت الصلوات (الشبكة 3×2) ──
        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: 28
            color: Qt.alpha(Theme.m3_surfaceContainerLow, 0.25)
            border.width: 1
            border.color: Qt.alpha(Theme.m3_outlineVariant, 0.20)

            GridLayout {
                anchors.fill: parent
                anchors.margins: 12
                columns: 3
                rowSpacing: 12
                columnSpacing: 12

                Repeater {
                    model: root.prayerOrder

                    delegate: Rectangle {
                        required property string modelData

                        property bool isNext: modelData === root.nextPrayer
                        property bool isCurrent: modelData === root.currentPrayer
                        property bool isPast: prayerService ? prayerService.isPastPrayer(modelData) : false
                        readonly property color cardAccent: root.prayerAccent(modelData)
                        readonly property color cardOnAccent: root.prayerOnAccent(modelData)

                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        radius: 20

                        // تكبير تعبيري للصلاة القادمة
                        scale: isNext ? 1.04 : 1.00
                        Behavior on scale { NumberAnimation { duration: 400; easing.type: Easing.OutBack } }

                        color: isNext
                               ? Qt.alpha(cardAccent, 0.75)
                               : isCurrent
                                 ? Qt.alpha(Theme.m3_secondaryContainer, 0.45)
                                 : isPast
                                   ? Qt.alpha(Theme.m3_surfaceContainerHigh, 0.15)
                                   : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.60)

                        Behavior on color { ColorAnimation { duration: 400; easing.type: Easing.OutQuad } }

                        border.width: isNext || isCurrent ? 1.5 : 1
                        border.color: isNext
                                      ? Qt.alpha(cardOnAccent, 0.45)
                                      : isCurrent
                                        ? Qt.alpha(Theme.m3_primary, 0.35)
                                        : isPast
                                          ? "transparent"
                                          : Qt.alpha(Theme.m3_outlineVariant, 0.15)

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 12
                            spacing: 4

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 6

                                Rectangle {
                                    width: 6; height: 6; radius: 3
                                    color: isNext ? cardOnAccent : Theme.m3_primary
                                    visible: isNext || isCurrent

                                    // وميض بطيء لمؤشر الصلاة النشطة
                                    SequentialAnimation on opacity {
                                        loops: Animation.Infinite; running: isNext
                                        NumberAnimation { to: 0.3; duration: 1000 }
                                        NumberAnimation { to: 1.0; duration: 1000 }
                                    }
                                }

                                Item { Layout.fillWidth: true }

                                Text {
                                    text: root.prayerNames[modelData] || modelData
                                    font.family: Appearance.font_Ios15
                                    font.pixelSize: 18
                                    font.weight: isNext ? Font.Black : Font.Bold
                                    color: isNext
                                           ? cardOnAccent
                                           : isPast && !isCurrent
                                             ? Qt.alpha(Theme.m3_onSurface, 0.35)
                                             : Theme.m3_onSurface
                                }

                                MaterialSymbol {
                                    icon: root.prayerIcons[modelData] || "mosque"
                                    size: 16
                                    filled: isNext || isCurrent
                                    opacity: isPast && !isCurrent ? 0.35 : (isNext ? 1.0 : 0.85)
                                    color: isNext
                                           ? cardOnAccent
                                           : isPast && !isCurrent
                                             ? Qt.alpha(Theme.m3_onSurface, 0.35)
                                             : Theme.m3_onSurface
                                }
                            }

                            Text {
                                text: root.loading && !root.prayerTimes[modelData]
                                      ? "••:••"
                                      : root.formattedPrayerTime(modelData)
                                font.pixelSize: 18
                                font.weight: isNext ? Font.Black : Font.DemiBold
                                font.letterSpacing: -0.2
                                color: isNext
                                       ? cardOnAccent
                                       : isPast && !isCurrent
                                         ? Qt.alpha(Theme.m3_onSurface, 0.35)
                                         : Qt.alpha(Theme.m3_onSurface, 0.90)
                                horizontalAlignment: Text.AlignRight
                                Layout.fillWidth: true
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: if (prayerService) prayerService.toggleFormat()
                        }
                    }
                }
            }
        }

        // رسالة الخطأ عند فشل الاتصال
        Text {
            visible: root.errorText.length > 0
            text: root.errorText
            color: Theme.m3_error
            font.pixelSize: 12
            font.weight: Font.Bold
            horizontalAlignment: Text.AlignRight
            Layout.fillWidth: true
            elide: Text.ElideRight
        }
    }
}