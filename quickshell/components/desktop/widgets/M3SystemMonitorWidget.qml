import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.themes 1.0
import qs.services
import qs.modules

M3WidgetSurface {
    id: root

    width: 420
    height: 210
    
    

    Rectangle {
        id: topLeftBlob
        width: 160
        height: 160
        radius: 80
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.leftMargin: -50
        anchors.topMargin: -50
        color: Qt.alpha(Theme.m3_primaryContainer, 0.20)

        SequentialAnimation on anchors.leftMargin {
            loops: Animation.Infinite
            NumberAnimation { to: -30; duration: 6000; easing.type: Easing.InOutSine }
            NumberAnimation { to: -50; duration: 6000; easing.type: Easing.InOutSine }
        }
    }

    Rectangle {
        id: bottomRightBlob
        width: 130
        height: 130
        radius: 65
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.rightMargin: -40
        anchors.bottomMargin: -40
        color: Qt.alpha(Theme.m3_tertiaryContainer, 0.18)

        SequentialAnimation on anchors.bottomMargin {
            loops: Animation.Infinite
            NumberAnimation { to: -20; duration: 5000; easing.type: Easing.InOutSine }
            NumberAnimation { to: -40; duration: 5000; easing.type: Easing.InOutSine }
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: parent.radius
        color: "transparent"
        gradient: Gradient {
            GradientStop { position: 0.0; color: Qt.alpha(Theme.m3_primary, 0.12) }
            GradientStop { position: 0.60; color: "transparent" }
            GradientStop { position: 1.0; color: Qt.alpha(Theme.m3_tertiary, 0.10) }
        }
    }

    Rectangle {
        width: parent.width * 0.85
        height: 1.5
        anchors.top: parent.top
        anchors.topMargin: 1
        anchors.horizontalCenter: parent.horizontalCenter
        color: Qt.alpha("white", 0.35)
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 16
        spacing: 12

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 10

            StatCircleCard {
                title: "CPU"
                subtitle: SystemManager.cpuTemp > 0 ? Number(SystemManager.cpuTemp).toFixed(0) + "°C" : "Processor"
                valueText: Number(animatedProgress * 100).toFixed(0) + "%"
                progress: SystemManager.cpuLoad
                accent: SystemManager.cpuLoad > 0.85 ? Theme.m3_error : Theme.m3_primary
                accentContainer: SystemManager.cpuLoad > 0.85 ? Theme.m3_errorContainer : Theme.m3_primaryContainer
                onAccentContainer: SystemManager.cpuLoad > 0.85 ? Theme.m3_onErrorContainer : Theme.m3_onPrimaryContainer
                iconText: "CPU"
            }

            StatCircleCard {
                title: "RAM"
                subtitle: SystemManager.ramInfoStr !== "..." ? SystemManager.ramInfoStr : "Memory"
                valueText: Number(animatedProgress * 100).toFixed(0) + "%"
                progress: SystemManager.ramLoad
                accent: SystemManager.ramLoad > 0.85 ? Theme.m3_error : Theme.m3_secondary
                accentContainer: SystemManager.ramLoad > 0.85 ? Theme.m3_errorContainer : Theme.m3_secondaryContainer
                onAccentContainer: SystemManager.ramLoad > 0.85 ? Theme.m3_onErrorContainer : Theme.m3_onSecondaryContainer
                iconText: "RAM"
            }

            StatCircleCard {
                title: "Disk"
                subtitle: SystemManager.diskInfoStr !== "..." ? SystemManager.diskInfoStr : "Storage"
                valueText: Number(animatedProgress * 100).toFixed(0) + "%"
                progress: SystemManager.diskLoad
                accent: Theme.m3_tertiary
                accentContainer: Theme.m3_tertiaryContainer
                onAccentContainer: Theme.m3_onTertiaryContainer
                iconText: "DSK"
            }

            StatCircleCard {
                title: "Temp"
                subtitle: SystemManager.cpuName !== "" ? SystemManager.cpuName.split(' ').slice(0,2).join(' ') : "Thermal"
                valueText: Number(animatedValue).toFixed(0) + "°"
                progress: Math.min(1.0, SystemManager.cpuTemp / 100.0)
                accent: SystemManager.cpuTemp >= 80 ? Theme.m3_error : Theme.m3_primary
                accentContainer: SystemManager.cpuTemp >= 80 ? Theme.m3_errorContainer : Theme.m3_primaryContainer
                onAccentContainer: SystemManager.cpuTemp >= 80 ? Theme.m3_onErrorContainer : Theme.m3_onPrimaryContainer
                iconText: "TMP"
                displayMode: "temperature"
            }
        }
    }

    component StatCircleCard: Rectangle {
        id: card

        property string title: ""
        property string subtitle: ""
        property string valueText: "0%"
        property real progress: 0
        property color accent: Theme.m3_primary
        property color accentContainer: Theme.m3_primaryContainer
        property color onAccentContainer: Theme.m3_onPrimaryContainer
        property string iconText: ""
        property string displayMode: "percent"
        property real animatedProgress: Math.max(0.01, Math.min(1.0, progress))
        property real animatedValue: displayMode === "temperature" ? animatedProgress * 100.0 : animatedProgress * 100.0

        onProgressChanged: animatedProgress = Math.max(0.01, Math.min(1.0, progress))

        Behavior on animatedProgress {
            NumberAnimation {
                duration: 900
                easing.type: Easing.InOutCubic
            }
        }

        Layout.fillWidth: true
        Layout.fillHeight: true
        radius: 24
        color: mouseArea.containsMouse ? Qt.alpha(Theme.m3_surfaceContainerLow, 0.85) : Qt.alpha(Theme.m3_surfaceContainerLow, 0.50)
        border.width: 1
        border.color: mouseArea.containsMouse ? Qt.alpha(card.accent, 0.40) : Qt.alpha(Theme.m3_outlineVariant, 0.15)

        Behavior on color { ColorAnimation { duration: 250 } }
        Behavior on border.color { ColorAnimation { duration: 250 } }
        scale: mouseArea.containsMouse ? 1.04 : 1.00
        Behavior on scale { NumberAnimation { duration: 300; easing.type: Easing.OutBack } }

        MouseArea {
            id: mouseArea
            anchors.fill: parent
            hoverEnabled: true
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 10
            spacing: 4

            RowLayout {
                Layout.fillWidth: true
                spacing: 4

                Rectangle {
                    width: 26
                    height: 26
                    radius: 13
                    color: card.accentContainer
                    Behavior on color { ColorAnimation { duration: 300 } }

                    Text {
                        anchors.centerIn: parent
                        text: card.iconText
                        font.pixelSize: 8
                        font.weight: Font.Black
                        color: card.onAccentContainer
                        Behavior on color { ColorAnimation { duration: 300 } }
                    }
                }

                Item { Layout.fillWidth: true }

                Text {
                    text: card.title
                    font.pixelSize: 12
                    font.weight: Font.Black
                    color: Theme.m3_onSurface
                }
            }

            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                CircularProgressRing {
                    id: progressRing
                    width: 74
                    height: 74
                    anchors.centerIn: parent
                    progress: card.animatedProgress
                    strokeWidth: 6
                    strokeMargin: 4
                    trackColor: Qt.alpha(Theme.m3_outlineVariant, 0.20)
                    ringColor: card.accent
                    Behavior on ringColor { ColorAnimation { duration: 300 } }

                    Rectangle {
                        anchors.centerIn: parent
                        width: 52
                        height: 52
                        radius: 26
                        color: Qt.alpha(card.accentContainer, 0.20)
                        border.width: 1
                        border.color: Qt.alpha(card.accent, 0.15)
                        Behavior on color { ColorAnimation { duration: 300 } }

                        SequentialAnimation on opacity {
                            running: card.accent === Theme.m3_error
                            loops: Animation.Infinite
                            NumberAnimation { to: 0.5; duration: 800; easing.type: Easing.InOutSine }
                            NumberAnimation { to: 1.0; duration: 800; easing.type: Easing.InOutSine }
                        }

                        ColumnLayout {
                            anchors.centerIn: parent
                            spacing: 0

                            Text {
                                text: card.valueText
                                font.pixelSize: 14
                                font.weight: Font.Black
                                color: Theme.m3_onSurface
                                Layout.alignment: Qt.AlignHCenter
                            }
                        }
                    }
                }
            }

            Text {
                text: card.subtitle
                font.pixelSize: 9
                font.weight: Font.Bold
                color: Qt.alpha(Theme.m3_onSurfaceVariant, 0.70)
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight
                Layout.fillWidth: true
            }
        }
    }
}