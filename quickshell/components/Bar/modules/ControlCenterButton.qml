import QtQuick
import Quickshell
import qs.themes 1.0
import qs.components.controlcenter

BarPill {
    id: controlBtn

    property string icon: ""

    // يقرأ حالة النافذة من الـ LazyLoader بشكل آمن (null-safe)
    property bool active: ccLoader.item ? ccLoader.item.isOpen : false

    pillHeight:   32
    pillRadius:   12
    implicitWidth: 32
    isActive:     active

    Text {
        anchors.centerIn: parent
        text:           controlBtn.icon
        font.pixelSize: 18
        color:          controlBtn.derivedFg
        Behavior on color { ColorAnimation { duration: 200 } }
    }

    // ── نافذة مركز التحكم (Lazy Loading عبر LazyLoader) ──
    LazyLoader {
        id: ccLoader
        loading: true   // لا تحميل عند إقلاع الشريط، فقط عند أول نقرة فعلية

        ControlCenterWindow {}
    }

    // ── التحكم في فتح/إغلاق النافذة ──
    onClicked: {
        if (!ccLoader.item) {
            // الضغطة الأولى: تبدأ (أو تُنهي) التحميل غير المتزامن للنافذة
            ccLoader.loading = true
        }
        if (ccLoader.item)
            ccLoader.item.isOpen = !ccLoader.item.isOpen
    }
}