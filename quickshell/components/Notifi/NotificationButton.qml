// NotificationButton.qml
import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.themes 1.0
import qs.services
import qs.modules
import qs.components.Bar.modules

BarPill {
    id: buttonRoot

    readonly property bool isDnd: !!(NotificationService.effectiveDnd || NotificationService.isSilent)
    readonly property int  totalCount: computedTotalCount

    property int  computedTotalCount: 0
    property bool hasNewNotifications: false
    property int  lastCount: 0

    // حساب العدد الفعلي الإجمالي للإشعارات (بما في ذلك الإشعارات المجمعة)
    function recalcTotalCount() {
        const hist = NotificationService.history
        if (!hist) {
            computedTotalCount = NotificationService.notifCount || 0
            return
        }
        let sum = 0
        for (let i = 0; i < hist.count; i++) {
            const item = hist.get(i)
            sum += (item && item.count !== undefined && item.count > 0) ? item.count : 1
        }
        const finalCount = Math.max(sum, NotificationService.notifCount || 0)

        if (finalCount > lastCount) {
            hasNewNotifications = true
        } else if (finalCount === 0) {
            hasNewNotifications = false
        }
        lastCount = finalCount
        computedTotalCount = finalCount
    }

    Component.onCompleted: {
        recalcTotalCount()
        lastCount = computedTotalCount
        hasNewNotifications = false
    }

    // مراقبة التغييرات في نموذج الإشعارات والعداد
    Connections {
        target: NotificationService.history
        ignoreUnknownSignals: true
        function onCountChanged()       { buttonRoot.recalcTotalCount() }
        function onRowsInserted()       { buttonRoot.recalcTotalCount() }
        function onRowsRemoved()        { buttonRoot.recalcTotalCount() }
        function onDataChanged()        { buttonRoot.recalcTotalCount() }
        function onModelReset()         { buttonRoot.recalcTotalCount() }
    }

    Connections {
        target: NotificationService
        ignoreUnknownSignals: true
        function onNotifCountChanged()  { buttonRoot.recalcTotalCount() }
        function onHistoryChanged()     { buttonRoot.recalcTotalCount() }
    }

    LazyLoader {
        id: notifLoader
        loading: true

        NotificationCenter {
            id: notificationPanel
            callerItem: buttonRoot
        }
    }

    readonly property var panel: notifLoader.item
    readonly property bool windowOpen: panel ? panel.isOpen : false

    Connections {
        target: buttonRoot.panel
        function onIsOpenChanged() {
            if (buttonRoot.panel && buttonRoot.panel.isOpen) {
                buttonRoot.hasNewNotifications = false
                buttonRoot.recalcTotalCount()
            }
        }
    }

    // أبعاد وتشكيل M3 Expressive Dynamic Shape Morphing
    readonly property bool showCounterPill: totalCount > 0 && !isDnd

    pillHeight: 32
    pillRadius: windowOpen ? 11 : (showCounterPill ? 16 : 16)
    implicitWidth: showCounterPill ? (contentRow.implicitWidth + 18) : 40

    Behavior on implicitWidth { NumberAnimation { duration: 260; easing.type: Easing.OutBack; easing.overshoot: 1.1 } }
    Behavior on pillRadius    { NumberAnimation { duration: 220; easing.type: Easing.OutBack } }

    isActive:  windowOpen
    showBadge: false // نستخدم كبسولة العدد التعبيرية المدمجة بدلاً من الشارة التقليدية المقصوصة

    onClicked: (mouse) => {
        if (notifLoader.item && typeof notifLoader.item.toggle === "function")
            notifLoader.item.toggle()
    }

    RowLayout {
        id: contentRow
        anchors.centerIn: parent
        layoutDirection: Qt.RightToLeft
        spacing: 5

        // أيقونة الجرس مع حركة رنين تعبيرية عند وصول إشعار جديد
        MaterialSymbol {
            id: bellIcon
            Layout.alignment: Qt.AlignVCenter
            transformOrigin: Item.Top
            icon: buttonRoot.isDnd
                  ? "notifications_off"
                  : (buttonRoot.totalCount > 0 ? "notifications_active" : "notifications")
            filled: buttonRoot.isActive || buttonRoot.isDnd || buttonRoot.totalCount > 0
            size: 18
            animateChange: true
            color: buttonRoot.isDnd && !buttonRoot.isActive
                   ? Theme.m3_error
                   : buttonRoot.derivedFg

            SequentialAnimation {
                id: bellSwingAnim
                running: buttonRoot.hasNewNotifications && !buttonRoot.windowOpen && !buttonRoot.isDnd
                loops: Animation.Infinite

                NumberAnimation { target: bellIcon; property: "rotation"; to:  16; duration: 110; easing.type: Easing.OutQuad }
                NumberAnimation { target: bellIcon; property: "rotation"; to: -14; duration: 130; easing.type: Easing.InOutQuad }
                NumberAnimation { target: bellIcon; property: "rotation"; to:  10; duration: 110; easing.type: Easing.InOutQuad }
                NumberAnimation { target: bellIcon; property: "rotation"; to:  -6; duration: 100; easing.type: Easing.InOutQuad }
                NumberAnimation { target: bellIcon; property: "rotation"; to:   0; duration: 90;  easing.type: Easing.OutQuad }
                PauseAnimation  { duration: 1600 }

                onStopped: bellIcon.rotation = 0
            }
        }

        // كبسولة العدد التعبيرية (M3 Expressive Counter Pill)
        Rectangle {
            id: counterPill
            visible: buttonRoot.showCounterPill
            Layout.alignment: Qt.AlignVCenter
            Layout.preferredHeight: 19
            Layout.preferredWidth: Math.max(19, countLabel.implicitWidth + 10)
            radius: buttonRoot.windowOpen ? 6 : 9.5

            color: buttonRoot.isActive
                   ? Theme.m3_onPrimaryContainer
                   : (buttonRoot.hasNewNotifications ? Theme.m3_primary : Theme.m3_primaryContainer)

            scale: buttonRoot.showCounterPill ? 1.0 : 0.5
            Behavior on scale  { NumberAnimation { duration: 240; easing.type: Easing.OutBack; easing.overshoot: 1.4 } }
            Behavior on radius { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
            Behavior on color  { ColorAnimation  { duration: 160 } }

            Text {
                id: countLabel
                anchors.centerIn: parent
                text: buttonRoot.totalCount > 99 ? "99+" : buttonRoot.totalCount.toString()
                font.pixelSize: 10
                font.weight: Font.ExtraBold
                color: buttonRoot.isActive
                       ? Theme.m3_primaryContainer
                       : (buttonRoot.hasNewNotifications ? Theme.m3_onPrimary : Theme.m3_onPrimaryContainer)
            }
        }
    }
}