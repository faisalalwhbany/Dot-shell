// UnifiedSlider.qml
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.themes 1.0

Item {
    id: root

    // ===== الخصائص القابلة للتخصيص =====
    
    // 1. الأيقونة والنص
    property string icon: ""
    property bool   showPercentage: true
    
    // 2. قيم السلايدر
    property alias  value: slider.value
    property alias  from:  slider.from
    property alias  to:    slider.to
    property alias  stepSize: slider.stepSize

    // 3. الألوان (افتراضياً من Material 3)
    property color colPrimary:            Theme.m3_primary
    property color colSecondaryContainer: Theme.m3_surfaceContainerHighest
    property color colIconBg:             Theme.m3_surfaceContainerLow

    // 4. أبعاد التنسيق
    property real  handleGap:             6
    property real  trackNearHandleRadius: 3
    property bool  useAnim:               true

    // ===== الإشارات (Signals) =====
    signal userMoved(real value)
    signal userReleased(real value)
    signal iconClicked()

    Layout.fillWidth: true
    implicitHeight: 56 // مساحة كافية لتمدد المقبض عند الضغط

    RowLayout {
        anchors.fill: parent
        spacing: 12

        // ==========================================
        // 1. الأيقونة الجانبية (اختياري)
        // ==========================================
        Rectangle {
            id: iconCircle
            width: 40; height: 40; radius: 20
            color: root.colIconBg
            visible: root.icon !== ""
            border.color: Qt.alpha(root.colPrimary, 0.3)
            border.width: 1

            Text {
                anchors.centerIn: parent
                text: root.icon
                font.pixelSize: 20
                color: slider.pressed ? Theme.m3_primary : root.colPrimary
                Behavior on color { ColorAnimation { duration: 200 } }
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: root.iconClicked()
            }
        }

        // ==========================================
        // 2. السلايدر الأساسي
        // ==========================================
        Slider {
            id: slider
            Layout.fillWidth: true
            Layout.fillHeight: true
            from: 0.0
            to: 1.0

            onMoved: root.userMoved(value)
            onPressedChanged: {
                if (!pressed) root.userReleased(value)
            }

            // تغيير شكل المؤشر عند التمرير والضغط
            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: slider.pressed ? Qt.ClosedHandCursor : Qt.PointingHandCursor
                onPressed: function(mouse) { mouse.accepted = false; }
            }

            // --- المسار (الخلفية) ---
            background: Item {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width
                height: parent.height

                // الجزء الفعال (يسار)
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: parent.left
                    
                    // استخدام كتلة برمجية لتفادي أخطاء QML Parser
                    width: {
                        let offset = root.handleGap + (slider.pressed ? 4 : 3);
                        return Math.max(0, (slider.visualPosition * parent.width) - offset);
                    }
                    height: slider.pressed ? 34 : 30 // تمدد ديناميكي للارتفاع
                    
                    color: root.colPrimary
                    radius: 12
                    topRightRadius: root.trackNearHandleRadius
                    bottomRightRadius: root.trackNearHandleRadius

                    Behavior on height { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                    Behavior on width { 
                        enabled: root.useAnim && !slider.pressed
                        NumberAnimation { duration: 120; easing.type: Easing.OutCubic } 
                    }
                    Behavior on color { ColorAnimation { duration: 300 } }
                }

                // الجزء غير الفعال (يمين)
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.right: parent.right
                    
                    // استخدام كتلة برمجية لتفادي أخطاء QML Parser
                    width: {
                        let offset = root.handleGap + (slider.pressed ? 4 : 3);
                        return Math.max(0, ((1 - slider.visualPosition) * parent.width) - offset);
                    }
                    height: slider.pressed ? 34 : 30
                    
                    color: root.colSecondaryContainer
                    radius: 12
                    topLeftRadius: root.trackNearHandleRadius
                    bottomLeftRadius: root.trackNearHandleRadius

                    Behavior on height { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                    Behavior on width { 
                        enabled: root.useAnim && !slider.pressed
                        NumberAnimation { duration: 120; easing.type: Easing.OutCubic } 
                    }
                    Behavior on color { ColorAnimation { duration: 300 } }

                    // نص النسبة المئوية داخل المسار اليمين
                    Text {
                        anchors.right: parent.right; anchors.rightMargin: 12
                        anchors.verticalCenter: parent.verticalCenter
                        text: {
                            let range = slider.to - slider.from;
                            if (range === 0) return "0%";
                            let percent = Math.round((slider.value - slider.from) / range * 100);
                            return percent + "%";
                        }
                        font.pixelSize: 11; font.weight: Font.Bold
                        color: Theme.m3_onSurfaceVariant
                        opacity: slider.pressed ? 1.0 : 0.7
                        visible: root.showPercentage 
                        Behavior on opacity { NumberAnimation { duration: 200 } }
                    }
                }
            }

            // --- المقبض (الرأس) ---
            handle: Rectangle {
                // ضبط الموقع ليتوسط الفراغ بدقة
                x: (slider.visualPosition * slider.width) - (width / 2)
                anchors.verticalCenter: parent.verticalCenter
                
                // تمدد عرضي وطولي عند الضغط
                width: slider.pressed ? 8 : 6
                height: slider.pressed ? 56 : 50
                radius: width / 2
                
                color: slider.pressed ? Theme.m3_primaryContainer : root.colPrimary
                border.color: Theme.m3_outline
                border.width: slider.pressed ? 1 : 0

                Behavior on width { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                Behavior on height { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                Behavior on color { ColorAnimation { duration: 200 } }

                // تأثير التوهج عند الضغط
                
            }
        }
    }
}