//SwissAnalogClock.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import qs.themes 1.0
import qs.modules.RoundedPolygon
import qs.services
import qs.modules
import qs.components.desktop.widgets

M3WidgetSurface {
    id: root

    implicitWidth: 340
    implicitHeight: 260
    shadowBlurAmount: 1.4
    shadowYOffset: 10
    color: "transparent"
    border.width: 0
    backgroundGradient: "transparent"

    Item {
        anchors.fill: parent
        anchors.margins: 16

        ShapeCanvas {
            anchors.centerIn: parent
            implicitWidth: 220
            implicitHeight: 220
            color: Theme.m3_surfaceContainer
            roundedPolygon: IconShapeRegistry.getPolygon("cookie12Sided")
            z: -5
        }

        Item {
            id: dialWrap
            readonly property int dialSize: 196
            readonly property real centerXY: dialSize / 2
            
            width: dialSize
            height: dialSize
            anchors.centerIn: parent

            // 1. علامات الدقائق والساعات (Ticks)
            Repeater {
                model: 60
                delegate: Rectangle {
                    required property int index
                    readonly property bool isHour: index % 5 === 0
                    
                    width: isHour ? 2.6 : 1.0
                    height: isHour ? 12 : 4
                    radius: width / 2
                    color: isHour 
                           ? Qt.alpha(Theme.m3_onSurface, 0.86) 
                           : Qt.alpha(Theme.m3_onSurfaceVariant, 0.20)
                    antialiasing: true

                    readonly property real angleDeg: index * 6
                    readonly property real angleRad: angleDeg * Math.PI / 180
                    readonly property real tickRadius: dialWrap.centerXY - 14
                    
                    x: dialWrap.centerXY - width / 2 + Math.sin(angleRad) * tickRadius
                    y: dialWrap.centerXY - height / 2 - Math.cos(angleRad) * tickRadius
                    rotation: angleDeg
                }
            }

            // 2. أرقام الساعات
            Repeater {
                model: 12
                delegate: Text {
                    required property int index
                    readonly property var numerals: ["12", "1", "2", "3", "4", "5", "6", "7", "8", "9", "10", "11"]
                    readonly property bool isMain: index === 0 || index === 3 || index === 6 || index === 9

                    text: numerals[index]
                    font.pixelSize: isMain ? 17 : 13
                    font.weight: isMain ? Font.Bold : Font.DemiBold
                    font.letterSpacing: isMain ? 0.25 : 0.0
                    color: isMain 
                           ? Qt.alpha(Theme.m3_onSurface, 0.95) 
                           : Qt.alpha(Theme.m3_onSurface, 0.64)

                    readonly property real angleRad: (index * 30 - 90) * Math.PI / 180
                    readonly property real numRadius: 54
                    x: (dialWrap.width - implicitWidth) / 2 + Math.cos(angleRad) * numRadius
                    y: (dialWrap.height - implicitHeight) / 2 + Math.sin(angleRad) * numRadius
                }
            }

            // 3. صندوق التاريخ
            Rectangle {
                width: 76
                height: 24
                radius: 12
                anchors.centerIn: parent
                anchors.verticalCenterOffset: 26
                color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.88)
                border.width: 1
                border.color: Qt.alpha(Theme.m3_outlineVariant, 0.10)
                z: -2

                Text {
                    anchors.centerIn: parent
                    text: Qt.formatDate(ClockTimeService.now, "ddd d MMM")
                    font.pixelSize: 10
                    font.weight: Font.Medium
                    font.letterSpacing: 0.25
                    color: Qt.alpha(Theme.m3_onSurfaceVariant, 0.78)
                }
            }

            // 4. حاوية العقارب مع التأثير (Layer)
            Item {
                anchors.fill: parent
                layer.enabled: true
                layer.effect: MultiEffect {
                    shadowEnabled: true
                    shadowColor: Qt.rgba(0, 0, 0, 0.16)
                    shadowBlur: 0.55
                    shadowVerticalOffset: 3
                    shadowHorizontalOffset: 1
                }

                component ClockHand : Item {
                    id: handRoot
                    width: 1
                    height: 1
                    anchors.centerIn: parent

                    property real angle: 0
                    property real mainLength: 50
                    property real tailLength: 14
                    property real handWidth: 4
                    property color handColor: Theme.m3_onSurface

                    rotation: angle

                    Rectangle {
                        width: handRoot.handWidth
                        height: handRoot.mainLength
                        radius: handRoot.handWidth / 2
                        color: handRoot.handColor
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: -handRoot.mainLength
                        antialiasing: true
                    }

                    Rectangle {
                        width: handRoot.handWidth
                        height: handRoot.tailLength
                        radius: handRoot.handWidth / 2
                        color: handRoot.handColor
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 0
                        antialiasing: true
                    }
                }

                ClockHand {
                    angle: ClockTimeService.sweepHour * 30
                    mainLength: 39
                    tailLength: 15
                    handWidth: 6
                    handColor: Theme.m3_onSurface
                }

                ClockHand {
                    angle: ClockTimeService.sweepMinute * 6
                    mainLength: 58
                    tailLength: 19
                    handWidth: 4
                    handColor: Qt.alpha(Theme.m3_primary, 0.95)
                }

                ClockHand {
                    angle: ClockTimeService.sweepSecond * 6
                    mainLength: 63
                    tailLength: 24
                    handWidth: 1.5
                    handColor: Theme.m3_tertiary

                    Rectangle {
                        width: 7
                        height: 7
                        radius: 3.5
                        color: Theme.m3_tertiary
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: -67
                    }
                }

                Rectangle {
                    anchors.centerIn: parent
                    width: 16
                    height: 16
                    radius: 8
                    color: Theme.m3_surface
                    border.width: 2.5
                    border.color: Theme.m3_onSurface

                    Rectangle {
                        anchors.centerIn: parent
                        width: 4
                        height: 4
                        radius: 2
                        color: Theme.m3_tertiary
                    }
                }
            }
        }
    }
}