// PrayerWidget.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import qs.themes 1.0
import qs.services
import qs.modules

Rectangle {
    id: prayerRoot
    Layout.preferredWidth: 320
    Layout.fillHeight: true

    radius: 36
    color: Qt.alpha(Theme.m3_surfaceContainerHigh, 0.95)
    border.color: Qt.alpha(Theme.m3_outlineVariant, 0.3)
    border.width: 1
    clip: true

    Rectangle {
        anchors.fill: parent
        anchors.margins: 1
        radius: parent.radius - 1
        color: "transparent"
        border.color: Qt.alpha(Theme.m3_onSurface, 0.08)
        border.width: 1
    }

    layer.enabled: true
    layer.effect: MultiEffect {
        shadowEnabled: true
        shadowColor: Qt.rgba(0, 0, 0, 0.12)
        shadowBlur: 1.2
        shadowVerticalOffset: 5
    }

    property QtObject prayerService: PrayerTimesService
    property string countdownText: "--:--:--"
    property string currentCity: prayerService ? prayerService.cityName : "جاري تحديد الموقع..."

    readonly property var prayerKeys: ["Fajr", "Dhuhr", "Asr", "Maghrib", "Isha"]

    // تحديد مؤشر الصلاة القادمة ضمن الصلوات الخمس (يتخطى الشروق تلقائياً إلى الظهر)
    readonly property int nextPrayerIndex: {
        if (!prayerService || !prayerService.nextPrayer) return 0
        let np = prayerService.nextPrayer
        if (np === "Sunrise") np = "Dhuhr"
        let idx = prayerKeys.indexOf(np)
        return idx >= 0 ? idx : 0
    }

    readonly property string effectiveNextKey: prayerKeys[nextPrayerIndex] ?? "Fajr"

    readonly property var prayerDisplayModel: prayerService ? prayerKeys.map(function(key) {
        let raw12 = prayerService.timingsMap[key] || ""
        let raw24 = prayerService.to24Hour(raw12)
        return {
            key: key,
            name: prayerService.prayerNames[key] || key,
            time12: raw12,
            time24: raw24,
            displayTime: prayerService.use24Hour ? raw24 : raw12,
            icon: prayerService.prayerIcons[key] || "mosque",
            isCurrent: prayerService.currentPrayer === key,
            isPast: typeof prayerService.isPastPrayer === "function" ? prayerService.isPastPrayer(key) : false
        }
    }) : []

    function updateCountdown() {
        currentCity = prayerService ? prayerService.cityName : "جاري تحديد الموقع..."

        if (!prayerService || prayerDisplayModel.length === 0) {
            countdownText = "--:--:--"
            return
        }

        let nextKey = effectiveNextKey
        let nextTime24 = prayerService.to24Hour(prayerService.timingsMap[nextKey] || "")
        let nextParts = nextTime24.split(':')
        if (nextParts.length < 2) {
            countdownText = "--:--:--"
            return
        }

        let now = new Date()
        let targetDate = new Date()
        targetDate.setHours(parseInt(nextParts[0]), parseInt(nextParts[1]), 0, 0)

        if (nextKey === "Fajr" && prayerService.nextPrayer === "Fajr") {
            let fajrMinutes = prayerService.parse12HourTime(prayerService.timingsMap["Fajr"])
            let nowMinutes = now.getHours() * 60 + now.getMinutes()
            if (fajrMinutes >= 0 && nowMinutes >= fajrMinutes)
                targetDate.setDate(targetDate.getDate() + 1)
        }

        let diff = targetDate - now
        if (diff < 0)
            diff = 0

        let hours = Math.floor(diff / 3600000)
        let mins = Math.floor((diff % 3600000) / 60000)
        let secs = Math.floor((diff % 60000) / 1000)
        countdownText = (hours > 0 ? (hours < 10 ? "0" + hours : hours) + ":" : "")
                      + (mins < 10 ? "0" + mins : mins)
                      + ":"
                      + (secs < 10 ? "0" + secs : secs)
    }

    Component.onCompleted: updateCountdown()

    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: updateCountdown()
    }

    Connections {
        target: prayerService
        function onCityNameChanged() { updateCountdown() }
        function onFajrChanged()     { updateCountdown() }
        function onDhuhrChanged()    { updateCountdown() }
        function onAsrChanged()      { updateCountdown() }
        function onMaghribChanged()  { updateCountdown() }
        function onIshaChanged()     { updateCountdown() }
        function onNextPrayerChanged() { updateCountdown() }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 24
        spacing: 16

        // ── 1. الرأس: العنوان + المدينة والتاريخ الهجري + زر التحديث وتبديل الصيغة ──
        RowLayout {
            Layout.fillWidth: true
            spacing: 10

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 4

                Text {
                    text: "مواقيت الصلاة"
                    font.pixelSize: 24
                    font.weight: Font.Black
                    color: Theme.m3_onSurface
                }

                RowLayout {
                    spacing: 6

                    MaterialSymbol {
                        icon: "location_on"
                        size: 14
                        filled: true
                        color: Theme.m3_primary
                    }

                    Text {
                        text: prayerRoot.currentCity
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                        color: Theme.m3_onSurfaceVariant
                        elide: Text.ElideRight
                    }

                    Text {
                        visible: (prayerService?.hijriDate ?? "") !== ""
                        text: "• " + (prayerService?.hijriDate ?? "")
                        font.pixelSize: 11
                        font.weight: Font.Bold
                        color: Theme.m3_primary
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }
                }
            }

            // زر تبديل نظام 12h/24h وتحديث البيانات عند النقر المطول أو النقر العادي
            Rectangle {
                width: 44
                height: 44
                radius: 22
                color: actionMouse.containsMouse
                    ? Qt.alpha(Theme.m3_primaryContainer, 0.85)
                    : Qt.alpha(Theme.m3_primaryContainer, 0.5)
                border.color: Qt.alpha(Theme.m3_primary, 0.2)
                border.width: 1

                Behavior on color { ColorAnimation { duration: 150 } }

                MaterialSymbol {
                    id: headerIcon
                    anchors.centerIn: parent
                    icon: (prayerService?.loading ?? false) ? "refresh" : "mosque"
                    size: 22
                    filled: true
                    color: Theme.m3_primary

                    RotationAnimator on rotation {
                        from: 0
                        to: 360
                        duration: 800
                        loops: Animation.Infinite
                        running: prayerService?.loading ?? false
                    }
                }

                MouseArea {
                    id: actionMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    onClicked: function(mouse) {
                        if (mouse.button === Qt.RightButton) {
                            prayerService.toggleFormat()
                        } else {
                            prayerService.refresh()
                        }
                    }
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            height: 1
            color: Qt.alpha(Theme.m3_outlineVariant, 0.4)
        }

        // ── 2. قائمة الصلوات الخمس ──
        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 8

            Repeater {
                model: prayerRoot.prayerDisplayModel
                delegate: Rectangle {
                    id: prayerItem
                    required property var modelData
                    Layout.fillWidth: true
                    Layout.preferredHeight: 52
                    radius: 26

                    readonly property bool isNext: modelData.key === prayerRoot.effectiveNextKey
                    readonly property bool isCurrent: modelData.isCurrent
                    readonly property bool isHovered: hoverArea.containsMouse

                    color: isNext
                           ? Theme.m3_primary
                           : (isCurrent
                              ? Qt.alpha(Theme.m3_secondaryContainer, 0.7)
                              : (isHovered ? Qt.alpha(Theme.m3_onSurface, 0.06) : "transparent"))

                    border.width: isCurrent && !isNext ? 1 : 0
                    border.color: Qt.alpha(Theme.m3_primary, 0.4)

                    Behavior on color { ColorAnimation { duration: 250 } }

                    scale: hoverArea.pressed ? 0.96 : (isHovered && !isNext ? 1.02 : 1.0)
                    Behavior on scale {
                        NumberAnimation {
                            duration: 250
                            easing.type: Easing.OutBack
                            easing.overshoot: 1.5
                        }
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 18
                        anchors.rightMargin: 18
                        spacing: 12

                        MaterialSymbol {
                            icon: modelData.icon
                            size: 20
                            filled: isNext || isCurrent
                            color: isNext
                                   ? Theme.m3_onPrimary
                                   : (isCurrent ? Theme.m3_onSecondaryContainer : Theme.m3_primary)
                            Behavior on color { ColorAnimation { duration: 200 } }
                        }

                        Text {
                            text: modelData.name
                            font.pixelSize: 16
                            font.weight: isNext || isCurrent ? Font.Bold : Font.Medium
                            color: isNext
                                   ? Theme.m3_onPrimary
                                   : (isCurrent ? Theme.m3_onSecondaryContainer : Theme.m3_onSurface)
                            Behavior on color { ColorAnimation { duration: 200 } }
                        }

                        // شارة صغيرة للصلاة الحالية
                        Rectangle {
                            visible: isCurrent && !isNext
                            Layout.preferredHeight: 18
                            Layout.preferredWidth: currentBadgeText.implicitWidth + 10
                            radius: 9
                            color: Qt.alpha(Theme.m3_primary, 0.15)

                            Text {
                                id: currentBadgeText
                                anchors.centerIn: parent
                                text: "الحالية"
                                font.pixelSize: 10
                                font.weight: Font.Bold
                                color: Theme.m3_primary
                            }
                        }

                        Item { Layout.fillWidth: true }

                        Text {
                            text: modelData.displayTime
                            font.pixelSize: 14
                            font.family: "Monospace"
                            font.weight: isNext ? Font.Bold : Font.Medium
                            color: isNext
                                   ? Theme.m3_onPrimary
                                   : (isCurrent ? Theme.m3_onSecondaryContainer : Theme.m3_onSurfaceVariant)
                            Behavior on color { ColorAnimation { duration: 200 } }
                        }
                    }

                    MouseArea {
                        id: hoverArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: prayerService.toggleFormat()
                    }
                }
            }

            Item { Layout.fillHeight: true }
        }

        // ── 3. صندوق العد التنازلي والإقامة وشريط التقدم ──
        Rectangle {
            id: countdownBox
            Layout.fillWidth: true
            Layout.preferredHeight: 74
            Layout.bottomMargin: 2
            radius: 30
            clip: true

            readonly property bool inIqamah: prayerService?.inIqamahWindow ?? false

            color: inIqamah ? Theme.m3_secondaryContainer : Theme.m3_tertiaryContainer
            border.color: Qt.alpha(inIqamah ? Theme.m3_secondary : Theme.m3_tertiary, 0.3)
            border.width: 1
            visible: prayerRoot.prayerDisplayModel.length > 0

            SequentialAnimation on color {
                loops: Animation.Infinite
                running: !(prayerService?.inIqamahWindow ?? false)
                ColorAnimation {
                    to: Qt.alpha(Theme.m3_tertiaryContainer, 0.7)
                    duration: 1500
                    easing.type: Easing.InOutSine
                }
                ColorAnimation {
                    to: Theme.m3_tertiaryContainer
                    duration: 1500
                    easing.type: Easing.InOutSine
                }
            }

            ColumnLayout {
                anchors.centerIn: parent
                spacing: 2

                Text {
                    text: countdownBox.inIqamah
                          ? ("انتظار إقامة صلاة " + (prayerService?.prayerNames[prayerService?.currentPrayer] ?? ""))
                          : ("باقي على أذان " + (prayerRoot.prayerDisplayModel.length > 0 ? prayerRoot.prayerDisplayModel[prayerRoot.nextPrayerIndex].name : ""))
                    font.pixelSize: 12
                    font.weight: Font.DemiBold
                    color: countdownBox.inIqamah ? Theme.m3_onSecondaryContainer : Theme.m3_onTertiaryContainer
                    Layout.alignment: Qt.AlignHCenter
                }

                Text {
                    text: countdownBox.inIqamah
                          ? (prayerService?.iqamahRemainingText ?? "")
                          : prayerRoot.countdownText
                    font.pixelSize: 21
                    font.family: "Monospace"
                    font.weight: Font.Black
                    font.letterSpacing: countdownBox.inIqamah ? 0 : 2
                    color: countdownBox.inIqamah ? Theme.m3_onSecondaryContainer : Theme.m3_onTertiaryContainer
                    Layout.alignment: Qt.AlignHCenter
                }
            }

            // شريط تقدم سفلي مدمج داخل كبسولة العد التنازلي
            Rectangle {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                height: 4
                color: Qt.alpha(Theme.m3_onSurface, 0.1)

                Rectangle {
                    width: parent.width * Math.max(0.04, Math.min(1.0, prayerService?.progressToNext ?? 0.0))
                    height: parent.height
                    color: countdownBox.inIqamah ? Theme.m3_secondary : Theme.m3_tertiary

                    Behavior on width {
                        NumberAnimation { duration: 400; easing.type: Easing.OutCubic }
                    }
                }
            }
        }
    }
}