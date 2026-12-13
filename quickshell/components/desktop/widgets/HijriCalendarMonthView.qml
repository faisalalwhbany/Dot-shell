import QtQuick
import QtQuick.Layouts
import qs.themes 1.0
import qs.services

Rectangle {
    id: root

    radius: 30
    color: Qt.alpha(Theme.m3_surfaceContainerLow, 0.3)
    border.width: 1
    border.color: Qt.alpha(Theme.m3_outlineVariant, 0.10)

    SequentialAnimation {
        id: slideAnim

        ParallelAnimation {
            NumberAnimation {
                target: monthGrid
                property: "opacity"
                to: 0
                duration: 150
                easing.type: Easing.InCubic
            }
            NumberAnimation {
                target: gridTx
                property: "x"
                to: -HijriCalendarService.slideDir * 20
                duration: 150
                easing.type: Easing.InCubic
            }
            NumberAnimation {
                target: monthGrid
                property: "scale"
                to: 0.95
                duration: 150
                easing.type: Easing.InCubic
            }
        }

        PropertyAction {
            target: gridTx
            property: "x"
            value: HijriCalendarService.slideDir * 20
        }

        ParallelAnimation {
            NumberAnimation {
                target: monthGrid
                property: "opacity"
                to: 1
                duration: 250
                easing.type: Easing.OutCubic
            }
            NumberAnimation {
                target: gridTx
                property: "x"
                to: 0
                duration: 400
                easing.type: Easing.OutBack
                easing.overshoot: 0.8
            }
            NumberAnimation {
                target: monthGrid
                property: "scale"
                to: 1.0
                duration: 400
                easing.type: Easing.OutBack
                easing.overshoot: 0.8
            }
        }
    }

    Connections {
        target: HijriCalendarService
        function onDisplayDateChanged() {
            if (HijriCalendarService.slideDir !== 0)
                slideAnim.start()
        }
    }

    Connections {
        target: HijriCalendarService
        function onCurrentYearChanged() { monthGrid.forceLayout() }
        function onDisplayMonthChanged() { monthGrid.forceLayout() }
        function onSelectedDayChanged() { monthGrid.forceLayout() }
        function onSelectedMonthChanged() { monthGrid.forceLayout() }
        function onSelectedYearChanged() { monthGrid.forceLayout() }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 16
        spacing: 14

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            NavButton {
                icon: ""
                onClicked: HijriCalendarService.goPrev()
            }

            Item { Layout.fillWidth: true }

            Text {
                text: HijriCalendarService.monthLabel(HijriCalendarService.displayMonth, HijriCalendarService.currentYear)
                font.pixelSize: 18
                font.weight: Font.DemiBold
                color: Theme.m3_onSurface
                horizontalAlignment: Text.AlignHCenter
            }

            Item { Layout.fillWidth: true }

            NavButton {
                icon: ""
                onClicked: HijriCalendarService.goNext()
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 0

            Repeater {
                model: HijriCalendarService.dayLetters

                delegate: Item {
                    Layout.fillWidth: true
                    height: 24

                    Text {
                        anchors.centerIn: parent
                        text: modelData
                        font.pixelSize: 12
                        font.weight: Font.Medium
                        color: Qt.alpha(Theme.m3_onSurfaceVariant, 0.8)
                    }
                }
            }
        }

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true

            GridLayout {
                id: monthGrid
                anchors.fill: parent
                columns: 7
                rowSpacing: 4
                columnSpacing: 0
                transform: Translate {
                    id: gridTx
                    x: 0
                }

                Repeater {
                    model: 42

                    delegate: Item {
                        id: dayCell
                        required property int index

                        property var cellInfo: ({})
                        property int dayNum: 0
                        property bool isCurrentM: false
                        property int realMonth: 0
                        property int realYear: 0
                        readonly property bool todayFlag: HijriCalendarService.isToday(dayNum, realMonth, realYear)
                        readonly property bool selectedFlag: dayNum === HijriCalendarService.selectedDay
                                                            && realMonth === HijriCalendarService.selectedMonth
                                                            && realYear === HijriCalendarService.selectedYear
                        readonly property bool isTodaySelected: todayFlag && selectedFlag

                        function refreshCell() {
                            cellInfo = HijriCalendarService.getCellData(
                                HijriCalendarService.currentYear,
                                HijriCalendarService.displayMonth,
                                index
                            )
                            dayNum = cellInfo.day
                            isCurrentM = cellInfo.isCurrentMonth
                            realMonth = cellInfo.month
                            realYear = cellInfo.year
                        }

                        Component.onCompleted: refreshCell()

                        Layout.fillWidth: true
                        Layout.fillHeight: true

                        Rectangle {
                            anchors.centerIn: parent
                            width: 34
                            height: 34
                            radius: dayMouse.pressed ? width / 3 : width / 2
                            color: isTodaySelected ? Theme.m3_primary
                                                : selectedFlag ? Theme.m3_secondaryContainer
                                                : todayFlag ? Theme.m3_primary
                                                            : dayMouse.containsMouse ? Qt.alpha(Theme.m3_onSurface, 0.08)
                                                                                    : "transparent"
                            scale: dayMouse.pressed ? 0.75 : dayMouse.containsMouse ? 1.05 : 1.0

                            Behavior on scale {
                                NumberAnimation {
                                    duration: 250
                                    easing.type: Easing.OutBack
                                    easing.overshoot: 3.0
                                }
                            }

                            Behavior on color { ColorAnimation { duration: 150 } }
                            Behavior on radius { NumberAnimation { duration: 150 } }

                            Text {
                                anchors.centerIn: parent
                                text: String(dayCell.dayNum)
                                font.pixelSize: 14
                                font.weight: todayFlag || selectedFlag ? Font.Bold : Font.Medium
                                opacity: isCurrentM ? 1.0 : 0.3
                                color: isTodaySelected ? Theme.m3_onPrimary
                                                    : selectedFlag ? Theme.m3_onSecondaryContainer
                                                    : todayFlag ? Theme.m3_onPrimary
                                                                : Theme.m3_onSurface
                            }
                        }

                        Connections {
                            target: HijriCalendarService
                            function onCurrentYearChanged() { dayCell.refreshCell() }
                            function onDisplayMonthChanged() { dayCell.refreshCell() }
                            function onSelectedDayChanged() { dayCell.refreshCell() }
                            function onSelectedMonthChanged() { dayCell.refreshCell() }
                            function onSelectedYearChanged() { dayCell.refreshCell() }
                        }

                        MouseArea {
                            id: dayMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                HijriCalendarService.selectedDay = dayCell.dayNum
                                HijriCalendarService.selectedMonth = dayCell.realMonth
                                HijriCalendarService.selectedYear = dayCell.realYear

                                if (cellInfo.monthOffset === -1)
                                    HijriCalendarService.goPrev()
                                else if (cellInfo.monthOffset === 1)
                                    HijriCalendarService.goNext()
                            }
                        }
                    }
                }
            }
        }

        Rectangle {
            id: bottomBar
            Layout.fillWidth: true
            height: 48
            radius: 24
            color: "transparent"
            scale: resetMouse.pressed ? 0.97 : 1.0

            Behavior on scale {
                NumberAnimation {
                    duration: 200
                    easing.type: Easing.OutQuart
                }
            }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 8
                anchors.rightMargin: 4
                spacing: 8

                Rectangle {
                    width: 32
                    height: 32
                    radius: 16
                    color: Qt.alpha(Theme.m3_primaryContainer, 0.8)

                    Text {
                        anchors.centerIn: parent
                        text: String(HijriCalendarService.todayDay)
                        font.pixelSize: 12
                        font.weight: Font.Bold
                        color: Theme.m3_onPrimaryContainer
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0

                    Text {
                        text: "اليوم"
                        font.pixelSize: 14
                        font.weight: Font.DemiBold
                        color: Theme.m3_onSurface
                    }
                }

                Rectangle {
                    width: 60
                    height: 32
                    radius: 16
                    color: resetMouse.containsMouse ? Qt.alpha(Theme.m3_surfaceVariant, 0.8) : "transparent"

                    Behavior on color { ColorAnimation { duration: 150 } }

                    Text {
                        anchors.centerIn: parent
                        text: "اذهب"
                        font.pixelSize: 13
                        font.weight: Font.Bold
                        color: Theme.m3_primary
                    }
                }
            }

            MouseArea {
                id: resetMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: HijriCalendarService.goToday()
            }
        }
    }

    component NavButton: Rectangle {
        property string icon
        signal clicked()

        width: 36
        height: 36
        radius: navMouse.pressed ? 12 : 18
        color: navMouse.containsMouse ? Qt.alpha(Theme.m3_onSurface, 0.08) : "transparent"
        scale: navMouse.pressed ? 0.8 : navMouse.containsMouse ? 1.05 : 1.0

        Behavior on scale {
            NumberAnimation {
                duration: 250
                easing.type: Easing.OutBack
                easing.overshoot: 2.5
            }
        }

        Behavior on radius { NumberAnimation { duration: 200 } }
        Behavior on color { ColorAnimation { duration: 200 } }

        Text {
            anchors.centerIn: parent
            text: parent.icon
            font.pixelSize: 20
            color: Theme.m3_onSurface
        }

        MouseArea {
            id: navMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: parent.clicked()
        }
    }
}