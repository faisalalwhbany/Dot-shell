//CalendarMonthView.qml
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

    // ثوابت لتسهيل التعديل على التصميم
    readonly property int cellSize: 34
    readonly property int gridSpacing: 4

    SequentialAnimation {
        id: slideAnim

        ParallelAnimation {
            NumberAnimation { target: monthGrid; property: "opacity"; to: 0; duration: 150; easing.type: Easing.InCubic }
            NumberAnimation { target: gridTx; property: "x"; to: -CalendarService.slideDir * 20; duration: 150; easing.type: Easing.InCubic }
            NumberAnimation { target: monthGrid; property: "scale"; to: 0.95; duration: 150; easing.type: Easing.InCubic }
        }

        PropertyAction { target: gridTx; property: "x"; value: CalendarService.slideDir * 20 }

        ParallelAnimation {
            NumberAnimation { target: monthGrid; property: "opacity"; to: 1; duration: 250; easing.type: Easing.OutCubic }
            NumberAnimation { target: gridTx; property: "x"; to: 0; duration: 400; easing.type: Easing.OutBack; easing.overshoot: 0.8 }
            NumberAnimation { target: monthGrid; property: "scale"; to: 1.0; duration: 400; easing.type: Easing.OutBack; easing.overshoot: 0.8 }
        }
    }

    Connections {
        target: CalendarService
        function onDisplayDateChanged() {
            if (CalendarService.slideDir !== 0)
                slideAnim.start()
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 16
        spacing: 14

        // 1. رأس التقويم (التنقل)
        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            NavButton {
                iconText: ""
                onClicked: CalendarService.goPrev()
            }

            Item { Layout.fillWidth: true }

            Text {
                text: CalendarService.monthLabel(CalendarService.displayMonth, CalendarService.currentYear)
                font.pixelSize: 18
                font.weight: Font.DemiBold
                color: Theme.m3_onSurface
                horizontalAlignment: Text.AlignHCenter
            }

            Item { Layout.fillWidth: true }

            NavButton {
                iconText: ""
                onClicked: CalendarService.goNext()
            }
        }

        // 2. أيام الأسبوع
        RowLayout {
            Layout.fillWidth: true
            spacing: 0

            Repeater {
                model: CalendarService.dayLetters
                delegate: Text {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: modelData
                    font.pixelSize: 12
                    font.weight: Font.Medium
                    color: Qt.alpha(Theme.m3_onSurfaceVariant, 0.8)
                }
            }
        }

        // 3. شبكة أيام الشهر
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true

            GridLayout {
                id: monthGrid
                anchors.fill: parent
                columns: 7
                rowSpacing: root.gridSpacing
                columnSpacing: 0
                
                transform: Translate { id: gridTx; x: 0 }

                Repeater {
                    model: 42

                    delegate: Item {
                        id: dayCell
                        required property int index

                        readonly property var cellInfo: CalendarService.getCellData(
                            CalendarService.currentYear, CalendarService.displayMonth, index
                        )
                        readonly property int dayNum: cellInfo.day
                        readonly property bool isCurrentMonth: cellInfo.isCurrentMonth
                        readonly property int realMonth: cellInfo.month
                        readonly property int realYear: cellInfo.year
                        readonly property bool isToday: CalendarService.isToday(dayNum, realMonth, realYear)
                        readonly property bool isSelected: dayNum === CalendarService.selectedDay 
                                                          && realMonth === CalendarService.selectedMonth 
                                                          && realYear === CalendarService.selectedYear

                        Layout.fillWidth: true
                        Layout.fillHeight: true

                        Rectangle {
                            anchors.centerIn: parent
                            width: root.cellSize
                            height: root.cellSize
                            radius: tapHandler.pressed ? width / 3 : width / 2
                            
                            // إعطاء الأولوية لليوم الحالي (isToday) على التحديد (isSelected)
                            color: isToday ? Theme.m3_primary
                                           : isSelected ? Theme.m3_secondaryContainer
                                                        : hoverHandler.hovered ? Qt.alpha(Theme.m3_onSurface, 0.08)
                                                                               : "transparent"
                            scale: tapHandler.pressed ? 0.75 : hoverHandler.hovered ? 1.05 : 1.0

                            Behavior on scale { NumberAnimation { duration: 250; easing.type: Easing.OutBack; easing.overshoot: 3.0 } }
                            Behavior on color { ColorAnimation { duration: 150 } }
                            Behavior on radius { NumberAnimation { duration: 150 } }

                            Text {
                                anchors.centerIn: parent
                                text: dayCell.dayNum
                                font.pixelSize: 14
                                font.weight: isToday || isSelected ? Font.Bold : Font.Medium
                                opacity: isCurrentMonth ? 1.0 : 0.3
                                
                                // مطابقة لون النص مع لون الخلفية الجديد
                                color: isToday ? Theme.m3_onPrimary
                                               : isSelected ? Theme.m3_onSecondaryContainer
                                                            : Theme.m3_onSurface
                            }
                        }

                        HoverHandler { id: hoverHandler }
                        TapHandler {
                            id: tapHandler
                            cursorShape: Qt.PointingHandCursor
                            onTapped: {
                                CalendarService.selectedDay = dayCell.dayNum
                                CalendarService.selectedMonth = dayCell.realMonth
                                CalendarService.selectedYear = dayCell.realYear

                                if (cellInfo.monthOffset === -1) CalendarService.goPrev()
                                else if (cellInfo.monthOffset === 1) CalendarService.goNext()
                            }
                        }
                    }
                }
            }
        }

        // 4. الشريط السفلي (اليوم وانتقال لليوم)
        Rectangle {
            id: bottomBar
            Layout.fillWidth: true
            height: 48
            radius: 24
            color: "transparent"
            scale: bottomTap.pressed ? 0.97 : 1.0

            Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutQuart } }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 8
                anchors.rightMargin: 4
                spacing: 8

                Rectangle {
                    width: 32; height: 32; radius: 16
                    color: Qt.alpha(Theme.m3_primaryContainer, 0.8)
                    Text {
                        anchors.centerIn: parent
                        text: String(CalendarService.todayDay)
                        font.pixelSize: 12; font.weight: Font.Bold
                        color: Theme.m3_onPrimaryContainer
                    }
                }

                Text {
                    Layout.fillWidth: true
                    text: "Today"
                    font.pixelSize: 14; font.weight: Font.DemiBold
                    color: Theme.m3_onSurface
                }

                Rectangle {
                    width: 60; height: 32; radius: 16
                    color: bottomHover.hovered ? Qt.alpha(Theme.m3_surfaceVariant, 0.8) : "transparent"
                    Behavior on color { ColorAnimation { duration: 150 } }

                    Text {
                        anchors.centerIn: parent
                        text: "Go"
                        font.pixelSize: 13; font.weight: Font.Bold
                        color: Theme.m3_primary
                    }
                }
            }

            HoverHandler { id: bottomHover; cursorShape: Qt.PointingHandCursor }
            TapHandler {
                id: bottomTap
                cursorShape: Qt.PointingHandCursor
                onTapped: CalendarService.goToday()
            }
        }
    }

    // مكون زر التنقل (مدمج ومحسن)
    component NavButton: Rectangle {
        id: navBtn
        property string iconText
        signal clicked()

        width: 36; height: 36
        radius: navTap.pressed ? 12 : 18
        color: navHover.hovered ? Qt.alpha(Theme.m3_onSurface, 0.08) : "transparent"
        scale: navTap.pressed ? 0.8 : navHover.hovered ? 1.05 : 1.0

        Behavior on scale { NumberAnimation { duration: 250; easing.type: Easing.OutBack; easing.overshoot: 2.5 } }
        Behavior on radius { NumberAnimation { duration: 200 } }
        Behavior on color { ColorAnimation { duration: 200 } }

        Text {
            anchors.centerIn: parent
            text: navBtn.iconText
            font.pixelSize: 20
            color: Theme.m3_onSurface
        }

        HoverHandler { id: navHover; cursorShape: Qt.PointingHandCursor }
        TapHandler {
            id: navTap
            cursorShape: Qt.PointingHandCursor
            onTapped: navBtn.clicked()
        }
    }
}