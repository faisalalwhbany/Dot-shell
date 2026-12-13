// BarTooltip.qml
import QtQuick
import QtQuick.Effects
import Quickshell
import qs.themes 1.0

PopupWindow {
    id: tooltipWindow

    property Item   callerItem: null
    property string text:       ""
    property int    showDelay:  400 // زيادة طفيفة لمنع الوميض المزعج عند المرور السريع

    // ✅ متغير حالة للتحكم في ظهور واختفاء النافذة بنعومة
    property bool isOpen: false

    anchor.item:    callerItem
    anchor.edges:   Edges.Bottom
    anchor.gravity: Edges.Bottom
    anchor.margins.top: 8 // مسافة تنفس أفضل بين البار والتلميح

    // ✅ السحر هنا: لا نخفي النافذة إلا بعد انتهاء حركة الاختفاء (Fade-out)
    visible: isOpen || opacityAnim.running || scaleAnim.running
    color: "transparent"
    
    implicitWidth:  tooltipCard.width
    implicitHeight: tooltipCard.height

    // ===== API =====
    function show() {
        if (text === "") return
        delayTimer.restart()
    }

    function hide() {
        delayTimer.stop()
        isOpen = false // ستبدأ حركة الإغلاق، وستختفي النافذة تلقائياً بعدها
    }

    // ===== التايمر =====
    Timer {
        id: delayTimer
        interval: tooltipWindow.showDelay
        onTriggered: {
            anchor.updateAnchor()
            isOpen = true
        }
    }

    // ===== البطاقة =====
    Rectangle {
        id: tooltipCard
        
        // مساحات (Padding) أكبر لراحة العين
        width:  tooltipLabel.implicitWidth + 24
        height: tooltipLabel.implicitHeight + 14
        
        // شكل كبسولي (Pill) مميز لـ M3 Expressive
        radius: height / 2 

        // تباين لوني عالي: خلفية داكنة (أو العكس حسب الثيم) ونص يبرز بوضوح
        color: Qt.alpha(Theme.m3_onSurface, 0.95)
        border.color: Qt.alpha(Theme.m3_outlineVariant, 0.1)
        border.width: 1

        opacity: tooltipWindow.isOpen ? 1.0 : 0.0
        scale:   tooltipWindow.isOpen ? 1.0 : 0.80
        transformOrigin: Item.Top

        // حركات (Animations) أكثر نعومة ومرونة
        Behavior on opacity { 
            NumberAnimation { id: opacityAnim; duration: 150; easing.type: Easing.OutCubic } 
        }
        Behavior on scale { 
            NumberAnimation { id: scaleAnim; duration: 300; easing.type: Easing.OutBack; easing.overshoot: 1.5 } 
        }

        layer.enabled: true
        layer.effect: MultiEffect {
            shadowEnabled:        true
            shadowBlur:           0.8
            shadowVerticalOffset: 4
            shadowColor:          Qt.rgba(0, 0, 0, 0.25) // ظل أعمق لشعور الطفو
        }

        Text {
            id:               tooltipLabel
            anchors.centerIn: parent
            text:             tooltipWindow.text
            // استخدام لون معاكس للخلفية لضمان القراءة الممتازة
            color:            Theme.m3_surface 
            font.pixelSize:   12 // تكبير الخط قليلاً ليكون أوضح
            font.weight:      Font.DemiBold
        }
    }
}