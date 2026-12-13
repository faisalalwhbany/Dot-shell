// IslandIconButton.qml
import QtQuick
import qs.modules


Item {
    id: root
    
    // الخصائص الأساسية
    property string icon: "\uE87C" // أيقونة افتراضية
    property bool filled: false
    property bool large: false
    property bool enabled: true
    
    // ألوان M3 (يمكن ربطها بـ Theme محرك مخصص لديك)
    property color iconColor: large ? "#1D1B20" : "#E6E0E9" // On-Surface
    property color bgColor: large ? "#EADDFF" : "transparent" // Primary Container
    property color stateLayerColor: iconColor


    signal clicked()


    // 1. مساحة اللمس (Touch Target): 
    // M3 ينصح بمساحة لمس لا تقل عن 48x48 أو 40x40 حتى لو كان الزر أصغر بصرياً
    implicitWidth: large ? 48 : 36
    implicitHeight: large ? 48 : 36
    
    // M3 القياسي لشفافية العنصر المعطل هو 38%
    opacity: enabled ? 1.0 : 0.38 
    Behavior on opacity { NumberAnimation { duration: 200 } }


    // الحاوية البصرية للزر
    Rectangle {
        id: visualContainer
        anchors.centerIn: parent
        
        // الحجم البصري أصغر قليلاً من مساحة اللمس لضمان دقة الاستخدام
        width: root.large ? 40 : 28
        height: width
        radius: width / 2
        color: root.bgColor
        antialiasing: true


        // 2. الحركة التعبيرية (Expressive Motion):
        // تكبير طفيف عند التمرير (Hover) وتصغير عند الضغط
        scale: mouse.pressed ? 0.85 : (mouse.containsMouse ? 1.05 : 1.0)
        
        Behavior on scale {
            // استخدام OutBack يعطي ارتداداً تعبيرياً وحيوياً يتناسب مع M3 Expressive
            NumberAnimation { 
                duration: 250
                easing.type: Easing.OutBack
                easing.overshoot: 1.5
            }
        }


        // 3. طبقة الحالة (State Layer) الخاصة بـ Material 3:
        // فصل تأثير الضغط والتمرير عن لون الخلفية الأساسي
        Rectangle {
            id: stateLayer
            anchors.fill: parent
            radius: parent.radius
            color: root.stateLayerColor
            opacity: 0.0 // الشفافية الافتراضية
            antialiasing: true


            states: [
                State {
                    name: "pressed"
                    when: mouse.pressed
                    PropertyChanges { target: stateLayer; opacity: 0.12 } // 12% للضغط
                },
                State {
                    name: "hovered"
                    when: mouse.containsMouse && !mouse.pressed
                    PropertyChanges { target: stateLayer; opacity: 0.08 } // 8% للتمرير
                }
            ]


            transitions: Transition {
                NumberAnimation { 
                    properties: "opacity"
                    duration: 150 
                    easing.type: Easing.InOutQuad 
                }
            }
        }


        // الأيقونة
        MaterialSymbol {
            id: iconText
            anchors.centerIn: parent
            icon: root.icon
            filled: root.filled
            // أحجام الأيقونات القياسية في M3 هي عادة 24 أو 20 أو 18
            size: root.large ? 24 : 20
            iconWeight: 500
            color: root.iconColor
        }
    }


    MouseArea {
        id: mouse
        anchors.fill: parent
        enabled: root.enabled
        hoverEnabled: true // تفعيل الـ Hover مهم جداً للـ State Layers في M3
        preventStealing: true
        cursorShape: Qt.PointingHandCursor


        onClicked: root.clicked()
    }
}