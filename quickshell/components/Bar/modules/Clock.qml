// Clock.qml
import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.themes 1.0
import qs.services
import qs.modules
import qs.components.Dashboard

BarPill {
    id: clockRoot

    readonly property bool isDashboardOpen: dashboardLoader.item ? dashboardLoader.item.isOpen : false

    isActive: isDashboardOpen

    implicitWidth: contentRow.implicitWidth + 28
    pillHeight: 36
    pillRadius: 18

    // ══════════════════════════════════════════════════════════════
    // نافذة الداش بورد (Lazy Loading عبر LazyLoader)
    // ══════════════════════════════════════════════════════════════
    LazyLoader {
        id: dashboardLoader
        loading: false   // عدم بناء النافذة مع بداية تشغيل الشريط

        Dashboard {
            // تمرير clockRoot كـ callerItem مباشرة عند بناء المكون
            callerItem: clockRoot
        }
    }

    // ══════════════════════════════════════════════════════════════
    // onClicked
    // ══════════════════════════════════════════════════════════════
    onClicked: function(mouse) {
        if (!dashboardLoader.item) {
            // الضغطة الأولى: تبدأ بناء النافذة عبر LazyLoader
            dashboardLoader.loading = true
            // بمجرد اكتمال البناء، نفتح النافذة فوراً
            if (dashboardLoader.item) {
                if (typeof dashboardLoader.item.toggle === "function")
                    dashboardLoader.item.toggle()
                else
                    dashboardLoader.item.isOpen = true
            }
        } else {
            // الضغطات اللاحقة: التبديل بين الفتح والإغلاق بشكل مباشر
            if (typeof dashboardLoader.item.toggle === "function")
                dashboardLoader.item.toggle()
            else
                dashboardLoader.item.isOpen = !dashboardLoader.item.isOpen
        }
    }

    // ══════════════════════════════════════════════════════════════
    // المحتوى المرئي (الساعة والتاريخ)
    // ══════════════════════════════════════════════════════════════
    RowLayout {
        id: contentRow
        anchors.centerIn: parent
        spacing: 8

        StyledIcon {
            Layout.alignment: Qt.AlignVCenter
            text: "󱑒"
            size: "lg"
            color: clockRoot.isActive ? Theme.m3_onPrimary : Theme.m3_primary
        }

        StyledText {
            Layout.alignment: Qt.AlignVCenter
            text: ClockTimeService.displayTime
            role: "label"
            size: "lg"
            customWeight: Font.Bold
            color: clockRoot.derivedFg
            visible: SettingsManager.showClock
        }

        Rectangle {
            Layout.alignment: Qt.AlignVCenter
            width: 4
            height: 4
            radius: 2
            color: Qt.alpha(clockRoot.derivedFg, 0.4)
            visible: SettingsManager.showClock && SettingsManager.showDate
            Behavior on color { ColorAnimation { duration: 250 } }
        }

        StyledText {
            Layout.alignment: Qt.AlignVCenter
            text: ClockTimeService.displayDate
            role: "label"
            size: "lg"
            customWeight: Font.Medium
            color: clockRoot.derivedFg
            visible: SettingsManager.showDate
        }
    }
}