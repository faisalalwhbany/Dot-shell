import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.themes 1.0
import qs.services

Rectangle {
    id: batteryRoot
    Layout.fillWidth: true
    Layout.preferredHeight: 80
    radius: 20
    color: Theme.m3_surfaceContainerHigh
    clip: true

    // --- ربط مدير البطارية الذكي ---
    BatteryManager { 
        id: battery 
    }

    // استخراج الخصائص لسهولة الاستخدام داخل التصميم
    readonly property int percentage: battery.percentage
    readonly property bool isCharging: battery.isCharging
    readonly property string timeRemaining: battery.timeRemaining

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 15
        anchors.rightMargin: 15
        spacing: 12

        // الأيقونة الديناميكية
        Rectangle {
            Layout.preferredWidth: 45; Layout.preferredHeight: 45; radius: 10
            // تغيير اللون بناءً على الحالة (شحن، منخفض، أو طبيعي)
            color: isCharging ? "#2ecc71" : (percentage < 20 ? "#e74c3c" : Theme.m3_primary)
            
            Behavior on color { ColorAnimation { duration: 300 } }

            Text {
                anchors.centerIn: parent
                text: isCharging ? "󱐋" : (percentage < 20 ? "󰂃" : "󰁹")
                font.pixelSize: 20; color: "white"
            }
        }

        // النصوص التعريفية
        ColumnLayout {
            spacing: 0
            Layout.fillWidth: true
            Text {
                text: "Battery " + percentage + "%"
                color: Theme.m3_onSurface; font.pixelSize: 13; font.weight: Font.Bold
                elide: Text.ElideRight
            }
            Text {
                text: isCharging ? "Charging (" + timeRemaining + ")" : timeRemaining
                color: Theme.m3_onSurfaceVariant; font.pixelSize: 10
                elide: Text.ElideRight
            }
        }

        // شريط التقدم (ProgressBar) التفاعلي
        Rectangle {
            Layout.preferredWidth: 80; Layout.preferredHeight: 8; radius: 4
            color: Qt.alpha(Theme.m3_onSurface, 0.1)
            
            Rectangle {
                // الربط مع النسبة المئوية (نقسم على 100 لتحويلها لنسبة من عرض الحاوية)
                width: parent.width * (percentage / 100)
                height: parent.height; radius: 4
                color: batteryRoot.isCharging ? "#2ecc71" : (percentage < 20 ? "#e74c3c" : Theme.m3_primary)
                
                // إضافة حركة انسيابية للشريط عند تغير النسبة
                Behavior on width { 
                    NumberAnimation { duration: 800; easing.type: Easing.OutCubic } 
                }
            }
        }
    }
}