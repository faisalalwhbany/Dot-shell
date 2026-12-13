//OverviewTab.qml
import QtQuick
import QtQuick.Layouts
import qs.components.Dashboard.Overview
import QtQuick.Controls

    Item {
        id: root
        anchors.fill: parent
        anchors.margins: 0

        property int gap: 10
        property int leftWidth: 160
        property int rightWidth: 160
        property int topHeight: 130

        // =====================================
        // العمود الأيسر
        // =====================================
        ClockWidget {
            id: clockBox
            width: root.leftWidth
            height: root.height * 0.45
            anchors.left: parent.left
            anchors.top: parent.top
            radius: 12
            
        }

        ResourcesWidget {
            width: root.leftWidth
            anchors.left: parent.left
            anchors.top: clockBox.bottom
            anchors.topMargin: root.gap
            anchors.bottom: parent.bottom
            radius: 12
            
        }

        // =====================================
        // عمود الموسيقى يمين
        // =====================================
        MusicWidget {
            id: musicBox
            width: root.rightWidth
            anchors.top: parent.top
            anchors.topMargin: root.topHeight + root.gap
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            radius: 12
        }

        // =====================================
        // منطقة عرض التقويم الكاملة
        // (المسافة بين الساعة والموسيقى)
        // =====================================
        Item {
            id: centerArea
            anchors.left: clockBox.right
            anchors.leftMargin: root.gap
            anchors.right: musicBox.left
            anchors.rightMargin: root.gap
            anchors.top: parent.top
            anchors.bottom: parent.bottom
        }

        // =====================================
        // الطقس (نصف عرض التقويم فقط)
        // =====================================
        WeatherWidget {
            id: weatherBox
            height: root.topHeight
            anchors.top: parent.top
            anchors.left: centerArea.left
            anchors.right: centerArea.horizontalCenter
            anchors.rightMargin: root.gap / 2
            radius: 12
            
        }

        // =====================================
        // المستخدم
        // عرض = نصف التقويم + عمود الموسيقى
        // =====================================
        UserWidget {
            id: userBox
            height: root.topHeight
            anchors.top: parent.top
            anchors.left: centerArea.horizontalCenter
            anchors.leftMargin: root.gap / 2
            anchors.right: parent.right
            radius: 12
            
        }

        // =====================================
        // التقويم الكبير
        // =====================================
        CalendarWidget {
            anchors.left: centerArea.left
            anchors.right: centerArea.right
            anchors.top: weatherBox.bottom
            anchors.topMargin: root.gap
            anchors.bottom: parent.bottom
            radius: 12

            
        }
    }

