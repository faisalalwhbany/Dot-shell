// ClipboardPopup.qml
import QtQuick
import QtQuick.Effects
import qs.themes 1.0
import qs.modules
import qs.services

BasePopup {
    id: clipWindow

    readonly property int itemsCount: ClipboardService.count

    popupWidth:   420
    popupHeight:  550
    marginTop:    35
    bgColor:      Theme.m3_surfaceContainerLow
    borderColor:  Qt.alpha(Theme.m3_outlineVariant, 0.3)
    shadowColor:  Qt.rgba(0, 0, 0, 0.35)
    shadowBlur:   0.8
    shadowOffsetY: 10

    onIsOpenChanged: {
        if (isOpen) ClipboardService.refresh()
    }

    Rectangle {
        anchors.fill: parent
        color:        Theme.m3_surfaceContainerHighest
        radius:       20
        border.color: Theme.m3_outlineVariant
        clip:         true

        ClipboardManager { anchors.fill: parent }
    }
}
