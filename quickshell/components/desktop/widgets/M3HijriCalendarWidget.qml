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
    height: 420
    
    

    readonly property int selectedWeekday: HijriCalendarService.selectedWeekday(
        HijriCalendarService.selectedYear,
        HijriCalendarService.selectedMonth,
        HijriCalendarService.selectedDay
    )
    readonly property bool selectedIsToday: HijriCalendarService.isToday(
        HijriCalendarService.selectedDay,
        HijriCalendarService.selectedMonth,
        HijriCalendarService.selectedYear
    )

    

    WheelHandler {
        onWheel: event => {
            if (event.angleDelta.y > 0)
                HijriCalendarService.goPrev()
            else
                HijriCalendarService.goNext()
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: parent.radius
        color: "transparent"
        gradient: Gradient {
            GradientStop { position: 0.0; color: Qt.alpha(Theme.m3_primary, 0.12) }
            GradientStop { position: 0.55; color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.05) }
            GradientStop { position: 1.0; color: Qt.alpha(Theme.m3_tertiary, 0.08) }
        }
    }

    Rectangle {
        width: 160
        height: 160
        radius: 80
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.leftMargin: -60
        anchors.topMargin: -50
        color: Qt.alpha(Theme.m3_primaryContainer, 0.15)
    }

    Rectangle {
        width: 130
        height: 130
        radius: 65
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.rightMargin: -40
        anchors.bottomMargin: -38
        color: Qt.alpha(Theme.m3_tertiaryContainer, 0.10)
    }

    RowLayout {
        anchors.fill: parent
        anchors.margins: 18
        spacing: 16

        Rectangle {
            Layout.preferredWidth: 142
            Layout.fillHeight: true
            radius: 28
            color: Qt.alpha(Theme.m3_surfaceContainerLow, 0.65)
            border.width: 1
            border.color: Qt.alpha(Theme.m3_outlineVariant, 0.16)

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
                anchors.leftMargin: 18
                anchors.rightMargin: 18
                anchors.topMargin: 18
                anchors.bottomMargin: 18
                spacing: 8

                Rectangle {
                    width: leftChip.implicitWidth + 20
                    height: 30
                    radius: 15
                    color: Qt.alpha(Theme.m3_primaryContainer, 0.95)
                    border.width: 1
                    border.color: Qt.alpha(Theme.m3_onPrimaryContainer, 0.15)
                    Layout.alignment: Qt.AlignHCenter

                    Text {
                        id: leftChip
                        anchors.centerIn: parent
                        text: root.selectedIsToday ? "اليوم" : HijriCalendarService.monthShort[HijriCalendarService.selectedMonth]
                        font.pixelSize: 11
                        font.weight: Font.Black
                        color: Theme.m3_onPrimaryContainer
                    }
                }

                Item { Layout.fillHeight: true }

                Text {
                    text: HijriCalendarService.dayNames[root.selectedWeekday]
                    font.pixelSize: 15
                    font.weight: Font.DemiBold
                    color: Qt.alpha(Theme.m3_onSurfaceVariant, 0.8)
                    horizontalAlignment: Text.AlignHCenter
                    Layout.alignment: Qt.AlignHCenter
                }

                Text {
                    text: String(HijriCalendarService.selectedDay)
                    font.pixelSize: 82
                    font.weight: Font.Black
                    font.letterSpacing: -3.0
                    color: Theme.m3_onSurface
                    horizontalAlignment: Text.AlignHCenter
                    Layout.alignment: Qt.AlignHCenter
                }

                Text {
                    text: HijriCalendarService.monthNames[HijriCalendarService.selectedMonth] + "\n" + String(HijriCalendarService.selectedYear)
                    font.pixelSize: 15
                    font.weight: Font.Bold
                    color: Qt.alpha(Theme.m3_onSurface, 0.95)
                    horizontalAlignment: Text.AlignHCenter
                    Layout.alignment: Qt.AlignHCenter
                }

                Text {
                    text: root.selectedIsToday ? "اليوم الحالي" : "التاريخ المحدد"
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
                    color: root.selectedIsToday ? Qt.alpha(Theme.m3_primaryContainer, 0.90)
                                                : Qt.alpha(Theme.m3_secondaryContainer, 0.84)
                    border.width: 1
                    border.color: Qt.alpha(root.selectedIsToday ? Theme.m3_onPrimaryContainer
                                                                : Theme.m3_onSecondaryContainer, 0.15)

                    ColumnLayout {
                        anchors.centerIn: parent
                        spacing: -2

                        Text {
                            text: root.selectedIsToday ? "اليوم" : HijriCalendarService.dayLetters[root.selectedWeekday]
                            font.pixelSize: 10
                            font.weight: Font.Black
                            color: root.selectedIsToday ? Theme.m3_onPrimaryContainer
                                                        : Theme.m3_onSecondaryContainer
                            opacity: 0.8
                            Layout.alignment: Qt.AlignHCenter
                        }

                        Text {
                            text: root.selectedIsToday ? String(HijriCalendarService.selectedDay)
                                                       : HijriCalendarService.monthShort[HijriCalendarService.selectedMonth]
                            font.pixelSize: 24
                            font.weight: Font.Black
                            color: root.selectedIsToday ? Theme.m3_onPrimaryContainer
                                                        : Theme.m3_onSecondaryContainer
                            Layout.alignment: Qt.AlignHCenter
                        }
                    }
                }
            }
        }

        HijriCalendarMonthView {
            Layout.fillWidth: true
            Layout.fillHeight: true
        }
    }
}