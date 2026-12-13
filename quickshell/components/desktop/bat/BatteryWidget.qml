// BatteryWidget.qml
// ويدجت البطارية الاحترافي — Material Design 3 Expressive
// يستخدم BatteryManager singleton مع Quickshell

import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import qs.services

PanelWindow {
    id: root
    width:  320
    height: expandedView ? 430 : 220
    color:  "transparent"

    Behavior on height {
        NumberAnimation { duration: 400; easing.type: Easing.InOutCubic }
    }

    property bool expandedView: false

    // ─── البطاقة الرئيسية ─────────────────────────────────────────────────
    Rectangle {
        id: card
        anchors.fill:   parent
        anchors.margins: 8
        radius: 28

        color: {
            if (BatteryManager.isCritical)     return "#1c0a0a"
            if (BatteryManager.isFullyCharged) return "#081c12"
            if (BatteryManager.isCharging)     return "#08101e"
            return "#0e0e16"
        }

        Behavior on color { ColorAnimation { duration: 700 } }

        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.07)

        layer.enabled: true
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: {
                if (BatteryManager.isCritical)     return "#a0ff2222"
                if (BatteryManager.isCharging)     return "#805060ff"
                if (BatteryManager.isFullyCharged) return "#8000e0a0"
                return "#50000000"
            }
            shadowHorizontalOffset: 0
            shadowVerticalOffset:   10
            shadowBlur: 0.6
        }

        // ═══════════════════════
        // الجزء الثابت
        // ═══════════════════════
        ColumnLayout {
            id: mainSection
            anchors {
                top:    parent.top
                left:   parent.left
                right:  parent.right
                margins: 20
            }
            spacing: 0

            // ── رأس البطاقة ──────────────────────────────────────────
            RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: 6
                spacing: 14

                BatteryShape {
                    width:  60
                    height: 30
                    percentage:    BatteryManager.percentage
                    isCharging:    BatteryManager.isCharging
                    isFullCharged: BatteryManager.isFullyCharged
                    isCritical:    BatteryManager.isCritical
                    isLow:         BatteryManager.isLow
                }

                ColumnLayout {
                    spacing: 1
                    Text {
                        id: percentText
                        text: BatteryManager.percentage + "%"
                        font { pixelSize: 38; weight: Font.Bold; family: "Inter" }
                        color: {
                            if (BatteryManager.isCritical)     return "#ff5252"
                            if (BatteryManager.isFullyCharged) return "#00e5a0"
                            if (BatteryManager.isCharging)     return "#8080ff"
                            if (BatteryManager.isLow)          return "#ffaa33"
                            return "#e4e4f0"
                        }
                        Behavior on color { ColorAnimation { duration: 500 } }
                    }
                    Text {
                        id: statusText
                        text: {
                            if (BatteryManager.isFullyCharged) return "مشحونة بالكامل ✓"
                            if (BatteryManager.isCharging)     return "جاري الشحن..."
                            if (BatteryManager.isCritical)     return "⚠ بطارية حرجة"
                            if (BatteryManager.isLow)          return "بطارية منخفضة"
                            return "يعمل على البطارية"
                        }
                        font { pixelSize: 12; family: "IBM Plex Arabic" }
                        color: Qt.rgba(1, 1, 1, 0.5)
                    }
                }

                Item { Layout.fillWidth: true }

                // زر التوسيع
                Rectangle {
                    width: 34; height: 34; radius: 17
                    color: expandHover.containsMouse ? Qt.rgba(1,1,1,0.1) : Qt.rgba(1,1,1,0.04)
                    Behavior on color { ColorAnimation { duration: 180 } }
                    border.width: 1
                    border.color: Qt.rgba(1,1,1,0.1)

                    Text {
                        anchors.centerIn: parent
                        text: root.expandedView ? "⌃" : "⌄"
                        color: Qt.rgba(1, 1, 1, 0.5)
                        font.pixelSize: 16
                    }

                    scale: expandTap.pressed ? 0.9 : 1
                    Behavior on scale { NumberAnimation { duration: 120 } }

                    HoverHandler { id: expandHover }
                    TapHandler {
                        id: expandTap
                        onTapped: root.expandedView = !root.expandedView
                    }
                }
            }

            // ── شريط التقدم ──────────────────────────────────────────
            Item {
                Layout.fillWidth: true
                Layout.topMargin: 18
                height: 12

                Rectangle {
                    anchors.fill: parent
                    radius: 6
                    color: Qt.rgba(1, 1, 1, 0.07)
                }

                Rectangle {
                    id: progressBar
                    width: Math.max(12, parent.width * BatteryManager.percentage / 100)
                    height: 12
                    radius: 6

                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop {
                            position: 0
                            color: {
                                if (BatteryManager.isCritical)     return "#dd1111"
                                if (BatteryManager.isFullyCharged) return "#00c07a"
                                if (BatteryManager.isCharging)     return "#4455dd"
                                if (BatteryManager.isLow)          return "#dd7700"
                                return "#3366dd"
                            }
                        }
                        GradientStop {
                            position: 1
                            color: {
                                if (BatteryManager.isCritical)     return "#ff6666"
                                if (BatteryManager.isFullyCharged) return "#00ffc0"
                                if (BatteryManager.isCharging)     return "#9966ff"
                                if (BatteryManager.isLow)          return "#ffcc44"
                                return "#66aaff"
                            }
                        }
                    }

                    Behavior on width { NumberAnimation { duration: 900; easing.type: Easing.InOutCubic } }

                    layer.enabled: true
                    layer.effect: MultiEffect {
                        blurEnabled: true
                        blur: 0.25
                        blurMax: 8
                        blurMultiplier: 1.5
                    }
                }

                // نبضة الشحن
                Rectangle {
                    visible: BatteryManager.isCharging
                    width: 24; height: 12; radius: 6
                    opacity: 0

                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0;   color: "transparent" }
                        GradientStop { position: 0.5; color: Qt.rgba(1,1,1,0.7) }
                        GradientStop { position: 1;   color: "transparent" }
                    }

                    SequentialAnimation on x {
                        running:  BatteryManager.isCharging
                        loops:    Animation.Infinite
                        NumberAnimation { from: -24; to: progressBar.width + 24; duration: 1600; easing.type: Easing.InOutSine }
                        PauseAnimation  { duration: 300 }
                    }
                    SequentialAnimation on opacity {
                        running: BatteryManager.isCharging
                        loops:   Animation.Infinite
                        NumberAnimation { to: 1;   duration: 150 }
                        NumberAnimation { to: 0.8; duration: 1100 }
                        NumberAnimation { to: 0;   duration: 150 }
                        PauseAnimation  { duration: 300 }
                    }
                }
            }

            // ── الوقت المتبقي ─────────────────────────────────────────
            Text {
                Layout.topMargin: 8
                text: BatteryManager.timeRemainingText
                font { pixelSize: 12; family: "IBM Plex Arabic" }
                color: Qt.rgba(1, 1, 1, 0.4)
            }

            // ── رقائق أوضاع الطاقة ───────────────────────────────────
            RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: 16
                spacing: 6

                ProfileChip {
                    profileId: "power-saver"
                    label: "توفير"
                    icon:  "🍃"
                    active: BatteryManager.currentProfile === "power-saver"
                    available: BatteryManager.profilesAvailable
                    onActivate: BatteryManager.setProfile("power-saver")
                }
                ProfileChip {
                    profileId: "balanced"
                    label: "متوازن"
                    icon:  "⚖"
                    active: BatteryManager.currentProfile === "balanced"
                    available: BatteryManager.profilesAvailable
                    onActivate: BatteryManager.setProfile("balanced")
                }
                ProfileChip {
                    profileId: "performance"
                    label: "أداء"
                    icon:  "⚡"
                    active: BatteryManager.currentProfile === "performance"
                    available: BatteryManager.profilesAvailable
                    onActivate: BatteryManager.setProfile("performance")
                }
            }
        }

        // ═══════════════════════
        // الجزء الموسّع
        // ═══════════════════════
        ColumnLayout {
            id: expandedSection
            anchors {
                left:   parent.left
                right:  parent.right
                bottom: parent.bottom
                margins: 20
                bottomMargin: 18
            }
            spacing: 4
            opacity: root.expandedView ? 1 : 0
            visible: opacity > 0
            Behavior on opacity { NumberAnimation { duration: 300; easing.type: Easing.InOutQuad } }

            Rectangle {
                Layout.fillWidth: true
                height: 1
                color: Qt.rgba(1, 1, 1, 0.08)
                Layout.bottomMargin: 6
                Layout.topMargin: 4
            }

            GridLayout {
                Layout.fillWidth: true
                columns: 2
                columnSpacing: 6
                rowSpacing: 5

                DetailRow { label: "الصحة";           value: BatteryManager.batteryHealth.toFixed(1) + "%" }
                DetailRow { label: "دورات الشحن";     value: BatteryManager.batteryCycles.toString() }
                DetailRow { label: "الطاقة الحالية";  value: BatteryManager.batteryWhNow.toFixed(1)  + " Wh" }
                DetailRow { label: "السعة الكاملة";   value: BatteryManager.batteryWhFull.toFixed(1) + " Wh" }
                DetailRow { label: "الجهد الكهربي";   value: BatteryManager.batteryVoltage.toFixed(2) + " V" }
                DetailRow { label: "الاستهلاك";       value: BatteryManager.batteryWatts.toFixed(2)  + " W" }
                DetailRow { label: "الحرارة";         value: BatteryManager.batteryTemp.toString()   + " °C" }
                DetailRow { label: "التقنية";         value: BatteryManager.batteryTech }
                DetailRow { label: "الطراز"; value: BatteryManager.batteryModel; fullWidth: true }
                DetailRow { label: "الشركة"; value: BatteryManager.batteryMfr;   fullWidth: true }
            }
        }
    }
}