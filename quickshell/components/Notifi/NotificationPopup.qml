// NotificationPopup.qml
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import qs.themes 1.0
import qs.services
import qs.modules

PanelWindow {
    id: root

    color:          "transparent"
    implicitWidth:  SettingsManager.notifWidth
    implicitHeight: 800

    readonly property bool isTop:         SettingsManager.notifPosition.startsWith("top")
    readonly property bool isLeftAligned: SettingsManager.notifPosition.endsWith("left")
    readonly property int  slideOffset:   isLeftAligned ? -70 : 70

    mask: Region { item: maskItem }
    Item {
        id: maskItem
        x: notifList.x
        y: notifList.y
        width: notifList.width
        height: notifList.height
    }

    WlrLayershell.anchors {
        top:    root.isTop
        bottom: SettingsManager.notifPosition.startsWith("bottom")
        right:  SettingsManager.notifPosition.endsWith("right")
        left:   root.isLeftAligned
    }

    WlrLayershell.margins {
        top:    root.isTop ? SettingsManager.notifMarginY : 0
        bottom: SettingsManager.notifPosition.startsWith("bottom") ? SettingsManager.notifMarginY : 0
        right:  SettingsManager.notifPosition.endsWith("right") ? SettingsManager.notifMarginX : 0
        left:   root.isLeftAligned ? SettingsManager.notifMarginX : 0
    }

    Binding {
        target: NotificationService
        property: "timeoutNormal"
        value: SettingsManager.notifTimeout
        when: SettingsManager.notifTimeout > 0
    }

    function popupIndexOf(id) {
        const m = NotificationService.activePopups
        for (let i = 0; i < m.count; i++)
            if (m.get(i).notifId === id) return i
        return -1
    }

    function activeIndexOf(id) {
        const m = NotificationService.history
        for (let i = 0; i < m.count; i++)
            if (m.get(i).notifId === id) return i
        return -1
    }

    ListView {
        id: notifList
        width: parent.width
        height: contentHeight
        anchors.top: root.isTop ? parent.top : undefined
        anchors.bottom: root.isTop ? undefined : parent.bottom
        model: NotificationService.activePopups
        spacing: 10
        interactive: false
        clip: false

        moveDisplaced: Transition {
            NumberAnimation { properties: "y"; duration: 300; easing.type: Easing.OutQuint }
        }
        displaced: Transition {
            NumberAnimation { properties: "y"; duration: 300; easing.type: Easing.OutQuint }
        }

        remove: Transition {
            ParallelAnimation {
                NumberAnimation { property: "opacity"; to: 0;   duration: 180; easing.type: Easing.InCubic }
                NumberAnimation { property: "scale";   to: 0.9; duration: 200; easing.type: Easing.InBack }
            }
        }

        delegate: Item {
            id: cw

            property bool expanded:       false
            property bool copied:         false
            property bool otpCopied:      false
            property bool snoozeOpen:     false
            property bool dismissingMain: false
            property real progress:       1.0

            readonly property int  notifId:    model.notifId
            readonly property int  urgency:    model.urgency === undefined ? 1 : model.urgency
            readonly property bool isCritical: urgency === 2
            readonly property bool isLive:     !!model.isLive
            readonly property bool isPriority: (model.section || "") === "priority"
            readonly property int  liveProgress: model.progress === undefined ? -1 : model.progress
            readonly property string otpCode:   model.otpCode || ""
            readonly property string firstLink: model.firstLink || ""
            readonly property string rawImage:  (model.image || "").toString().trim()
            readonly property bool hasName:    (model.appName || "") !== "" && model.appName !== "النظام"
            readonly property bool appMuted:   NotificationService.mutedApps.includes(model.appName)
            readonly property bool timed:      model.expiresAt > 0
            readonly property bool isGrouped:  (model.count || 1) > 1

            readonly property bool groupShown: expanded && isGrouped

            readonly property bool timerPaused:
                cardArea.containsMouse || expanded || replyInput.activeFocus || mainSwipe.active

            readonly property var actionList: {
                try { return JSON.parse(model.actions || "[]") } catch (e) { return [] }
            }
            readonly property var groupedList: {
                if (!model.groupedIds || model.groupedIds === "[]") return []
                try { return JSON.parse(model.groupedIds) } catch (e) { return [] }
            }

            NotifImageProbe {
                id: kind
                source: cw.rawImage !== "" ? NotificationService.resolveIcon(cw.rawImage) : ""
            }
            readonly property string attachment: model.attachment || ""
            readonly property string previewSource: !NotificationService.showImagePreviews ? ""
                : (attachment !== "" ? NotificationService.resolveIcon(attachment)
                   : (kind.isPicture ? NotificationService.resolveIcon(cw.rawImage) : ""))
            readonly property bool hasPreview: previewSource !== ""

            function openPreview() {
                if (previewSource.startsWith("file://") || previewSource.startsWith("http"))
                    Qt.openUrlExternally(previewSource)
            }

            property bool groupAnimating: false
            onGroupShownChanged: { groupAnimating = true; groupAnimTimer.restart() }
            Timer { id: groupAnimTimer; interval: 320; onTriggered: cw.groupAnimating = false }

            function setExpanded(v) {
                expanded = v
                if (!v) snoozeOpen = false
            }

            Timer {
                interval: 100
                repeat: true
                running: cw.timerPaused && cw.timed
                onTriggered: {
                    const m = NotificationService.activePopups
                    const i = root.popupIndexOf(cw.notifId)
                    if (i >= 0) m.setProperty(i, "expiresAt", m.get(i).expiresAt + 100)
                }
            }

            property var currentTimestamp: model.timestamp
            onCurrentTimestampChanged: {
                restartProgress()
                if (!isLive) pulseAnim.restart()
            }

            function restartProgress() {
                progressAnim.stop()
                if (!timed) return
                const total = Math.max(1, model.expiresAt - model.timestamp)
                const rem = Math.max(1, model.expiresAt - Date.now())
                cw.progress = Math.min(1, rem / total)
                progressAnim.duration = rem
                progressAnim.from = cw.progress
                progressAnim.restart()
            }

            function dismiss() {
                const i = root.popupIndexOf(cw.notifId)
                if (i >= 0) NotificationService.removeFromPopups(i)
            }

            function triggerMainSwipeDismiss(dir) {
                if (dismissingMain) return
                dismissingMain = true
                mainSwipeDismissAnim.to = (dir >= 0 ? 1 : -1) * (width * 1.08)
                mainSwipeDismissAnim.start()
            }

            NumberAnimation {
                id: mainSwipeDismissAnim
                target: mainCard
                property: "x"
                duration: 190
                easing.type: Easing.OutCubic
                onFinished: cw.dismiss()
            }

            function dismissAll() {
                const id = cw.notifId
                const ai = root.activeIndexOf(id)
                if (ai >= 0) NotificationService.removeFromHistory(ai)
                const pi = root.popupIndexOf(id)
                if (pi >= 0) NotificationService.removeFromPopups(pi)
            }

            function removeSubItem(subIndex) {
                const ai = root.activeIndexOf(cw.notifId)
                if (ai >= 0 && typeof NotificationService.removeSubItemFromGroup === "function") {
                    NotificationService.removeSubItemFromGroup(ai, subIndex)
                }
                const pi = root.popupIndexOf(cw.notifId)
                if (pi >= 0) {
                    let arr = cw.groupedList.slice()
                    if (subIndex >= 0 && subIndex < arr.length) {
                        arr.splice(subIndex, 1)
                        const m = NotificationService.activePopups
                        m.setProperty(pi, "groupedIds", JSON.stringify(arr))
                        m.setProperty(pi, "count", Math.max(1, (m.get(pi).count || 2) - 1))
                    }
                }
            }

            function plain(s) {
                return String(s || "").replace(/<[^>]*>/g, "").trim()
            }

            function copyRaw(text, isOtp) {
                if (!text || text === "") return
                if (typeof NotificationService.copyText === "function") {
                    NotificationService.copyText(text)
                } else {
                    clipProc.createObject(cw, {
                        command: ["sh", "-c", 'printf "%s" "$1" | wl-copy', "--", text],
                        running: true
                    })
                }
                if (isOtp) { otpCopied = true; otpTimer.restart() }
                else { copied = true; copyTimer.restart() }
            }

            Component { id: clipProc; Process { onExited: destroy() } }
            Timer { id: copyTimer; interval: 2000; onTriggered: cw.copied = false }
            Timer { id: otpTimer;  interval: 2000; onTriggered: cw.otpCopied = false }

            width: notifList.width
            implicitHeight: wrapperCol.implicitHeight
            height: implicitHeight
            opacity: 0
            x: root.slideOffset
            scale: 0.88
            transformOrigin: root.isLeftAligned ? Item.TopLeft : Item.TopRight

            Component.onCompleted: {
                expanded = false
                entranceAnim.start()
                restartProgress()
            }

            ParallelAnimation {
                id: entranceAnim
                NumberAnimation { target: cw; property: "opacity"; to: 1; duration: 240; easing.type: Easing.OutCubic }
                NumberAnimation { target: cw; property: "x";       to: 0; duration: 340; easing.type: Easing.OutBack; easing.overshoot: 0.9 }
                NumberAnimation { target: cw; property: "scale";   to: 1; duration: 340; easing.type: Easing.OutBack; easing.overshoot: 0.9 }
            }

            SequentialAnimation {
                id: pulseAnim
                NumberAnimation { target: mainCard; property: "scale"; to: 1.025; duration: 90;  easing.type: Easing.OutQuad }
                NumberAnimation { target: mainCard; property: "scale"; to: 1.0;   duration: 200; easing.type: Easing.OutBack }
            }

            NumberAnimation {
                id: progressAnim
                target: cw
                property: "progress"
                to: 0.0
                easing.type: Easing.Linear
                paused: cw.timerPaused
            }

            Column {
                id: wrapperCol
                width: parent.width
                spacing: 4

                // ==================== حاوية الكبسولة الرئيسية + خلفية السحب ====================
                Item {
                    id: mainCardContainer
                    width: parent.width
                    height: mainCard.height + (cw.isGrouped && !cw.expanded ? 6 : 0)

                    // ─── خلفية السحب للحذف (ثابتة خلف البطاقة الرئيسية z: 0) ───
                    Item {
                        id: mainSwipeBg
                        z: 0
                        visible: Math.abs(mainCard.x) > 2
                        x: 0
                        y: 0
                        width: parent.width
                        height: mainCard.height

                        readonly property real gap: Math.abs(mainCard.x)
                        readonly property real progress: Math.min(1.0, gap / (width * 0.33))
                        readonly property bool armed: progress >= 1.0
                        readonly property bool swipingRight: mainCard.x > 0

                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            x: mainSwipeBg.swipingRight ? 0 : Math.max(0, parent.width - width)
                            width: Math.min(parent.width, Math.max(0, mainSwipeBg.gap - 6))
                            height: parent.height
                            radius: Math.min(mainCard.radius, width / 2)
                            color: mainSwipeBg.armed ? Theme.m3_error : Theme.m3_errorContainer
                            clip: true

                            Behavior on color { ColorAnimation { duration: 150 } }

                            RowLayout {
                                anchors.centerIn: parent
                                layoutDirection: mainSwipeBg.swipingRight ? Qt.LeftToRight : Qt.RightToLeft
                                spacing: 6
                                visible: parent.width > 34
                                opacity: Math.min(1.0, (parent.width - 34) / 26)

                                MaterialSymbol {
                                    icon: mainSwipeBg.armed ? "delete_forever" : "delete_sweep"
                                    size: mainSwipeBg.armed ? 24 : 20
                                    filled: mainSwipeBg.armed
                                    color: mainSwipeBg.armed ? Theme.m3_onError : Theme.m3_onErrorContainer
                                    scale: mainSwipeBg.armed ? 1.18 : (0.75 + 0.25 * mainSwipeBg.progress)
                                    Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.OutBack; easing.overshoot: 1.6 } }
                                }

                                Text {
                                    visible: mainSwipeBg.armed && parent.parent.width > 110
                                    text: qsTr("إخفاء")
                                    font.pixelSize: 12
                                    font.weight: Font.ExtraBold
                                    color: Theme.m3_onError
                                }
                            }
                        }
                    }

                    // ─── تأثير تكديس البطاقات الخلفية عند وجود مجموعة مطوية (M3 Stack) ───
                    Rectangle {
                        z: 0
                        visible: cw.isGrouped && !cw.expanded && Math.abs(mainCard.x) < 4
                        anchors.horizontalCenter: mainCard.horizontalCenter
                        anchors.bottom: parent.bottom
                        width: parent.width - (cardArea.containsMouse ? 22 : 30)
                        height: 22
                        radius: 16
                        color: Theme.m3_surfaceContainerHighest
                        border.width: 1
                        border.color: Qt.alpha(Theme.m3_outlineVariant || Theme.m3_outline, 0.28)
                        Behavior on width { NumberAnimation { duration: 240; easing.type: Easing.OutBack } }
                    }

                    // ─── الكبسولة الرئيسية (معتمة 100% فوق خلفية السحب z: 1) ───
                    Rectangle {
                        id: mainCard
                        z: 1
                        width: parent.width
                        clip: true

                        readonly property real collapsedH: ((cw.isLive && cw.liveProgress >= 0) ? 94 : 74)
                                                           + (cw.hasPreview ? previewHolder.height + 8 : 0)
                        readonly property real expandedH:  headerRow.implicitHeight + previewHolder.height
                                                           + expandedSection.implicitHeight + 34

                        implicitHeight: cw.expanded ? expandedH : collapsedH
                        height: implicitHeight

                        topLeftRadius: mainSwipe.active ? 20 : (cw.expanded ? 26 : (cardArea.containsMouse ? 24 : 30))
                        topRightRadius: mainSwipe.active ? 20 : (cw.expanded ? 26 : (cardArea.containsMouse ? 24 : 30))
                        bottomLeftRadius: mainSwipe.active ? 20 : (cw.groupShown ? 8 : (cw.expanded ? 26 : (cardArea.containsMouse ? 24 : 30)))
                        bottomRightRadius: mainSwipe.active ? 20 : (cw.groupShown ? 8 : (cw.expanded ? 26 : (cardArea.containsMouse ? 24 : 30)))

                        color: cw.isPriority
                               ? Qt.tint(cardArea.containsMouse ? Theme.m3_surfaceContainerHighest : Theme.m3_surfaceContainerHigh,
                                         Qt.alpha(Theme.m3_primary, 0.09))
                               : (cardArea.containsMouse ? Theme.m3_surfaceContainerHighest : Theme.m3_surfaceContainerHigh)

                        opacity: 1.0
                        scale: cardArea.pressed && !cw.expanded && !mainSwipe.active ? 0.985 : 1.0

                        border.width: 1.2
                        border.color: cw.isCritical ? Qt.alpha(Theme.m3_error, 0.68)
                                      : cw.expanded ? Qt.alpha(Theme.m3_primary, 0.45)
                                      : cardArea.containsMouse ? Qt.alpha(Theme.m3_primary, 0.35)
                                      : Qt.alpha(Theme.m3_outlineVariant || Theme.m3_outline, 0.22)

                        Behavior on implicitHeight    { NumberAnimation { duration: 280; easing.type: Easing.OutQuint } }
                        Behavior on topLeftRadius     { NumberAnimation { duration: 240; easing.type: Easing.OutBack } }
                        Behavior on topRightRadius    { NumberAnimation { duration: 240; easing.type: Easing.OutBack } }
                        Behavior on bottomLeftRadius  { NumberAnimation { duration: 240; easing.type: Easing.OutBack } }
                        Behavior on bottomRightRadius { NumberAnimation { duration: 240; easing.type: Easing.OutBack } }
                        Behavior on color             { ColorAnimation  { duration: 150 } }
                        Behavior on border.color      { ColorAnimation  { duration: 150 } }
                        Behavior on scale             { NumberAnimation { duration: 150; easing.type: Easing.OutBack } }
                        Behavior on x                 { enabled: !mainSwipe.active && !cw.dismissingMain; NumberAnimation { duration: 320; easing.type: Easing.OutBack; easing.overshoot: 1.12 } }

                        DragHandler {
                            id: mainSwipe
                            target: mainCard
                            xAxis.enabled: true
                            yAxis.enabled: false
                            enabled: !cw.expanded && !cw.dismissingMain
                            onActiveChanged: {
                                if (!active) {
                                    if (Math.abs(mainCard.x) > mainCard.width * 0.33)
                                        cw.triggerMainSwipeDismiss(mainCard.x)
                                    else
                                        mainCard.x = 0
                                }
                            }
                        }

                        // مؤشر جانبي نابض للإشعارات الحرجة والمهمة
                        Rectangle {
                            visible: cw.isCritical || cw.isPriority
                            anchors.right: parent.right
                            anchors.verticalCenter: headerRow.verticalCenter
                            width: 4.5
                            height: cw.expanded ? 42 : 30
                            radius: 2.25
                            color: cw.isCritical ? Theme.m3_error : Theme.m3_primary
                            Behavior on height { NumberAnimation { duration: 240; easing.type: Easing.OutBack } }
                        }

                        MouseArea {
                            id: cardArea
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                            cursorShape: Qt.PointingHandCursor
                            z: 0
                            onClicked: function(mouse) {
                                if (mouse.button === Qt.MiddleButton) cw.triggerMainSwipeDismiss(-1)
                                else if (!cw.expanded && ((model.body || "") !== "" || cw.actionList.length > 0
                                                           || !!model.hasReply || cw.isGrouped))
                                    cw.setExpanded(true)
                                else cw.triggerMainSwipeDismiss(-1)
                            }
                        }

                        // شريط المهلة التعبيري (يتناقص من الأطراف نحو المنتصف)
                        Rectangle {
                            visible: SettingsManager.notifShowProgress && cw.timed && !cw.isLive
                            anchors {
                                bottom: parent.bottom; left: parent.left; right: parent.right
                                leftMargin: cw.expanded ? 22 : 28; rightMargin: cw.expanded ? 22 : 28
                                bottomMargin: 4
                            }
                            height: 3.5
                            radius: 2
                            color: Qt.alpha(cw.isCritical ? Theme.m3_error : Theme.m3_primary, 0.14)
                            clip: true
                            z: 1
                            Rectangle {
                                anchors.horizontalCenter: parent.horizontalCenter
                                anchors.verticalCenter: parent.verticalCenter
                                height: parent.height
                                radius: parent.radius
                                color: Qt.alpha(cw.isCritical ? Theme.m3_error : Theme.m3_primary, 0.8)
                                width: parent.width * cw.progress
                            }
                        }

                        // ───── الرأس (موحد RTL) ─────
                        RowLayout {
                            id: headerRow
                            z: 2
                            layoutDirection: Qt.RightToLeft
                            spacing: 12
                            anchors {
                                left: parent.left; right: parent.right; top: parent.top
                                leftMargin: 12; rightMargin: 16; topMargin: 14
                            }

                            AppAvatar {
                                visible: SettingsManager.notifShowIcon
                                Layout.preferredWidth: 44
                                Layout.preferredHeight: 44
                                Layout.alignment: Qt.AlignTop
                                size: 44
                                senderImage: kind.isPicture ? "" : cw.rawImage
                                appIcon: model.appIcon || ""
                                morphed: cw.expanded || mainSwipe.active
                                badgeBg: mainCard.color
                                resolve: NotificationService.resolveIcon
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                Layout.alignment: Qt.AlignVCenter
                                spacing: 3

                                RowLayout {
                                    Layout.fillWidth: true
                                    layoutDirection: Qt.RightToLeft
                                    spacing: 6

                                    Rectangle {
                                        visible: cw.hasName
                                        color: Qt.alpha(cw.isCritical ? Theme.m3_error : Theme.m3_primary, 0.14)
                                        border.width: 1
                                        border.color: Qt.alpha(cw.isCritical ? Theme.m3_error : Theme.m3_primary, 0.22)
                                        radius: 8
                                        Layout.preferredWidth: appNameTxt.implicitWidth + 12
                                        Layout.preferredHeight: 19
                                        Text {
                                            id: appNameTxt
                                            anchors.centerIn: parent
                                            text: model.appName || ""
                                            font.pixelSize: 9
                                            font.weight: Font.ExtraBold
                                            color: cw.isCritical ? Theme.m3_error : Theme.m3_primary
                                        }
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        text: model.summary || ""
                                        font.pixelSize: 13
                                        font.weight: Font.ExtraBold
                                        color: cw.isCritical ? Theme.m3_error : Theme.m3_onSurface
                                        horizontalAlignment: Text.AlignRight
                                        elide: Text.ElideLeft
                                    }
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: model.body || ""
                                    font.pixelSize: 12
                                    color: Qt.alpha(Theme.m3_onSurface, 0.75)
                                    horizontalAlignment: Text.AlignRight
                                    elide: Text.ElideLeft
                                    maximumLineCount: 1
                                    visible: text !== "" && !cw.expanded
                                }

                                RowLayout {
                                    visible: cw.liveProgress >= 0
                                    Layout.fillWidth: true
                                    Layout.topMargin: 3
                                    layoutDirection: Qt.RightToLeft
                                    spacing: 8
                                    WavyProgress {
                                        Layout.fillWidth: true
                                        Layout.preferredHeight: 12
                                        value: Math.max(0, cw.liveProgress) / 100
                                        amplitude: 2
                                        strokeWidth: 3.5
                                    }
                                    Text {
                                        text: cw.liveProgress + "%"
                                        font.pixelSize: 10
                                        font.weight: Font.Bold
                                        color: Theme.m3_primary
                                    }
                                }
                            }

                            // أزرار الرأس  ★ M3Button
                            RowLayout {
                                layoutDirection: Qt.RightToLeft
                                spacing: 6
                                Layout.alignment: Qt.AlignTop

                                M3Button {
                                    visible: cw.otpCode !== "" && !cw.expanded
                                    Layout.preferredHeight: 28
                                    variant: "tonal"
                                    icon: cw.otpCopied ? "check" : "key"
                                    iconSize: 14
                                    label: cw.otpCopied ? qsTr("تم") : cw.otpCode
                                    active: true
                                    activeBgOverride: cw.otpCopied ? Theme.m3_primary : Theme.m3_tertiaryContainer
                                    activeFgOverride: cw.otpCopied ? Theme.m3_onPrimary : Theme.m3_onTertiaryContainer
                                    onClicked: cw.copyRaw(cw.otpCode, true)
                                }

                                M3Button {
                                    Layout.preferredWidth: cw.isGrouped ? implicitWidth : 32
                                    Layout.preferredHeight: 32
                                    variant: "subtle"
                                    icon: "expand_more"
                                    iconSize: 18
                                    iconRotation: cw.expanded ? 180 : 0
                                    label: cw.isGrouped ? (model.count > 99 ? "99+" : String(model.count)) : ""
                                    tooltip: cw.isGrouped
                                             ? (cw.expanded ? qsTr("طي المجموعة") : qsTr("عرض الإشعارات المجمّعة"))
                                             : (cw.expanded ? qsTr("طي") : qsTr("توسيع"))
                                    tooltipBelow: true
                                    active: cw.expanded || cw.isGrouped
                                    activeBgOverride: cw.expanded ? Theme.m3_secondaryContainer : Theme.m3_primaryContainer
                                    activeFgOverride: cw.expanded ? Theme.m3_onSecondaryContainer : Theme.m3_onPrimaryContainer
                                    onClicked: cw.setExpanded(!cw.expanded)
                                }

                                M3Button {
                                    Layout.preferredWidth: 32
                                    Layout.preferredHeight: 32
                                    variant: "subtleDanger"
                                    icon: "close"
                                    iconSize: 17
                                    tooltip: qsTr("إغلاق")
                                    tooltipBelow: true
                                    onClicked: cw.triggerMainSwipeDismiss(-1)
                                }
                            }
                        }

                        // ───── معاين الصورة ─────
                        Item {
                            id: previewHolder
                            z: 2
                            anchors {
                                top: headerRow.bottom; left: parent.left; right: parent.right
                                leftMargin: 14; rightMargin: 14
                            }
                            height: cw.hasPreview ? preview.height + 10 : 0
                            visible: cw.hasPreview

                            NotifImagePreview {
                                id: preview
                                y: 10
                                width: parent.width
                                maxHeight: 180
                                source: cw.previewSource
                                onClicked: cw.openPreview()
                            }
                        }

                        // ───── القسم الموسّع (موحد RTL) ─────
                        ColumnLayout {
                            id: expandedSection
                            z: 2
                            spacing: 10
                            anchors {
                                top: previewHolder.bottom; left: parent.left; right: parent.right
                                topMargin: 10; leftMargin: 14; rightMargin: 14
                            }
                            opacity: cw.expanded ? 1 : 0
                            visible: cw.expanded || opacity > 0
                            Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

                            Rectangle {
                                visible: (model.body || "") !== ""
                                Layout.fillWidth: true
                                Layout.preferredHeight: bodyFull.implicitHeight + 22
                                radius: 16
                                color: Qt.alpha(Theme.m3_surfaceContainerLow, 0.65)
                                border.width: 1
                                border.color: Qt.alpha(Theme.m3_outlineVariant || Theme.m3_outline, 0.16)

                                Text {
                                    id: bodyFull
                                    anchors { left: parent.left; right: parent.right; top: parent.top; margins: 11 }
                                    text: model.body || ""
                                    font.pixelSize: 12
                                    lineHeight: 1.45
                                    horizontalAlignment: Text.AlignRight
                                    color: Qt.alpha(Theme.m3_onSurface, 0.92)
                                    wrapMode: Text.WrapAtWordBoundaryOrAnywhere
                                    textFormat: Text.StyledText
                                    onLinkActivated: (link) => Qt.openUrlExternally(link)
                                }
                            }

                            // الرد السريع
                            Rectangle {
                                visible: !!model.hasReply
                                Layout.fillWidth: true
                                Layout.preferredHeight: 42
                                radius: replyInput.activeFocus ? 14 : 21
                                color: Theme.m3_surfaceContainerHighest
                                border.width: replyInput.activeFocus ? 1.5 : 0
                                border.color: Theme.m3_primary
                                Behavior on radius { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }

                                RowLayout {
                                    anchors { fill: parent; leftMargin: 6; rightMargin: 16 }
                                    layoutDirection: Qt.RightToLeft
                                    spacing: 8
                                    TextInput {
                                        id: replyInput
                                        Layout.fillWidth: true
                                        font.pixelSize: 13
                                        color: Theme.m3_onSurface
                                        horizontalAlignment: TextInput.AlignRight
                                        clip: true
                                        Keys.onReturnPressed: replySend.send()
                                        Text {
                                            anchors.right: parent.right
                                            anchors.verticalCenter: parent.verticalCenter
                                            visible: !replyInput.text
                                            text: model.replyHint || qsTr("رد...")
                                            font.pixelSize: 13
                                            color: Qt.alpha(Theme.m3_onSurface, 0.45)
                                        }
                                    }
                                    M3Button {
                                        id: replySend
                                        Layout.preferredWidth: 32
                                        Layout.preferredHeight: 32
                                        variant: "subtle"
                                        icon: "send"
                                        iconSize: 16
                                        tooltip: qsTr("إرسال")
                                        active: replyInput.text !== ""
                                        activeBgOverride: Theme.m3_primary
                                        activeFgOverride: Theme.m3_onPrimary
                                        function send() {
                                            if (NotificationService.sendReply(cw.notifId, replyInput.text)) {
                                                replyInput.text = ""
                                                cw.dismissAll()
                                            }
                                        }
                                        onClicked: send()
                                    }
                                }
                            }

                            // إجراءات التطبيق + OTP + الرابط
                            GridLayout {
                                visible: cw.actionList.length > 0 || cw.otpCode !== "" || cw.firstLink !== ""
                                Layout.fillWidth: true
                                layoutDirection: Qt.RightToLeft
                                columns: Math.max(1, Math.min(3, cw.actionList.length
                                          + (cw.otpCode !== "" ? 1 : 0) + (cw.firstLink !== "" ? 1 : 0)))
                                columnSpacing: 8
                                rowSpacing: 8

                                Repeater {
                                    model: cw.actionList
                                    delegate: M3Button {
                                        required property var modelData
                                        readonly property string actIcon: NotificationService.actionIcon(modelData.identifier) || ""
                                        Layout.fillWidth: true
                                        Layout.preferredHeight: 34
                                        variant: "filled"
                                        icon: actIcon
                                        label: actIcon === "" ? modelData.text : ""
                                        tooltip: actIcon !== "" ? modelData.text : ""
                                        onClicked: {
                                            NotificationService.invokeAction(cw.notifId, modelData.identifier)
                                            cw.dismissAll()
                                        }
                                    }
                                }
                                M3Button {
                                    visible: cw.otpCode !== ""
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 34
                                    variant: "tonal"
                                    icon: cw.otpCopied ? "check" : "key"
                                    label: cw.otpCopied ? qsTr("تم النسخ") : cw.otpCode
                                    active: cw.otpCopied
                                    activeBgOverride: Theme.m3_tertiaryContainer
                                    activeFgOverride: Theme.m3_onTertiaryContainer
                                    onClicked: cw.copyRaw(cw.otpCode, true)
                                }
                                M3Button {
                                    visible: cw.firstLink !== ""
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 34
                                    variant: "filled"
                                    icon: "open_in_new"
                                    tooltip: qsTr("فتح الرابط")
                                    onClicked: Qt.openUrlExternally(cw.firstLink)
                                }
                            }

                            // أدوات البطاقة
                            GridLayout {
                                Layout.fillWidth: true
                                layoutDirection: Qt.RightToLeft
                                columns: 4
                                columnSpacing: 8

                                M3Button {
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 34
                                    variant: "tonal"
                                    icon: cw.copied ? "check" : "content_copy"
                                    tooltip: cw.copied ? qsTr("تم النسخ") : qsTr("نسخ النص")
                                    active: cw.copied
                                    onClicked: cw.copyRaw((model.summary || "") + ((model.body || "") !== "" ? "\n" + model.body : ""), false)
                                }
                                M3Button {
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 34
                                    variant: "tonal"
                                    icon: "snooze"
                                    tooltip: qsTr("تأجيل")
                                    active: cw.snoozeOpen
                                    onClicked: cw.snoozeOpen = !cw.snoozeOpen
                                }
                                M3Button {
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 34
                                    enabled: cw.hasName
                                    variant: "tonal"
                                    icon: cw.appMuted ? "notifications" : "notifications_off"
                                    tooltip: cw.appMuted ? qsTr("إلغاء كتم التطبيق") : qsTr("كتم التطبيق")
                                    active: cw.appMuted
                                    onClicked: {
                                        if (cw.appMuted) NotificationService.unmuteApp(model.appName)
                                        else NotificationService.muteApp(model.appName)
                                    }
                                }
                                M3Button {
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 34
                                    variant: "danger"
                                    icon: "delete"
                                    tooltip: qsTr("حذف نهائي")
                                    onClicked: cw.dismissAll()
                                }
                            }

                            // خيارات التأجيل
                            RowLayout {
                                visible: cw.snoozeOpen
                                Layout.fillWidth: true
                                layoutDirection: Qt.RightToLeft
                                spacing: 8
                                M3Button {
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 34
                                    variant: "tonal"
                                    label: qsTr("5 دقائق")
                                    onClicked: { const i = root.activeIndexOf(cw.notifId)
                                                 if (i >= 0) NotificationService.snoozeNotification(i, 5)
                                                 cw.dismiss() }
                                }
                                M3Button {
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 34
                                    variant: "tonal"
                                    label: qsTr("15 دقيقة")
                                    onClicked: { const i = root.activeIndexOf(cw.notifId)
                                                 if (i >= 0) NotificationService.snoozeNotification(i, 15)
                                                 cw.dismiss() }
                                }
                                M3Button {
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 34
                                    variant: "tonal"
                                    label: qsTr("ساعة")
                                    onClicked: { const i = root.activeIndexOf(cw.notifId)
                                                 if (i >= 0) NotificationService.snoozeNotification(i, 60)
                                                 cw.dismiss() }
                                }
                            }
                        }
                    }
                }

                // ==================== البطاقات المجمّعة الفرعية (M3 Connected Cards مع سحب خلفي للحذف) ====================
                Item {
                    width: parent.width
                    implicitHeight: cw.groupShown && cw.groupedList.length > 0 ? groupInnerCol.implicitHeight : 0
                    height: implicitHeight
                    clip: cw.groupAnimating
                    visible: cw.isGrouped && height > 0

                    Behavior on implicitHeight {
                        enabled: cw.groupAnimating
                        NumberAnimation { duration: 280; easing.type: Easing.OutQuint }
                    }

                    Column {
                        id: groupInnerCol
                        width: parent.width
                        spacing: 3

                        Repeater {
                            model: cw.groupShown ? cw.groupedList : []

                            delegate: Item {
                                id: subWrapper
                                required property var modelData
                                required property int index

                                property bool open: false
                                property bool subCopied: false
                                property bool subDismissing: false

                                readonly property bool hasBody: (modelData.body || "") !== ""
                                readonly property bool isLast: index === cw.groupedList.length - 1

                                width: groupInnerCol.width
                                height: open ? 66 + subExpandedBox.implicitHeight + 14 : 66

                                NumberAnimation on opacity { from: 0; to: 1; duration: 200; easing.type: Easing.OutCubic }
                                Behavior on height { NumberAnimation { duration: 250; easing.type: Easing.OutQuint } }

                                Timer { id: subCopyTimer; interval: 2000; onTriggered: subWrapper.subCopied = false }

                                function triggerSubSwipeDismiss(dir) {
                                    if (subDismissing) return
                                    subDismissing = true
                                    subDismissAnim.to = (dir >= 0 ? 1 : -1) * (width * 1.05)
                                    subDismissAnim.start()
                                }

                                NumberAnimation {
                                    id: subDismissAnim
                                    target: groupCard
                                    property: "x"
                                    duration: 180
                                    easing.type: Easing.OutCubic
                                    onFinished: cw.removeSubItem(subWrapper.index)
                                }

                                // ─── خلفية السحب للحذف ثابتة خلف البطاقة الفرعية (z: 0) ───
                                Item {
                                    id: subSwipeBg
                                    z: 0
                                    visible: Math.abs(groupCard.x) > 2
                                    x: 0
                                    y: 0
                                    width: parent.width
                                    height: groupCard.height

                                    readonly property real gap: Math.abs(groupCard.x)
                                    readonly property real progress: Math.min(1.0, gap / (width * 0.32))
                                    readonly property bool armed: progress >= 1.0
                                    readonly property bool swipingRight: groupCard.x > 0

                                    Rectangle {
                                        anchors.verticalCenter: parent.verticalCenter
                                        x: subSwipeBg.swipingRight ? 0 : Math.max(0, parent.width - width)
                                        width: Math.min(parent.width, Math.max(0, subSwipeBg.gap - 6))
                                        height: parent.height
                                        topLeftRadius: groupCard.topLeftRadius
                                        topRightRadius: groupCard.topRightRadius
                                        bottomLeftRadius: groupCard.bottomLeftRadius
                                        bottomRightRadius: groupCard.bottomRightRadius
                                        color: subSwipeBg.armed ? Theme.m3_error : Theme.m3_errorContainer
                                        clip: true

                                        Behavior on color { ColorAnimation { duration: 140 } }

                                        RowLayout {
                                            anchors.centerIn: parent
                                            layoutDirection: subSwipeBg.swipingRight ? Qt.LeftToRight : Qt.RightToLeft
                                            spacing: 5
                                            visible: parent.width > 32
                                            opacity: Math.min(1.0, (parent.width - 32) / 24)

                                            MaterialSymbol {
                                                icon: subSwipeBg.armed ? "delete_forever" : "delete"
                                                size: subSwipeBg.armed ? 20 : 17
                                                filled: subSwipeBg.armed
                                                color: subSwipeBg.armed ? Theme.m3_onError : Theme.m3_onErrorContainer
                                                scale: subSwipeBg.armed ? 1.15 : (0.75 + 0.25 * subSwipeBg.progress)
                                                Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutBack; easing.overshoot: 1.5 } }
                                            }

                                            Text {
                                                visible: subSwipeBg.armed && parent.parent.width > 95
                                                text: qsTr("حذف")
                                                font.pixelSize: 11
                                                font.weight: Font.ExtraBold
                                                color: Theme.m3_onError
                                            }
                                        }
                                    }
                                }

                                // ─── جسم البطاقة الفرعية التفاعلي (معتم 100% فوق الخلفية z: 1) ───
                                Rectangle {
                                    id: groupCard
                                    z: 1
                                    width: parent.width
                                    height: parent.height
                                    clip: true

                                    topLeftRadius: subSwipe.active ? 16 : 8
                                    topRightRadius: subSwipe.active ? 16 : 8
                                    bottomLeftRadius: subSwipe.active ? 16 : (subWrapper.isLast ? 26 : 8)
                                    bottomRightRadius: subSwipe.active ? 16 : (subWrapper.isLast ? 26 : 8)

                                    color: groupCardArea.containsMouse ? Theme.m3_surfaceContainerHighest : Theme.m3_surfaceContainerHigh
                                    opacity: 1.0
                                    scale: groupCardArea.pressed && !subSwipe.active ? 0.988 : 1.0
                                    border.color: subSwipe.active || subWrapper.open
                                                  ? Qt.alpha(Theme.m3_primary, 0.35)
                                                  : Qt.alpha(Theme.m3_outlineVariant || Theme.m3_outline, 0.22)
                                    border.width: 1

                                    Behavior on topLeftRadius     { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                                    Behavior on topRightRadius    { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                                    Behavior on bottomLeftRadius  { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                                    Behavior on bottomRightRadius { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                                    Behavior on color             { ColorAnimation  { duration: 140 } }
                                    Behavior on scale             { NumberAnimation { duration: 140; easing.type: Easing.OutBack } }
                                    Behavior on x                 { enabled: !subSwipe.active && !subWrapper.subDismissing; NumberAnimation { duration: 300; easing.type: Easing.OutBack; easing.overshoot: 1.12 } }

                                    DragHandler {
                                        id: subSwipe
                                        target: groupCard
                                        xAxis.enabled: true
                                        yAxis.enabled: false
                                        enabled: !subWrapper.subDismissing
                                        onActiveChanged: {
                                            if (!active) {
                                                if (Math.abs(groupCard.x) > groupCard.width * 0.32)
                                                    subWrapper.triggerSubSwipeDismiss(groupCard.x)
                                                else
                                                    groupCard.x = 0
                                            }
                                        }
                                    }

                                    MouseArea {
                                        id: groupCardArea
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                                        cursorShape: Qt.PointingHandCursor
                                        z: 0
                                        onClicked: function(mouse) {
                                            if (mouse.button === Qt.MiddleButton) subWrapper.triggerSubSwipeDismiss(-1)
                                            else subWrapper.open = !subWrapper.open
                                        }
                                    }

                                    RowLayout {
                                        id: subHeader
                                        z: 1
                                        layoutDirection: Qt.RightToLeft
                                        spacing: 10
                                        anchors {
                                            top: parent.top; left: parent.left; right: parent.right
                                            topMargin: 13; leftMargin: 10; rightMargin: 14
                                        }

                                        AppAvatar {
                                            visible: SettingsManager.notifShowIcon
                                            Layout.preferredWidth: 38
                                            Layout.preferredHeight: 38
                                            Layout.alignment: Qt.AlignTop
                                            size: 38
                                            senderImage: (modelData.image || "").toString().trim()
                                            appIcon: modelData.appIcon || model.appIcon || ""
                                            morphed: subWrapper.open || subSwipe.active
                                            badgeBg: groupCard.color
                                            resolve: NotificationService.resolveIcon
                                        }

                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            Layout.alignment: Qt.AlignVCenter
                                            spacing: 2

                                            Text {
                                                Layout.fillWidth: true
                                                text: modelData.summary ?? ""
                                                font.pixelSize: 12
                                                font.weight: Font.Bold
                                                color: Theme.m3_onSurface
                                                horizontalAlignment: Text.AlignRight
                                                elide: Text.ElideLeft
                                            }
                                            Text {
                                                Layout.fillWidth: true
                                                visible: subWrapper.hasBody && !subWrapper.open
                                                text: modelData.body ?? ""
                                                font.pixelSize: 11
                                                color: Qt.alpha(Theme.m3_onSurface, 0.72)
                                                horizontalAlignment: Text.AlignRight
                                                elide: Text.ElideLeft
                                                maximumLineCount: 1
                                            }
                                        }

                                        Row {
                                            Layout.alignment: Qt.AlignTop
                                            layoutDirection: Qt.RightToLeft
                                            spacing: 4

                                            M3Button {
                                                width: 26; height: 26
                                                variant: "subtle"
                                                icon: subWrapper.subCopied ? "check" : "content_copy"
                                                iconSize: 14
                                                tooltip: subWrapper.subCopied ? qsTr("تم النسخ") : qsTr("نسخ")
                                                tooltipBelow: true
                                                active: subWrapper.subCopied
                                                onClicked: {
                                                    const s = cw.plain(modelData.summary)
                                                    const b = cw.plain(modelData.body)
                                                    cw.copyRaw(b !== "" ? (s + "\n" + b) : s, false)
                                                    subWrapper.subCopied = true
                                                    subCopyTimer.restart()
                                                }
                                            }

                                            M3Button {
                                                width: 26; height: 26
                                                variant: "subtle"
                                                icon: "expand_more"
                                                iconRotation: subWrapper.open ? 180 : 0
                                                iconSize: 16
                                                tooltip: subWrapper.open ? qsTr("طي") : qsTr("توسيع")
                                                tooltipBelow: true
                                                active: subWrapper.open
                                                activeBgOverride: Theme.m3_secondaryContainer
                                                activeFgOverride: Theme.m3_onSecondaryContainer
                                                onClicked: subWrapper.open = !subWrapper.open
                                            }

                                            M3Button {
                                                width: 26; height: 26
                                                variant: "subtleDanger"
                                                icon: "close"
                                                iconSize: 14
                                                tooltip: qsTr("حذف هذا الإشعار")
                                                tooltipBelow: true
                                                onClicked: subWrapper.triggerSubSwipeDismiss(-1)
                                            }
                                        }
                                    }

                                    // ─── النص الكامل الموسع للبطاقة الفرعية ───
                                    Rectangle {
                                        id: subExpandedBox
                                        visible: subWrapper.open
                                        anchors {
                                            top: subHeader.bottom; left: parent.left; right: parent.right
                                            topMargin: 8; leftMargin: 12; rightMargin: 12
                                        }
                                        implicitHeight: subExpandedTxt.implicitHeight + 16
                                        radius: 12
                                        color: Qt.alpha(Theme.m3_surfaceContainerLow, 0.6)

                                        Text {
                                            id: subExpandedTxt
                                            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 8 }
                                            text: modelData.body ?? ""
                                            font.pixelSize: 11
                                            lineHeight: 1.4
                                            color: Qt.alpha(Theme.m3_onSurface, 0.9)
                                            horizontalAlignment: Text.AlignRight
                                            wrapMode: Text.WrapAtWordBoundaryOrAnywhere
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}