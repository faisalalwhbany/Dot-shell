// PrayerActivityRenderer.qml
// عارض نشاط الصلاة الاحترافي (kind: "prayer") - Material 3 Expressive
// حلقة تقدّم دائرية مع نبض عند اقتراب وقت الأذان

import QtQuick
import QtQuick.Layouts
import qs.themes 1.0
import qs.modules
import qs.services

QtObject {
    id: renderer

    property var expandedSize: Qt.size(520, 480)

    function getPrayerMaterialIcon(name, rawIcon) {
        if (rawIcon && rawIcon.length > 2 && /^[a-z0-9_]+$/.test(rawIcon)) {
            return rawIcon
        }
        const n = (name ?? "").trim()
        if (n.includes("فجر")) return "wb_twilight"
        if (n.includes("شروق")) return "wb_sunny"
        if (n.includes("ظهر") || n.includes("جمعة")) return "light_mode"
        if (n.includes("عصر")) return "routine"
        if (n.includes("مغرب")) return "wb_twilight"
        if (n.includes("عشاء") || n.includes("قيام")) return "bedtime"
        return "mosque"
    }

    // ── الحالة المضغوطة (Compact State) ──
    property Component compact: Component {
        Item {
            id: root
            property var activity: null
            anchors.fill: parent
            clip: true

            readonly property bool isImminent: root.activity?.meta?.imminent ?? false
            readonly property bool inIqamah: root.activity?.meta?.inIqamah ?? false
            readonly property double prog: root.activity?.meta?.progress ?? 0.0

            readonly property color accent: inIqamah
                ? Theme.m3_tertiary
                : (isImminent ? Theme.m3_error : Theme.m3_primary)

            // تنعيم تغيّر الحلقة (حدّ أدنى صغير ليبقى القوس ظاهراً)
            property real animProg: Math.max(0.03, Math.min(1.0, prog))
            Behavior on animProg {
                NumberAnimation { duration: 400; easing.type: Easing.OutCubic }
            }

            // النبض: عند اقتراب الوقت فقط (وليس أثناء الإقامة)
            readonly property bool pulsing: isImminent && !inIqamah
            property real pulse: 0
            SequentialAnimation on pulse {
                running: root.pulsing
                loops: Animation.Infinite
                NumberAnimation { to: 1; duration: 650; easing.type: Easing.InOutSine }
                NumberAnimation { to: 0; duration: 650; easing.type: Easing.InOutSine }
            }
            onPulsingChanged: if (!pulsing) pulse = 0

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 8
                anchors.rightMargin: 10
                spacing: 10

                // 1. حلقة التقدّم الدائرية + أيقونة المسجد
                Item {
                    id: ringBox
                    Layout.preferredWidth: 30
                    Layout.preferredHeight: 30
                    Layout.alignment: Qt.AlignVCenter

                    scale: 1.0 + 0.08 * root.pulse
                    Behavior on scale { enabled: !root.pulsing; NumberAnimation { duration: 200 } }

                    CircularProgressRing {
                        anchors.fill: parent
                        progress: root.animProg
                        strokeWidth: 3
                        strokeMargin: 1
                        //gapMultiplier: 1.5
                        ringColor: root.accent
                        trackColor: Qt.alpha(Theme.m3_onSurface, 0.1)
                        opacity: 1.0 - 0.25 * root.pulse
                    }

                    Rectangle {
                        anchors.centerIn: parent
                        width: parent.width - 11
                        height: width
                        radius: width / 2
                        color: root.inIqamah
                            ? Theme.m3_tertiaryContainer
                            : Qt.alpha(Theme.m3_primaryContainer, root.isImminent ? 1.0 : 0.65)

                        MaterialSymbol {
                            anchors.centerIn: parent
                            icon: root.inIqamah ? "notifications_active" : "mosque"
                            size: 13
                            filled: true
                            animateChange: true
                            color: root.inIqamah ? Theme.m3_onTertiaryContainer : Theme.m3_onPrimaryContainer
                        }
                    }

                    // هالة نابضة أثناء الإقامة
                    Rectangle {
                        anchors.fill: parent
                        radius: width / 2
                        color: "transparent"
                        border.width: 1.5
                        border.color: Qt.alpha(root.accent, 0.25)
                        visible: root.inIqamah

                        SequentialAnimation on scale {
                            running: root.inIqamah
                            loops: Animation.Infinite
                            NumberAnimation { to: 1.2; duration: 900; easing.type: Easing.OutSine }
                            NumberAnimation { to: 1.0; duration: 900; easing.type: Easing.InSine }
                        }
                        SequentialAnimation on opacity {
                            running: root.inIqamah
                            loops: Animation.Infinite
                            NumberAnimation { to: 0.0; duration: 900; easing.type: Easing.OutSine }
                            NumberAnimation { to: 1.0; duration: 900; easing.type: Easing.InSine }
                        }
                    }
                }

                // 2. اسم الصلاة وسطر "الآن"
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 0

                    Text {
                        Layout.fillWidth: true
                        visible: (root.activity?.meta?.currentPrayer ?? "") !== "" && !root.inIqamah
                        text: "الآن: " + (root.activity?.meta?.currentPrayer ?? "")
                        color: Qt.alpha(Theme.m3_onSurface, 0.6)
                        font.pixelSize: 10
                        font.weight: Font.Medium
                        elide: Text.ElideRight
                        maximumLineCount: 1
                    }

                    Text {
                        Layout.fillWidth: true
                        text: root.activity?.title ?? ""
                        color: Theme.m3_onSurface
                        font.pixelSize: 13
                        font.bold: true
                        elide: Text.ElideRight
                        maximumLineCount: 1
                    }
                }

                // 3. كبسولة العد التنازلي
                Rectangle {
                    Layout.preferredHeight: 20
                    Layout.preferredWidth: Math.min(countdownText.implicitWidth + 12, 92)
                    Layout.alignment: Qt.AlignVCenter
                    radius: 10
                    color: root.inIqamah
                        ? Theme.m3_tertiaryContainer
                        : (root.isImminent ? Theme.m3_errorContainer : Qt.alpha(Theme.m3_primaryContainer, 0.85))

                    Text {
                        id: countdownText
                        anchors.centerIn: parent
                        width: parent.width - 10
                        horizontalAlignment: Text.AlignHCenter
                        text: root.activity?.subtitle ?? ""
                        color: root.inIqamah
                            ? Theme.m3_onTertiaryContainer
                            : (root.isImminent ? Theme.m3_onErrorContainer : Theme.m3_onPrimaryContainer)
                        font.pixelSize: 10
                        font.weight: Font.Bold
                        elide: Text.ElideRight
                        maximumLineCount: 1
                    }
                }
            }
        }
    }

    // ── الحالة الموسّعة (Expanded State) ──
    property Component expanded: Component {
        Item {
            id: root
            property var activity: null
            anchors.fill: parent
            clip: true

            readonly property bool isImminent: root.activity?.meta?.imminent ?? false
            readonly property bool inIqamah: root.activity?.meta?.inIqamah ?? false
            readonly property double prog: root.activity?.meta?.progress ?? 0.0

            readonly property color accent: inIqamah
                ? Theme.m3_tertiary
                : (isImminent ? Theme.m3_error : Theme.m3_primary)

            property real animProg: Math.max(0.03, Math.min(1.0, prog))
            Behavior on animProg {
                NumberAnimation { duration: 400; easing.type: Easing.OutCubic }
            }

            readonly property bool pulsing: isImminent && !inIqamah
            property real pulse: 0
            SequentialAnimation on pulse {
                running: root.pulsing
                loops: Animation.Infinite
                NumberAnimation { to: 1; duration: 650; easing.type: Easing.InOutSine }
                NumberAnimation { to: 0; duration: 650; easing.type: Easing.InOutSine }
            }
            onPulsingChanged: if (!pulsing) pulse = 0

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 18
                spacing: 12

                // ── 1. الشريط العلوي ──
                RowLayout {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 28
                    spacing: 6

                    Rectangle {
                        Layout.preferredHeight: 28
                        Layout.preferredWidth: cityRow.implicitWidth + 16
                        radius: 14
                        color: Qt.alpha(Theme.m3_onSurface, 0.08)
                        border.width: 1
                        border.color: Qt.alpha(Theme.m3_onSurface, 0.12)

                        RowLayout {
                            id: cityRow
                            anchors.centerIn: parent
                            spacing: 4

                            MaterialSymbol {
                                icon: "location_on"
                                size: 15
                                filled: true
                                color: Theme.m3_primary
                            }

                            Text {
                                text: root.activity?.meta?.city ?? ""
                                color: Theme.m3_onSurface
                                font.pixelSize: 12
                                font.weight: Font.DemiBold
                            }
                        }
                    }

                    Rectangle {
                        Layout.preferredHeight: 28
                        Layout.preferredWidth: hijriRow.implicitWidth + 16
                        radius: 14
                        color: Qt.alpha(Theme.m3_primaryContainer, 0.45)

                        RowLayout {
                            id: hijriRow
                            anchors.centerIn: parent
                            spacing: 5

                            MaterialSymbol {
                                icon: "calendar_month"
                                size: 14
                                color: Theme.m3_primary
                            }
                            Text {
                                text: {
                                    const wd = root.activity?.meta?.hijriWeekday ?? ""
                                    const hd = root.activity?.meta?.hijri ?? ""
                                    return wd ? (wd + "، " + hd) : hd
                                }
                                color: Theme.m3_primary
                                font.pixelSize: 11
                                font.weight: Font.Bold
                            }
                        }
                    }

                    Item { Layout.fillWidth: true }

                    Rectangle {
                        Layout.preferredWidth: 36
                        Layout.preferredHeight: 28
                        radius: 14
                        color: formatMouse.containsMouse
                            ? Qt.alpha(Theme.m3_primary, 0.2)
                            : Qt.alpha(Theme.m3_onSurface, 0.08)

                        Text {
                            anchors.centerIn: parent
                            text: (root.activity?.meta?.use24Hour ?? false) ? "24h" : "12h"
                            color: Theme.m3_onSurfaceVariant
                            font.pixelSize: 11
                            font.weight: Font.Bold
                        }

                        MouseArea {
                            id: formatMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: PrayerTimesService.toggleFormat()
                        }
                    }

                    Rectangle {
                        Layout.preferredWidth: 28
                        Layout.preferredHeight: 28
                        radius: 14
                        color: (root.activity?.meta?.notificationsEnabled ?? true)
                            ? Qt.alpha(Theme.m3_primaryContainer, 0.7)
                            : Qt.alpha(Theme.m3_onSurface, 0.08)

                        MaterialSymbol {
                            anchors.centerIn: parent
                            icon: (root.activity?.meta?.notificationsEnabled ?? true)
                                ? "notifications_active"
                                : "notifications_off"
                            size: 16
                            filled: (root.activity?.meta?.notificationsEnabled ?? true)
                            color: (root.activity?.meta?.notificationsEnabled ?? true)
                                ? Theme.m3_primary
                                : Theme.m3_onSurfaceVariant
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: PrayerTimesService.toggleNotifications()
                        }
                    }

                    Rectangle {
                        Layout.preferredWidth: 28
                        Layout.preferredHeight: 28
                        radius: 14
                        color: refreshMouse.containsMouse
                            ? Qt.alpha(Theme.m3_primary, 0.2)
                            : Qt.alpha(Theme.m3_onSurface, 0.08)

                        MaterialSymbol {
                            id: syncIcon
                            anchors.centerIn: parent
                            icon: "refresh"
                            size: 16
                            color: Theme.m3_onSurfaceVariant

                            RotationAnimator on rotation {
                                from: 0
                                to: 360
                                duration: 800
                                loops: Animation.Infinite
                                running: root.activity?.meta?.loading ?? false
                            }
                        }

                        MouseArea {
                            id: refreshMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: PrayerTimesService.refresh()
                        }
                    }
                }

                // ── 2. بطاقة الصلاة القادمة / الإقامة مع الحلقة الدائرية ──
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 96
                    radius: 22
                    color: root.inIqamah
                        ? Qt.alpha(Theme.m3_tertiaryContainer, 0.9)
                        : (root.isImminent ? Qt.alpha(Theme.m3_errorContainer, 0.9) : Qt.alpha(Theme.m3_primaryContainer, 0.65))
                    border.width: 1.5
                    border.color: root.inIqamah
                        ? Qt.alpha(Theme.m3_tertiary, 0.45)
                        : (root.isImminent ? Qt.alpha(Theme.m3_error, 0.4) : Qt.alpha(Theme.m3_primary, 0.3))

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 14
                        anchors.rightMargin: 16
                        anchors.topMargin: 10
                        anchors.bottomMargin: 10
                        spacing: 14

                        Item {
                            id: bigRing
                            Layout.preferredWidth: 72
                            Layout.preferredHeight: 72
                            Layout.alignment: Qt.AlignVCenter

                            scale: 1.0 + 0.05 * root.pulse
                            Behavior on scale { enabled: !root.pulsing; NumberAnimation { duration: 200 } }

                            CircularProgressRing {
                                anchors.fill: parent
                                progress: root.animProg
                                strokeWidth: 5
                                strokeMargin: 2
                                //gapMultiplier: 1.5
                                ringColor: root.accent
                                trackColor: Qt.alpha(Theme.m3_onSurface, 0.12)
                                opacity: 1.0 - 0.25 * root.pulse
                            }

                            Rectangle {
                                anchors.centerIn: parent
                                width: parent.width - 22
                                height: width
                                radius: width / 2
                                color: root.inIqamah
                                    ? Qt.alpha(Theme.m3_tertiary, 0.2)
                                    : (root.isImminent ? Qt.alpha(Theme.m3_error, 0.15) : Qt.alpha(Theme.m3_primary, 0.15))

                                MaterialSymbol {
                                    anchors.centerIn: parent
                                    icon: root.inIqamah || root.isImminent ? "notifications_active" : "mosque"
                                    size: 24
                                    filled: true
                                    animateChange: true
                                    color: root.accent
                                }
                            }

                            // هالة نابضة أثناء الإقامة
                            Rectangle {
                                anchors.fill: parent
                                radius: width / 2
                                color: "transparent"
                                border.width: 1.5
                                border.color: Qt.alpha(root.accent, 0.25)
                                visible: root.inIqamah

                                SequentialAnimation on scale {
                                    running: root.inIqamah
                                    loops: Animation.Infinite
                                    NumberAnimation { to: 1.15; duration: 900; easing.type: Easing.OutSine }
                                    NumberAnimation { to: 1.0;  duration: 900; easing.type: Easing.InSine }
                                }
                                SequentialAnimation on opacity {
                                    running: root.inIqamah
                                    loops: Animation.Infinite
                                    NumberAnimation { to: 0.0; duration: 900; easing.type: Easing.OutSine }
                                    NumberAnimation { to: 1.0; duration: 900; easing.type: Easing.InSine }
                                }
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            Layout.alignment: Qt.AlignVCenter
                            spacing: 2

                            Text {
                                text: root.inIqamah
                                    ? "وقت انتظار الإقامة"
                                    : ("الصلاة القادمة • " + (root.activity?.meta?.nextTime ?? ""))
                                color: root.inIqamah
                                    ? Theme.m3_onTertiaryContainer
                                    : (root.isImminent ? Theme.m3_onErrorContainer : Theme.m3_onSurfaceVariant)
                                font.pixelSize: 12
                                font.weight: Font.DemiBold
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }

                            Text {
                                text: root.activity?.title ?? ""
                                color: root.inIqamah
                                    ? Theme.m3_onTertiaryContainer
                                    : (root.isImminent ? Theme.m3_onErrorContainer : Theme.m3_onSurface)
                                font.pixelSize: 22
                                font.weight: Font.Black
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }

                            Text {
                                visible: !root.inIqamah
                                text: Math.round(root.prog * 100) + "% من الوقت انقضى"
                                color: Theme.m3_onSurfaceVariant
                                font.pixelSize: 10
                                font.weight: Font.Medium
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                            }
                        }

                        Text {
                            Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
                            text: root.activity?.subtitle ?? ""
                            color: root.accent
                            font.pixelSize: 20
                            font.weight: Font.Black
                            font.letterSpacing: -0.5
                        }
                    }
                }

                // ── 3. شبكة أوقات الصلوات الست (3×2) ──
                GridLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    columns: 3
                    rowSpacing: 8
                    columnSpacing: 8

                    Repeater {
                        model: root.activity?.meta?.all ?? []
                        delegate: Rectangle {
                            required property var modelData
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            radius: 16
                            color: modelData.isNext
                                ? Theme.m3_primary
                                : (modelData.isCurrent
                                    ? Qt.alpha(Theme.m3_secondaryContainer, 0.75)
                                    : Qt.alpha(Theme.m3_surfaceVariant, 0.6))
                            opacity: modelData.isPast && !modelData.isNext && !modelData.isCurrent ? 0.5 : 1.0

                            border.width: modelData.isNext ? 0 : (modelData.isCurrent ? 1.5 : 1)
                            border.color: modelData.isCurrent
                                ? Qt.alpha(Theme.m3_primary, 0.45)
                                : Qt.alpha(Theme.m3_onSurface, 0.08)

                            ColumnLayout {
                                anchors.centerIn: parent
                                spacing: 3

                                MaterialSymbol {
                                    Layout.alignment: Qt.AlignHCenter
                                    icon: renderer.getPrayerMaterialIcon(modelData.name, modelData.icon)
                                    size: 20
                                    filled: modelData.isNext === true || modelData.isCurrent === true
                                    iconWeight: modelData.isNext ? 600 : 400
                                    color: modelData.isNext
                                        ? Theme.m3_onPrimary
                                        : (modelData.isCurrent ? Theme.m3_onSecondaryContainer : Theme.m3_onSurfaceVariant)
                                }

                                Text {
                                    Layout.alignment: Qt.AlignHCenter
                                    text: modelData.name ?? ""
                                    font.pixelSize: 13
                                    font.weight: modelData.isNext ? Font.Bold : Font.DemiBold
                                    color: modelData.isNext
                                        ? Theme.m3_onPrimary
                                        : (modelData.isCurrent ? Theme.m3_onSecondaryContainer : Theme.m3_onSurface)
                                }

                                Text {
                                    Layout.alignment: Qt.AlignHCenter
                                    text: modelData.time12 ?? ""
                                    font.pixelSize: 11
                                    font.weight: modelData.isNext ? Font.Bold : Font.Medium
                                    color: modelData.isNext
                                        ? Qt.alpha(Theme.m3_onPrimary, 0.9)
                                        : Theme.m3_onSurfaceVariant
                                }
                            }
                        }
                    }
                }

                // ── 4. شريط الأوقات الإسلامية الإضافية ──
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 36
                    radius: 12
                    color: Qt.alpha(Theme.m3_surfaceVariant, 0.45)
                    border.width: 1
                    border.color: Qt.alpha(Theme.m3_onSurface, 0.08)

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 12
                        spacing: 8

                        RowLayout {
                            spacing: 4
                            MaterialSymbol {
                                icon: "no_meals"
                                size: 14
                                color: Theme.m3_secondary
                            }
                            Text {
                                text: "الإمساك: " + (root.activity?.meta?.imsak ?? "--:--")
                                color: Theme.m3_onSurfaceVariant
                                font.pixelSize: 11
                                font.weight: Font.Medium
                            }
                        }

                        Item { Layout.fillWidth: true }

                        RowLayout {
                            spacing: 4
                            MaterialSymbol {
                                icon: "dark_mode"
                                size: 14
                                color: Theme.m3_secondary
                            }
                            Text {
                                text: "منتصف الليل: " + (root.activity?.meta?.midnight ?? "--:--")
                                color: Theme.m3_onSurfaceVariant
                                font.pixelSize: 11
                                font.weight: Font.Medium
                            }
                        }

                        Item { Layout.fillWidth: true }

                        RowLayout {
                            spacing: 4
                            MaterialSymbol {
                                icon: "auto_awesome"
                                size: 14
                                filled: true
                                color: Theme.m3_primary
                            }
                            Text {
                                text: "الثلث الأخير: " + (root.activity?.meta?.lastThird ?? "--:--")
                                color: Theme.m3_primary
                                font.pixelSize: 11
                                font.weight: Font.Bold
                            }
                        }
                    }
                }
            }
        }
    }
}