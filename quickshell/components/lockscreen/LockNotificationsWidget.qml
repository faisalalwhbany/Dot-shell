//components/lockscreen/LockNotificationsWidget.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import qs.themes 1.0
import qs.services 1.0

Item {
    id: notifRoot

    // ===== الخصائص العامة =====
    required property var context
    required property var currentDate
    property bool compact: false       // true عند فتح بطاقة المصادقة (bouncerActive)
    property bool wideLayout: true     // true في الشاشات العريضة لإظهار اللوحة الجانبية
    property int maxVisible: 4

    property var items: []
    property int totalCount: 0

    // ثوابت فيزياء الحركة (M3 Expressive Spring Tokens)
    readonly property int springFast: 240
    readonly property int springMedium: 400
    readonly property real springOvershoot: 1.32

    signal interacted()

    visible: wideLayout && totalCount > 0
    width: 392
    implicitHeight: notifCol.implicitHeight
    height: implicitHeight

    opacity: compact ? 0.32 : 1.0
    scale: compact ? 0.96 : 1.0

    Behavior on opacity { NumberAnimation { duration: notifRoot.springMedium } }
    Behavior on scale   { NumberAnimation { duration: notifRoot.springMedium; easing.type: Easing.OutBack } }

   property int shownCount: 0

    function rebuild() {
        const h = NotificationService.history
        const out = []
        let total = 0
        let shown = 0
        for (let i = 0; i < h.count; i++) {
            const it = h.get(i)
            if (it.section === "silent") continue
            const groupCount = (it.count !== undefined && it.count > 0) ? it.count : 1
            total += groupCount
            if (out.length < maxVisible) {
                shown += groupCount
                out.push({
                    id: it.id !== undefined ? it.id : i,
                    summary: it.summary,
                    body: it.body,
                    appName: it.appName,
                    appIcon: it.appIcon,
                    image: it.image,
                    count: groupCount,
                    urgency: it.urgency,
                    otp: it.otpCode,
                    ts: it.timestamp,
                    live: it.isLive,
                    progress: it.progress
                })
            }
        }
        items = out
        totalCount = total
        shownCount = shown
    }

    Timer {
        id: rebuildTimer
        interval: 60
        onTriggered: notifRoot.rebuild()
    }

    Connections {
        target: NotificationService.history
        function onCountChanged() { rebuildTimer.restart() }
        function onDataChanged()  { rebuildTimer.restart() }
        function onRowsMoved()    { rebuildTimer.restart() }
    }

    Component.onCompleted: rebuild()

    ColumnLayout {
        id: notifCol
        width: parent.width
        spacing: 12

        // =====================================================================
        // 1) رأس لوحة الإشعارات العصري (Header Pill Bar)
        // =====================================================================
        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: 6
            Layout.rightMargin: 6
            spacing: 10

            // كبسولة العنوان والعداد
            Rectangle {
                height: 36
                implicitWidth: titleRow.implicitWidth + 24
                radius: 18
                color: Qt.alpha(Theme.m3_surfaceContainerHigh, 0.78)
                border.color: Qt.alpha(Theme.m3_outlineVariant, 0.35)
                border.width: 1

                RowLayout {
                    id: titleRow
                    anchors.centerIn: parent
                    spacing: 8

                    Text {
                        text: "󰂚"
                        font.pixelSize: 15
                        color: Theme.m3_primary
                    }
                    Text {
                        text: notifRoot.context.tr("notifs")
                        font.pixelSize: 14
                        font.weight: Font.Black
                        color: Theme.m3_onSurface
                    }
                    Rectangle {
                        implicitWidth: Math.max(22, totalBadge.implicitWidth + 12)
                        height: 22
                        radius: 11
                        color: Theme.m3_primary
                        Text {
                            id: totalBadge
                            anchors.centerIn: parent
                            text: notifRoot.context.digits(notifRoot.totalCount)
                            font.pixelSize: 11
                            font.weight: Font.Black
                            color: Theme.m3_onPrimary
                        }
                    }
                }
            }

            Item { Layout.fillWidth: true }

            // زر مسح الكل بتحول الشكل التعبيري (Shape Morphing)
            Rectangle {
                implicitWidth: clearRow.implicitWidth + 26
                height: 36
                radius: clearArea.containsPress ? 11 : (clearArea.containsMouse ? 14 : 18)
                scale: clearArea.containsPress ? 0.93 : 1.0
                color: clearArea.containsMouse ? Theme.m3_secondaryContainer
                                               : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.78)
                border.color: clearArea.containsMouse ? Qt.alpha(Theme.m3_secondary, 0.4)
                                                      : Qt.alpha(Theme.m3_outlineVariant, 0.35)
                border.width: 1

                Behavior on radius { NumberAnimation { duration: notifRoot.springFast; easing.type: Easing.OutBack; easing.overshoot: notifRoot.springOvershoot } }
                Behavior on scale  { NumberAnimation { duration: notifRoot.springFast; easing.type: Easing.OutBack } }
                Behavior on color  { ColorAnimation { duration: 150 } }

                RowLayout {
                    id: clearRow
                    anchors.centerIn: parent
                    spacing: 6
                    Text {
                        text: "󰎟"
                        font.pixelSize: 14
                        color: clearArea.containsMouse ? Theme.m3_onSecondaryContainer : Theme.m3_onSurfaceVariant
                    }
                    Text {
                        text: notifRoot.context.tr("clear")
                        font.pixelSize: 12
                        font.weight: Font.Bold
                        color: clearArea.containsMouse ? Theme.m3_onSecondaryContainer : Theme.m3_onSurface
                    }
                }

                MouseArea {
                    id: clearArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        NotificationService.clearAll(false)
                        notifRoot.rebuild()
                        notifRoot.interacted()
                    }
                }
            }
        }

        // =====================================================================
        // 2) قائمة بطاقات الإشعارات التفاعلية (M3 Expressive Cards)
        // =====================================================================
        Repeater {
            model: notifRoot.items
            delegate: Item {
                id: cardSlot
                required property var modelData
                required property int index
                Layout.fillWidth: true
                implicitHeight: nCard.implicitHeight

                property bool expanded: false
                property real swipeX: 0

                Rectangle {
                    id: nCard
                    width: parent.width
                    x: cardSlot.swipeX
                    implicitHeight: nRow.implicitHeight + 28
                    radius: cardMouse.containsPress ? 20 : (cardSlot.expanded ? 30 : 26)
                    scale: cardMouse.containsPress ? 0.98 : (cardMouse.containsMouse ? 1.012 : 1.0)
                    opacity: Math.max(0.0, 1.0 - Math.abs(cardSlot.swipeX) / (width * 0.65))

                    color: cardSlot.modelData.urgency === 2
                           ? Qt.tint(Qt.alpha(Theme.m3_surfaceContainerHigh, 0.92), Qt.alpha(Theme.m3_error, 0.14))
                           : (cardMouse.containsMouse
                              ? Qt.alpha(Theme.m3_surfaceContainerHighest, 0.90)
                              : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.84))

                    border.color: cardSlot.modelData.urgency === 2
                                  ? Qt.alpha(Theme.m3_error, 0.75)
                                  : (cardMouse.containsMouse
                                     ? Qt.alpha(Theme.m3_primary, 0.45)
                                     : Qt.alpha(Theme.m3_outlineVariant, 0.35))
                    border.width: cardSlot.modelData.urgency === 2 ? 1.6 : 1

                    Behavior on implicitHeight { NumberAnimation { duration: notifRoot.springMedium; easing.type: Easing.OutBack; easing.overshoot: 1.08 } }
                    Behavior on radius         { NumberAnimation { duration: notifRoot.springFast; easing.type: Easing.OutBack } }
                    Behavior on scale          { NumberAnimation { duration: notifRoot.springFast; easing.type: Easing.OutBack } }
                    Behavior on color          { ColorAnimation { duration: 160 } }
                    Behavior on border.color   { ColorAnimation { duration: 160 } }
                    Behavior on x {
                        enabled: !swipeDrag.active
                        NumberAnimation { duration: 300; easing.type: Easing.OutBack }
                    }

                    NumberAnimation on opacity { from: 0; to: 1; duration: 320 + cardSlot.index * 50 }
                    NumberAnimation on scale   { from: 0.90; to: 1.0; duration: 380 + cardSlot.index * 50; easing.type: Easing.OutBack }

                    // شريط مؤشر الحالة الجانبي للإشعارات العاجلة أو الحية
                    Rectangle {
                        visible: cardSlot.modelData.urgency === 2 || cardSlot.modelData.live
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.leftMargin: 6
                        width: 4
                        height: parent.height * 0.48
                        radius: 2
                        color: cardSlot.modelData.urgency === 2 ? Theme.m3_error : Theme.m3_primary
                    }

                    // التفاعل: نقر للتوسيع + سحب أفقي للإغلاق
                    MouseArea {
                        id: cardMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            cardSlot.expanded = !cardSlot.expanded
                            notifRoot.interacted()
                        }
                    }

                    DragHandler {
                        id: swipeDrag
                        target: null
                        xAxis.enabled: true
                        yAxis.enabled: false
                        onTranslationChanged: {
                            if (active) cardSlot.swipeX = translation.x
                        }
                        onActiveChanged: {
                            if (active) return
                            if (Math.abs(cardSlot.swipeX) > nCard.width * 0.38) {
                                cardSlot.swipeX = cardSlot.swipeX > 0 ? nCard.width : -nCard.width
                                dismissTimer.start()
                            } else {
                                cardSlot.swipeX = 0
                            }
                            notifRoot.interacted()
                        }
                    }

                    Timer {
                        id: dismissTimer
                        interval: 180
                        onTriggered: {
                            if (NotificationService.dismiss)
                                NotificationService.dismiss(cardSlot.modelData.id)
                            else
                                NotificationService.clearAll(false)
                            notifRoot.rebuild()
                        }
                    }

                    RowLayout {
                        id: nRow
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: 14
                        anchors.leftMargin: (cardSlot.modelData.urgency === 2 || cardSlot.modelData.live) ? 16 : 14
                        spacing: 13

                        // =========================================================
                        // أيقونة التطبيق / الصورة مقصوصة بقناع Squircle ناعم حقيقي
                        // =========================================================
                        Item {
                            id: iconContainer
                            Layout.alignment: Qt.AlignTop
                            Layout.preferredWidth: 46
                            Layout.preferredHeight: 46
                            property real iconRadius: cardSlot.expanded ? 14 : 18

                            Behavior on iconRadius { NumberAnimation { duration: notifRoot.springFast; easing.type: Easing.OutBack } }

                            Item {
                                id: iconMask
                                anchors.fill: parent
                                visible: false
                                layer.enabled: true
                                Rectangle {
                                    anchors.fill: parent
                                    radius: iconContainer.iconRadius
                                    color: "white"
                                }
                            }

                            Item {
                                anchors.fill: parent
                                layer.enabled: true
                                layer.effect: MultiEffect {
                                    maskEnabled: true
                                    maskSource: iconMask
                                    maskThresholdMin: 0.5
                                    maskSpreadAtMin: 1.0
                                }

                                Rectangle {
                                    anchors.fill: parent
                                    color: cardSlot.modelData.urgency === 2
                                           ? Theme.m3_errorContainer
                                           : Theme.m3_secondaryContainer
                                }

                                Image {
                                    anchors.fill: parent
                                    anchors.margins: cardSlot.modelData.image !== "" ? 0 : 9
                                    source: cardSlot.modelData.image !== "" ? cardSlot.modelData.image
                                            : NotificationService.resolveIcon(cardSlot.modelData.appIcon)
                                    sourceSize: Qt.size(96, 96)
                                    fillMode: cardSlot.modelData.image !== "" ? Image.PreserveAspectCrop : Image.PreserveAspectFit
                                    asynchronous: true
                                }
                            }

                            Rectangle {
                                anchors.fill: parent
                                radius: iconContainer.iconRadius
                                color: "transparent"
                                border.color: Qt.alpha(Theme.m3_onSurface, 0.12)
                                border.width: 1
                            }
                        }

                        // محتوى الإشعار
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 4

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 6

                                Rectangle {
                                    height: 20
                                    implicitWidth: appNameTxt.width + 12
                                    radius: 10
                                    color: cardSlot.modelData.urgency === 2
                                           ? Qt.alpha(Theme.m3_error, 0.18)
                                           : Qt.alpha(Theme.m3_primary, 0.16)

                                    Text {
                                        id: appNameTxt
                                        anchors.centerIn: parent
                                        width: Math.min(implicitWidth, 135)
                                        text: cardSlot.modelData.appName
                                        font.pixelSize: 10
                                        font.weight: Font.Black
                                        color: cardSlot.modelData.urgency === 2 ? Theme.m3_error : Theme.m3_primary
                                        elide: Text.ElideRight
                                    }
                                }

                                Text {
                                    text: notifRoot.context.digits(NotificationService.timeSince(cardSlot.modelData.ts, notifRoot.currentDate))
                                    font.pixelSize: 11
                                    font.weight: Font.Medium
                                    color: Theme.m3_onSurfaceVariant
                                }

                                Item { Layout.fillWidth: true }

                                Rectangle {
                                    visible: cardSlot.modelData.count > 1
                                    implicitWidth: cntRow.implicitWidth + 12
                                    height: 20
                                    radius: 10
                                    color: Theme.m3_primaryContainer
                                    RowLayout {
                                        id: cntRow
                                        anchors.centerIn: parent
                                        spacing: 3
                                        Text {
                                            text: "+" + notifRoot.context.digits(cardSlot.modelData.count - 1)
                                            font.pixelSize: 10
                                            font.weight: Font.Black
                                            color: Theme.m3_onPrimaryContainer
                                        }
                                    }
                                }
                            }

                            Text {
                                Layout.fillWidth: true
                                text: notifRoot.context.hideNotifContent ? notifRoot.context.tr("hidden") : cardSlot.modelData.summary
                                font.pixelSize: 14
                                font.weight: Font.Bold
                                color: Theme.m3_onSurface
                                elide: Text.ElideRight
                                maximumLineCount: cardSlot.expanded ? 2 : 1
                                wrapMode: Text.Wrap
                            }

                            Text {
                                Layout.fillWidth: true
                                visible: !notifRoot.context.hideNotifContent && cardSlot.modelData.body !== ""
                                text: cardSlot.modelData.body
                                textFormat: Text.StyledText
                                wrapMode: Text.Wrap
                                maximumLineCount: cardSlot.expanded ? 6 : 2
                                elide: Text.ElideRight
                                font.pixelSize: 12
                                lineHeight: 1.25
                                color: Theme.m3_onSurfaceVariant
                            }

                            // كبسولة رمز التحقق (OTP) التعبيرية
                            Rectangle {
                                visible: cardSlot.modelData.otp !== ""
                                Layout.topMargin: 4
                                implicitWidth: otpRow.implicitWidth + 22
                                height: 28
                                radius: 14
                                color: Theme.m3_tertiaryContainer
                                border.color: Qt.alpha(Theme.m3_tertiary, 0.35)
                                border.width: 1

                                RowLayout {
                                    id: otpRow
                                    anchors.centerIn: parent
                                    spacing: 7
                                    Text { text: "󰌆"; font.pixelSize: 13; color: Theme.m3_onTertiaryContainer }
                                    Text {
                                        text: notifRoot.context.hideNotifContent ? "••••••" : cardSlot.modelData.otp
                                        font.pixelSize: 12
                                        font.weight: Font.Black
                                        font.letterSpacing: 1.5
                                        color: Theme.m3_onTertiaryContainer
                                    }
                                }
                            }

                            // شريط التقدم المباشر للإشعارات الحية
                            ColumnLayout {
                                visible: cardSlot.modelData.live && cardSlot.modelData.progress >= 0
                                Layout.fillWidth: true
                                Layout.topMargin: 6
                                spacing: 4

                                Rectangle {
                                    Layout.fillWidth: true
                                    height: 7
                                    radius: 3.5
                                    color: Qt.alpha(Theme.m3_primary, 0.18)
                                    Rectangle {
                                        width: parent.width * Math.min(100, Math.max(0, cardSlot.modelData.progress)) / 100
                                        height: parent.height
                                        radius: 3.5
                                        color: Theme.m3_primary
                                        Behavior on width { NumberAnimation { duration: 320; easing.type: Easing.OutCubic } }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }

        // =====================================================================
        // 3) كبسولة الإشعارات الإضافية (Overflow Pill)
        // =====================================================================
        // =====================================================================
        // 3) كبسولة الإشعارات الإضافية (Overflow Pill)
        // =====================================================================
        Rectangle {
            visible: notifRoot.totalCount > notifRoot.shownCount
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 2
            implicitWidth: moreRow.implicitWidth + 24
            height: 28
            radius: 14
            color: Qt.alpha(Theme.m3_secondaryContainer, 0.72)
            border.color: Qt.alpha(Theme.m3_outlineVariant, 0.35)
            border.width: 1

            RowLayout {
                id: moreRow
                anchors.centerIn: parent
                spacing: 6
                Text {
                    text: "󰇘"
                    font.pixelSize: 14
                    color: Theme.m3_onSecondaryContainer
                }
                Text {
                    text: "+" + notifRoot.context.digits(notifRoot.totalCount - notifRoot.shownCount) + " " + notifRoot.context.tr("moreNotifs")
                    font.pixelSize: 11
                    font.weight: Font.Black
                    color: Theme.m3_onSecondaryContainer
                }
            }
        }
    }
}