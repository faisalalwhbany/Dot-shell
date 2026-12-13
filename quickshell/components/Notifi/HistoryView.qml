// HistoryView.qml
import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.themes 1.0
import qs.services
import qs.modules

Item {
    id: view

    property string searchQuery: ""
    property string selectedFilter: "all"        // all | critical | unread
    property double liveTime: Date.now()

    readonly property var hist: NotificationService.historyLog
    readonly property int listCount: hist.count
    readonly property bool filtering: searchQuery.trim() !== "" || selectedFilter !== "all"

    opacity: 0
    NumberAnimation on opacity { from: 0; to: 1; duration: 260; easing.type: Easing.OutQuint }

    Timer {
        interval: 1800
        running: true
        onTriggered: NotificationService.markAllRead()
    }

    function matches(summary, body, appName, urgency, wasUnread) {
        if (selectedFilter === "critical" && urgency !== 2) return false
        if (selectedFilter === "unread" && !wasUnread) return false
        const q = searchQuery.trim().toLowerCase()
        if (q !== "") {
            const hay = ((summary || "") + " " + (body || "") + " " + (appName || "")).toLowerCase()
            if (!hay.includes(q)) return false
        }
        return true
    }

    function dayKey(ts) {
        if (!ts) return "0"
        const d = new Date(ts)
        return d.getFullYear() + "-" + d.getMonth() + "-" + d.getDate()
    }

    function dayLabel(ts) {
        const now = new Date()
        const d = new Date(ts)
        const startToday = new Date(now.getFullYear(), now.getMonth(), now.getDate()).getTime()
        const startD = new Date(d.getFullYear(), d.getMonth(), d.getDate()).getTime()
        const diff = Math.round((startToday - startD) / 86400000)
        if (diff <= 0) return qsTr("اليوم")
        if (diff === 1) return qsTr("أمس")
        return Qt.formatDate(d, "d MMMM yyyy")
    }

    function clockTime(ts) {
        return ts ? Qt.formatTime(new Date(ts), "hh:mm") : ""
    }

    ListView {
        id: list
        anchors.fill: parent
        spacing: 3
        clip: true
        cacheBuffer: 1000
        model: view.hist
        boundsBehavior: Flickable.StopAtBounds

        NotifEmptyState {
            anchors.centerIn: parent
            visible: list.count === 0
            icon: "history"
            squared: true
            title: qsTr("لا توجد إشعارات في السجل")
            subtitle: qsTr("ستظهر هنا الإشعارات السابقة")
        }

        add: Transition {
            ParallelAnimation {
                NumberAnimation { property: "opacity"; from: 0; duration: 220 }
                NumberAnimation { property: "scale"; from: 0.92; duration: 280; easing.type: Easing.OutBack }
            }
        }
        remove: Transition {
            ParallelAnimation {
                NumberAnimation { property: "opacity"; to: 0; duration: 180; easing.type: Easing.InCubic }
                NumberAnimation { property: "scale"; to: 0.90; duration: 220; easing.type: Easing.InBack }
            }
        }
        displaced: Transition {
            NumberAnimation { property: "y"; duration: 280; easing.type: Easing.OutQuint }
        }

        delegate: Item {
            id: d

            property bool open: false
            property bool copied: false
            property bool otpCopied: false
            property bool wasUnread: false
            property bool dismissing: false
            Component.onCompleted: wasUnread = (model.read === false)

            readonly property int itemIndex: index
            readonly property int urgency: model.urgency === undefined ? 1 : model.urgency
            readonly property bool isCritical: urgency === 2
            readonly property string otpCode: model.otpCode || ""
            readonly property string firstLink: model.firstLink || ""
            readonly property string rawImage: (model.image || "").toString().trim()
            readonly property bool appMuted: NotificationService.mutedApps.includes(model.appName)

            readonly property bool match: view.matches(model.summary, model.body, model.appName, urgency, wasUnread)

            NotifImageProbe {
                id: kind
                source: d.rawImage !== "" ? NotificationService.resolveIcon(d.rawImage) : ""
            }
            readonly property string attachment: model.attachment || ""
            readonly property string previewSource: !NotificationService.showImagePreviews ? ""
                : (attachment !== "" ? NotificationService.resolveIcon(attachment)
                   : (kind.isPicture ? NotificationService.resolveIcon(d.rawImage) : ""))
            readonly property bool hasPreview: previewSource !== ""
            function openPreview() {
                if (previewSource.startsWith("file://") || previewSource.startsWith("http"))
                    Qt.openUrlExternally(previewSource)
            }

            readonly property double prevTs: {
                return index > 0 ? view.hist.get(index - 1).timestamp : -1
            }
            readonly property double nextTs: {
                return index < view.listCount - 1 ? view.hist.get(index + 1).timestamp : -1
            }
            readonly property bool firstInDay: view.filtering || index === 0 || view.dayKey(prevTs) !== view.dayKey(model.timestamp)
            readonly property bool lastInDay: view.filtering || nextTs < 0 || view.dayKey(nextTs) !== view.dayKey(model.timestamp)
            readonly property bool showHeader: !view.filtering && firstInDay

            // عامل الإظهار/الإخفاء عند الفلترة (مستقل عن توسعة البطاقة)
            property real vis: match ? 1.0 : 0.0
            Behavior on vis { NumberAnimation { duration: 260; easing.type: Easing.OutQuint } }

            visible: match
            width: list.width
            // يتبع card.height مباشرة بدون Behavior ثانية، فتتحرك البطاقات السفلية مع التوسعة في نفس اللحظة
            implicitHeight: vis * (headerItem.height + card.height + list.spacing) - list.spacing
            height: implicitHeight

            function copyRaw(text, isOtp) {
                if (!text || text === "") return
                NotificationService.copyText(text)
                if (isOtp) { otpCopied = true; otpTimer.restart() }
                else { copied = true; copyTimer.restart() }
            }

            function triggerSwipeDismiss(dir) {
                if (dismissing) return
                dismissing = true
                histDismissAnim.to = (dir >= 0 ? 1 : -1) * (width * 1.05)
                histDismissAnim.start()
            }

            NumberAnimation {
                id: histDismissAnim
                target: card
                property: "x"
                duration: 190
                easing.type: Easing.OutCubic
                onFinished: NotificationService.removeFromHistoryLog(d.itemIndex)
            }

            Timer { id: copyTimer; interval: 2000; onTriggered: d.copied = false }
            Timer { id: otpTimer;  interval: 2000; onTriggered: d.otpCopied = false }

            // ───── عنوان اليوم (M3 Expressive Pill Header) ─────
            Item {
                id: headerItem
                width: parent.width
                height: d.showHeader ? 44 : 0
                visible: d.showHeader
                RowLayout {
                    anchors { fill: parent; leftMargin: 6; rightMargin: 6; topMargin: index === 0 ? 2 : 10 }
                    layoutDirection: Qt.RightToLeft
                    spacing: 10

                    Rectangle {
                        Layout.preferredHeight: 26
                        Layout.preferredWidth: dayPillRow.implicitWidth + 18
                        radius: 13
                        color: Qt.alpha(Theme.m3_primary, 0.14)
                        border.width: 1
                        border.color: Qt.alpha(Theme.m3_primary, 0.22)

                        RowLayout {
                            id: dayPillRow
                            anchors.centerIn: parent
                            layoutDirection: Qt.RightToLeft
                            spacing: 5
                            MaterialSymbol {
                                icon: "calendar_today"
                                size: 13
                                color: Theme.m3_primary
                            }
                            Text {
                                text: view.dayLabel(model.timestamp)
                                font.pixelSize: 11
                                font.weight: Font.ExtraBold
                                color: Theme.m3_primary
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 1
                        color: Qt.alpha(Theme.m3_outlineVariant || Theme.m3_outline, 0.22)
                    }
                }
            }

            // ───── خلفية السحب للحذف ثابتة خلف بطاقة السجل (z: 0) ─────
            Item {
                id: histSwipeBg
                z: 0
                visible: Math.abs(card.x) > 2
                x: 0
                y: headerItem.height
                width: parent.width
                height: card.height

                readonly property real gap: Math.abs(card.x)
                readonly property real progress: Math.min(1.0, gap / (width * 0.33))
                readonly property bool armed: progress >= 1.0
                readonly property bool swipingRight: card.x > 0

                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    x: histSwipeBg.swipingRight ? 0 : Math.max(0, parent.width - width)
                    width: Math.min(parent.width, Math.max(0, histSwipeBg.gap - 6))
                    height: parent.height
                    topLeftRadius: card.topLeftRadius
                    topRightRadius: card.topRightRadius
                    bottomLeftRadius: card.bottomLeftRadius
                    bottomRightRadius: card.bottomRightRadius
                    color: histSwipeBg.armed ? Theme.m3_error : Theme.m3_errorContainer
                    clip: true

                    Behavior on color { ColorAnimation { duration: 140 } }

                    RowLayout {
                        anchors.centerIn: parent
                        layoutDirection: histSwipeBg.swipingRight ? Qt.LeftToRight : Qt.RightToLeft
                        spacing: 5
                        visible: parent.width > 32
                        opacity: Math.min(1.0, (parent.width - 32) / 26)

                        MaterialSymbol {
                            icon: histSwipeBg.armed ? "delete_forever" : "delete_sweep"
                            size: histSwipeBg.armed ? 22 : 18
                            filled: histSwipeBg.armed
                            color: histSwipeBg.armed ? Theme.m3_onError : Theme.m3_onErrorContainer
                            scale: histSwipeBg.armed ? 1.15 : (0.75 + 0.25 * histSwipeBg.progress)
                            Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutBack; easing.overshoot: 1.5 } }
                        }

                        Text {
                            visible: histSwipeBg.armed && parent.parent.width > 110
                            text: qsTr("حذف")
                            font.pixelSize: 11
                            font.weight: Font.ExtraBold
                            color: Theme.m3_onError
                        }
                    }
                }
            }

            // ───── بطاقة السجل المتصلة (معتمة z: 1 فوق خلفية السحب) ─────
            Rectangle {
                id: card
                z: 1
                anchors.top: headerItem.bottom
                width: parent.width
                height: 72 + (d.open ? expanded.implicitHeight + 18 : 0)
                clip: true

                topLeftRadius: histSwipe.active ? 16 : (d.firstInDay ? 26 : 7)
                topRightRadius: histSwipe.active ? 16 : (d.firstInDay ? 26 : 7)
                bottomLeftRadius: histSwipe.active ? 16 : (d.lastInDay ? 26 : 7)
                bottomRightRadius: histSwipe.active ? 16 : (d.lastInDay ? 26 : 7)

                color: cardMouse.containsMouse ? Theme.m3_surfaceContainerHighest : Theme.m3_surfaceContainerHigh
                opacity: 1.0
                scale: cardMouse.pressed && !d.open && !histSwipe.active ? 0.986 : 1.0

                border.width: (d.isCritical || histSwipe.active || d.open) ? 1 : 0
                border.color: d.isCritical
                              ? Qt.alpha(Theme.m3_error, 0.55)
                              : Qt.alpha(Theme.m3_outlineVariant || Theme.m3_outline, 0.35)

                Behavior on height            { NumberAnimation { duration: 300; easing.type: Easing.OutQuint } }
                Behavior on topLeftRadius     { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                Behavior on topRightRadius    { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                Behavior on bottomLeftRadius  { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                Behavior on bottomRightRadius { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                Behavior on color             { ColorAnimation  { duration: 140 } }
                Behavior on scale             { NumberAnimation { duration: 150; easing.type: Easing.OutBack } }
                Behavior on x                 { enabled: !histSwipe.active && !d.dismissing; NumberAnimation { duration: 300; easing.type: Easing.OutBack; easing.overshoot: 1.12 } }

                DragHandler {
                    id: histSwipe
                    target: card
                    xAxis.enabled: true
                    yAxis.enabled: false
                    enabled: !d.open && !d.dismissing
                    onActiveChanged: {
                        if (!active) {
                            if (Math.abs(card.x) > card.width * 0.33)
                                d.triggerSwipeDismiss(card.x)
                            else
                                card.x = 0
                        }
                    }
                }

                MouseArea {
                    id: cardMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                    cursorShape: Qt.PointingHandCursor
                    onClicked: function(mouse) {
                        if (mouse.button === Qt.MiddleButton) d.triggerSwipeDismiss(-1)
                        else d.open = !d.open
                    }
                }

                RowLayout {
                    id: row
                    layoutDirection: Qt.RightToLeft
                    spacing: 12
                    anchors {
                        top: parent.top; left: parent.left; right: parent.right
                        topMargin: 14; leftMargin: 14; rightMargin: 16
                    }

                    AppAvatar {
                        Layout.preferredWidth: 42
                        Layout.preferredHeight: 42
                        Layout.alignment: Qt.AlignTop
                        size: 42
                        senderImage: (kind.isPicture && d.open) ? "" : d.rawImage
                        appIcon: model.appIcon || ""
                        morphed: d.open || histSwipe.active
                        badgeBg: card.color
                        resolve: NotificationService.resolveIcon
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter
                        spacing: 2

                        RowLayout {
                            Layout.fillWidth: true
                            layoutDirection: Qt.RightToLeft
                            spacing: 6

                            Text {
                                text: (model.summary && model.summary !== "") ? model.summary : (model.appName || "إشعار")
                                font.pixelSize: 14
                                font.weight: d.wasUnread ? Font.Bold : Font.DemiBold
                                color: d.isCritical ? Theme.m3_error : Theme.m3_onSurface
                                elide: Text.ElideLeft
                                horizontalAlignment: Text.AlignRight
                                Layout.maximumWidth: 195
                            }

                            Rectangle {
                                visible: d.wasUnread
                                Layout.preferredHeight: 18
                                Layout.preferredWidth: newTxt.implicitWidth + 12
                                radius: 9
                                color: Theme.m3_primaryContainer
                                Text {
                                    id: newTxt
                                    anchors.centerIn: parent
                                    text: qsTr("جديد")
                                    font.pixelSize: 9
                                    font.weight: Font.ExtraBold
                                    color: Theme.m3_onPrimaryContainer
                                }
                            }

                            Rectangle {
                                visible: d.otpCode !== "" && !d.open
                                Layout.preferredHeight: 18
                                Layout.preferredWidth: otpRow.implicitWidth + 10
                                radius: 9
                                color: d.otpCopied ? Theme.m3_primary : Theme.m3_tertiaryContainer
                                RowLayout {
                                    id: otpRow
                                    anchors.centerIn: parent
                                    spacing: 3
                                    MaterialSymbol {
                                        icon: d.otpCopied ? "check" : "key"
                                        size: 10
                                        color: d.otpCopied ? Theme.m3_onPrimary : Theme.m3_onTertiaryContainer
                                    }
                                    Text {
                                        text: d.otpCopied ? qsTr("تم") : d.otpCode
                                        font.pixelSize: 9
                                        font.weight: Font.Bold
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
                            visible: !d.open
                            text: (model.body && model.body !== "") ? model.body : ""
                            font.pixelSize: 12
                            color: Qt.alpha(Theme.m3_onSurface, 0.72)
                            elide: Text.ElideLeft
                            horizontalAlignment: Text.AlignRight
                            maximumLineCount: 1
                        }

                        Text {
                            Layout.fillWidth: true
                            text: (model.appName || "") + (model.appName ? "  ·  " : "") + view.clockTime(model.timestamp)
                            font.pixelSize: 10
                            font.weight: Font.Medium
                            color: Qt.alpha(Theme.m3_onSurface, 0.52)
                            horizontalAlignment: Text.AlignRight
                        }
                    }

                    // أزرار الرأس: التوسيع والإغلاق
                    Row {
                        Layout.alignment: Qt.AlignTop
                        layoutDirection: Qt.RightToLeft
                        spacing: 6

                        M3Button {
                            width: 30; height: 30
                            variant: "subtle"
                            icon: "expand_more"
                            iconRotation: d.open ? 180 : 0
                            iconSize: 18
                            tooltip: d.open ? qsTr("طي") : qsTr("توسيع")
                            tooltipBelow: true
                            active: d.open
                            activeBgOverride: Theme.m3_secondaryContainer
                            activeFgOverride: Theme.m3_onSecondaryContainer
                            onClicked: d.open = !d.open
                        }
                        M3Button {
                            width: 30; height: 30
                            variant: "subtleDanger"
                            icon: "close"
                            iconSize: 16
                            tooltip: qsTr("حذف")
                            tooltipBelow: true
                            onClicked: d.triggerSwipeDismiss(-1)
                        }
                    }
                }

                ColumnLayout {
                    id: expanded
                    visible: d.open || opacity > 0
                    opacity: d.open ? 1.0 : 0.0
                    Behavior on opacity {
                        NumberAnimation { duration: d.open ? 260 : 120; easing.type: Easing.OutCubic }
                    }
                    spacing: 10
                    anchors {
                        top: row.bottom; left: parent.left; right: parent.right
                        topMargin: 10; leftMargin: 16; rightMargin: 16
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
                        Layout.preferredHeight: histBodyTxt.implicitHeight + 20
                        radius: 14
                        color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.55)

                        Text {
                            id: histBodyTxt
                            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 10 }
                            text: model.body || ""
                            font.pixelSize: 13
                            lineHeight: 1.45
                            horizontalAlignment: Text.AlignRight
                            color: Qt.alpha(Theme.m3_onSurface, 0.9)
                            wrapMode: Text.WrapAtWordBoundaryOrAnywhere
                            textFormat: Text.StyledText
                            onLinkActivated: (link) => Qt.openUrlExternally(link)
                        }
                    }

                    // أزرار الإجراءات
                    GridLayout {
                        Layout.fillWidth: true
                        columns: 3
                        columnSpacing: 8
                        rowSpacing: 8
                        layoutDirection: Qt.RightToLeft

                        M3Button {
                            visible: d.otpCode !== ""
                            Layout.fillWidth: true
                            Layout.preferredHeight: 34
                            variant: "tonal"
                            icon: d.otpCopied ? "check" : "key"
                            label: d.otpCopied ? qsTr("تم النسخ") : d.otpCode
                            active: d.otpCopied
                            activeBgOverride: Theme.m3_tertiaryContainer
                            activeFgOverride: Theme.m3_onTertiaryContainer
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
                            visible: (model.appName || "") !== "" && model.appName !== "النظام"
                            Layout.fillWidth: true
                            Layout.preferredHeight: 34
                            variant: "tonal"
                            icon: d.appMuted ? "notifications" : "notifications_off"
                            tooltip: d.appMuted ? qsTr("إلغاء الكتم") : qsTr("كتم التطبيق")
                            active: d.appMuted
                            onClicked: {
                                if (d.appMuted) NotificationService.unmuteApp(model.appName)
                                else NotificationService.muteApp(model.appName)
                            }
                        }
                    }
                }
            }
        }
    }
}