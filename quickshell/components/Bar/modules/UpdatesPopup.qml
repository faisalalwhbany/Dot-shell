// UpdatesPopup.qml
import QtQuick
import QtQuick.Layouts
import qs.themes 1.0
import qs.modules


BasePopup {
    id: popup

    property int updateCount: 0
    property int aurUpdateCount: 0
    property int flatpakUpdateCount: 0
    property var updatesList: []
    property var aurUpdatesList: []
    property var flatpakUpdatesList: []
    property var packages: []
    property bool isChecking: false

    signal refreshRequested()
    signal upgradeAllRequested()

    popupWidth: 380
    popupHeight: panelContent.implicitHeight + 36
    bgColor: Theme.m3_surfaceContainerHigh
    borderColor: Qt.alpha(Theme.m3_outline, 0.12)
    shadowBlur: 0.8
    shadowOffsetY: 8
    shadowColor: Qt.rgba(0, 0, 0, 0.22)

    UpdatesPanelContent {
        id: panelContent
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 10

        showCloseButton: true
        updateCount: popup.updateCount
        aurUpdateCount: popup.aurUpdateCount
        flatpakUpdateCount: popup.flatpakUpdateCount
        updatesList: popup.updatesList
        aurUpdatesList: popup.aurUpdatesList
        flatpakUpdatesList: popup.flatpakUpdatesList
        packages: popup.packages
        isChecking: popup.isChecking

        onRefreshRequested: { popup.refreshRequested(); popup.isOpen = false }
        onUpgradeAllRequested: { popup.upgradeAllRequested(); popup.isOpen = false }
        onCloseRequested: popup.isOpen = false
    }
}