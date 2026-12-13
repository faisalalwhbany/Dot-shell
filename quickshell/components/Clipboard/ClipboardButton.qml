// ClipboardButton.qml
import QtQuick
import Quickshell
import qs.themes 1.0
import qs.components.Bar.modules
import qs.services

BarPill {
    id: buttonRoot

    pillHeight:   30
    pillRadius:   8
    implicitWidth: 40

    // ✅ LazyLoader: ينشئ ClipboardPopup بنفسه بدون الحاجة لخاصية targetWindow خارجية
    LazyLoader {
        id: clipboardLoader
        loading: true   // تحميل غير متزامن في الخلفية بمجرد إقلاع الـ bar

        ClipboardPopup {
            id: clipboardPopup
            callerItem: buttonRoot
        }
    }

    readonly property bool windowOpen: clipboardLoader.item
        ? ("isOpen" in clipboardLoader.item ? clipboardLoader.item.isOpen : clipboardLoader.item.visible)
        : false

    isActive: windowOpen

    showBadge: ClipboardService.count > 0
    badgeText: ClipboardService.count.toString()

    onClicked: (mouse) => {
        // الوصول إلى clipboardLoader.item يفرض إنهاء التحميل فورًا إن لم يكتمل بعد
        if (clipboardLoader.item)
            clipboardLoader.item.toggle()
    }

    Text {
        anchors.centerIn: parent
        text:           "󰅍"
        font.pixelSize: 18
        color:          buttonRoot.derivedFg
        Behavior on color { ColorAnimation { duration: 150 } }
    }
}