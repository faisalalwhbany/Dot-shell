import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import qs.themes 1.0
import qs.services
import qs.modules

M3WidgetSurface {
    id: root

    width: 390
    height: 240
    

    readonly property int batteryLevel: BatteryManager.percentage
    property real animatedBatteryLevel: batteryLevel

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
    readonly property color onAccentContainer: criticalBattery
                                               ? Theme.m3_onErrorContainer
                                               : charging
                                                 ? Theme.m3_onPrimaryContainer
                                                 : Theme.m3_onTertiaryContainer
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

    Behavior on animatedBatteryLevel {
        NumberAnimation {
            duration: 1200
            easing.type: Easing.OutExpo
        }
    }

    onBatteryLevelChanged: animatedBatteryLevel = batteryLevel

    Component.onCompleted: {
        animatedBatteryLevel = batteryLevel
        BatteryManager.fetchDetails()
    }

    

    Rectangle {
        anchors.fill: parent
        radius: parent.radius
        color: "transparent"
        gradient: Gradient {
            GradientStop { position: 0.0; color: Qt.alpha(root.accentColor, 0.11) }
            GradientStop { position: 0.55; color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.05) }
            GradientStop { position: 1.0; color: Qt.alpha(Theme.m3_secondary, 0.06) }
        }
    }

    Rectangle {
        width: 176
        height: 176
        radius: 88
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.leftMargin: -68
        anchors.topMargin: -62
        color: Qt.alpha(root.accentContainer, 0.18)
        Behavior on color { ColorAnimation { duration: 350 } }
    }

    Rectangle {
        width: 138
        height: 138
        radius: 69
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

        Rectangle {
            id: leftCard
            Layout.preferredWidth: 146
            Layout.fillHeight: true
            radius: 28
            color: Qt.alpha(Theme.m3_surfaceContainerLow, 0.66)
            border.width: 1
            border.color: Qt.alpha(Theme.m3_outlineVariant, 0.14)

            Rectangle {
                width: parent.width * 0.74
                height: 1
                anchors.top: parent.top
                anchors.topMargin: 1
                anchors.horizontalCenter: parent.horizontalCenter
                color: Qt.alpha("white", 0.12)
            }

            ColumnLayout {
                anchors.fill: parent
                anchors.leftMargin: 18
                anchors.rightMargin: 18
                anchors.topMargin: 18
                anchors.bottomMargin: 18
                spacing: 8

                Rectangle {
                    width: batteryChip.implicitWidth + 20
                    height: 30
                    radius: 15
                    color: Qt.alpha(root.accentContainer, 0.94)
                    border.width: 1
                    border.color: Qt.alpha(root.accentColor, 0.16)
                    Layout.alignment: Qt.AlignHCenter
                    Behavior on color { ColorAnimation { duration: 300 } }

                    Text {
                        id: batteryChip
                        anchors.centerIn: parent
                        text: root.charging ? "Charging" : root.fullyCharged ? "Full" : "Battery"
                        font.pixelSize: 11
                        font.weight: Font.Black
                        //color: root.onAccentContainer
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
                    color: Qt.alpha(Theme.m3_onSurfaceVariant, 0.84)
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
                    color: Qt.alpha(Theme.m3_onSurface, 0.90)
                    horizontalAlignment: Text.AlignHCenter
                    Layout.alignment: Qt.AlignHCenter
                    wrapMode: Text.WordWrap
                    Layout.maximumWidth: 110
                }

                Text {
                    text: root.profileText
                    font.pixelSize: 11
                    font.weight: Font.Medium
                    color: Qt.alpha(Theme.m3_onSurfaceVariant, 0.64)
                    horizontalAlignment: Text.AlignHCenter
                    Layout.alignment: Qt.AlignHCenter
                }

                Item { Layout.fillHeight: true }

                Rectangle {
                    Layout.fillWidth: true
                    height: 56
                    radius: 20
                    color: Qt.alpha(root.accentContainer, 0.90)
                    border.width: 1
                    border.color: Qt.alpha(root.accentColor, 0.14)
                    Behavior on color { ColorAnimation { duration: 300 } }

                    ColumnLayout {
                        anchors.centerIn: parent
                        spacing: -2

                        Text {
                            text: root.criticalBattery ? "ALERT" : root.charging ? "LIVE" : "MODE"
                            font.pixelSize: 10
                            font.weight: Font.Black
                            //color: root.onAccentContainer
                            color: root.criticalBattery ? Theme.m3_onErrorContainer
                                                       : root.charging ? Theme.m3_onPrimaryContainer
                                                                       : Theme.m3_onTertiaryContainer
                            opacity: 0.8
                            Layout.alignment: Qt.AlignHCenter
                        }

                        Text {
                            text: root.criticalBattery ? "LOW" : root.charging ? "+" : BatteryManager.currentProfile === "performance" ? "MAX" : BatteryManager.currentProfile === "power-saver" ? "ECO" : "OK"
                            font.pixelSize: 22
                            font.weight: Font.Black
                            //color: root.onAccentContainer
                            color: root.criticalBattery ? Theme.m3_onErrorContainer
                                                       : root.charging ? Theme.m3_onPrimaryContainer
                                                                       : Theme.m3_onTertiaryContainer
                            Layout.alignment: Qt.AlignHCenter
                        }
                    }
                }
            }
        }

        Rectangle {
            id: rightCard
            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: 30
            color: Qt.alpha(Theme.m3_surfaceContainerLow, 0.32)
            border.width: 1
            border.color: Qt.alpha(Theme.m3_outlineVariant, 0.10)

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
                            anchors.centerIn: parent
                            text: root.charging ? "⚡" : root.fullyCharged ? "✓" : "⌁"
                            font.pixelSize: 18
                            color: root.accentColor

                            SequentialAnimation on opacity {
                                running: root.charging
                                loops: Animation.Infinite
                                NumberAnimation { from: 0.45; to: 1.0; duration: 850; easing.type: Easing.InOutSine }
                                NumberAnimation { from: 1.0; to: 0.45; duration: 850; easing.type: Easing.InOutSine }
                            }
                        }
                    }
                }

                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    Rectangle {
                        width: 95
                        height: 95
                        radius: 54
                        anchors.centerIn: batteryRing
                        color: Qt.alpha(root.accentColor, 0.10)
                        layer.enabled: true
                        layer.effect: MultiEffect {
                            blurEnabled: true
                            blurMax: 15
                            blur: 1.0
                        }
                        Behavior on color { ColorAnimation { duration: 350 } }
                    }

                    CircularProgressRing {
                        id: batteryRing
                        width: 126
                        height: 126
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left
                        anchors.leftMargin: 6
                        progress: Math.max(0.01, Math.min(1.0, root.animatedBatteryLevel / 100.0))
                        strokeWidth: 8
                        strokeMargin: 8
                        trackColor: Qt.alpha(Theme.m3_outlineVariant, 0.24)
                        ringColor: root.accentColor

                        Rectangle {
                            anchors.centerIn: parent
                            width: 80
                            height: 80
                            radius: 40
                            color: Qt.alpha(root.accentContainer, 0.20)
                            border.width: 1
                            border.color: Qt.alpha(root.accentColor, 0.10)
                            Behavior on color { ColorAnimation { duration: 300 } }

                            ColumnLayout {
                                anchors.centerIn: parent
                                spacing: -2

                                Text {
                                    text: String(Math.round(root.animatedBatteryLevel))
                                    font.pixelSize: 24
                                    font.weight: Font.Black
                                    color: Theme.m3_onSurface
                                    Layout.alignment: Qt.AlignHCenter
                                }

                                Text {
                                    text: "%"
                                    font.pixelSize: 12
                                    font.weight: Font.Bold
                                    color: Qt.alpha(Theme.m3_onSurfaceVariant, 0.74)
                                    Layout.alignment: Qt.AlignHCenter
                                }
                            }
                        }
                    }

                    ColumnLayout {
                        anchors.right: parent.right
                        anchors.rightMargin: 6
                        anchors.verticalCenter: parent.verticalCenter
                        width: 138
                        spacing: 10

                        Rectangle {
                            Layout.fillWidth: true
                            height: 50
                            radius: 17
                            color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.40)
                            border.width: 1
                            border.color: Qt.alpha(Theme.m3_outlineVariant, 0.12)

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 12
                                anchors.rightMargin: 12
                                spacing: 10

                                Rectangle {
                                    width: 28
                                    height: 28
                                    radius: 14
                                    color: Qt.alpha(root.accentColor, 0.14)

                                    Text {
                                        anchors.centerIn: parent
                                        text: root.charging ? "⚡" : "•"
                                        font.pixelSize: 13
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
                                        font.pixelSize: 12
                                        font.weight: Font.Bold
                                        color: Theme.m3_onSurface
                                        elide: Text.ElideRight
                                    }
                                }
                            }
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            height: 50
                            radius: 17
                            color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.40)
                            border.width: 1
                            border.color: Qt.alpha(Theme.m3_outlineVariant, 0.12)

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 12
                                anchors.rightMargin: 12
                                spacing: 10

                                Rectangle {
                                    width: 28
                                    height: 28
                                    radius: 14
                                    color: Qt.alpha(Theme.m3_secondary, 0.12)

                                    Text {
                                        anchors.centerIn: parent
                                        text: BatteryManager.batteryWatts > 0 ? "W" : "~"
                                        font.pixelSize: 11
                                        font.weight: Font.Black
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
                                        font.pixelSize: 12
                                        font.weight: Font.Bold
                                        color: Theme.m3_onSurface
                                        elide: Text.ElideRight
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
                            color: Qt.alpha(root.accentContainer, 0.80)
                            Behavior on color { ColorAnimation { duration: 300 } }

                            Text {
                                anchors.centerIn: parent
                                text: String(root.batteryLevel)
                                font.pixelSize: 11
                                font.weight: Font.Bold
                                //color: root.onAccentContainer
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
                        }
                    }
                }
            }
        }
    }
}