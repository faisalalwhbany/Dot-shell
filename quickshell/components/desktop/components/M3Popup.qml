// M3Popup.qml
import QtQuick
import QtQuick.Controls
import QtQuick.Effects // مطلوب لإضافة ظل ناعم وحديث (Qt 6)
import qs.themes

Popup {
    id: root

    // ── قابلة للتخصيص من كل استخدام دون كسر التصميم الموحّد ──────────
    // M3 Expressive يميل لاستخدام زوايا أكثر استدارة (24 أو 28)
    property real cornerRadius: 28 
    property color surfaceColor: Theme.m3_surfaceContainerHighest // استخدام حاوية تباين أعلى قليلاً
    property color borderColor: Theme.m3_outlineVariant
    
    // خصائص الظل الناعم
    property real shadowOpacity: 0.12
    property real shadowBlur: 32

    padding: 16 // إضافة مسافة بادئة افتراضية مريحة للعين
    modal: false
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
    
    // ── الحركات (Emphasized Animations) ──────────────────────────────
    enter: Transition {
        ParallelAnimation {
            NumberAnimation { 
                property: "opacity"; 
                from: 0; to: 1; 
                duration: 300; // وقت أطول لظهور ناعم
                easing.type: Easing.OutQuint // يبدأ بسرعة ويتباطأ بنعومة شديدة
            }
            NumberAnimation { 
                property: "scale"; 
                from: 0.8; to: 1; 
                duration: 450; 
                easing.type: Easing.OutBack // تأثير ارتداد (Bouncy) يعطي طابع Expressive
                easing.overshoot: 1.15
            }
        }
    }
    
    exit: Transition {
        ParallelAnimation {
            NumberAnimation { 
                property: "opacity"; 
                from: 1; to: 0; 
                duration: 150; 
                easing.type: Easing.InQuint 
            }
            NumberAnimation { 
                property: "scale"; 
                from: 1; to: 0.9; 
                duration: 200; 
                easing.type: Easing.InBack // انسحاب مع ارتداد عكسي خفيف
            }
        }
    }

    // ── الخلفية والتصميم المرئي ────────────────────────────────────────
    background: Item {
        // الحاوية الأساسية
        Rectangle {
            id: bgRect
            anchors.fill: parent
            color: root.surfaceColor
            radius: root.cornerRadius
            border.width: 1
            border.color: root.borderColor
        }

        // ظل M3 ناعم باستخدام MultiEffect بدلاً من المستطيل الأسود الحاد
        MultiEffect {
            source: bgRect
            anchors.fill: bgRect
            shadowEnabled: true
            shadowColor: "black"
            shadowOpacity: root.shadowOpacity
            shadowBlur: root.shadowBlur
            shadowVerticalOffset: 6 // إزاحة الظل للأسفل لزيادة العمق
            z: -1
        }
    }
}