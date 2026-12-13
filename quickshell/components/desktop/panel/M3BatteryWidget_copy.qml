import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import QtQuick.Layouts
import QtQuick.Shapes
import Quickshell
import qs.themes 1.0
import qs.services
import qs.modules

Rectangle {
    id: root

    width: 390
    height: 240
    radius: 36
    color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.88)
    border.width: 1
    border.color: Qt.alpha(Theme.m3_outlineVariant, 0.24)
    antialiasing: true
    clip: true

    readonly property int batteryLevel: BatteryManager.percentage
    // خاصية للتحريك الانسيابي لنسبة البطارية
    property real animatedBatteryLevel: batteryLevel

    Behavior on animatedBatteryLevel {
        NumberAnimation {
            duration: 1200
            easing.type: Easing.OutExpo
        }
    }

    readonly property bool charging: BatteryManager.isCharging
    readonly property bool discharging: BatteryManager.isDischarging
    readonly property bool fullyCharged: BatteryManager.isFullyCharged
    readonly property bool lowBattery: BatteryManager.isLow
    readonly property bool criticalBattery: BatteryManager.isCritical
    readonly property string timeText: BatteryManager.timeRemainingText
    readonly property string profileText: BatteryManager.currentProfile === "power-saver"
                                          ? "Power saver"
                                          : BatteryManager.currentProfile === "performance"
                                            ? "Performance"
                                            : "Balanced"
    readonly property color accentColor: criticalBattery
                                         ? Theme.m3_error
                                         : charging
                                           ? Theme.m3_primary
                                           : Theme.m3_tertiary
    readonly property color accentContainer: criticalBattery
                                             ? Theme.m3_errorContainer
                                             : charging
                                               ? Theme.m3_primaryContainer
                                               : Theme.m3_tertiaryContainer
    readonly property string statusText: fullyCharged
                                         ? "Fully charged"
                                         : criticalBattery
                                           ? "Critical battery"
                                           : charging
                                             ? "Charging"
                                             : discharging
                                               ? "On battery"
                                               : "Battery active"
    readonly property string healthText: BatteryManager.batteryHealth > 0
                                         ? String(Math.round(BatteryManager.batteryHealth)) + "% health"
                                         : "Health pending"
    readonly property string wattsText: BatteryManager.batteryWatts > 0
                                        ? String(BatteryManager.batteryWatts.toFixed(2)) + " W"
                                        : "—"

    Component.onCompleted: BatteryManager.fetchDetails()

    layer.enabled: true
    layer.effect: MultiEffect {
        shadowEnabled: true
        shadowBlur: 2.0
        shadowVerticalOffset: 10
        shadowColor: Qt.rgba(0, 0, 0, 0.25)
    }

    // خلفية حيوية متدرجة
    Rectangle {
        anchors.fill: parent
        radius: parent.radius
        color: "transparent"
        gradient: Gradient {
            GradientStop { position: 0.0; color: Qt.alpha(root.accentColor, 0.12) }
            GradientStop { position: 0.6; color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.05) }
            GradientStop { position: 1.0; color: Qt.alpha(Theme.m3_secondary, 0.06) }
        }
    }

    // فقاعات الخلفية
    Rectangle {
        width: 180
        height: 180
        radius: 90
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.leftMargin: -70
        anchors.topMargin: -65
        color: Qt.alpha(root.accentContainer, 0.18)
        
        Behavior on color { ColorAnimation { duration: 400 } }
    }

    Rectangle {
        width: 140
        height: 140
        radius: 70
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.rightMargin: -48
        anchors.bottomMargin: -48
        color: Qt.alpha(Theme.m3_secondaryContainer, 0.12)
    }

    RowLayout {
        anchors.fill: parent
        anchors.margins: 18
        spacing: 16

        // اللوحة اليسرى (الملخص)
        Rectangle {
            id: leftCard
            Layout.preferredWidth: 150
            Layout.fillHeight: true
            radius: 28
            color: Qt.alpha(Theme.m3_surfaceContainerLow, 0.68)
            border.width: 1
            border.color: leftMouse.containsMouse ? Qt.alpha(root.accentColor, 0.3) : Qt.alpha(Theme.m3_outlineVariant, 0.16)
            scale: leftMouse.containsMouse ? 1.02 : 1.0

            Behavior on scale { NumberAnimation { duration: 250; easing.type: Easing.OutBack; easing.overshoot: 2.0 } }
            Behavior on border.color { ColorAnimation { duration: 200 } }

            MouseArea {
                id: leftMouse
                anchors.fill: parent
                //hoverEnabled: true
            }

            Rectangle {
                width: parent.width * 0.74
                height: 1
                anchors.top: parent.top
                anchors.topMargin: 1
                anchors.horizontalCenter: parent.horizontalCenter
                color: Qt.alpha("white", 0.14)
            }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 18
                spacing: 10

                Rectangle {
                    width: batteryChip.implicitWidth + 20
                    height: 30
                    radius: 15
                    color: Qt.alpha(root.accentContainer, 0.95)
                    border.width: 1
                    border.color: Qt.alpha(root.accentColor, 0.18)
                    Layout.alignment: Qt.AlignHCenter
                    
                    Behavior on color { ColorAnimation { duration: 300 } }

                    Text {
                        id: batteryChip
                        anchors.centerIn: parent
                        text: root.charging ? "Charging" : root.fullyCharged ? "Full" : "Battery"
                        font.pixelSize: 11
                        font.weight: Font.Black
                        color: root.criticalBattery ? Theme.m3_onErrorContainer
                                                   : root.charging ? Theme.m3_onPrimaryContainer
                                                                   : Theme.m3_onTertiaryContainer
                    }
                }

                Item { Layout.fillHeight: true }

                Text {
                    text: root.statusText
                    font.pixelSize: 15
                    font.weight: Font.DemiBold
                    color: Qt.alpha(Theme.m3_onSurfaceVariant, 0.86)
                    horizontalAlignment: Text.AlignHCenter
                    Layout.alignment: Qt.AlignHCenter
                }

                Text {
                    text: String(root.batteryLevel) + "%"
                    font.pixelSize: 56
                    font.weight: Font.Black
                    font.letterSpacing: -2.0
                    color: Theme.m3_onSurface
                    horizontalAlignment: Text.AlignHCenter
                    Layout.alignment: Qt.AlignHCenter
                }

                Text {
                    text: root.timeText
                    font.pixelSize: 13
                    font.weight: Font.Bold
                    color: Qt.alpha(Theme.m3_onSurface, 0.92)
                    horizontalAlignment: Text.AlignHCenter
                    Layout.alignment: Qt.AlignHCenter
                    wrapMode: Text.WordWrap
                    Layout.maximumWidth: 110
                }

                Text {
                    text: root.profileText
                    font.pixelSize: 11
                    font.weight: Font.Medium
                    color: Qt.alpha(Theme.m3_onSurfaceVariant, 0.65)
                    horizontalAlignment: Text.AlignHCenter
                    Layout.alignment: Qt.AlignHCenter
                }

                Item { Layout.fillHeight: true }

                Rectangle {
                    Layout.fillWidth: true
                    height: 64
                    radius: 24
                    color: Qt.alpha(root.accentContainer, 0.90)
                    border.width: 1
                    border.color: Qt.alpha(root.accentColor, 0.16)

                    Behavior on color { ColorAnimation { duration: 300 } }

                    ColumnLayout {
                        anchors.centerIn: parent
                        spacing: -2

                        Text {
                            text: root.criticalBattery ? "ALERT" : root.charging ? "LIVE" : "MODE"
                            font.pixelSize: 10
                            font.weight: Font.Black
                            color: root.criticalBattery ? Theme.m3_onErrorContainer
                                                       : root.charging ? Theme.m3_onPrimaryContainer
                                                                       : Theme.m3_onTertiaryContainer
                            opacity: 0.8
                            Layout.alignment: Qt.AlignHCenter
                        }

                        Text {
                            text: root.criticalBattery ? "LOW" : root.charging ? "+" : BatteryManager.currentProfile === "performance" ? "MAX" : BatteryManager.currentProfile === "power-saver" ? "ECO" : "OK"
                            font.pixelSize: 24
                            font.weight: Font.Black
                            color: root.criticalBattery ? Theme.m3_onErrorContainer
                                                       : root.charging ? Theme.m3_onPrimaryContainer
                                                                       : Theme.m3_onTertiaryContainer
                            Layout.alignment: Qt.AlignHCenter
                        }
                    }
                }
            }
        }

        // اللوحة اليمنى (التفاصيل والحلقة)
        Rectangle {
            id: rightCard
            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: 30
            color: Qt.alpha(Theme.m3_surfaceContainerLow, 0.32)
            border.width: 1
            border.color: rightMouse.containsMouse ? Qt.alpha(root.accentColor, 0.25) : Qt.alpha(Theme.m3_outlineVariant, 0.10)
            scale: rightMouse.containsMouse ? 1.015 : 1.0

            Behavior on scale { NumberAnimation { duration: 250; easing.type: Easing.OutBack; easing.overshoot: 1.5 } }
            Behavior on border.color { ColorAnimation { duration: 200 } }

            MouseArea {
                id: rightMouse
                anchors.fill: parent
                //hoverEnabled: true
            }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 16
                spacing: 14

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Text {
                        text: "Battery"
                        font.pixelSize: 18
                        font.weight: Font.DemiBold
                        color: Theme.m3_onSurface
                    }

                    Item { Layout.fillWidth: true }

                    Rectangle {
                        width: 38
                        height: 38
                        radius: 19
                        color: Qt.alpha(root.accentColor, 0.12)
                        
                        Behavior on color { ColorAnimation { duration: 300 } }

                        Text {
                            id: chargeIcon
                            anchors.centerIn: parent
                            text: root.charging ? "⚡" : root.fullyCharged ? "✓" : "⌁"
                            font.pixelSize: 18
                            color: root.accentColor
                            
                            // حركة النبض أثناء الشحن
                            SequentialAnimation on opacity {
                                running: root.charging
                                loops: Animation.Infinite
                                NumberAnimation { from: 0.4; to: 1.0; duration: 800; easing.type: Easing.InOutSine }
                                NumberAnimation { from: 1.0; to: 0.4; duration: 800; easing.type: Easing.InOutSine }
                            }
                        }
                    }
                }

                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    // هالة ضوئية خلف الحلقة
                    Rectangle {
                        width: 110
                        height: 110
                        radius: 55
                        anchors.centerIn: ringBase
                        color: Qt.alpha(root.accentColor, 0.15)
                        layer.enabled: true
                        layer.effect: MultiEffect {
                            blurEnabled: true
                            blurMax: 32
                            blur: 1.0
                        }
                        Behavior on color { ColorAnimation { duration: 400 } }
                    }

                    Rectangle {
                        id: ringBase
                        width: 136
                        height: 136
                        radius: 68
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left
                        anchors.leftMargin: 6
                        color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.42)
                        border.width: 10
                        border.color: Qt.alpha(Theme.m3_outlineVariant, 0.20)

                        Shape {
                            anchors.fill: parent
                            layer.enabled: true
                            layer.samples: 4
                            antialiasing: true

                            ShapePath {
                                strokeColor: root.accentColor
                                strokeWidth: 10
                                fillColor: "transparent"
                                capStyle: ShapePath.RoundCap
                                joinStyle: ShapePath.RoundJoin
                                startX: ringBase.width / 2
                                startY: 12

                                PathAngleArc {
                                    centerX: ringBase.width / 2
                                    centerY: ringBase.height / 2
                                    radiusX: 56
                                    radiusY: 56
                                    startAngle: -90
                                    // استخدام القيمة المتحركة لملء الحلقة بانسيابية
                                    sweepAngle: Math.max(8, 360 * root.animatedBatteryLevel / 100)
                                }
                            }
                        }

                        Rectangle {
                            anchors.centerIn: parent
                            width: 92
                            height: 92
                            radius: 46
                            color: Qt.alpha(root.accentContainer, 0.22)
                            border.width: 1
                            border.color: Qt.alpha(root.accentColor, 0.10)
                            
                            Behavior on color { ColorAnimation { duration: 300 } }

                            ColumnLayout {
                                anchors.centerIn: parent
                                spacing: -2

                                Text {
                                    // عرض الرقم كقيمة صحيحة أثناء التحريك ليعطي تأثير العداد
                                    text: String(Math.round(root.animatedBatteryLevel))
                                    font.pixelSize: 28
                                    font.weight: Font.Black
                                    color: Theme.m3_onSurface
                                    Layout.alignment: Qt.AlignHCenter
                                }

                                Text {
                                    text: "%"
                                    font.pixelSize: 12
                                    font.weight: Font.Bold
                                    color: Qt.alpha(Theme.m3_onSurfaceVariant, 0.75)
                                    Layout.alignment: Qt.AlignHCenter
                                }
                            }
                        }
                    }

                    ColumnLayout {
                        anchors.right: parent.right
                        anchors.rightMargin: 6
                        anchors.verticalCenter: parent.verticalCenter
                        width: 140
                        spacing: 10

                        // صندوق صحة البطارية
                        Rectangle {
                            id: healthBox
                            Layout.fillWidth: true
                            height: 54
                            radius: 18
                            color: healthMouse.containsMouse ? Qt.alpha(Theme.m3_surfaceContainerHighest, 0.6) : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.38)
                            border.width: 1
                            border.color: healthMouse.containsMouse ? Qt.alpha(Theme.m3_outlineVariant, 0.3) : Qt.alpha(Theme.m3_outlineVariant, 0.12)
                            
                            Behavior on color { ColorAnimation { duration: 150 } }
                            Behavior on border.color { ColorAnimation { duration: 150 } }

                            MouseArea {
                                id: healthMouse
                                anchors.fill: parent
                                hoverEnabled: true
                            }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 14
                                anchors.rightMargin: 14
                                spacing: 10

                                Rectangle {
                                    width: 30
                                    height: 30
                                    radius: 15
                                    color: Qt.alpha(root.accentColor, 0.14)

                                    Text {
                                        anchors.centerIn: parent
                                        text: root.charging ? "⚡" : "•"
                                        font.pixelSize: 14
                                        color: root.accentColor
                                    }
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: -2

                                    Text {
                                        text: "Health"
                                        font.pixelSize: 11
                                        font.weight: Font.Medium
                                        color: Qt.alpha(Theme.m3_onSurfaceVariant, 0.72)
                                    }

                                    Text {
                                        text: root.healthText
                                        font.pixelSize: 13
                                        font.weight: Font.Bold
                                        color: Theme.m3_onSurface
                                        elide: Text.ElideRight
                                    }
                                }
                            }
                        }

                        // صندوق سحب الطاقة
                        Rectangle {
                            id: powerBox
                            Layout.fillWidth: true
                            height: 54
                            radius: 18
                            color: powerMouse.containsMouse ? Qt.alpha(Theme.m3_surfaceContainerHighest, 0.6) : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.38)
                            border.width: 1
                            border.color: powerMouse.containsMouse ? Qt.alpha(Theme.m3_outlineVariant, 0.3) : Qt.alpha(Theme.m3_outlineVariant, 0.12)

                            Behavior on color { ColorAnimation { duration: 150 } }
                            Behavior on border.color { ColorAnimation { duration: 150 } }

                            MouseArea {
                                id: powerMouse
                                anchors.fill: parent
                                hoverEnabled: true
                            }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 14
                                anchors.rightMargin: 14
                                spacing: 10

                                Rectangle {
                                    width: 30
                                    height: 30
                                    radius: 15
                                    color: Qt.alpha(Theme.m3_secondary, 0.12)

                                    Text {
                                        anchors.centerIn: parent
                                        text: BatteryManager.batteryWatts > 0 ? "W" : "~"
                                        font.pixelSize: 12
                                        font.weight: Font.Bold
                                        color: Theme.m3_secondary
                                    }
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: -2

                                    Text {
                                        text: "Power draw"
                                        font.pixelSize: 11
                                        font.weight: Font.Medium
                                        color: Qt.alpha(Theme.m3_onSurfaceVariant, 0.72)
                                    }

                                    Text {
                                        text: root.wattsText
                                        font.pixelSize: 13
                                        font.weight: Font.Bold
                                        color: Theme.m3_onSurface
                                    }
                                }
                            }
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    height: 44
                    radius: 22
                    color: "transparent"
                    border.width: 1
                    border.color: Qt.alpha(Theme.m3_outlineVariant, 0.10)

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        spacing: 8

                        Rectangle {
                            width: 28
                            height: 28
                            radius: 14
                            color: Qt.alpha(root.accentContainer, 0.8)
                            
                            Behavior on color { ColorAnimation { duration: 300 } }

                            Text {
                                anchors.centerIn: parent
                                text: String(root.batteryLevel)
                                font.pixelSize: 11
                                font.weight: Font.Bold
                                color: root.criticalBattery ? Theme.m3_onErrorContainer
                                                           : root.charging ? Theme.m3_onPrimaryContainer
                                                                           : Theme.m3_onTertiaryContainer
                            }
                        }

                        Text {
                            text: BatteryManager.batteryModel !== "—" ? BatteryManager.batteryModel : root.timeText
                            font.pixelSize: 13
                            font.weight: Font.DemiBold
                            color: Theme.m3_onSurface
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                        }

                        Text {
                            text: root.profileText
                            font.pixelSize: 13
                            font.weight: Font.Bold
                            color: root.accentColor
                            
                            Behavior on color { ColorAnimation { duration: 300 } }
                        }
                    }
                }
            }
        }
    }
}