// NotificationCenter.qml
import QtQuick
import qs.themes 1.0
import qs.modules

BasePopup {
    id: notificationWindow

    popupWidth:    448
    popupHeight:   660
    marginTop:     35
    bgColor:       Theme.m3_surfaceContainerLowest || Theme.m3_surfaceContainerLow
    borderColor:   Qt.alpha(Theme.m3_outlineVariant || Theme.m3_outline, 0.22)
    shadowColor:   Qt.rgba(0, 0, 0, 0.45)
    shadowBlur:    1.0
    shadowOffsetY: 14

    NotificationContent {
        anchors.fill: parent
        anchors.margins: 14
        active: notificationWindow.isOpen
    }
}