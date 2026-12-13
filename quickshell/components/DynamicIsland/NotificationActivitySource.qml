// NotificationActivitySource.qml
import QtQuick
import Quickshell
import qs.services

Item {
    id: source

    visible: false
    width: 0
    height: 0

    required property var registry
    readonly property string activityId: "notifications.stack"

    property bool historyMode: false
    property var _knownPopupIds: ({})
    property var items: []

    signal received(var entry)
    signal updated(var entry)

    function _syncHistoryMode(enabled) {
        source.historyMode = !!enabled
        source.publish()
    }

    function _buildItemsArray() {
        const arr = []
        const m = NotificationService.history
        if (!m) return arr
        for (let i = 0; i < m.count; ++i) {
            const it = m.get(i)
            arr.push({
                id: "notif." + it.notifId,
                notifId: it.notifId,
                appName: it.appName || "",
                appIcon: it.appIcon || "",
                image: it.image || "",
                attachment: it.attachment || "",
                summary: it.summary || "",
                body: it.body || "",
                urgency: it.urgency ?? 1,
                hasProgress: (it.progress ?? -1) >= 0,
                progress: (it.progress ?? -1) >= 0 ? it.progress : 0,
                hasInlineReply: !!it.hasReply,
                receivedAt: it.timestamp || Date.now()
            })
        }
        return arr
    }

    function extractOtpCode(text) {
        return NotificationService.extractOtp(text)
    }

    function extractFirstUrl(text) {
        return NotificationService.extractFirstUrl(text)
    }

    function copyText(text) {
        NotificationService.copyText(text)
    }

    function copyNotification(nid) {
        const rawId = Number(String(nid).replace("notif.", ""))
        const m = NotificationService.history
        for (let i = 0; i < m.count; ++i) {
            const it = m.get(i)
            if (it.notifId === rawId) {
                const parts = []
                if (it.summary) parts.push(it.summary)
                if (it.body) parts.push(it.body)
                NotificationService.copyText(parts.join("\n"))
                return
            }
        }
    }

    function sendReply(nid, text) {
        const rawId = Number(String(nid).replace("notif.", ""))
        NotificationService.sendReply(rawId, text)
    }

    function dismissItem(nid) {
        const rawId = Number(String(nid).replace("notif.", ""))
        const m = NotificationService.history
        for (let i = 0; i < m.count; ++i) {
            if (m.get(i).notifId === rawId) {
                NotificationService.removeFromHistory(i)
                return
            }
        }
    }

    function publish() {
        const activeCount = NotificationService.notifCount
        const logCount = NotificationService.logCount
        const keepVisible = activeCount > 0 || source.historyMode

        source.items = source._buildItemsArray()

        if (!keepVisible) {
            registry.end(source.activityId)
            return null
        }

        // حساب العدد الفعلي للإشعارات (شاملاً المجمّعة داخل نفس الصف)
        let realTotal = 0
        const m = NotificationService.history
        for (let i = 0; i < m.count; ++i) {
            realTotal += (m.get(i).count || 1)
        }

        const latestItem = activeCount > 0 ? m.get(0) : null
        const extra = Math.max(0, realTotal - 1)

        const titleText = latestItem
            ? (latestItem.appName || qsTr("إشعار"))
            : (source.historyMode ? qsTr("سجل الإشعارات") : qsTr("الإشعارات"))

        const subtitleText = latestItem
            ? (extra > 0 ? ((latestItem.summary || "") + "  +" + extra) : (latestItem.summary || ""))
            : (source.historyMode
                ? (logCount > 0 ? (logCount + qsTr(" إشعار في السجل")) : qsTr("السجل فارغ"))
                : qsTr("لا توجد إشعارات جديدة"))

        const activity = {
            id: source.activityId,
            kind: "notification",
            persistent: false,
            priority: 10,
            dismissible: true,
            title: titleText,
            subtitle: subtitleText,
            progress: (latestItem && latestItem.progress >= 0) ? (latestItem.progress / 100.0) : 0,
            meta: {
                items: source.items,
                groups: [],
                totalCount: realTotal,
                notifCount: activeCount,
                logCount: logCount,
                historyMode: source.historyMode,
                isMuted: NotificationService.effectiveDnd,
                dndMode: NotificationService.dndMode,
                controls: {
                    clearAll: () => NotificationService.clearAll(false),
                    clearHistory: () => NotificationService.clearHistoryLog(),
                    toggleMute: () => NotificationService.toggleDnd(),
                    cycleDnd: () => NotificationService.cycleDnd(),
                    setTimedDnd: (mins) => NotificationService.setTimedDnd(mins),
                    setHistoryMode: source._syncHistoryMode,
                    toggleHistoryMode: () => source._syncHistoryMode(!source.historyMode),
                    copyText: (txt) => NotificationService.copyText(txt),
                    extractUrl: (txt) => NotificationService.extractFirstUrl(txt),
                    extractOtp: (txt) => NotificationService.extractOtp(txt)
                }
            },
            raw: { dismiss: () => NotificationService.clearAll(false) }
        }

        registry.publish(activity)
        return activity
    }

    function _syncPopups() {
        const popups = NotificationService.activePopups
        if (!popups) return

        const currentIds = {}
        for (let i = 0; i < popups.count; ++i) {
            const p = popups.get(i)
            const uid = "notif." + p.notifId
            currentIds[uid] = true

            const entry = {
                id: uid,
                notifId: p.notifId,
                appName: p.appName || "",
                appIcon: p.appIcon || "",
                image: p.image || "",
                attachment: p.attachment || "",
                summary: p.summary || "",
                body: p.body || "",
                urgency: p.urgency ?? 1,
                hasProgress: (p.progress ?? -1) >= 0,
                progress: (p.progress ?? -1) >= 0 ? p.progress : 0,
                hasInlineReply: !!p.hasReply
            }

            if (!source._knownPopupIds[uid]) {
                source.received(entry)
            } else {
                source.updated(entry)
            }
        }
        source._knownPopupIds = currentIds
    }

    Connections {
        target: NotificationService
        function onNotifCountChanged() { source.publish() }
        function onLogCountChanged() { source.publish() }
        function onEffectiveDndChanged() { source.publish() }
        function onDndModeChanged() { source.publish() }
    }

    Connections {
        target: NotificationService.activePopups
        function onCountChanged() { source._syncPopups() }
        function onDataChanged()  { source._syncPopups() }
    }

    Connections {
        target: NotificationService.history
        function onCountChanged() { source.publish() }
        function onDataChanged()  { source.publish() }
    }

    Component.onCompleted: {
        void NotificationService.notifCount
        source.publish()
    }
}