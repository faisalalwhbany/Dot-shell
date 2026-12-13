// ActiveNotificationsView.qml
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.themes 1.0
import qs.services
import qs.modules

Item {
    id: view

    property string searchQuery: ""
    property string selectedFilter: "all"
    property double liveTime: Date.now()
    property bool   dndActive: false
    readonly property alias count: list.count

    opacity: 0
    NumberAnimation on opacity { from: 0; to: 1; duration: 260; easing.type: Easing.OutQuint }

    // ───────── دوال مساعدة ─────────
    function matches(summary, body, appName, urgency, read, pinned, section) {
        if (selectedFilter === "critical" && urgency !== 2) return false
        if (selectedFilter === "pinned"   && !pinned)       return false
        if (selectedFilter === "priority" && section !== "priority") return false
        if (selectedFilter === "silent"   && section !== "silent")   return false
        const q = searchQuery.trim().toLowerCase()
        if (q !== "") {
            const hay = ((summary || "") + " " + (body || "") + " " + (appName || "")).toLowerCase()
            if (!hay.includes(q)) return false
        }
        return true
    }

    ListView {
        id: list
        anchors.fill: parent
        spacing: 8
        clip: true
        cacheBuffer: 1200
        model: NotificationService.history
        boundsBehavior: Flickable.StopAtBounds

        // ───── رؤوس أقسام M3 Expressive ─────
        section.property: "section"
        section.criteria: ViewSection.FullString
        section.labelPositioning: ViewSection.InlineLabels | ViewSection.CurrentLabelAtStart
        section.delegate: Rectangle {
            required property string section
            width: ListView.view ? ListView.view.width : 0
            height: 42
            color: "transparent"//Theme.m3_surfaceContainerLowest || Theme.m3_surfaceContainerLow

            readonly property var meta: ({
                live:     { t: qsTr("نشاط جارٍ"), i: "sensors",              c: Theme.m3_tertiary },
                priority: { t: qsTr("المحادثات"),  i: "forum",                c: Theme.m3_primary },
                alerting: { t: qsTr("التنبيهات"),  i: "notifications_active", c: Theme.m3_primary },
                silent:   { t: qsTr("صامتة"),      i: "notifications_paused", c: Theme.m3_secondary }
            })[section]

            RowLayout {
                anchors { fill: parent; leftMargin: 6; rightMargin: 6; topMargin: 4; bottomMargin: 4 }
                layoutDirection: Qt.RightToLeft
                spacing: 8

                Rectangle {
                    Layout.preferredHeight: 28
                    Layout.preferredWidth: secPillRow.implicitWidth + 20
                    radius: 14
                    color: Qt.alpha(meta ? meta.c : Theme.m3_primary, 0.14)
                    border.width: 1
                    border.color: Qt.alpha(meta ? meta.c : Theme.m3_primary, 0.22)

                    RowLayout {
                        id: secPillRow
                        anchors.centerIn: parent
                        layoutDirection: Qt.RightToLeft
                        spacing: 6
                        MaterialSymbol {
                            icon: meta ? meta.i : "notifications"
                            size: 15
                            filled: true
                            color: meta ? meta.c : Theme.m3_primary
                        }
                        Text {
                            text: meta ? meta.t : section
                            font.pixelSize: 11
                            font.weight: Font.ExtraBold
                            color: meta ? meta.c : Theme.m3_primary
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 1
                    color: Qt.alpha(Theme.m3_outlineVariant || Theme.m3_outline, 0.18)
                }

                // ★ تم الاستبدال بـ M3Button
                M3Button {
                    visible: section === "silent"
                    Layout.preferredHeight: 28
                    variant: "tonal"
                    icon: "clear_all"
                    iconSize: 14
                    label: qsTr("مسح الصامتة")
                    onClicked: NotificationService.clearSection("silent")
                }
            }
        }

        NotifEmptyState {
            anchors.centerIn: parent
            visible: list.count === 0
            icon: view.dndActive ? "notifications_off" : "notifications"
            filledIcon: view.dndActive
            title: view.dndActive ? qsTr("الإشعارات صامتة") : qsTr("لا توجد إشعارات")
            subtitle: view.dndActive ? qsTr("لن تظهر المنبثقات حتى إيقاف الكتم") : qsTr("أنت على اطلاع بكل شيء")
        }

        add: Transition {
            ParallelAnimation {
                NumberAnimation { property: "y";       from: -24;  duration: 320; easing.type: Easing.OutQuint }
                NumberAnimation { property: "opacity"; from: 0;    duration: 220; easing.type: Easing.OutCubic }
                NumberAnimation { property: "scale";   from: 0.90; duration: 340; easing.type: Easing.OutBack; easing.overshoot: 1.15 }
            }
        }
        remove: Transition {
            ParallelAnimation {
                NumberAnimation { property: "opacity"; to: 0;    duration: 180; easing.type: Easing.InCubic }
                NumberAnimation { property: "scale";   to: 0.88; duration: 220; easing.type: Easing.InBack }
            }
        }
        displaced: Transition {
            NumberAnimation { property: "y"; duration: 300; easing.type: Easing.OutQuint }
        }

        // ==================== مندوب الإشعار ====================
        delegate: Item {
            id: d

            property bool expanded: false
            property bool detailOpen: false
            property bool snoozeOpen: false
            property bool copied: false
            property bool otpCopied: false
            property bool groupCopied: false
            property bool dismissingMain: false

            readonly property int itemIndex: index
            readonly property int groupCount: model.count || 1
            readonly property bool isGrouped: groupCount > 1
            readonly property string rawSenderImage: (model.image || "").toString().trim()
            readonly property int urgency: model.urgency === undefined ? 1 : model.urgency
            readonly property bool isCritical: urgency === 2
            readonly property bool isPinned: !!model.pinned
            readonly property bool isLive: !!model.isLive
            readonly property int progress: model.progress === undefined ? -1 : model.progress
            readonly property string otpCode: model.otpCode || ""
            readonly property string firstLink: model.firstLink || ""
            readonly property string itemSection: model.section || "alerting"
            readonly property bool isSilentItem: itemSection === "silent"
            readonly property bool isPriority: itemSection === "priority"
            readonly property bool appMuted: NotificationService.mutedApps.includes(model.appName)
            readonly property bool isBundle: (model.groupKey || "").toString().startsWith("bundle:")
            readonly property string bundleKey: isBundle ? model.groupKey.toString().slice(7) : ""
            readonly property int notifId: model.notifId
            readonly property bool hasAppName: (model.appName || "") !== "" && model.appName !== "النظام"

            readonly property bool isFilterMatch: view.matches(model.summary, model.body, model.appName,
                                                               urgency, !!model.read, isPinned, itemSection)

            property var parsedActions: {
                try { return JSON.parse(model.actions || "[]") } catch (e) { return [] }
            }
            property var parsedGroup: {
                if (!isGrouped) return []
                try { return JSON.parse(model.groupedIds || "[]") } catch (e) { return [] }
            }
            property var allBundledItems: {
                if (!isGrouped) return []
                let arr = [{
                    summary: model.summary || "", body: model.body || "", appIcon: model.appIcon || "",
                    image: model.image || "", appName: model.appName || "", timestamp: model.timestamp,
                    isMain: true, subIndex: -1
                }]
                for (let i = 0; i < parsedGroup.length; i++) {
                    arr.push({
                        summary: parsedGroup[i].summary || "", body: parsedGroup[i].body || "",
                        appIcon: parsedGroup[i].appIcon || model.appIcon || "", image: parsedGroup[i].image || "",
                        appName: parsedGroup[i].appName || model.appName || "", timestamp: parsedGroup[i].timestamp,
                        isMain: false, subIndex: i
                    })
                }
                return arr
            }

            readonly property string groupTitle: isBundle
                ? NotificationService.bundleLabel(bundleKey)
                : (hasAppName ? model.appName : (model.summary || "مجموعة إشعارات"))

            property bool toggling: false
            property real groupH: expanded ? expandedGroup.implicitHeight : 72
            Behavior on groupH {
                enabled: d.toggling
                NumberAnimation { duration: 300; easing.type: Easing.OutQuint }
            }
            onExpandedChanged: { toggling = true; toggleTimer.restart() }
            Timer { id: toggleTimer; interval: 320; onTriggered: d.toggling = false }

            clip: toggling
            visible: isFilterMatch
            width: list.width
            implicitHeight: !isFilterMatch ? -list.spacing
                            : (isGrouped ? groupH
                                         : (isLive ? liveCard.implicitHeight : singleCard.implicitHeight))
            height: implicitHeight

            // ───── النسخ (عبر الخدمة) ─────
            function copyRaw(text, isOtp) {
                if (!text || text === "") return
                NotificationService.copyText(text)
                if (isOtp) { otpCopied = true; otpTimer.restart() }
                else { copied = true; copyTimer.restart() }
            }

            function plain(s) {
                return String(s || "").replace(/<[^>]*>/g, "").trim()
            }

            function copyGroup() {
                const parts = allBundledItems.map(function(it) {
                    const head = isBundle && it.appName ? ("[" + it.appName + "] ") : ""
                    const s = plain(it.summary || it.appName)
                    const b = plain(it.body)
                    return head + (b !== "" ? (s + "\n" + b) : s)
                })
                NotificationService.copyText(parts.join("\n\n"))
                groupCopied = true
                groupCopyTimer.restart()
            }

            function removeSelf() { NotificationService.removeFromHistory(itemIndex) }

            function triggerSwipeDismiss(targetCard, dir) {
                if (dismissingMain) return
                dismissingMain = true
                swipeDismissAnim.target = targetCard
                swipeDismissAnim.to = (dir >= 0 ? 1 : -1) * (width * 1.08)
                swipeDismissAnim.start()
            }

            NumberAnimation {
                id: swipeDismissAnim
                property: "x"
                duration: 200
                easing.type: Easing.OutCubic
                onFinished: d.removeSelf()
            }

            Timer { id: copyTimer;      interval: 2000; onTriggered: d.copied = false }
            Timer { id: otpTimer;       interval: 2000; onTriggered: d.otpCopied = false }
            Timer { id: groupCopyTimer; interval: 2000; onTriggered: d.groupCopied = false }

            NotifImageProbe {
                id: kind
                source: d.rawSenderImage !== "" ? NotificationService.resolveIcon(d.rawSenderImage) : ""
            }
            readonly property string attachment: model.attachment || ""
            readonly property string previewSource: !NotificationService.showImagePreviews ? ""
                : (attachment !== "" ? NotificationService.resolveIcon(attachment)
                   : (kind.isPicture ? NotificationService.resolveIcon(rawSenderImage) : ""))
            readonly property bool hasPreview: previewSource !== ""
            function openPreview() {
                if (previewSource.startsWith("file://") || previewSource.startsWith("http"))
                    Qt.openUrlExternally(previewSource)
            }

            // ═════════ بطاقة Live ═════════
            LiveUpdateCard {
                id: liveCard
                visible: d.isLive && !d.isGrouped && d.isFilterMatch
                width: parent.width
                title: model.summary || model.appName
                body: model.body || ""
                progress: d.progress
                iconSource: NotificationService.resolveIcon(model.appIcon)
                actions: d.parsedActions
                onActionTriggered: (id) => NotificationService.invokeAction(d.notifId, id)
                onDismissed: d.removeSelf()
                MouseArea {
                    anchors.fill: parent
                    z: -1
                    acceptedButtons: Qt.MiddleButton
                    onClicked: d.removeSelf()
                }
            }

            // ═════════ خلفية السحب للحذف (ثابتة خلف البطاقة الفردية z: 0) ═════════
            Item {
                id: singleSwipeBg
                z: 0
                visible: !d.isGrouped && !d.isLive && Math.abs(singleCard.x) > 2
                x: 0
                y: 0
                width: parent.width
                height: singleCard.height

                readonly property real gap: Math.abs(singleCard.x)
                readonly property real progress: Math.min(1.0, gap / (width * 0.33))
                readonly property bool armed: progress >= 1.0
                readonly property bool swipingRight: singleCard.x > 0

                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    x: singleSwipeBg.swipingRight ? 0 : Math.max(0, parent.width - width)
                    width: Math.min(parent.width, Math.max(0, singleSwipeBg.gap - 6))
                    height: parent.height
                    radius: Math.min(singleCard.radius, width / 2)
                    color: singleSwipeBg.armed ? Theme.m3_error : Theme.m3_errorContainer
                    clip: true

                    Behavior on color { ColorAnimation { duration: 150 } }

                    RowLayout {
                        anchors.centerIn: parent
                        layoutDirection: singleSwipeBg.swipingRight ? Qt.LeftToRight : Qt.RightToLeft
                        spacing: 6
                        visible: parent.width > 34
                        opacity: Math.min(1.0, (parent.width - 34) / 28)

                        MaterialSymbol {
                            icon: singleSwipeBg.armed ? "delete_forever" : "delete_sweep"
                            size: singleSwipeBg.armed ? 24 : 20
                            filled: singleSwipeBg.armed
                            color: singleSwipeBg.armed ? Theme.m3_onError : Theme.m3_onErrorContainer
                            scale: singleSwipeBg.armed ? 1.18 : (0.75 + 0.25 * singleSwipeBg.progress)
                            Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.OutBack; easing.overshoot: 1.6 } }
                        }

                        Text {
                            visible: singleSwipeBg.armed && parent.parent.width > 110
                            text: qsTr("حذف")
                            font.pixelSize: 12
                            font.weight: Font.ExtraBold
                            color: Theme.m3_onError
                        }
                    }
                }
            }

            // ═════════ بطاقة فردية (تبقى معتمة z: 1 فوق خلفية السحب) ═════════
            Rectangle {
                id: singleCard
                z: 1
                visible: !d.isGrouped && !d.isLive && d.isFilterMatch
                width: parent.width

                readonly property real baseH: (d.progress >= 0 ? 94 : (d.isSilentItem ? 76 : 86))
                                              - (NotificationService.compactCards ? 12 : 0)
                implicitHeight: baseH + (d.detailOpen ? singleExpanded.implicitHeight + 18 : 0)
                height: implicitHeight

                radius: swipe.active ? 20 : (d.detailOpen ? 22 : (cardMouse.pressed ? 18 : (cardMouse.containsMouse ? 22 : 28)))

                // ألوان معتمة تماماً أثناء السحب حتى لا تظهر الخلفية من فوقها
                color: d.isPinned
                       ? Qt.tint(Theme.m3_surfaceContainerHigh, Qt.alpha(Theme.m3_secondaryContainer, cardMouse.containsMouse ? 0.55 : 0.40))
                       : d.isPriority
                         ? Qt.tint(cardMouse.containsMouse ? Theme.m3_surfaceContainerHighest : Theme.m3_surfaceContainerHigh,
                                   Qt.alpha(Theme.m3_primary, 0.09))
                         : (cardMouse.containsMouse ? Theme.m3_surfaceContainerHighest : Theme.m3_surfaceContainerHigh)

                clip: true
                opacity: 1.0
                scale: cardMouse.pressed && !d.detailOpen && !swipe.active ? 0.985 : 1.0

                border.width: (d.isCritical || d.isPinned || d.detailOpen || swipe.active) ? 1.2 : 0
                border.color: d.isCritical ? Qt.alpha(Theme.m3_error, 0.65)
                              : d.isPinned ? Qt.alpha(Theme.m3_primary, 0.5)
                              : Qt.alpha(Theme.m3_outlineVariant || Theme.m3_outline, 0.35)

                Behavior on implicitHeight { NumberAnimation { duration: 300; easing.type: Easing.OutQuint } }
                Behavior on radius         { NumberAnimation { duration: 240; easing.type: Easing.OutBack } }
                Behavior on color          { ColorAnimation  { duration: 150 } }
                Behavior on scale          { NumberAnimation { duration: 160; easing.type: Easing.OutBack } }
                Behavior on x              { enabled: !swipe.active && !d.dismissingMain; NumberAnimation { duration: 320; easing.type: Easing.OutBack; easing.overshoot: 1.12 } }

                DragHandler {
                    id: swipe
                    target: singleCard
                    xAxis.enabled: true
                    yAxis.enabled: false
                    enabled: !d.isPinned && !d.detailOpen && !d.dismissingMain
                    onActiveChanged: {
                        if (!active) {
                            if (Math.abs(singleCard.x) > singleCard.width * 0.33)
                                d.triggerSwipeDismiss(singleCard, singleCard.x)
                            else
                                singleCard.x = 0
                        }
                    }
                }

                // مؤشر جانبي نابض للحرجة والمثبتة
                Rectangle {
                    visible: d.isCritical || d.isPinned
                    anchors.right: parent.right
                    anchors.verticalCenter: topRow.verticalCenter
                    width: 4.5
                    height: d.detailOpen ? 44 : 32
                    radius: 2.25
                    color: d.isCritical ? Theme.m3_error : Theme.m3_primary
                    Behavior on height { NumberAnimation { duration: 240; easing.type: Easing.OutBack } }
                }

                MouseArea {
                    id: cardMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                    cursorShape: Qt.PointingHandCursor
                    onClicked: function(mouse) {
                        if (mouse.button === Qt.MiddleButton) { d.triggerSwipeDismiss(singleCard, -1); return }
                        d.detailOpen = !d.detailOpen
                        if (!d.detailOpen) d.snoozeOpen = false
                    }
                }

                // ───── الرأس: صورة | نص | [إغلاق][توسيع] ─────
                RowLayout {
                    id: topRow
                    layoutDirection: Qt.RightToLeft
                    spacing: 12
                    anchors {
                        top: parent.top; left: parent.left; right: parent.right
                        topMargin: 14; leftMargin: 12; rightMargin: 16
                    }

                    AppAvatar {
                        Layout.preferredWidth: d.isSilentItem ? 40 : 48
                        Layout.preferredHeight: d.isSilentItem ? 40 : 48
                        Layout.alignment: Qt.AlignTop
                        size: d.isSilentItem ? 40 : 48
                        senderImage: (kind.isPicture && d.detailOpen) ? "" : d.rawSenderImage
                        appIcon: model.appIcon || ""
                        morphed: d.detailOpen || swipe.active
                        badgeBg: singleCard.color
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

                            MaterialSymbol {
                                visible: d.isPinned
                                icon: "keep"
                                size: 14
                                filled: true
                                color: Theme.m3_primary
                            }

                            Text {
                                Layout.fillWidth: true
                                Layout.maximumWidth: implicitWidth
                                text: (model.summary && model.summary !== "") ? model.summary : (model.appName || "إشعار")
                                font.pixelSize: d.isSilentItem ? 14 : 15
                                font.weight: d.isSilentItem ? Font.DemiBold : Font.Bold
                                color: d.isCritical ? Theme.m3_error : Theme.m3_onSurface
                                elide: Text.ElideLeft
                                horizontalAlignment: Text.AlignRight
                            }

                            Text {
                                text: "• " + NotificationService.timeSince(model.timestamp, view.liveTime)
                                font.pixelSize: 11
                                font.weight: Font.Medium
                                color: Qt.alpha(Theme.m3_onSurface, 0.58)
                            }

                            // شارة OTP السريعة في الرأس
                            Rectangle {
                                visible: d.otpCode !== "" && !d.detailOpen
                                Layout.preferredHeight: 22
                                Layout.preferredWidth: otpRow.implicitWidth + 14
                                radius: 11
                                color: d.otpCopied ? Theme.m3_primary : Theme.m3_tertiaryContainer
                                Behavior on color { ColorAnimation { duration: 150 } }

                                RowLayout {
                                    id: otpRow
                                    anchors.centerIn: parent
                                    spacing: 4
                                    MaterialSymbol {
                                        icon: d.otpCopied ? "check" : "key"
                                        size: 12
                                        color: d.otpCopied ? Theme.m3_onPrimary : Theme.m3_onTertiaryContainer
                                    }
                                    Text {
                                        text: d.otpCopied ? qsTr("تم") : d.otpCode
                                        font.pixelSize: 10
                                        font.weight: Font.ExtraBold
                                        color: d.otpCopied ? Theme.m3_onPrimary : Theme.m3_onTertiaryContainer
                                    }
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: d.copyRaw(d.otpCode, true)
                                }
                            }
                            Item { Layout.fillWidth: true }
                        }

                        Text {
                            Layout.fillWidth: true
                            visible: !d.detailOpen
                            text: (model.body && model.body !== "") ? model.body : (model.appName || "")
                            font.pixelSize: 13
                            color: Qt.alpha(Theme.m3_onSurface, 0.75)
                            elide: Text.ElideLeft
                            horizontalAlignment: Text.AlignRight
                            maximumLineCount: 1
                        }

                        RowLayout {
                            visible: d.progress >= 0
                            Layout.fillWidth: true
                            Layout.topMargin: 2
                            layoutDirection: Qt.RightToLeft
                            spacing: 8
                            WavyProgress {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 12
                                value: Math.max(0, d.progress) / 100
                                amplitude: 2
                                strokeWidth: 3.5
                            }
                            Text {
                                text: d.progress + "%"
                                font.pixelSize: 10
                                font.weight: Font.Bold
                                color: Theme.m3_primary
                            }
                        }
                    }

                    // أزرار الرأس: التوسيع والإغلاق
                    Row {
                        Layout.alignment: Qt.AlignTop
                        layoutDirection: Qt.RightToLeft
                        spacing: 6

                        M3Button {
                            width: 32; height: 32
                            variant: "subtle"
                            icon: "expand_more"
                            iconRotation: d.detailOpen ? 180 : 0
                            iconSize: 20
                            tooltip: d.detailOpen ? qsTr("طي") : qsTr("توسيع")
                            tooltipBelow: true
                            active: d.detailOpen
                            activeBgOverride: Theme.m3_secondaryContainer
                            activeFgOverride: Theme.m3_onSecondaryContainer
                            onClicked: {
                                d.detailOpen = !d.detailOpen
                                if (!d.detailOpen) d.snoozeOpen = false
                            }
                        }
                        M3Button {
                            width: 32; height: 32
                            variant: "subtleDanger"
                            icon: "close"
                            iconSize: 17
                            tooltip: qsTr("إغلاق")
                            tooltipBelow: true
                            onClicked: d.triggerSwipeDismiss(singleCard, -1)
                        }
                    }
                }

                // ───── التفاصيل الموسّعة ─────
                ColumnLayout {
                    id: singleExpanded
                    visible: d.detailOpen
                    spacing: 12
                    anchors {
                        top: topRow.bottom; left: parent.left; right: parent.right
                        topMargin: 12; leftMargin: 16; rightMargin: 16
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 1
                        color: Qt.alpha(Theme.m3_outlineVariant || Theme.m3_outline, 0.25)
                    }

                    NotifImagePreview {
                        visible: d.hasPreview
                        Layout.fillWidth: true
                        Layout.preferredHeight: implicitHeight
                        maxHeight: 220
                        source: d.previewSource
                        onClicked: d.openPreview()
                    }

                    Rectangle {
                        visible: (model.body || "") !== ""
                        Layout.fillWidth: true
                        Layout.preferredHeight: bodyExpandedTxt.implicitHeight + 22
                        radius: 16
                        color: Qt.alpha(Theme.m3_surfaceContainerLow, 0.65)
                        border.width: 1
                        border.color: Qt.alpha(Theme.m3_outlineVariant || Theme.m3_outline, 0.15)

                        Text {
                            id: bodyExpandedTxt
                            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 11 }
                            text: model.body || ""
                            font.pixelSize: 13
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
                                Keys.onReturnPressed: sendBtn.send()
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
                                id: sendBtn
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
                                    if (NotificationService.sendReply(d.notifId, replyInput.text)) {
                                        replyInput.text = ""
                                        d.removeSelf()
                                    }
                                }
                                onClicked: send()
                            }
                        }
                    }

                    // 1) إجراءات التطبيق + OTP + الرابط  ★ M3Button
                    GridLayout {
                        visible: d.parsedActions.length > 0 || d.otpCode !== "" || d.firstLink !== ""
                        Layout.fillWidth: true
                        columns: Math.max(1, Math.min(3, d.parsedActions.length
                                  + (d.otpCode !== "" ? 1 : 0) + (d.firstLink !== "" ? 1 : 0)))
                        columnSpacing: 8
                        rowSpacing: 8
                        layoutDirection: Qt.RightToLeft

                        Repeater {
                            model: d.parsedActions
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
                                    NotificationService.invokeAction(d.notifId, modelData.identifier)
                                    d.removeSelf()
                                }
                            }
                        }
                        M3Button {
                            visible: d.otpCode !== ""
                            Layout.fillWidth: true
                            Layout.preferredHeight: 34
                            variant: "tonal"
                            icon: d.otpCopied ? "check" : "key"
                            label: d.otpCopied ? qsTr("تم النسخ") : d.otpCode
                            active: d.otpCopied
                            onClicked: d.copyRaw(d.otpCode, true)
                        }
                        M3Button {
                            visible: d.firstLink !== ""
                            Layout.fillWidth: true
                            Layout.preferredHeight: 34
                            variant: "filled"
                            icon: "open_in_new"
                            tooltip: qsTr("فتح الرابط")
                            onClicked: Qt.openUrlExternally(d.firstLink)
                        }
                    }

                    // 2) أدوات البطاقة  ★ M3Button
                    GridLayout {
                        Layout.fillWidth: true
                        columns: 4
                        columnSpacing: 8
                        layoutDirection: Qt.RightToLeft

                        M3Button {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 34
                            variant: "tonal"
                            icon: "keep"
                            tooltip: d.isPinned ? qsTr("إلغاء التثبيت") : qsTr("تثبيت")
                            active: d.isPinned
                            onClicked: NotificationService.togglePin(d.itemIndex)
                        }
                        M3Button {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 34
                            variant: "tonal"
                            icon: "snooze"
                            tooltip: qsTr("تأجيل")
                            active: d.snoozeOpen
                            onClicked: d.snoozeOpen = !d.snoozeOpen
                        }
                        M3Button {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 34
                            variant: "tonal"
                            icon: d.copied ? "check" : "content_copy"
                            tooltip: d.copied ? qsTr("تم النسخ") : qsTr("نسخ")
                            active: d.copied
                            onClicked: d.copyRaw((model.summary || "") + ((model.body || "") !== "" ? "\n" + model.body : ""), false)
                        }
                        M3Button {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 34
                            enabled: d.hasAppName
                            variant: "tonal"
                            icon: d.appMuted ? "notifications" : "notifications_off"
                            tooltip: d.appMuted ? qsTr("إلغاء كتم التطبيق") : qsTr("كتم التطبيق")
                            active: d.appMuted
                            onClicked: {
                                if (d.appMuted) NotificationService.unmuteApp(model.appName)
                                else NotificationService.muteApp(model.appName)
                            }
                        }
                    }

                    // خيارات التأجيل  ★ M3Button
                    RowLayout {
                        visible: d.snoozeOpen
                        Layout.fillWidth: true
                        layoutDirection: Qt.RightToLeft
                        spacing: 8

                        M3Button {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 34
                            variant: "tonal"
                            label: qsTr("5 دقائق")
                            onClicked: NotificationService.snoozeNotification(d.itemIndex, 5)
                        }
                        M3Button {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 34
                            variant: "tonal"
                            label: qsTr("15 دقيقة")
                            onClicked: NotificationService.snoozeNotification(d.itemIndex, 15)
                        }
                        M3Button {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 34
                            variant: "tonal"
                            label: qsTr("ساعة")
                            onClicked: NotificationService.snoozeNotification(d.itemIndex, 60)
                        }
                    }

                    // 3) قاعدة التطبيق
                    RowLayout {
                        id: rulesRow
                        visible: d.hasAppName
                        Layout.fillWidth: true
                        layoutDirection: Qt.RightToLeft
                        spacing: 10

                        readonly property string current: NotificationService.appRules[model.appName] || ""
                        readonly property var ruleLabels: ({
                            silence: qsTr("إسكات"), bundle: qsTr("إسكات وتجميع"), highlight: qsTr("إبراز"),
                            highlightAlert: qsTr("إبراز وتنبيه"), block: qsTr("حظر")
                        })

                        ColumnLayout {
                            spacing: 1
                            Text {
                                text: qsTr("قاعدة التطبيق")
                                font.pixelSize: 11
                                font.weight: Font.Bold
                                color: Theme.m3_tertiary
                            }
                            Text {
                                text: rulesRow.current !== "" ? rulesRow.ruleLabels[rulesRow.current] : qsTr("افتراضي")
                                font.pixelSize: 11
                                color: Qt.alpha(Theme.m3_onSurface, 0.6)
                            }
                        }

                        Item { Layout.fillWidth: true }

                        Rectangle {
                            Layout.preferredHeight: 40
                            Layout.preferredWidth: ruleSeg.implicitWidth + 8
                            radius: 20
                            color: Qt.alpha(Theme.m3_onSurface, 0.07)

                            Row {
                                id: ruleSeg
                                anchors.centerIn: parent
                                layoutDirection: Qt.RightToLeft
                                spacing: 2

                                Repeater {
                                    model: [
                                        { k: "silence",        i: "volume_off" },
                                        { k: "bundle",         i: "layers" },
                                        { k: "highlight",      i: "star" },
                                        { k: "highlightAlert", i: "notifications_active" },
                                        { k: "block",          i: "block" }
                                    ]
                                    delegate: M3Button {
                                        required property var modelData
                                        readonly property bool on: rulesRow.current === modelData.k
                                        width: 38; height: 32
                                        variant: "ghost"
                                        icon: modelData.i
                                        iconSize: 17
                                        tooltip: rulesRow.ruleLabels[modelData.k]
                                        active: on
                                        filledIcon: on
                                        activeBgOverride: modelData.k === "block" ? Theme.m3_errorContainer : Theme.m3_tertiaryContainer
                                        activeFgOverride: modelData.k === "block" ? Theme.m3_onErrorContainer : Theme.m3_onTertiaryContainer
                                        onClicked: NotificationService.setRule(model.appName, on ? "" : modelData.k)
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // ═════════ مجموعة مطوية (M3 Expressive Stacked Deck Pill مع سحب خلفي) ═════════
            Item {
                id: collapsedPillContainer
                visible: d.isGrouped && !d.expanded && d.isFilterMatch
                width: parent.width
                height: 72

                // خلفية السحب للمجموعة المطوية (ثابتة خلف الكبسولة z: 0)
                Item {
                    id: pillSwipeBg
                    z: 0
                    visible: Math.abs(collapsedPill.x) > 2
                    x: 0
                    y: 0
                    width: parent.width
                    height: collapsedPill.height

                    readonly property real gap: Math.abs(collapsedPill.x)
                    readonly property real progress: Math.min(1.0, gap / (width * 0.33))
                    readonly property bool armed: progress >= 1.0
                    readonly property bool swipingRight: collapsedPill.x > 0

                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        x: pillSwipeBg.swipingRight ? 0 : Math.max(0, parent.width - width)
                        width: Math.min(parent.width, Math.max(0, pillSwipeBg.gap - 6))
                        height: parent.height
                        radius: Math.min(collapsedPill.radius, width / 2)
                        color: pillSwipeBg.armed ? Theme.m3_error : Theme.m3_errorContainer
                        clip: true

                        Behavior on color { ColorAnimation { duration: 150 } }

                        RowLayout {
                            anchors.centerIn: parent
                            layoutDirection: pillSwipeBg.swipingRight ? Qt.LeftToRight : Qt.RightToLeft
                            spacing: 6
                            visible: parent.width > 34
                            opacity: Math.min(1.0, (parent.width - 34) / 28)

                            MaterialSymbol {
                                icon: pillSwipeBg.armed ? "delete_forever" : "delete_sweep"
                                size: pillSwipeBg.armed ? 24 : 20
                                filled: pillSwipeBg.armed
                                color: pillSwipeBg.armed ? Theme.m3_onError : Theme.m3_onErrorContainer
                                scale: pillSwipeBg.armed ? 1.18 : (0.75 + 0.25 * pillSwipeBg.progress)
                                Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.OutBack; easing.overshoot: 1.6 } }
                            }

                            Text {
                                visible: pillSwipeBg.armed && parent.parent.width > 130
                                text: qsTr("مسح المجموعة")
                                font.pixelSize: 11
                                font.weight: Font.ExtraBold
                                color: Theme.m3_onError
                            }
                        }
                    }
                }

                // الطبقة الخلفية لتأثير التكديس (Stacked Deck)
                Rectangle {
                    z: 0
                    anchors.horizontalCenter: collapsedPill.horizontalCenter
                    anchors.bottom: parent.bottom
                    width: parent.width - (pillMouse.containsMouse ? 20 : 28)
                    height: 24
                    radius: 16
                    color: Theme.m3_surfaceContainerHighest
                    border.width: 1
                    border.color: Qt.alpha(Theme.m3_outlineVariant || Theme.m3_outline, 0.25)
                    visible: Math.abs(collapsedPill.x) < 4
                    Behavior on width { NumberAnimation { duration: 240; easing.type: Easing.OutBack } }
                }

                Rectangle {
                    id: collapsedPill
                    z: 1
                    width: parent.width
                    height: 65
                    radius: pillSwipe.active ? 20 : (pillMouse.pressed ? 18 : (pillMouse.containsMouse ? 22 : 30))
                    color: pillMouse.containsMouse ? Theme.m3_surfaceContainerHighest : Theme.m3_surfaceContainerHigh
                    opacity: 1.0
                    scale: pillMouse.pressed && !pillSwipe.active ? 0.985 : 1.0
                    border.width: pillMouse.containsMouse || pillSwipe.active ? 1 : 0
                    border.color: Qt.alpha(Theme.m3_outlineVariant || Theme.m3_outline, 0.35)

                    Behavior on radius { NumberAnimation { duration: 240; easing.type: Easing.OutBack } }
                    Behavior on color  { ColorAnimation  { duration: 150 } }
                    Behavior on scale  { NumberAnimation { duration: 150; easing.type: Easing.OutBack } }
                    Behavior on x      { enabled: !pillSwipe.active && !d.dismissingMain; NumberAnimation { duration: 320; easing.type: Easing.OutBack; easing.overshoot: 1.12 } }

                    DragHandler {
                        id: pillSwipe
                        target: collapsedPill
                        xAxis.enabled: true
                        yAxis.enabled: false
                        enabled: !d.dismissingMain
                        onActiveChanged: {
                            if (!active) {
                                if (Math.abs(collapsedPill.x) > collapsedPill.width * 0.33)
                                    d.triggerSwipeDismiss(collapsedPill, collapsedPill.x)
                                else
                                    collapsedPill.x = 0
                            }
                        }
                    }

                    MouseArea {
                        id: pillMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                        cursorShape: Qt.PointingHandCursor
                        onClicked: function(mouse) {
                            if (mouse.button === Qt.MiddleButton) d.triggerSwipeDismiss(collapsedPill, -1)
                            else d.expanded = true
                        }
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 14
                        anchors.rightMargin: 16
                        layoutDirection: Qt.RightToLeft
                        spacing: 12

                        Rectangle {
                            Layout.preferredWidth: 42
                            Layout.preferredHeight: 42
                            radius: d.isBundle ? (pillMouse.containsMouse ? 12 : 16) : (pillMouse.containsMouse ? 14 : 21)
                            color: d.isBundle ? Theme.m3_tertiaryContainer : Qt.alpha(Theme.m3_primary, 0.12)
                            Behavior on radius { NumberAnimation { duration: 220; easing.type: Easing.OutBack } }

                            MaterialSymbol {
                                visible: d.isBundle
                                anchors.centerIn: parent
                                icon: NotificationService.bundleIcon(d.bundleKey)
                                size: 21
                                color: Theme.m3_onTertiaryContainer
                            }
                            Image {
                                visible: !d.isBundle
                                anchors.fill: parent
                                anchors.margins: 7
                                fillMode: Image.PreserveAspectFit
                                smooth: true
                                source: NotificationService.resolveIcon(model.appIcon)
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2
                            Text {
                                Layout.fillWidth: true
                                text: d.groupTitle
                                font.pixelSize: 14
                                font.weight: Font.Bold
                                color: Theme.m3_onSurface
                                horizontalAlignment: Text.AlignRight
                                elide: Text.ElideLeft
                            }
                            Text {
                                Layout.fillWidth: true
                                text: NotificationService.groupSummary(model)
                                font.pixelSize: 11
                                color: Qt.alpha(Theme.m3_onSurface, 0.68)
                                horizontalAlignment: Text.AlignRight
                                elide: Text.ElideLeft
                                maximumLineCount: 1
                            }
                        }

                        Rectangle {
                            Layout.preferredHeight: 30
                            Layout.preferredWidth: pillBadge.implicitWidth + 20
                            radius: pillMouse.containsMouse ? 10 : 15
                            color: Theme.m3_primaryContainer
                            Behavior on radius { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }

                            RowLayout {
                                id: pillBadge
                                anchors.centerIn: parent
                                spacing: 4
                                Text {
                                    text: d.groupCount
                                    font.pixelSize: 12
                                    font.weight: Font.ExtraBold
                                    color: Theme.m3_onPrimaryContainer
                                }
                                MaterialSymbol {
                                    icon: "expand_more"
                                    size: 16
                                    color: Theme.m3_onPrimaryContainer
                                }
                            }
                        }
                    }
                }
            }

            // ═════════ مجموعة موسعة (M3 Connected Cards مع سحب خلفي للبطاقات الفرعية) ═════════
            Column {
                id: expandedGroup
                visible: d.isGrouped && d.expanded && d.isFilterMatch
                width: parent.width
                spacing: 3

                // رأس المجموعة الموسعة
                Rectangle {
                    width: parent.width
                    height: 50
                    topLeftRadius: 28
                    topRightRadius: 28
                    bottomLeftRadius: 8
                    bottomRightRadius: 8
                    color: headerMouse.containsMouse ? Theme.m3_surfaceContainerHighest : Theme.m3_surfaceContainerHigh
                    border.width: 1
                    border.color: Qt.alpha(Theme.m3_outlineVariant || Theme.m3_outline, 0.22)

                    MouseArea {
                        id: headerMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: d.expanded = false
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 14
                        anchors.rightMargin: 16
                        layoutDirection: Qt.RightToLeft
                        spacing: 10

                        Rectangle {
                            Layout.preferredWidth: 28
                            Layout.preferredHeight: 28
                            radius: 10
                            color: d.isBundle ? Theme.m3_tertiaryContainer : Qt.alpha(Theme.m3_primary, 0.14)

                            MaterialSymbol {
                                visible: d.isBundle
                                anchors.centerIn: parent
                                icon: NotificationService.bundleIcon(d.bundleKey)
                                size: 17
                                color: Theme.m3_onTertiaryContainer
                            }
                            Image {
                                visible: !d.isBundle
                                anchors.fill: parent
                                anchors.margins: 4
                                fillMode: Image.PreserveAspectFit
                                smooth: true
                                source: NotificationService.resolveIcon(model.appIcon)
                            }
                        }

                        Text {
                            Layout.fillWidth: true
                            text: d.groupTitle
                            font.pixelSize: 13
                            font.weight: Font.ExtraBold
                            color: Theme.m3_onSurface
                            horizontalAlignment: Text.AlignRight
                            elide: Text.ElideLeft
                        }

                        M3Button {
                            visible: !d.isBundle && d.hasAppName
                            Layout.preferredWidth: 28
                            Layout.preferredHeight: 28
                            variant: "subtle"
                            icon: d.appMuted ? "notifications" : "notifications_off"
                            iconSize: 15
                            tooltip: d.appMuted ? qsTr("إلغاء كتم التطبيق") : qsTr("كتم التطبيق")
                            tooltipBelow: true
                            onClicked: {
                                if (d.appMuted) NotificationService.unmuteApp(model.appName)
                                else NotificationService.muteApp(model.appName)
                            }
                        }

                        M3Button {
                            Layout.preferredWidth: 28
                            Layout.preferredHeight: 28
                            variant: "subtle"
                            icon: d.groupCopied ? "check" : "content_copy"
                            iconSize: 15
                            tooltip: d.groupCopied ? qsTr("تم النسخ") : qsTr("نسخ كل الإشعارات")
                            tooltipBelow: true
                            active: d.groupCopied
                            onClicked: d.copyGroup()
                        }

                        M3Button {
                            Layout.preferredWidth: 28
                            Layout.preferredHeight: 28
                            variant: "subtleDanger"
                            icon: "delete_sweep"
                            iconSize: 16
                            tooltip: qsTr("حذف المجموعة كاملة")
                            tooltipBelow: true
                            onClicked: d.removeSelf()
                        }

                        Rectangle {
                            Layout.preferredHeight: 26
                            Layout.preferredWidth: collapseBadge.implicitWidth + 16
                            radius: 13
                            color: Theme.m3_secondaryContainer
                            RowLayout {
                                id: collapseBadge
                                anchors.centerIn: parent
                                spacing: 3
                                Text {
                                    text: d.groupCount
                                    font.pixelSize: 11
                                    font.weight: Font.ExtraBold
                                    color: Theme.m3_onSecondaryContainer
                                }
                                MaterialSymbol {
                                    icon: "expand_less"
                                    size: 16
                                    color: Theme.m3_onSecondaryContainer
                                }
                            }
                        }
                    }
                }

                // ───── البطاقات الفرعية القابلة للسحب للحذف ─────
                Repeater {
                    model: d.allBundledItems

                    delegate: Item {
                        id: subWrapper
                        required property var modelData
                        required property int index

                        property bool subOpen: false
                        property bool subCopied: false
                        property bool subDismissing: false

                        readonly property bool isLast: index === d.allBundledItems.length - 1
                        readonly property string subImg: (modelData.image || "").toString().trim()

                        width: expandedGroup.width
                        height: subOpen ? 78 + subBodyContainer.implicitHeight + 16 : 78

                        Behavior on height { NumberAnimation { duration: 260; easing.type: Easing.OutQuint } }
                        NumberAnimation on opacity { from: 0; to: 1; duration: 200 }

                        Timer { id: subCopyTimer; interval: 2000; onTriggered: subWrapper.subCopied = false }

                        function removeThis() {
                            if (modelData.isMain) NotificationService.promoteSubItemOrRemoveMain(d.itemIndex)
                            else NotificationService.removeSubItemFromGroup(d.itemIndex, modelData.subIndex)
                        }

                        function triggerSubSwipeDismiss(dir) {
                            if (subDismissing) return
                            subDismissing = true
                            subDismissAnim.to = (dir >= 0 ? 1 : -1) * (width * 1.05)
                            subDismissAnim.start()
                        }

                        NumberAnimation {
                            id: subDismissAnim
                            target: subCard
                            property: "x"
                            duration: 180
                            easing.type: Easing.OutCubic
                            onFinished: subWrapper.removeThis()
                        }

                        // ─── خلفية السحب للحذف ثابتة خلف البطاقة الفرعية (z: 0) ───
                        Item {
                            id: subSwipeBg
                            z: 0
                            visible: Math.abs(subCard.x) > 2
                            x: 0
                            y: 0
                            width: parent.width
                            height: subCard.height

                            readonly property real gap: Math.abs(subCard.x)
                            readonly property real progress: Math.min(1.0, gap / (width * 0.32))
                            readonly property bool armed: progress >= 1.0
                            readonly property bool swipingRight: subCard.x > 0

                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                x: subSwipeBg.swipingRight ? 0 : Math.max(0, parent.width - width)
                                width: Math.min(parent.width, Math.max(0, subSwipeBg.gap - 6))
                                height: parent.height
                                topLeftRadius: subCard.topLeftRadius
                                topRightRadius: subCard.topRightRadius
                                bottomLeftRadius: subCard.bottomLeftRadius
                                bottomRightRadius: subCard.bottomRightRadius
                                color: subSwipeBg.armed ? Theme.m3_error : Theme.m3_errorContainer
                                clip: true

                                Behavior on color { ColorAnimation { duration: 140 } }

                                RowLayout {
                                    anchors.centerIn: parent
                                    layoutDirection: subSwipeBg.swipingRight ? Qt.LeftToRight : Qt.RightToLeft
                                    spacing: 5
                                    visible: parent.width > 32
                                    opacity: Math.min(1.0, (parent.width - 32) / 26)

                                    MaterialSymbol {
                                        icon: subSwipeBg.armed ? "delete_forever" : "delete"
                                        size: subSwipeBg.armed ? 21 : 18
                                        filled: subSwipeBg.armed
                                        color: subSwipeBg.armed ? Theme.m3_onError : Theme.m3_onErrorContainer
                                        scale: subSwipeBg.armed ? 1.15 : (0.75 + 0.25 * subSwipeBg.progress)
                                        Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutBack; easing.overshoot: 1.5 } }
                                    }

                                    Text {
                                        visible: subSwipeBg.armed && parent.parent.width > 100
                                        text: qsTr("حذف")
                                        font.pixelSize: 11
                                        font.weight: Font.ExtraBold
                                        color: Theme.m3_onError
                                    }
                                }
                            }
                        }

                        // ─── جسم البطاقة الفرعية التفاعلي (معتم z: 1 فوق الخلفية) ───
                        Rectangle {
                            id: subCard
                            z: 1
                            width: parent.width
                            height: parent.height

                            topLeftRadius: subSwipe.active ? 16 : 8
                            topRightRadius: subSwipe.active ? 16 : 8
                            bottomLeftRadius: subSwipe.active ? 16 : (subWrapper.isLast ? 28 : 8)
                            bottomRightRadius: subSwipe.active ? 16 : (subWrapper.isLast ? 28 : 8)

                            color: subMouse.containsMouse ? Theme.m3_surfaceContainerHighest : Theme.m3_surfaceContainerHigh
                            opacity: 1.0
                            scale: subMouse.pressed && !subSwipe.active ? 0.988 : 1.0
                            clip: true

                            border.width: subSwipe.active || subWrapper.subOpen ? 1 : 0
                            border.color: Qt.alpha(Theme.m3_outlineVariant || Theme.m3_outline, 0.35)

                            Behavior on topLeftRadius     { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                            Behavior on topRightRadius    { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                            Behavior on bottomLeftRadius  { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                            Behavior on bottomRightRadius { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                            Behavior on color             { ColorAnimation  { duration: 140 } }
                            Behavior on scale             { NumberAnimation { duration: 150; easing.type: Easing.OutBack } }
                            Behavior on x                 { enabled: !subSwipe.active && !subWrapper.subDismissing; NumberAnimation { duration: 300; easing.type: Easing.OutBack; easing.overshoot: 1.12 } }

                            DragHandler {
                                id: subSwipe
                                target: subCard
                                xAxis.enabled: true
                                yAxis.enabled: false
                                enabled: !subWrapper.subDismissing
                                onActiveChanged: {
                                    if (!active) {
                                        if (Math.abs(subCard.x) > subCard.width * 0.32)
                                            subWrapper.triggerSubSwipeDismiss(subCard.x)
                                        else
                                            subCard.x = 0
                                    }
                                }
                            }

                            MouseArea {
                                id: subMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                                cursorShape: Qt.PointingHandCursor
                                onClicked: function(mouse) {
                                    if (mouse.button === Qt.MiddleButton) subWrapper.triggerSubSwipeDismiss(-1)
                                    else subWrapper.subOpen = !subWrapper.subOpen
                                }
                            }

                            RowLayout {
                                id: subHeader
                                layoutDirection: Qt.RightToLeft
                                spacing: 12
                                anchors {
                                    top: parent.top; left: parent.left; right: parent.right
                                    topMargin: 15; leftMargin: 12; rightMargin: 16
                                }

                                AppAvatar {
                                    Layout.preferredWidth: 44
                                    Layout.preferredHeight: 44
                                    Layout.alignment: Qt.AlignTop
                                    size: 44
                                    senderImage: subWrapper.subImg
                                    appIcon: modelData.appIcon
                                    morphed: subWrapper.subOpen || subSwipe.active
                                    badgeBg: subCard.color
                                    resolve: NotificationService.resolveIcon
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    Layout.alignment: Qt.AlignVCenter
                                    spacing: 3

                                    RowLayout {
                                        Layout.fillWidth: true
                                        layoutDirection: Qt.RightToLeft
                                        spacing: 5
                                        Text {
                                            Layout.fillWidth: true
                                            Layout.maximumWidth: implicitWidth
                                            text: modelData.summary || modelData.appName || "إشعار"
                                            font.pixelSize: 14
                                            font.weight: Font.Bold
                                            color: Theme.m3_onSurface
                                            elide: Text.ElideLeft
                                            horizontalAlignment: Text.AlignRight
                                        }
                                        Text {
                                            visible: modelData.timestamp !== undefined
                                            text: "• " + NotificationService.timeSince(modelData.timestamp, view.liveTime)
                                            font.pixelSize: 11
                                            color: Qt.alpha(Theme.m3_onSurface, 0.58)
                                        }
                                        Item { Layout.fillWidth: true }
                                    }
                                    Text {
                                        Layout.fillWidth: true
                                        visible: !subWrapper.subOpen
                                        text: modelData.body || ""
                                        font.pixelSize: 12
                                        color: Qt.alpha(Theme.m3_onSurface, 0.72)
                                        elide: Text.ElideLeft
                                        horizontalAlignment: Text.AlignRight
                                        maximumLineCount: 1
                                    }
                                    Text {
                                        Layout.fillWidth: true
                                        visible: d.isBundle && !subWrapper.subOpen
                                        text: modelData.appName
                                        font.pixelSize: 10
                                        font.weight: Font.Bold
                                        color: Theme.m3_tertiary
                                        horizontalAlignment: Text.AlignRight
                                    }
                                }

                                Row {
                                    Layout.alignment: Qt.AlignTop
                                    layoutDirection: Qt.RightToLeft
                                    spacing: 4

                                    M3Button {
                                        width: 28; height: 28
                                        variant: "subtle"
                                        icon: subWrapper.subCopied ? "check" : "content_copy"
                                        iconSize: 15
                                        tooltip: subWrapper.subCopied ? qsTr("تم النسخ") : qsTr("نسخ")
                                        tooltipBelow: true
                                        active: subWrapper.subCopied
                                        onClicked: {
                                            const s = d.plain(modelData.summary || modelData.appName)
                                            const b = d.plain(modelData.body)
                                            NotificationService.copyText(b !== "" ? (s + "\n" + b) : s)
                                            subWrapper.subCopied = true
                                            subCopyTimer.restart()
                                        }
                                    }
                                    M3Button {
                                        width: 28; height: 28
                                        variant: "subtle"
                                        icon: "expand_more"
                                        iconRotation: subWrapper.subOpen ? 180 : 0
                                        iconSize: 17
                                        tooltip: subWrapper.subOpen ? qsTr("طي") : qsTr("توسيع")
                                        tooltipBelow: true
                                        active: subWrapper.subOpen
                                        activeBgOverride: Theme.m3_secondaryContainer
                                        activeFgOverride: Theme.m3_onSecondaryContainer
                                        onClicked: subWrapper.subOpen = !subWrapper.subOpen
                                    }
                                    M3Button {
                                        width: 28; height: 28
                                        variant: "subtleDanger"
                                        icon: "close"
                                        iconSize: 15
                                        tooltip: qsTr("حذف هذا الإشعار")
                                        tooltipBelow: true
                                        onClicked: subWrapper.triggerSubSwipeDismiss(-1)
                                    }
                                }
                            }

                            Rectangle {
                                id: subBodyContainer
                                visible: subWrapper.subOpen
                                anchors {
                                    top: subHeader.bottom; left: parent.left; right: parent.right
                                    topMargin: 10; leftMargin: 14; rightMargin: 14
                                }
                                implicitHeight: subBody.implicitHeight + 18
                                radius: 12
                                color: Qt.alpha(Theme.m3_surfaceContainerLow, 0.6)

                                Text {
                                    id: subBody
                                    anchors { left: parent.left; right: parent.right; top: parent.top; margins: 9 }
                                    text: modelData.body || ""
                                    font.pixelSize: 12
                                    lineHeight: 1.4
                                    horizontalAlignment: Text.AlignRight
                                    color: Qt.alpha(Theme.m3_onSurface, 0.9)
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