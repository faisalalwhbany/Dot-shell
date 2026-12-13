// NotificationService.qml
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications

Singleton {
    id: root

    // ───────── الإعدادات ─────────
    property string dndMode: "off" // off | all | priority
    property bool dndScheduleEnabled: false
    property int dndScheduleStart: 23
    property int dndScheduleEnd: 6
    property bool soundEnabled: true
    property int maxPopups: 4
    property int maxHistory: 200
    property int maxRetained: 120
    property var mutedApps: []
    property bool popupsPaused: false

    // قواعد التطبيقات: appName -> silence | bundle | highlight | highlightAlert | block
    property var appRules: ({})
    property bool autoBundle: true
    property bool showImagePreviews: true

    // إعدادات متقدمة
    property bool otpDetection: true
    property bool compactCards: false
    property bool groupPopups: true
    property bool respectAppTimeout: true
    property bool criticalBypassDnd: true
    property bool markReadOnOpen: false
    property bool soundCooldown: true
    property string soundId: "message-new-instant"
    property int soundLevelDb: 0
    property int autoClearHours: 0              // 0 = معطل
    property var blockedKeywords: []
    property var priorityKeywords: []
    property string keywordBlockMode: "silence" // silence | block

    // مؤقت عدم الإزعاج المؤقت (بالمللي ثانية منذ Epoch، 0 = غير مفعل)
    property double dndUntil: 0
    property string dndRemainingText: ""

    property int timeoutLow: 4000
    property int timeoutNormal: 7000
    property int timeoutCritical: 0 // 0 = لا ينتهي تلقائيًا

    // لقطة موحّدة للتفضيلات: أي تغيير فيها يُطلق الحفظ التلقائي
    readonly property var prefsSnapshot: ({
        autoBundle: autoBundle, showImagePreviews: showImagePreviews,
        maxPopups: maxPopups, maxHistory: maxHistory,
        timeoutLow: timeoutLow, timeoutNormal: timeoutNormal, timeoutCritical: timeoutCritical,
        dndScheduleEnabled: dndScheduleEnabled, dndScheduleStart: dndScheduleStart, dndScheduleEnd: dndScheduleEnd,
        otpDetection: otpDetection, compactCards: compactCards, groupPopups: groupPopups,
        respectAppTimeout: respectAppTimeout, criticalBypassDnd: criticalBypassDnd,
        markReadOnOpen: markReadOnOpen, soundCooldown: soundCooldown, soundId: soundId,
        soundLevelDb: soundLevelDb, autoClearHours: autoClearHours,
        blockedKeywords: blockedKeywords, priorityKeywords: priorityKeywords,
        keywordBlockMode: keywordBlockMode
    })

    // ───────── الحالة ─────────
    readonly property bool scheduleActive: {
        if (!dndScheduleEnabled) return false
        const h = new Date().getHours()
        return dndScheduleStart <= dndScheduleEnd
            ? (h >= dndScheduleStart && h < dndScheduleEnd)
            : (h >= dndScheduleStart || h < dndScheduleEnd)
    }

    property bool isSilent: dndMode !== "off"
    onIsSilentChanged: {
        if (isSilent && dndMode === "off") dndMode = "all"
        else if (!isSilent && dndMode !== "off") dndMode = "off"
    }

    // ───────── معالجات التغيير ─────────
    onDndModeChanged: _scheduleSave()
    onSoundEnabledChanged: _scheduleSave()
    onMaxPopupsChanged: { _enforcePopupLimit(); _scheduleSave() }
    onPrefsSnapshotChanged: _scheduleSave()
    onMaxHistoryChanged: _trimHistory()
    onAutoClearHoursChanged: if (autoClearHours > 0) _autoClear()

    readonly property bool effectiveDnd: dndMode !== "off" || scheduleActive || dndUntil > Date.now()

    readonly property int notifCount: _activeNotifications.count
    readonly property int logCount: _historyLog.count
    readonly property int snoozedCount: _snoozedNotifications.count
    property int unreadCount: 0
    property int pinnedCount: 0
    property int criticalCount: 0
    property int liveCount: 0

    property ListModel history: _activeNotifications
    property ListModel historyLog: _historyLog
    property ListModel activePopups: _activePopups
    property ListModel snoozedModel: _snoozedNotifications

    property var _live: ({})
    property var _retainedNotifs: []
    property var _recentByApp: ({})

    // ───────── دوال مساعدة مشتركة للواجهة (DRY) ─────────
    function resolveIcon(name) {
        const icon = (name ?? "").toString().trim()
        if (icon === "") return Quickshell.iconPath("dialog-information", "")
        if (icon.startsWith("image://") || icon.startsWith("file://") || icon.startsWith("http") || icon.startsWith("data:")) return icon
        if (icon.startsWith("/")) return "file://" + icon
        return Quickshell.iconPath(icon, "dialog-information")
    }

    function actionIcon(id) {
        const s = (id || "").toLowerCase()
        if (s.includes("reply")) return "reply"
        if (s.includes("open") || s.includes("default") || s.includes("view")) return "open_in_new"
        if (s.includes("mark") || s.includes("read")) return "done_all"
        if (s.includes("snooze")) return "snooze"
        if (s.includes("delete") || s.includes("dismiss") || s.includes("cancel")) return "delete"
        if (s.includes("archive")) return "archive"
        if (s.includes("copy")) return "content_copy"
        if (s.includes("play") || s.includes("resume")) return "play_arrow"
        if (s.includes("pause")) return "pause"
        return ""
    }

    function timeSince(past, now) {
        if (!past) return qsTr("الآن")
        const diff = Math.floor((now - past) / 1000)
        if (diff < 60) return qsTr("الآن")
        const m = Math.floor(diff / 60)
        if (m < 60) return m + " د"
        const h = Math.floor(m / 60)
        if (h < 24) return h + " س"
        return Math.floor(h / 24) + " ي"
    }

    // ───────── التصنيف والأقسام ─────────
    readonly property var _fields: [
        "summary", "body", "appIcon", "image", "appName", "groupKey", "notifId",
        "timestamp", "count", "groupedIds", "urgency", "actions", "expiresAt",
        "read", "pinned", "progress", "otpCode", "firstLink",
        "category", "section", "rank", "isLive", "hasReply", "replyHint", "attachment"
    ]

    readonly property var _sectionRank: ({ live: 0, priority: 1, alerting: 2, silent: 3 })

    readonly property var _chatApps: [
        "whatsapp", "whatsie", "telegram", "signal", "discord", "vesktop", "zapzap", "element", "messages", "slack"
    ]

    readonly property var _catWords: ({
        social: ["instagram", "facebook", "twitter", "tiktok", "snapchat", "reddit",
                 "linkedin", "pinterest", "mastodon", "bluesky", "threads"],
        promotions: ["sale", "offer", "discount", "promo", "coupon", "عرض", "خصم", "تخفيض", "كوبون"],
        news: ["news", "bbc", "aljazeera", "cnn", "reuters", "feedly", "أخبار", "عاجل"],
        recommended: ["newsletter", "digest", "recommend", "youtube", "نشرة", "مقترح"]
    })

    readonly property var _browserIds: [
        "google-chrome", "chromium", "brave", "vivaldi", "microsoft-edge", "firefox", "opera", "zen"
    ]

    readonly property var _siteNames: ({
        "web.whatsapp.com": "WhatsApp",
        "web.telegram.org": "Telegram",
        "mail.google.com": "Gmail",
        "discord.com": "Discord",
        "app.slack.com": "Slack",
        "x.com": "X",
        "twitter.com": "X",
        "github.com": "GitHub",
        "youtube.com": "YouTube",
        "www.youtube.com": "YouTube"
    })

    function bundleLabel(key) {
        return ({
            social: "التواصل الاجتماعي", promotions: "العروض", news: "الأخبار",
            recommended: "المقترحات", other: "أخرى"
        })[key] || key
    }

    function bundleIcon(key) {
        return ({
            social: "group", promotions: "local_offer", news: "newspaper",
            recommended: "lightbulb", other: "inbox"
        })[key] || "inbox"
    }

    function _snapshot(it) {
        const o = {}
        for (const k of _fields) o[k] = it[k]
        return o
    }

    function _classify(app, desktop, hintCat, prog) {
        const hay = (app + " " + desktop).toLowerCase()

        if (prog >= 0 || hintCat.startsWith("transfer"))
            return { category: "", isLive: true }

        if (hintCat.startsWith("im") || _chatApps.some(k => hay.includes(k)))
            return { category: "conversation", isLive: false }

        for (const cat in _catWords)
            if (_catWords[cat].some(w => hay.includes(w)))
                return { category: cat, isLive: false }

        return { category: "", isLive: false }
    }

    function _splitSiteDomain(desktopId, body) {
        const id = (desktopId || "").toLowerCase()
        if (!_browserIds.some(b => id.includes(b))) return { domain: "", body: body }
        const m = body.match(/^\s*([a-z0-9-]+(?:\.[a-z0-9-]+)+)\s*(?:\n|$)/i)
        if (!m) return { domain: "", body: body }
        return { domain: m[1].toLowerCase(), body: body.slice(m[0].length).trim() }
    }

    function _insertPos(model, n, skip) {
        if (model !== _activeNotifications) return 0
        let p = 0
        for (let i = 0; i < model.count; i++) {
            if (i === skip) continue
            const it = model.get(i)
            if (it.rank < n.rank || (it.rank === n.rank && it.pinned && !n.pinned)) p++
            else break
        }
        return p
    }

    function groupSummary(item) {
        let g = []
        try { g = JSON.parse(item.groupedIds || "[]") } catch (e) {}
        const all = [item.summary].concat(g.map(x => x.summary)).filter(s => s)
        const uniq = [...new Set(all)]
        return (item.count || 1) + " إشعارات: " + uniq.slice(0, 3).join("، ")
               + (uniq.length > 3 ? "…" : "")
    }

    // ───────── قواعد التطبيقات ─────────
    function setRule(app, rule) {
        if (!app) return
        const r = Object.assign({}, appRules)
        if (!rule) delete r[app]
        else r[app] = rule
        appRules = r
        _scheduleSave()
    }

    function getRule(app) { return appRules[app] || "" }

    function clearRules() {
        appRules = ({})
        _scheduleSave()
    }

    // ───────── الكلمات المفتاحية ─────────
    function _matchKeyword(list, text) {
        for (const w of list) if (w && text.includes(w)) return true
        return false
    }

    function addKeyword(kind, word) {
        const w = (word || "").trim().toLowerCase()
        if (w === "") return
        const list = kind === "block" ? blockedKeywords : priorityKeywords
        if (list.includes(w)) return
        if (kind === "block") blockedKeywords = list.concat([w])
        else priorityKeywords = list.concat([w])
    }

    function removeKeyword(kind, word) {
        if (kind === "block") blockedKeywords = blockedKeywords.filter(x => x !== word)
        else priorityKeywords = priorityKeywords.filter(x => x !== word)
    }

    // ───────── دوال عدم الإزعاج والصوت ─────────
    function toggleDnd() {
        dndUntil = 0
        dndRemainingText = ""
        dndMode = (dndMode === "off") ? "all" : "off"
    }

    function cycleDnd() {
        dndUntil = 0
        dndRemainingText = ""
        dndMode = dndMode === "off" ? "priority" : (dndMode === "priority" ? "all" : "off")
    }

    function setTimedDnd(minutes) {
        if (minutes <= 0) {
            dndUntil = 0
            dndRemainingText = ""
            dndMode = "off"
            return
        }
        dndUntil = Date.now() + (minutes * 60000)
        if (dndMode === "off") dndMode = "all"
        _updateDndRemaining()
    }

    function _updateDndRemaining() {
        if (dndUntil <= 0) {
            dndRemainingText = ""
            return
        }
        const rem = dndUntil - Date.now()
        if (rem <= 0) {
            dndUntil = 0
            dndRemainingText = ""
            dndMode = "off"
        } else {
            const mins = Math.ceil(rem / 60000)
            dndRemainingText = mins >= 60
                ? Math.floor(mins / 60) + " س و " + (mins % 60) + " د"
                : mins + " د"
        }
    }

    function toggleSound() {
        soundEnabled = !soundEnabled
    }

    function previewSound() {
        Quickshell.execDetached(["canberra-gtk-play", "-i", soundId, "-V", String(Math.min(0, soundLevelDb))])
    }

    function sendTestNotification(critical) {
        Quickshell.execDetached(["notify-send", "-a", "إعدادات الإشعارات",
            "-u", critical ? "critical" : "normal",
            "إشعار تجريبي", "رمز التحقق 123456 — https://example.com"])
    }

    function resetPrefs() {
        autoBundle = true; showImagePreviews = true
        maxPopups = 4; maxHistory = 200
        timeoutLow = 4000; timeoutNormal = 7000; timeoutCritical = 0
        dndScheduleEnabled = false; dndScheduleStart = 23; dndScheduleEnd = 6
        otpDetection = true; compactCards = false; groupPopups = true
        respectAppTimeout = true; criticalBypassDnd = true; markReadOnOpen = false
        soundCooldown = true; soundId = "message-new-instant"; soundLevelDb = 0
        autoClearHours = 0
        blockedKeywords = []; priorityKeywords = []; keywordBlockMode = "silence"
    }

    // ───────── إدارة التطبيقات المكتومة ─────────
    function muteApp(name) {
        if (name && !mutedApps.includes(name)) {
            mutedApps = mutedApps.concat([name])
            _scheduleSave()
        }
    }

    function unmuteApp(name) {
        mutedApps = mutedApps.filter(a => a !== name)
        _scheduleSave()
    }

    function clearMutedApps() {
        mutedApps = []
        _scheduleSave()
    }

    function isAppMuted(name) { return mutedApps.includes(name) }

    // ───────── إدارة القراءة والتثبيت والتأجيل ─────────
    function markAllRead() {
        for (let i = 0; i < _historyLog.count; i++)
            _historyLog.setProperty(i, "read", true)
        for (let i = 0; i < _activeNotifications.count; i++)
            _activeNotifications.setProperty(i, "read", true)
        unreadCount = 0
        _scheduleSave()
    }

    function markItemRead(index, isHistory) {
        const m = isHistory ? _historyLog : _activeNotifications
        if (index >= 0 && index < m.count) {
            m.setProperty(index, "read", true)
            _recountStats()
            if (isHistory) _scheduleSave()
        }
    }

    function togglePin(index) {
        if (index < 0 || index >= _activeNotifications.count) return
        const snap = _snapshot(_activeNotifications.get(index))
        snap.pinned = !snap.pinned
        _activeNotifications.remove(index)
        _activeNotifications.insert(_insertPos(_activeNotifications, snap), snap)
        _recountStats()
    }

    function snoozeNotification(index, minutes) {
        if (index < 0 || index >= _activeNotifications.count) return
        const snap = _snapshot(_activeNotifications.get(index))
        snap.timestamp = Date.now()
        snap.expiresAt = 0
        snap.read = false
        snap.pinned = false
        snap.wakeTime = Date.now() + (minutes * 60000)
        _snoozedNotifications.append(snap)
        _activeNotifications.remove(index)
        _recountStats()
    }

    // ───────── الإجراءات والرد والبحث ─────────
    function invokeAction(notifId, identifier) {
        const n = _live[notifId]
        if (!n) return false
        for (const a of n.actions) {
            if (a.identifier === identifier) {
                a.invoke()
                return true
            }
        }
        return false
    }

    function sendReply(notifId, text) {
        const n = _live[notifId]
        if (!n || !n.hasInlineReply || !text) return false
        try { n.sendInlineReply(text) } catch (e) { return false }
        return true
    }

    function parseActions(item) {
        try { return JSON.parse(item.actions || "[]") } catch (e) { return [] }
    }

    function extractOtp(text) {
        if (!text) return ""
        const clean = text.replace(/<[^>]*>/g, " ")
        const kwRegex = /(?:رمز|كود|تحقق|تأكيد|السري|code|otp|pin|verification|passcode|token)[^\d]{0,25}(\b\d{4,8}\b)/i
        const m1 = clean.match(kwRegex)
        if (m1 && m1[1]) return m1[1]
        const revRegex = /(\b\d{4,8}\b)[^\d]{0,25}(?:هو رمز|كود التحقق|verification code|is your)/i
        const m2 = clean.match(revRegex)
        if (m2 && m2[1]) return m2[1]
        return ""
    }

    function extractFirstUrl(text) {
        if (!text) return ""
        const m = text.match(/https?:\/\/[^\s"'<>]+/i)
        return m ? m[0] : ""
    }

    // ───────── الحذف والمسح ─────────
    function _dismissLive(id) {
        const n = _live[id]
        if (n) { try { n.dismiss() } catch (e) {} }
        delete _live[id]
    }

    function _dismissItemAndGroup(item) {
        const id = item.notifId
        let g = []
        try { g = JSON.parse(item.groupedIds || "[]") } catch (e) {}
        _dismissLive(id)
        for (const s of g) _dismissLive(s.notifId)
    }

    function clearAll(includePinned) {
        for (let i = _activeNotifications.count - 1; i >= 0; i--) {
            const it = _activeNotifications.get(i)
            if (!includePinned && it.pinned) continue
            _dismissItemAndGroup(it)
            _activeNotifications.remove(i)
        }
        _activePopups.clear()
        _recountStats()
    }

    function clearSection(section) {
        for (let i = _activeNotifications.count - 1; i >= 0; i--) {
            const it = _activeNotifications.get(i)
            if (it.section === section && !it.pinned) {
                _dismissItemAndGroup(it)
                _activeNotifications.remove(i)
            }
        }
        _recountStats()
    }

    function clearApp(appName) {
        for (let i = _activeNotifications.count - 1; i >= 0; i--) {
            const it = _activeNotifications.get(i)
            if (it.appName === appName && !it.pinned) {
                _dismissItemAndGroup(it)
                _activeNotifications.remove(i)
            }
        }
        _recountStats()
    }

    function clearHistoryLog() {
        _historyLog.clear()
        _retainedNotifs = []
        unreadCount = 0
        _scheduleSave()
    }

    function removeFromHistory(index) {
        if (index >= 0 && index < _activeNotifications.count) {
            _dismissItemAndGroup(_activeNotifications.get(index))
            _activeNotifications.remove(index)
            _recountStats()
        }
    }

    function removeFromHistoryLog(index) {
        if (index >= 0 && index < _historyLog.count) {
            _historyLog.remove(index)
            _recountStats()
            _scheduleSave()
        }
    }

    function removeSubItemFromGroup(groupIndex, subIndex) {
        if (groupIndex < 0 || groupIndex >= _activeNotifications.count) return
        const item = _activeNotifications.get(groupIndex)
        let grouped = []
        try { grouped = JSON.parse(item.groupedIds || "[]") } catch (e) { grouped = [] }

        if (subIndex >= 0 && subIndex < grouped.length) {
            _dismissLive(grouped[subIndex].notifId)
            grouped.splice(subIndex, 1)
            _activeNotifications.setProperty(groupIndex, "groupedIds", JSON.stringify(grouped))
            _activeNotifications.setProperty(groupIndex, "count", grouped.length + 1)
        }
    }

    function promoteSubItemOrRemoveMain(groupIndex) {
        if (groupIndex < 0 || groupIndex >= _activeNotifications.count) return
        const item = _activeNotifications.get(groupIndex)
        let grouped = []
        try { grouped = JSON.parse(item.groupedIds || "[]") } catch (e) { grouped = [] }

        _dismissLive(item.notifId)
        if (grouped.length === 0) {
            _activeNotifications.remove(groupIndex)
        } else {
            const nextMain = grouped.shift()
            _activeNotifications.setProperty(groupIndex, "summary", nextMain.summary || "")
            _activeNotifications.setProperty(groupIndex, "body", nextMain.body || "")
            _activeNotifications.setProperty(groupIndex, "image", nextMain.image || "")
            _activeNotifications.setProperty(groupIndex, "attachment", nextMain.attachment || "")
            _activeNotifications.setProperty(groupIndex, "appName", nextMain.appName || item.appName)
            _activeNotifications.setProperty(groupIndex, "timestamp", nextMain.timestamp || Date.now())
            _activeNotifications.setProperty(groupIndex, "notifId", nextMain.notifId || 0)
            _activeNotifications.setProperty(groupIndex, "groupedIds", JSON.stringify(grouped))
            _activeNotifications.setProperty(groupIndex, "count", grouped.length + 1)
        }
        _recountStats()
    }

    function removeFromPopups(index) {
        if (index >= 0 && index < _activePopups.count)
            _activePopups.remove(index)
    }

    // ───────── التنظيف التلقائي وقص السجل ─────────
    function _trimHistory() {
        while (_historyLog.count > maxHistory)
            _historyLog.remove(_historyLog.count - 1)
        _recountStats()
    }

    function _autoClear() {
        if (autoClearHours <= 0) return
        const limit = Date.now() - autoClearHours * 3600000
        let changed = false
        for (let i = _activeNotifications.count - 1; i >= 0; i--) {
            const it = _activeNotifications.get(i)
            if (!it.pinned && it.timestamp < limit) {
                _dismissItemAndGroup(it)
                _activeNotifications.remove(i)
                changed = true
            }
        }
        if (changed) _recountStats()
    }

    // ───────── إحصائيات ومساعدات داخلية ─────────
    function _recountStats() {
        let u = 0
        for (let i = 0; i < _historyLog.count; i++)
            if (!_historyLog.get(i).read) u++
        unreadCount = u

        let p = 0, c = 0, lv = 0
        for (let i = 0; i < _activeNotifications.count; i++) {
            const it = _activeNotifications.get(i)
            if (it.pinned) p++
            if (it.urgency === 2) c++
            if (it.isLive) lv++
        }
        pinnedCount = p
        criticalCount = c
        liveCount = lv
    }

    function _isSystemIconPath(pathStr) {
        if (!pathStr) return false
        const s = pathStr.toString().toLowerCase()
        return s.includes("/usr/share/icons") ||
               s.includes("/usr/share/pixmaps") ||
               s.includes(".local/share/icons") ||
               s.endsWith(".svg") ||
               s.endsWith("-symbolic.png")
    }

    readonly property var _knownApps: ({
        "whatsapp": "whatsapp",
        "telegram": "telegram",
        "discord": "discord",
        "spotify": "spotify",
        "vesktop": "vesktop",
        "brave": "brave-desktop",
        "chromium": "chromium",
        "chrome": "google-chrome",
        "firefox": "firefox",
        "zapzap": "com.rtosta.zapzap",
        "thunderbird": "thunderbird",
        "signal": "signal-desktop",
        "code": "visual-studio-code",
        "obs": "com.obsproject.Studio"
    })

    function _resolveAppBadgeIcon(notif) {
        const rawIcon = (notif.appIcon || "").toString().trim()
        const desktop = (notif.desktopEntry || "").toString().trim()
        const combined = ((notif.appName || "") + " " + desktop).toLowerCase()

        if (rawIcon !== "" && !rawIcon.startsWith("image://")) {
            if (!rawIcon.startsWith("/") && !rawIcon.startsWith("file://")) return rawIcon
            if (_isSystemIconPath(rawIcon)) return rawIcon
        }

        for (const k in _knownApps)
            if (combined.includes(k)) return _knownApps[k]

        if (desktop !== "") return desktop
        if (rawIcon !== "") return rawIcon
        return "dialog-information"
    }

    function _timeoutFor(notif, urgency) {
        if (urgency === 2) return timeoutCritical
        if (respectAppTimeout) {
            // في Quickshell القيمة تأتي بالمللي ثانية أصلاً أو -1
            const app = Number(notif.expireTimeout || 0)
            if (app > 0) return app <= 100 ? app * 1000 : app
        }
        return urgency === 0 ? timeoutLow : timeoutNormal
    }

    // نسخ نص إلى الحافظة (يُستخدم من الواجهات)
    function copyText(text) {
        if (!text) return
        Quickshell.execDetached(["wl-copy", "--", String(text)])
    }

    function _shouldPopup(n) {
        const rule = getRule(n.appName)
        if (rule === "highlightAlert") return true
        if (rule === "silence" || rule === "bundle" || n.section === "silent") return false
        if (isAppMuted(n.appName)) return false
        if (n.urgency === 2 && (criticalBypassDnd || !effectiveDnd)) return true
        if (effectiveDnd) return dndMode === "priority" && n.section === "priority"
        return true
    }

    function _cooldownDb(app) {
        const now = Date.now()
        const arr = (_recentByApp[app] || []).filter(t => now - t < 60000)
        arr.push(now)
        _recentByApp[app] = arr
        if (arr.length <= 1) return 0
        if (arr.length >= 7) return -999
        return -(arr.length - 1) * 4
    }

    function _playSound(n) {
        if (!soundEnabled) return
        let db = n.urgency === 2 ? 0 : (soundCooldown ? _cooldownDb(n.appName) : 0)
        if (db <= -999) return
        db = Math.min(0, db + soundLevelDb)
        const id = n.urgency === 2 ? "dialog-warning" : soundId
        soundProc.running = false
        soundProc.command = ["canberra-gtk-play", "-i", id, "-V", String(db)]
        soundProc.running = true
    }

    function _insertOrGroup(model, n) {
        for (let i = 0; i < model.count; i++) {
            if (model.get(i).notifId === n.notifId) {
                const o = model.get(i)
                model.set(i, Object.assign({}, n, {
                    count: o.count || 1,
                    groupedIds: o.groupedIds || "[]",
                    pinned: !!o.pinned
                }))
                return
            }
        }

        let idx = -1
        if (n.urgency !== 2) {
            for (let i = 0; i < model.count; i++) {
                const it = model.get(i)
                if (it.groupKey !== "" && it.groupKey === n.groupKey
                    && it.urgency !== 2 && !it.pinned && it.section === n.section) {
                    idx = i
                    break
                }
            }
        }

        if (idx === -1) {
            model.insert(_insertPos(model, n), n)
            return
        }

        const ex = model.get(idx)
        let grouped = []
        try { grouped = JSON.parse(ex.groupedIds || "[]") } catch (e) { grouped = [] }

        grouped.unshift({
            summary: ex.summary,
            body: ex.body,
            appName: ex.appName,
            appIcon: ex.appIcon,
            image: ex.image,
            attachment: ex.attachment || "",
            timestamp: ex.timestamp,
            notifId: ex.notifId
        })
        if (grouped.length > 30) grouped.length = 30

        const merged = Object.assign({}, n, {
            image: (n.image && n.image !== "") ? n.image : (ex.image || ""),
            count: (ex.count || 1) + 1,
            groupedIds: JSON.stringify(grouped),
            pinned: !!ex.pinned
        })

        model.set(idx, merged)
        const p = _insertPos(model, merged, idx)
        if (p !== idx) model.move(idx, p, 1)
    }

    function _showPopup(n) {
        let p = n
        for (let i = 0; i < _activeNotifications.count; i++) {
            const a = _activeNotifications.get(i)
            if (a.notifId === n.notifId) {
                p = _snapshot(a)
                p.pinned = false
                p.read = false
                p.timestamp = n.timestamp
                p.expiresAt = n.expiresAt
                break
            }
        }

        let idx = -1
        for (let i = 0; i < _activePopups.count; i++) {
            const it = _activePopups.get(i)
            if (it.notifId === p.notifId) { idx = i; break }
            if (groupPopups && p.urgency !== 2 && it.urgency !== 2 && it.groupKey !== ""
                && it.groupKey === p.groupKey && it.section === p.section) { idx = i; break }
        }

        if (idx === -1) {
            _activePopups.insert(0, p)
        } else {
            _activePopups.set(idx, p)
            if (idx !== 0) _activePopups.move(idx, 0, 1)
        }

        _enforcePopupLimit()
    }

    function _enforcePopupLimit() {
        while (_activePopups.count > maxPopups)
            _activePopups.remove(_activePopups.count - 1)
    }

    // ───────── الحفظ والتحميل ─────────
    function _scheduleSave() { saveTimer.restart() }

    function _save() {
        const arr = []
        const isMem = (s) => (s || "").toString().startsWith("image://")
        for (let i = 0; i < _historyLog.count; i++) {
            const it = _historyLog.get(i)
            arr.push({
                summary: it.summary,
                body: it.body,
                appIcon: it.appIcon,
                image: isMem(it.image) ? "" : it.image,
                attachment: isMem(it.attachment) ? "" : (it.attachment || ""),
                appName: it.appName,
                groupKey: it.groupKey,
                notifId: it.notifId,
                timestamp: it.timestamp,
                urgency: it.urgency,
                read: it.read,
                otpCode: it.otpCode || "",
                firstLink: it.firstLink || "",
                category: it.category || "",
                section: it.section || "alerting",
                rank: it.rank === undefined ? 2 : it.rank
            })
        }

        store.setText(JSON.stringify({
            muted: mutedApps,
            rules: appRules,
            dndMode: dndMode,
            sound: soundEnabled,
            prefs: prefsSnapshot,
            log: arr
        }))
    }

    function _load() {
        try {
            const raw = store.text()
            if (!raw) return
            const d = JSON.parse(raw)
            if (d.muted) mutedApps = d.muted
            if (d.rules) appRules = d.rules
            if (d.dndMode) dndMode = d.dndMode
            if (d.sound !== undefined) soundEnabled = d.sound

            if (d.prefs) {
                const p = d.prefs
                for (const k in prefsSnapshot)
                    if (p[k] !== undefined) root[k] = p[k]
                // توافق مع المفاتيح القديمة
                if (p.previews !== undefined)     showImagePreviews = p.previews
                if (p.schedEnabled !== undefined) dndScheduleEnabled = p.schedEnabled
                if (p.schedStart !== undefined)   dndScheduleStart = p.schedStart
                if (p.schedEnd !== undefined)     dndScheduleEnd = p.schedEnd
            }

            for (const it of (d.log || [])) {
                const bodyTxt = it.body || ""
                const sumTxt = it.summary || ""
                _historyLog.append({
                    summary: sumTxt,
                    body: bodyTxt,
                    appIcon: it.appIcon || "dialog-information",
                    image: it.image || "",
                    appName: it.appName || "",
                    groupKey: it.groupKey || "",
                    notifId: it.notifId || 0,
                    timestamp: it.timestamp || 0,
                    count: 1,
                    groupedIds: "[]",
                    urgency: it.urgency === undefined ? 1 : it.urgency,
                    actions: "[]",
                    expiresAt: 0,
                    read: it.read === undefined ? true : it.read,
                    pinned: false,
                    progress: -1,
                    otpCode: it.otpCode || extractOtp(sumTxt + " " + bodyTxt),
                    firstLink: it.firstLink || extractFirstUrl(bodyTxt),
                    category: it.category || "",
                    section: it.section || "alerting",
                    rank: it.rank === undefined ? 2 : it.rank,
                    isLive: false,
                    hasReply: false,
                    replyHint: "",
                    attachment: it.attachment || ""
                })
            }
            _recountStats()
        } catch (e) {
            console.warn("NotificationService: failed to load history:", e)
        }
    }

    Component.onCompleted: _load()

    FileView {
        id: store
        path: Quickshell.shellPath("notifications_history.json")
        blockLoading: true
        atomicWrites: true
    }

    Timer { id: saveTimer; interval: 1500; onTriggered: root._save() }

    Process { id: soundProc }

    // الحذف التلقائي للإشعارات القديمة
    Timer {
        interval: 60000
        repeat: true
        running: root.autoClearHours > 0
        onTriggered: root._autoClear()
    }

    // استيقاظ الإشعارات المؤجلة + تحديث عدّاد عدم الإزعاج
    Timer {
        interval: 5000
        repeat: true
        running: _snoozedNotifications.count > 0 || root.dndUntil > 0
        onTriggered: {
            root._updateDndRemaining()
            const now = Date.now()
            for (let i = _snoozedNotifications.count - 1; i >= 0; i--) {
                const s = _snoozedNotifications.get(i)
                if (now >= s.wakeTime) {
                    const restored = root._snapshot(s)
                    restored.timestamp = now
                    restored.expiresAt = now + root.timeoutNormal
                    restored.read = false
                    restored.pinned = false

                    _snoozedNotifications.remove(i)
                    root._insertOrGroup(_activeNotifications, restored)
                    if (root._shouldPopup(restored)) {
                        root._showPopup(restored)
                        root._playSound(restored)
                    }
                }
            }
            root._recountStats()
        }
    }

    // انتهاء المنبثقات
    Timer {
        interval: 250
        repeat: true
        running: _activePopups.count > 0
        onTriggered: {
            if (root.popupsPaused) {
                for (let i = 0; i < _activePopups.count; i++) {
                    const p = _activePopups.get(i)
                    if (p.expiresAt > 0) _activePopups.setProperty(i, "expiresAt", p.expiresAt + 250)
                }
                return
            }
            const now = Date.now()
            for (let i = _activePopups.count - 1; i >= 0; i--) {
                const p = _activePopups.get(i)
                if (p.expiresAt > 0 && now >= p.expiresAt) _activePopups.remove(i)
            }
        }
    }

    IpcHandler {
        target: "notifications"
        function toggleDnd(): void { root.toggleDnd() }
        function cycleDnd(): void { root.cycleDnd() }
        function clearAll(): void { root.clearAll(false) }
        function markAllRead(): void { root.markAllRead() }
    }

    ListModel { id: _activeNotifications }
    ListModel { id: _historyLog }
    ListModel { id: _activePopups }
    ListModel { id: _snoozedNotifications }

    Component {
        id: closeWatcher
        Connections {
            property var notifObj
            target: notifObj
            function onClosed(reason) {
                const id = notifObj.id
                for (let i = _activePopups.count - 1; i >= 0; i--)
                    if (_activePopups.get(i).notifId === id) _activePopups.remove(i)
                delete root._live[id]
                destroy()
            }
        }
    }

    NotificationServer {
        id: server
        imageSupported: true
        bodySupported: true
        bodyMarkupSupported: true
        actionsSupported: true
        persistenceSupported: true
        keepOnReload: true

        onNotification: (notif) => {
            notif.tracked = true

            const urgency = notif.urgency === NotificationUrgency.Critical ? 2
                          : notif.urgency === NotificationUrgency.Low ? 0 : 1

            const desktopId = (notif.desktopEntry || "").toString().trim()
            const summaryText = notif.summary || "إشعار جديد"
            const bodyRaw = notif.body || ""
            const imgMatch = bodyRaw.match(/<img[^>]+src=["']([^"']+)["']/i)
            const attachment = imgMatch ? imgMatch[1] : ""
            const cleanedBody = bodyRaw.replace(/<img[^>]*>/gi, "").trim()

            const split = root._splitSiteDomain(desktopId, cleanedBody)
            const siteDomain = split.domain
            const bodyText = split.body
            const siteName = siteDomain !== "" ? (root._siteNames[siteDomain] || siteDomain) : ""

            const badgeIcon = root._resolveAppBadgeIcon(notif)
            const displayAppName = siteName !== "" ? siteName
                : ((notif.appName && notif.appName.trim() !== "")
                    ? notif.appName
                    : (desktopId !== "" ? desktopId : "النظام"))

            const rule = root.getRule(displayAppName)
            if (rule === "block") {
                try { notif.dismiss() } catch (e) {}
                return
            }

            // الكلمات المفتاحية (لا تؤثر على الإشعارات الحرجة)
            const kwText = (summaryText + " " + bodyText).toLowerCase()
            const kwBlocked = urgency < 2 && root._matchKeyword(root.blockedKeywords, kwText)
            const kwPriority = urgency < 2 && root._matchKeyword(root.priorityKeywords, kwText)
            if (kwBlocked && root.keywordBlockMode === "block") {
                try { notif.dismiss() } catch (e) {}
                return
            }

            root._live[notif.id] = notif
            closeWatcher.createObject(root, { notifObj: notif })

            root._retainedNotifs.push(notif)
            if (root._retainedNotifs.length > root.maxRetained) root._retainedNotifs.shift()

            const ts = Date.now()

            const rawImage = (notif.image || "").toString().trim()
            const rawAppIcon = (notif.appIcon || "").toString().trim()

            let senderImg = ""
            if (rawImage !== "" && !root._isSystemIconPath(rawImage)) {
                senderImg = rawImage
            } else if (rawAppIcon.startsWith("image://") ||
                       ((rawAppIcon.startsWith("/") || rawAppIcon.startsWith("file://")) && !root._isSystemIconPath(rawAppIcon))) {
                senderImg = rawAppIcon
            }

            const acts = []
            for (const a of notif.actions)
                acts.push({ identifier: a.identifier, text: a.text })

            let prog = -1
            if (notif.hints && notif.hints.value !== undefined) {
                const val = Number(notif.hints.value)
                if (!isNaN(val)) prog = Math.max(0, Math.min(100, val))
            }

            const otp = root.otpDetection ? root.extractOtp(summaryText + " " + bodyText) : ""
            const firstUrl = root.extractFirstUrl(bodyText)
            const timeout = root._timeoutFor(notif, urgency)

            const hintCat = (notif.hints && notif.hints.category) ? String(notif.hints.category) : ""
            const cls = root._classify(displayAppName, desktopId + " " + siteDomain, hintCat, prog)

            let category = cls.category
            let section = cls.isLive ? "live"
                        : (category === "conversation" ? "priority" : "alerting")

            const appId = siteDomain !== ""
                ? desktopId.toLowerCase() + ":" + siteDomain
                : (desktopId !== "" ? desktopId : displayAppName).toLowerCase()
            const iconIsPath = badgeIcon.startsWith("/") || badgeIcon.startsWith("file://") || badgeIcon.startsWith("image://")
            let groupKey = (displayAppName !== "النظام" || desktopId !== "")
                ? appId
                : (iconIsPath ? "system" : badgeIcon)

            if (!cls.isLive && urgency < 2) {
                if (kwBlocked) {
                    section = "silent"
                } else if (kwPriority || rule === "highlight" || rule === "highlightAlert") {
                    section = "priority"
                } else if (rule === "silence") {
                    section = "silent"
                } else if (rule === "bundle"
                           || (root.autoBundle && ["social", "promotions", "news", "recommended"].includes(category))) {
                    if (category === "" || category === "conversation") category = "other"
                    section = "silent"
                    groupKey = "bundle:" + category
                }
            }

            const n = {
                "summary": summaryText,
                "body": bodyText,
                "appIcon": badgeIcon,
                "image": senderImg,
                "appName": displayAppName,
                "groupKey": groupKey,
                "notifId": notif.id,
                "timestamp": ts,
                "count": 1,
                "groupedIds": "[]",
                "urgency": urgency,
                "actions": JSON.stringify(acts),
                "expiresAt": timeout > 0 ? ts + timeout : 0,
                "read": false,
                "pinned": false,
                "progress": prog,
                "otpCode": otp,
                "firstLink": firstUrl,
                "category": category,
                "section": section,
                "rank": root._sectionRank[section],
                "isLive": cls.isLive,
                "hasReply": !!notif.hasInlineReply,
                "replyHint": notif.inlineReplyPlaceholder || "",
                "attachment": attachment
            }

            _historyLog.insert(0, n)
            if (_historyLog.count > root.maxHistory)
                _historyLog.remove(_historyLog.count - 1)

            root._insertOrGroup(_activeNotifications, n)
            root._recountStats()
            root._scheduleSave()

            if (root._shouldPopup(n)) {
                root._showPopup(n)
                const quiet = notif.hints && notif.hints["suppress-sound"] === true
                if (!quiet) root._playSound(n)
            }
        }
    }
}