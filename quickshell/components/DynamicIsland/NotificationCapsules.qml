// NotificationCapsules.qml — كبسولات إشعارات تنبثق من SecondaryActivityPill وتنسحب إليها
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import qs.themes 1.0
import qs.services
import qs.modules
import qs.components.Notifi


Item {
    id: root

    required property var source          // NotificationActivitySource

    // ── هندسة الحبّة الثانوية (نقطة الانبثاق) — تُمرَّر من DynamicIsland ──
    property real originWidth: 190
    property real originHeight: 36
    property real originOffsetX: 0        // إزاحة مركز الحبّة عن مركز الكبسولة

    property real capsuleWidth: 380
    property int  maxVisible: 3
    property int  displayMs: 5000

    // ألوان Material 3 Expressive المساعدة
    readonly property color cSurfaceHigh:   Theme.m3_surfaceContainerHigh ?? Qt.alpha(Theme.m3_onSurface, 0.08)
    readonly property color cPrimaryCont:   Theme.m3_primaryContainer     ?? Qt.alpha(Theme.m3_primary, 0.22)
    readonly property color cOnPrimaryCont: Theme.m3_onPrimaryContainer   ?? Theme.m3_primary
    readonly property color cSecondaryCont: Theme.m3_secondaryContainer   ?? Qt.alpha(Theme.m3_onSurface, 0.1)

    width: capsuleWidth
    height: stack.height
    visible: toastModel.count > 0

    signal emerged()    // لحظة بدء الانبثاق من الحبّة
    signal absorbed()   // لحظة التحام الكبسولة بالحبّة عند الإغلاق

    ListModel { id: toastModel }

    function entryFor(nid) {
        return root.source.items.find(i => i.id === nid) ?? null
    }

    function push(entry) {
        if (NotificationService.effectiveDnd)
            return

        const payload = {
            nid: entry.id,
            appName: entry.appName ?? "",
            summary: entry.summary ?? "",
            body: entry.body ?? "",
            appIcon: entry.appIcon ?? entry.raw?.appIcon ?? "",
            image: entry.image ?? entry.raw?.image ?? "",
            attachment: entry.attachment ?? "",
            urgency: entry.urgency ?? 1,
            hasProgress: entry.hasProgress ?? false,
            progress: entry.progress ?? 0
        }

        for (let i = 0; i < toastModel.count; ++i) {
            if (toastModel.get(i).nid === entry.id) {
                toastModel.set(i, payload)
                return
            }
        }

        toastModel.insert(0, payload)
        while (toastModel.count > root.maxVisible)
            toastModel.remove(toastModel.count - 1)
    }

    function removeToast(nid) {
        for (let i = 0; i < toastModel.count; ++i) {
            if (toastModel.get(i).nid === nid) {
                toastModel.remove(i)
                return
            }
        }
    }

    Connections {
        target: root.source
        function onReceived(entry) { root.push(entry) }
        function onUpdated(entry)  { root.push(entry) }
    }

    Column {
        id: stack
        width: root.capsuleWidth
        spacing: 6

        move: Transition {
            NumberAnimation { properties: "y"; duration: 280; easing.type: Easing.OutCubic }
        }

        Repeater {
            model: toastModel

            delegate: Item {
                id: slot

                required property string nid
                required property string appName
                required property string summary
                required property string body
                required property string appIcon
                required property string image
                required property string attachment
                required property int    urgency
                required property bool   hasProgress
                required property real   progress

                // ── حالة الكبسولة ──
                property bool expanded: false
                property bool leaving: false
                property bool showReplyBox: false
                property string copyFeedbackText: ""

                property real reveal: 0
                property real offX: 0
                property real offY: 0
                property real delTo: 0

                readonly property bool isCritical: slot.urgency === 2
                readonly property string otpCode: root.source.extractOtpCode(slot.body + " " + slot.summary)
                readonly property string detectedUrl: root.source.extractFirstUrl(slot.body + " " + slot.summary)
                readonly property bool canInlineReply: root.entryFor(slot.nid)?.hasInlineReply
                                                       ?? root.entryFor(slot.nid)?.raw?.hasInlineReply
                                                       ?? false
                readonly property bool hovered: hover.hovered

                // ── فحص نوع الصورة وتحديد المعاينة داخل المحتوى (تماماً مثل NotificationPopup.qml) ──
                readonly property string rawImage: (slot.image || "").toString().trim()
                NotifImageProbe {
                    id: kind
                    source: slot.rawImage !== "" ? NotificationService.resolveIcon(slot.rawImage) : ""
                }
                readonly property string previewSource: !NotificationService.showImagePreviews ? ""
                    : (slot.attachment !== "" ? NotificationService.resolveIcon(slot.attachment)
                       : (kind.isPicture ? NotificationService.resolveIcon(slot.rawImage) : ""))
                readonly property bool hasPreview: previewSource !== ""

                property real lifeProgress: 1.0
                readonly property int effectiveTimeout: slot.isCritical ? (root.displayMs * 2.4) : root.displayMs

                property real naturalH: content.implicitHeight + (slot.expanded ? 28 : 20)
                Behavior on naturalH { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }

                readonly property real baseW: Math.max(60, root.originWidth)
                readonly property real baseH: Math.max(24, root.originHeight)

                width: stack.width
                height: Math.max(0, slot.naturalH * slot.reveal)
                opacity: 0

                function actionList() {
                    const a = root.entryFor(slot.nid)?.raw?.actions
                    const out = []
                    if (a) for (let i = 0; i < Math.min(2, a.length); ++i) out.push(a[i])
                    return out
                }

                function triggerCopyFeedback(msg) {
                    slot.copyFeedbackText = msg
                    feedbackTimer.restart()
                }

                Timer {
                    id: feedbackTimer
                    interval: 1800
                    onTriggered: slot.copyFeedbackText = ""
                }

                function hide() {
                    if (slot.leaving) return
                    slot.leaving = true
                    slot.expanded = false
                    slot.showReplyBox = false
                    hideAnim.start()
                }

                function deleteNow(dirX) {
                    if (slot.leaving) return
                    slot.leaving = true
                    slot.delTo = dirX >= 0 ? 520 : -520
                    root.source.dismissItem(slot.nid)
                    deleteAnim.start()
                }

                Component.onCompleted: {
                    root.emerged()
                    enterAnim.start()
                }

                ParallelAnimation {
                    id: enterAnim
                    NumberAnimation {
                        target: slot; property: "reveal"; to: 1
                        duration: 560; easing.type: Easing.OutBack; easing.overshoot: 0.9
                    }
                    NumberAnimation { target: slot; property: "opacity"; to: 1; duration: 90 }
                }

                SequentialAnimation {
                    id: hideAnim
                    ParallelAnimation {
                        NumberAnimation {
                            target: slot; property: "reveal"; to: 0
                            duration: 380; easing.type: Easing.InBack; easing.overshoot: 0.7
                        }
                        NumberAnimation { target: slot; property: "offX"; to: 0; duration: 260; easing.type: Easing.OutCubic }
                        NumberAnimation { target: slot; property: "offY"; to: 0; duration: 260; easing.type: Easing.OutCubic }
                        SequentialAnimation {
                            PauseAnimation { duration: 250 }
                            NumberAnimation { target: slot; property: "opacity"; to: 0; duration: 120 }
                        }
                    }
                    ScriptAction {
                        script: {
                            root.absorbed()
                            root.removeToast(slot.nid)
                        }
                    }
                }

                SequentialAnimation {
                    id: deleteAnim
                    ParallelAnimation {
                        NumberAnimation { target: slot; property: "offX"; to: slot.delTo; duration: 240; easing.type: Easing.InCubic }
                        NumberAnimation { target: slot; property: "opacity"; to: 0; duration: 220; easing.type: Easing.InQuad }
                    }
                    ScriptAction { script: root.removeToast(slot.nid) }
                }

                ParallelAnimation {
                    id: snapBack
                    NumberAnimation { target: slot; property: "offX"; to: 0; duration: 320; easing.type: Easing.OutBack }
                    NumberAnimation { target: slot; property: "offY"; to: 0; duration: 320; easing.type: Easing.OutBack }
                }

                Timer {
                    interval: 40
                    repeat: true
                    running: slot.reveal > 0.95 && !slot.hovered && !slot.expanded
                             && !slot.leaving && !drag.active
                    onTriggered: {
                        slot.lifeProgress -= (40 / slot.effectiveTimeout)
                        if (slot.lifeProgress <= 0) {
                            slot.lifeProgress = 0
                            slot.hide()
                        }
                    }
                }

                HoverHandler { id: hover }

                Rectangle {
                    id: card
                    anchors.horizontalCenter: parent.horizontalCenter

                    width: slot.baseW + (root.capsuleWidth - slot.baseW) * slot.reveal
                    height: slot.baseH + (slot.naturalH - slot.baseH) * slot.reveal
                    radius: slot.expanded ? 24 : (slot.hasPreview ? 24 : height / 2)
                    clip: true

                    color: Qt.alpha(Theme.m3_surfaceContainerLowest, 0.98)
                    border.color: Qt.alpha(Theme.m3_outlineVariant, 0.35)
                    border.width: 1
                    opacity: 1 - Math.min(0.6, Math.abs(slot.offX) / 400)
                    rotation: slot.offX / 40

                    Behavior on radius { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }

                    transform: Translate {
                        x: slot.offX + (1 - slot.reveal) * root.originOffsetX
                        y: slot.offY - (1 - slot.reveal) * (slot.baseH + 6)
                    }

                    layer.enabled: true
                    layer.effect: MultiEffect {
                        shadowEnabled: true
                        shadowBlur: 0.8
                        shadowVerticalOffset: 4
                        shadowColor: Qt.rgba(0, 0, 0, 0.28)
                    }

                    // ── شريط المؤقت الزمني ──
                    Rectangle {
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 3
                        anchors.horizontalCenter: parent.horizontalCenter
                        height: 3.5
                        width: (parent.width - 36) * slot.lifeProgress
                        radius: 2
                        visible: slot.reveal > 0.9 && !slot.expanded
                        color: slot.isCritical ? Theme.m3_error : Theme.m3_primary
                        opacity: slot.hovered ? 0.25 : 0.78
                        Behavior on opacity { NumberAnimation { duration: 180 } }
                    }

                    ColumnLayout {
                        id: content
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.leftMargin: 12
                        anchors.rightMargin: 14
                        spacing: 10

                        opacity: Math.max(0, Math.min(1, (slot.reveal - 0.3) / 0.5))

                        // ── الرأس: منطقة النقر للتوسيع ──
                        Item {
                            Layout.fillWidth: true
                            implicitHeight: headRow.implicitHeight

                            MouseArea {
                                anchors.fill: parent
                                onClicked: slot.expanded = !slot.expanded
                            }

                            RowLayout {
                                id: headRow
                                anchors.left: parent.left
                                anchors.right: parent.right
                                spacing: 12

                                // ── أيقونة التطبيق / صورة المُرسل (بنفس آلية NotificationPopup.qml) ──
                                AppAvatar {
                                    Layout.preferredWidth: 40
                                    Layout.preferredHeight: 40
                                    Layout.alignment: Qt.AlignTop
                                    size: 40
                                    senderImage: kind.isPicture ? "" : slot.rawImage
                                    appIcon: slot.appIcon || ""
                                    morphed: slot.expanded
                                    badgeBg: card.color
                                    resolve: NotificationService.resolveIcon
                                }

                                // النصوص وشريط التقدم التعبيري
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 2

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 4

                                        Text {
                                            Layout.fillWidth: true
                                            text: slot.appName || "إشعار"
                                            color: Theme.m3_primary
                                            font.pixelSize: 11
                                            font.weight: Font.Medium
                                            elide: Text.ElideRight
                                        }

                                        RowLayout {
                                            visible: slot.copyFeedbackText !== ""
                                            spacing: 3

                                            MaterialSymbol {
                                                icon: "check_circle"
                                                size: 13
                                                filled: true
                                                color: Theme.m3_primary
                                            }
                                            Text {
                                                text: slot.copyFeedbackText
                                                color: Theme.m3_primary
                                                font.pixelSize: 10
                                                font.bold: true
                                            }
                                        }

                                        Text {
                                            visible: slot.expanded && slot.copyFeedbackText === ""
                                            text: "الآن"
                                            color: Qt.alpha(Theme.m3_onSurface, 0.45)
                                            font.pixelSize: 10
                                        }
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        text: slot.summary
                                        color: Theme.m3_onSurface
                                        font.pixelSize: 13
                                        font.weight: Font.DemiBold
                                        wrapMode: Text.WordWrap
                                        maximumLineCount: slot.expanded ? 3 : 1
                                        elide: Text.ElideRight
                                    }
                                    Text {
                                        Layout.fillWidth: true
                                        visible: (slot.expanded || (!slot.hasProgress && slot.summary === "")) && slot.body !== ""
                                        text: slot.body
                                        color: Qt.alpha(Theme.m3_onSurface, 0.75)
                                        font.pixelSize: 12
                                        lineHeight: 1.3
                                        wrapMode: Text.WordWrap
                                        maximumLineCount: slot.expanded ? 10 : 1
                                        elide: Text.ElideRight
                                    }

                                    // ── شريط تقدم M3 Expressive (Split Track) ──
                                    RowLayout {
                                        Layout.fillWidth: true
                                        visible: slot.hasProgress
                                        spacing: 6

                                        ProgressBar {
                                            Layout.fillWidth: true
                                            Layout.alignment: Qt.AlignVCenter
                                            value: slot.progress / 100.0

                                            barColor: slot.isCritical ? Theme.m3_error : Theme.m3_primary
                                            trackColor: Qt.alpha(Theme.m3_primary, 0.14)
                                            barHeight: 6

                                            Behavior on barColor { ColorAnimation { duration: 250 } }
                                        }

                                        Text {
                                            text: Math.round(slot.progress) + "%"
                                            color: Theme.m3_primary
                                            font.pixelSize: 10
                                            font.weight: Font.Black
                                        }
                                    }
                                }

                                // زر نسخ سريع للكود (OTP) في الوضع المطوي
                                Rectangle {
                                    visible: slot.otpCode !== "" && !slot.expanded
                                    Layout.preferredHeight: 30
                                    Layout.preferredWidth: otpFastRow.implicitWidth + 16
                                    radius: otpFastMouse.pressed ? 8 : 15
                                    scale: otpFastMouse.pressed ? 0.94 : 1.0
                                    color: root.cPrimaryCont

                                    Behavior on radius { SpringAnimation { spring: 5.0; damping: 0.38 } }
                                    Behavior on scale  { SpringAnimation { spring: 5.0; damping: 0.38 } }

                                    RowLayout {
                                        id: otpFastRow
                                        anchors.centerIn: parent
                                        spacing: 4

                                        MaterialSymbol {
                                            icon: "content_copy"
                                            size: 14
                                            color: root.cOnPrimaryCont
                                        }
                                        Text {
                                            text: slot.otpCode
                                            font.family: "JetBrainsMono Nerd Font"
                                            color: root.cOnPrimaryCont
                                            font.pixelSize: 11
                                            font.bold: true
                                        }
                                    }

                                    MouseArea {
                                        id: otpFastMouse
                                        anchors.fill: parent
                                        onClicked: {
                                            root.source.copyText(slot.otpCode)
                                            slot.triggerCopyFeedback("تم النسخ")
                                        }
                                    }
                                }

                                // مؤشر قابلية التوسع
                                Rectangle {
                                    Layout.preferredWidth: 26
                                    Layout.preferredHeight: 26
                                    Layout.alignment: Qt.AlignVCenter
                                    radius: 13
                                    color: slot.expanded ? Qt.alpha(Theme.m3_primary, 0.16)
                                                         : Qt.alpha(Theme.m3_onSurface, 0.08)
                                    Behavior on color { ColorAnimation { duration: 200 } }

                                    MaterialSymbol {
                                        anchors.centerIn: parent
                                        icon: "expand_more"
                                        size: 18
                                        iconWeight: 500
                                        color: slot.expanded ? Theme.m3_primary
                                                             : Qt.alpha(Theme.m3_onSurface, 0.65)
                                        rotation: slot.expanded ? 180 : 0
                                        Behavior on rotation { NumberAnimation { duration: 320; easing.type: Easing.OutBack } }
                                    }
                                }
                            }
                        }

                        // ── معاينة الصورة المرفقة داخل محتوى الكبسولة (مثل NotificationPopup.qml) ──
                        NotifImagePreview {
                            Layout.fillWidth: true
                            visible: slot.hasPreview
                            maxHeight: 160
                            source: slot.previewSource
                            onClicked: {
                                if (slot.previewSource.startsWith("file://") || slot.previewSource.startsWith("http"))
                                    Qt.openUrlExternally(slot.previewSource)
                            }
                        }

                        // ── شريط الاختصارات الذكية (عند التوسيع) ──
                        RowLayout {
                            Layout.fillWidth: true
                            visible: slot.expanded
                            spacing: 6

                            Rectangle {
                                visible: slot.otpCode !== ""
                                Layout.fillWidth: true
                                Layout.preferredHeight: 32
                                radius: otpExpMouse.pressed ? 8 : 16
                                scale: otpExpMouse.pressed ? 0.95 : 1.0
                                color: root.cPrimaryCont
                                Behavior on radius { SpringAnimation { spring: 5.0; damping: 0.38 } }
                                Behavior on scale  { SpringAnimation { spring: 5.0; damping: 0.38 } }

                                RowLayout {
                                    anchors.centerIn: parent
                                    spacing: 5
                                    MaterialSymbol { icon: "content_copy"; size: 15; color: root.cOnPrimaryCont }
                                    Text { text: "الكود: " + slot.otpCode; color: root.cOnPrimaryCont; font.pixelSize: 11; font.bold: true }
                                }
                                MouseArea {
                                    id: otpExpMouse
                                    anchors.fill: parent
                                    onClicked: {
                                        root.source.copyText(slot.otpCode)
                                        slot.triggerCopyFeedback("تم نسخ الكود")
                                    }
                                }
                            }

                            Rectangle {
                                visible: slot.detectedUrl !== ""
                                Layout.fillWidth: true
                                Layout.preferredHeight: 32
                                radius: urlExpMouse.pressed ? 8 : 16
                                scale: urlExpMouse.pressed ? 0.95 : 1.0
                                color: root.cPrimaryCont
                                Behavior on radius { SpringAnimation { spring: 5.0; damping: 0.38 } }
                                Behavior on scale  { SpringAnimation { spring: 5.0; damping: 0.38 } }

                                RowLayout {
                                    anchors.centerIn: parent
                                    spacing: 5
                                    MaterialSymbol { icon: "open_in_new"; size: 15; color: root.cOnPrimaryCont }
                                    Text { text: "فتح الرابط"; color: root.cOnPrimaryCont; font.pixelSize: 11; font.bold: true }
                                }
                                MouseArea {
                                    id: urlExpMouse
                                    anchors.fill: parent
                                    onClicked: {
                                        Qt.openUrlExternally(slot.detectedUrl)
                                        slot.hide()
                                    }
                                }
                            }

                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 32
                                radius: copyBodyMouse.pressed ? 8 : 16
                                scale: copyBodyMouse.pressed ? 0.95 : 1.0
                                color: root.cSecondaryCont
                                Behavior on radius { SpringAnimation { spring: 5.0; damping: 0.38 } }
                                Behavior on scale  { SpringAnimation { spring: 5.0; damping: 0.38 } }

                                RowLayout {
                                    anchors.centerIn: parent
                                    spacing: 5
                                    MaterialSymbol { icon: "file_copy"; size: 15; color: Theme.m3_onSurface }
                                    Text { text: "نسخ النص"; color: Theme.m3_onSurface; font.pixelSize: 11; font.bold: true }
                                }
                                MouseArea {
                                    id: copyBodyMouse
                                    anchors.fill: parent
                                    onClicked: {
                                        root.source.copyNotification(slot.nid)
                                        slot.triggerCopyFeedback("تم نسخ النص")
                                    }
                                }
                            }

                            Rectangle {
                                visible: slot.canInlineReply
                                Layout.fillWidth: true
                                Layout.preferredHeight: 32
                                radius: slot.showReplyBox ? 10 : 16
                                color: slot.showReplyBox ? Theme.m3_primary : root.cPrimaryCont
                                Behavior on radius { SpringAnimation { spring: 5.0; damping: 0.38 } }

                                RowLayout {
                                    anchors.centerIn: parent
                                    spacing: 5
                                    MaterialSymbol {
                                        icon: "reply"; size: 16; filled: slot.showReplyBox
                                        color: slot.showReplyBox ? (Theme.m3_onPrimary ?? "#ffffff") : root.cOnPrimaryCont
                                    }
                                    Text {
                                        text: "رد سريع"
                                        color: slot.showReplyBox ? (Theme.m3_onPrimary ?? "#ffffff") : root.cOnPrimaryCont
                                        font.pixelSize: 11; font.bold: true
                                    }
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    onClicked: slot.showReplyBox = !slot.showReplyBox
                                }
                            }
                        }

                        // ── صندوق الرد السريع المدمج (Inline Reply) ──
                        RowLayout {
                            Layout.fillWidth: true
                            visible: slot.expanded && slot.showReplyBox
                            spacing: 6

                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 36
                                radius: replyInput.activeFocus ? 12 : 18
                                color: root.cSurfaceHigh
                                border.width: replyInput.activeFocus ? 1.5 : 1
                                border.color: replyInput.activeFocus ? Theme.m3_primary : Qt.alpha(Theme.m3_outlineVariant, 0.4)
                                Behavior on radius { SpringAnimation { spring: 4.5; damping: 0.38 } }

                                TextInput {
                                    id: replyInput
                                    anchors.fill: parent
                                    anchors.leftMargin: 14
                                    anchors.rightMargin: 14
                                    verticalAlignment: TextInput.AlignVCenter
                                    color: Theme.m3_onSurface
                                    font.pixelSize: 12
                                    clip: true
                                    onAccepted: sendReplyBtn.sendNow()

                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        visible: !replyInput.text && !replyInput.activeFocus
                                        text: "اكتب ردك هنا..."
                                        color: Qt.alpha(Theme.m3_onSurface, 0.45)
                                        font.pixelSize: 11
                                    }
                                }
                            }

                            Rectangle {
                                id: sendReplyBtn
                                Layout.preferredWidth: 74
                                Layout.preferredHeight: 36
                                radius: sendReplyMouse.pressed ? 10 : 18
                                color: Theme.m3_primary
                                Behavior on radius { SpringAnimation { spring: 5.0; damping: 0.38 } }

                                function sendNow() {
                                    const txt = replyInput.text.trim()
                                    if (!txt) return
                                    root.source.sendReply(slot.nid, txt)
                                    replyInput.text = ""
                                    slot.showReplyBox = false
                                    slot.hide()
                                }

                                RowLayout {
                                    anchors.centerIn: parent
                                    spacing: 4
                                    MaterialSymbol { icon: "send"; size: 14; filled: true; color: Theme.m3_onPrimary ?? "#ffffff" }
                                    Text { text: "إرسال"; color: Theme.m3_onPrimary ?? "#ffffff"; font.pixelSize: 11; font.bold: true }
                                }
                                MouseArea {
                                    id: sendReplyMouse
                                    anchors.fill: parent
                                    onClicked: sendReplyBtn.sendNow()
                                }
                            }
                        }

                        // ── الإجراءات: تطبيق + إخفاء + حذف (عند التوسيع فقط) ──
                        RowLayout {
                            Layout.fillWidth: true
                            visible: slot.expanded
                            spacing: 8

                            Repeater {
                                model: slot.expanded ? slot.actionList() : []
                                delegate: Rectangle {
                                    required property var modelData
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 34
                                    radius: 17
                                    color: actMouse.pressed ? Qt.alpha(Theme.m3_primary, 0.28)
                                                            : Qt.alpha(Theme.m3_primary, 0.14)
                                    Behavior on color { ColorAnimation { duration: 150 } }
                                    Text {
                                        anchors.centerIn: parent
                                        text: parent.modelData.text
                                        color: Theme.m3_primary
                                        font.pixelSize: 12
                                        font.bold: true
                                        elide: Text.ElideRight
                                    }
                                    MouseArea {
                                        id: actMouse
                                        anchors.fill: parent
                                        onClicked: {
                                            parent.modelData.invoke()
                                            slot.hide()
                                        }
                                    }
                                }
                            }

                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 34
                                radius: 17
                                color: hideMouse.pressed ? Qt.alpha(Theme.m3_onSurface, 0.18)
                                                         : Qt.alpha(Theme.m3_onSurface, 0.08)
                                scale: hideMouse.pressed ? 0.96 : 1.0
                                Behavior on color { ColorAnimation { duration: 150 } }
                                Behavior on scale { NumberAnimation { duration: 150; easing.type: Easing.OutBack } }

                                RowLayout {
                                    anchors.centerIn: parent
                                    spacing: 5
                                    MaterialSymbol { icon: "visibility_off"; size: 15; color: Theme.m3_onSurface }
                                    Text { text: "إخفاء"; color: Theme.m3_onSurface; font.pixelSize: 12; font.bold: true }
                                }
                                MouseArea {
                                    id: hideMouse
                                    anchors.fill: parent
                                    onClicked: slot.hide()
                                }
                            }

                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 34
                                radius: 17
                                color: delMouse.pressed ? Qt.alpha(Theme.m3_error, 0.25)
                                                        : Qt.alpha(Theme.m3_error, 0.12)
                                scale: delMouse.pressed ? 0.96 : 1.0
                                Behavior on color { ColorAnimation { duration: 150 } }
                                Behavior on scale { NumberAnimation { duration: 150; easing.type: Easing.OutBack } }

                                RowLayout {
                                    anchors.centerIn: parent
                                    spacing: 5
                                    MaterialSymbol { icon: "delete"; size: 15; filled: delMouse.pressed; color: Theme.m3_error }
                                    Text { text: "حذف"; color: Theme.m3_error; font.pixelSize: 12; font.bold: true }
                                }
                                MouseArea {
                                    id: delMouse
                                    anchors.fill: parent
                                    onClicked: slot.deleteNow(1)
                                }
                            }
                        }
                    }

                    DragHandler {
                        id: drag
                        target: null
                        enabled: slot.reveal > 0.9 && !slot.leaving
                        grabPermissions: PointerHandler.CanTakeOverFromAnything

                        property real lastX: 0
                        property real lastY: 0

                        onTranslationChanged: {
                            if (!active) return
                            lastX = translation.x
                            lastY = translation.y
                            slot.offX = lastX
                            slot.offY = Math.min(0, lastY)
                        }

                        onActiveChanged: {
                            if (active) {
                                lastX = 0
                                lastY = 0
                                return
                            }
                            if (lastY < -30) slot.hide()
                            else if (Math.abs(lastX) > 130) slot.deleteNow(lastX)
                            else snapBack.start()
                            lastX = 0
                            lastY = 0
                        }
                    }
                }
            }
        }
    }
}