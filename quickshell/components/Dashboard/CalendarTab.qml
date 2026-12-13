import QtQuick
import QtQuick.Layouts
import qs.themes 1.0
import qs.services
import qs.modules

ColumnLayout {
    id: calendarRoot

    spacing: 24
    Layout.fillWidth: true
    Layout.fillHeight: true

    RowLayout {
        Layout.fillWidth: true
        Layout.preferredHeight: 72
        spacing: 0

        ColumnLayout {
            spacing: 6

            RowLayout {
                spacing: 12

                Text {
                    id: monthTitle

                    text: CalendarService.monthName
                    color: Theme.m3_onSurface
                    font.pixelSize: 34
                    font.weight: Font.Black

                    Behavior on text {
                        SequentialAnimation {
                            NumberAnimation {
                                target: monthTitle
                                property: "scale"
                                to: 0.9
                                duration: 100
                            }
                            PropertyAction {}
                            NumberAnimation {
                                target: monthTitle
                                property: "scale"
                                to: 1.0
                                duration: 250
                                easing.type: Easing.OutBack
                            }
                        }
                    }
                }

                Rectangle {
                    height: 30
                    radius: 15
                    width: yearTxt.implicitWidth + 20
                    color: Qt.alpha(Theme.m3_primaryContainer, 0.6)
                    border.color: Qt.alpha(Theme.m3_primary, 0.15)
                    border.width: 1

                    Text {
                        id: yearTxt

                        anchors.centerIn: parent
                        text: CalendarService.currentYear
                        font.pixelSize: 15
                        font.weight: Font.Bold
                        font.letterSpacing: 1.5
                        color: Theme.m3_onPrimaryContainer
                    }
                }
            }

            RowLayout {
                spacing: 8

                Text {
                    text: "󰃭"
                    font.pixelSize: 15
                    color: Theme.m3_primary
                }

                Text {
                    text: CalendarService.todayFormatted
                    color: Theme.m3_onSurfaceVariant
                    font.pixelSize: 14
                    font.weight: Font.Medium
                }
            }
        }

        Item {
            Layout.fillWidth: true
        }

        RowLayout {
            spacing: 10

            Rectangle {
                height: 40
                radius: 20
                width: todayTxt.implicitWidth + 28
                color: todayHover.containsMouse
                       ? Theme.m3_primaryContainer
                       : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.8)
                border.color: todayHover.containsMouse ? Theme.m3_primary : "transparent"
                border.width: 1
                scale: todayHover.pressed ? 0.92 : 1.0

                Behavior on color { ColorAnimation { duration: 180 } }
                Behavior on border.color { ColorAnimation { duration: 180 } }
                Behavior on scale {
                    NumberAnimation {
                        duration: 250
                        easing.type: Easing.OutBack
                        easing.overshoot: 1.5
                    }
                }

                Text {
                    id: todayTxt

                    anchors.centerIn: parent
                    text: "اليوم"
                    font.pixelSize: 13
                    font.weight: Font.Bold
                    color: todayHover.containsMouse
                           ? Theme.m3_onPrimaryContainer
                           : Theme.m3_onSurfaceVariant

                    Behavior on color {
                        ColorAnimation {
                            duration: 180
                        }
                    }
                }

                MouseArea {
                    id: todayHover

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: CalendarService.goToday()
                }
            }

            ControlButton {
                icon: "󰁍"
                onClicked: CalendarService.goPrev()
            }

            ControlButton {
                icon: "󰁔"
                onClicked: CalendarService.goNext()
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        Layout.fillHeight: true
        spacing: 20

        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: 36
            color: Qt.alpha(Theme.m3_surfaceContainerHigh, 0.95)
            border.color: Qt.alpha(Theme.m3_outlineVariant, 0.3)
            border.width: 1

            Rectangle {
                anchors.fill: parent
                anchors.margins: 1
                radius: parent.radius - 1
                color: "transparent"
                border.color: Qt.alpha(Theme.m3_onSurface, 0.08)
                border.width: 1
            }

            CalendarMonthView {
                anchors.fill: parent
                anchors.margins: 28
                color: "transparent"
            }
        }

        PrayerWidget {
            id: prayerSection
            Layout.preferredWidth: 320
            Layout.fillHeight: true
        }
    }

    component ControlButton: Rectangle {
        property string icon
        signal clicked()

        width: 40
        height: 40
        radius: 20
        color: btnM.containsMouse ? Qt.alpha(Theme.m3_onSurface, 0.08) : "transparent"
        scale: btnM.pressed ? 0.90 : 1.0

        Behavior on color { ColorAnimation { duration: 180 } }
        Behavior on scale {
            NumberAnimation {
                duration: 250
                easing.type: Easing.OutBack
                easing.overshoot: 1.2
            }
        }

        Text {
            anchors.centerIn: parent
            text: parent.icon
            font.pixelSize: 20
            color: Theme.m3_onSurfaceVariant
        }

        MouseArea {
            id: btnM
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: parent.clicked()
        }
    }
}