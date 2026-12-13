// ClipboardService.qml
pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.services

Singleton {
    id: root

    // ==========================================
    // ===== الحالة العامة =====
    // ==========================================
    readonly property alias count:       clipModel.count
    readonly property alias model:       clipModel
    readonly property alias pinnedModel: pinnedListModel
    readonly property alias pinnedCount: pinnedListModel.count
    readonly property bool  loading:     fetchProc.running

    // وضع التوقف المؤقت (الخصوصية السريعة)
    property bool paused: false
    property string lastCopiedId: ""

    // إحصائيات سريعة للفلاتر (القيم المعروضة)
    property int imagesCount: 0
    property int linksCount:  0
    property int codesCount:  0
    property int colorsCount: 0

    // عدّادات مؤقتة أثناء الجلب، تُنقل للعامة عند انتهائه حتى لا تومض الأرقام
    property int _tmpImages: 0
    property int _tmpLinks:  0
    property int _tmpCodes:  0
    property int _tmpColors: 0

    signal wiped()
    signal refreshed()
    signal itemCopied(string clipId)

    ListModel { id: clipModel }
    ListModel { id: pinnedListModel }



    // ==========================================
    // ===== المحلل الذكي لنوع المحتوى =====
    // ==========================================
    function detectContentType(text, isImg) {
        if (isImg) return "image"
        const t = text.trim()

        // 1. كود لون (HEX / RGB / HSL)
        if (/^(#([0-9a-fA-F]{3}|[0-9a-fA-F]{6}|[0-9a-fA-F]{8})|rgba?\(\s*\d+\s*,\s*\d+\s*,\s*\d+.*?\)|hsla?\(\s*\d+.*?\))$/.test(t)) {
            return "color"
        }

        // 2. رابط ويب
        if (/^(https?:\/\/|www\.|ftp:\/\/)[^\s]+$/i.test(t)) {
            return "link"
        }

        // 3. بريد إلكتروني
        if (/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(t)) {
            return "email"
        }

        // 4. كود برمجي أو أمر طرفية
        const cmdStart = /^(sudo|pacman|yay|paru|git|systemctl|hyprctl|qs|ffmpeg|curl|wget|chmod|chown|mkdir|rm|npm|pip|cargo|docker|cd|ls|cat|grep|sed|awk|ssh|nvim|vim)\s+/.test(t)

        const kwStart = /^(import|from|function|const|let|var|def|class|if|for|while|return|pragma|public|private|package|using|fn|fun|async|export)\b/.test(t)
                        || /^(#include|<\?php|<!DOCTYPE|<\w+[^>]*>)/i.test(t)

        const symbols   = (t.match(/[{}();=<>[\]]|=>|->|::|&&|\|\|/g) || []).length
        const hasCall   = /\b\w+\([^)]*\)/.test(t)
        const hasAssign = /\b\w+\s*[:=]\s*\S+/.test(t)

        const isCode = cmdStart
                    || (kwStart && symbols >= 2)
                    || symbols >= 5
                    || (symbols >= 3 && (hasCall || hasAssign) && t.length > 20)

        if (isCode) return "code"

        return "text"
    }

    // ==========================================
    // ===== إدارة العناصر المثبتة (Pinned) =====
    // ==========================================
    function loadPinned() {
        pinnedListModel.clear()
        try {
            const arr = JSON.parse(SettingsManager.clipboardPinnedJson || "[]")
            for (let i = 0; i < arr.length; i++) {
                const o = arr[i]
                pinnedListModel.append({
                    clipId:      o.clipId || ("pin_" + i),
                    content:     o.content || "",
                    isImage:     !!o.isImage,
                    imgPath:     o.imgPath || "",
                    contentType: o.contentType || detectContentType(o.content || "", !!o.isImage),
                    pinned:      true
                })
            }
        } catch (e) {
            console.warn("ClipboardService: Failed to parse pinned items", e)
        }
    }

    function savePinned() {
        let arr = []
        for (let i = 0; i < pinnedListModel.count; i++) {
            const item = pinnedListModel.get(i)
            arr.push({
                clipId:      item.clipId,
                content:     item.content,
                isImage:     item.isImage,
                imgPath:     item.imgPath,
                contentType: item.contentType
            })
        }
        SettingsManager.clipboardPinnedJson = JSON.stringify(arr)
    }

    // الصور تُطابق بـ clipId (مسار الصورة المثبتة يختلف عن مسار /tmp)
    function isPinned(content, clipId) {
        for (let i = 0; i < pinnedListModel.count; i++) {
            const p = pinnedListModel.get(i)
            if (p.isImage) {
                if (clipId && clipId !== "" && p.clipId === clipId) return true
            } else if (p.content === content && content !== "") {
                return true
            }
        }
        return false
    }

    function togglePin(itemObj) {
        for (let i = 0; i < pinnedListModel.count; i++) {
            const p = pinnedListModel.get(i)
            const match = itemObj.isImage
                          ? (!!itemObj.clipId && p.isImage && p.clipId === itemObj.clipId)
                          : (!p.isImage && p.content === itemObj.content && itemObj.content !== "")
            if (match) {
                if (p.isImage && p.imgPath.indexOf("/.cache/qs_pinned_") !== -1)
                    Quickshell.execDetached({ command: ["rm", "-f", p.imgPath] })
                pinnedListModel.remove(i)
                savePinned()
                syncPinnedFlags()
                return
            }
        }

        let finalImgPath = itemObj.imgPath || ""
        if (itemObj.isImage && finalImgPath !== "") {
            const permPath = Quickshell.env("HOME") + "/.cache/qs_pinned_" + itemObj.clipId + ".png"
            Quickshell.execDetached({ command: ["cp", "-f", finalImgPath, permPath] })
            finalImgPath = permPath
        }

        pinnedListModel.insert(0, {
            clipId:      itemObj.clipId || ("pin_" + Date.now()),
            content:     itemObj.content || "",
            isImage:     !!itemObj.isImage,
            imgPath:     finalImgPath,
            contentType: itemObj.contentType || detectContentType(itemObj.content || "", !!itemObj.isImage),
            pinned:      true
        })
        savePinned()
        syncPinnedFlags()
    }

    function syncPinnedFlags() {
        let targetIdx = 0
        for (let i = 0; i < clipModel.count; i++) {
            const it = clipModel.get(i)
            const pinnedNow = isPinned(it.content, it.clipId)
            clipModel.setProperty(i, "pinned", pinnedNow)
            if (pinnedNow) {
                if (i !== targetIdx)
                    clipModel.move(i, targetIdx, 1)
                targetIdx++
            }
        }
    }

    // ==========================================
    // ===== مراقب التحديث الحي (Real-time Watcher) =====
    // ==========================================
    Process {
        id: liveWatcher
        running: SettingsManager.clipboardHistory && !root.paused
        command: ["wl-paste", "--watch", "echo", "UPDATE"]
        stdout: SplitParser {
            onRead: data => {
                refreshTimer.restart()
            }
        }
    }

    Timer {
        id: refreshTimer
        interval: 180
        onTriggered: root.refresh()
    }

    // ==========================================
    // ===== العمليات الخلفية =====
    // ==========================================

    // جلب السجل من cliphist
    Process {
        id: fetchProc
        command: ["cliphist", "list"]
        stdout: SplitParser {
            onRead: data => {
                const line = data.toString().trim()
                if (line === "") return

                const tabIndex = line.indexOf("\t")
                if (tabIndex === -1) return

                const clipId  = line.substring(0, tabIndex).trim()
                const content = line.substring(tabIndex + 1).trim()

                if (content.startsWith("[[ binary data")) {
                    if (!SettingsManager.clipboardSaveImages) return
                    if (clipModel.count >= SettingsManager.clipboardMaxItems) return

                    const path = "/tmp/cliphist_prev_" + clipId + ".png"
                    root._tmpImages++

                    clipModel.append({
                        clipId:      clipId,
                        content:     content,
                        isImage:     true,
                        imgPath:     "",
                        contentType: "image",
                        pinned:      root.isPinned("", clipId)
                    })

                    decodeProc.createObject(root, {
                        command: [
                            "bash", "-c",
                            `[ -s "${path}" ] || cliphist decode ${clipId} > "${path}" 2>/dev/null`
                        ],
                        targetClipId: clipId,
                        outputPath:   path,
                        running:      true
                    })
                } else {
                    if (SettingsManager.clipboardIgnorePasswords) {
                        const t = content.trim()
                        const looksLikePassword =
                            t.length > 6 && t.length < 32 &&
                            !/\s/.test(t) &&
                            /[A-Z]/.test(t) &&
                            /[0-9]/.test(t) &&
                            /[^a-zA-Z0-9]/.test(t) &&
                            !/^(https?:\/\/|#)/.test(t)
                        if (looksLikePassword) return
                    }
                    if (clipModel.count >= SettingsManager.clipboardMaxItems) return

                    const cType = root.detectContentType(content, false)
                    if (cType === "link" || cType === "email") root._tmpLinks++
                    else if (cType === "code") root._tmpCodes++
                    else if (cType === "color") root._tmpColors++

                    clipModel.append({
                        clipId:      clipId,
                        content:     content,
                        isImage:     false,
                        imgPath:     "",
                        contentType: cType,
                        pinned:      root.isPinned(content, clipId)
                    })
                }
            }
        }
        onExited: {
            root.syncPinnedFlags()
            root.imagesCount = root._tmpImages
            root.linksCount  = root._tmpLinks
            root.codesCount  = root._tmpCodes
            root.colorsCount = root._tmpColors
            root.refreshed()
        }
    }

    // فك تشفير الصور (يبحث عن العنصر بـ clipId لتفادي تغيّر الفهارس بعد refresh)
    Component {
        id: decodeProc
        Process {
            property string targetClipId: ""
            property string outputPath: ""
            onExited: code => {
                if (code === 0) {
                    for (let i = 0; i < clipModel.count; i++) {
                        if (clipModel.get(i).clipId === targetClipId) {
                            clipModel.setProperty(i, "imgPath", outputPath)
                            break
                        }
                    }
                }
                destroy()
            }
        }
    }

    // نسخ عنصر من cliphist
    Process {
        id: copyProc
        property string selectedId: ""
        command: ["bash", "-c", "cliphist decode " + selectedId + " | wl-copy"]
        onExited: code => {
            if (code === 0) root.itemCopied(selectedId)
        }
    }

    // نسخ نص مباشر (للعناصر المثبتة)
    Process {
        id: copyTextProc
        property string rawText: ""
        command: ["wl-copy", "--", rawText]
    }

    // حذف عنصر مفرد من cliphist
    Component {
        id: deleteSingleComp
        Process {
            property string targetClipId: ""
            command: ["bash", "-c", `printf '%s\\t' "${targetClipId}" | cliphist delete 2>/dev/null || cliphist delete-query "${targetClipId}" 2>/dev/null`]
            onExited: {
                Quickshell.execDetached({ command: ["rm", "-f", "/tmp/cliphist_prev_" + targetClipId + ".png"] })
                destroy()
            }
        }
    }

    // مسح السجل كله مع الحفاظ على العناصر المثبتة
    Process {
        id: wipeProc
        command: ["bash", "-c", "cliphist wipe && rm -f /tmp/cliphist_prev_*.png"]
        onExited: {
            clipModel.clear()
            let imgs = 0, links = 0, codes = 0, colors = 0
            for (let i = 0; i < pinnedListModel.count; i++) {
                const p = pinnedListModel.get(i)
                clipModel.append({
                    clipId:      p.clipId,
                    content:     p.content,
                    isImage:     p.isImage,
                    imgPath:     p.imgPath,
                    contentType: p.contentType,
                    pinned:      true
                })
                if (p.contentType === "image") imgs++
                else if (p.contentType === "link" || p.contentType === "email") links++
                else if (p.contentType === "code") codes++
                else if (p.contentType === "color") colors++
            }
            root.imagesCount = imgs
            root.linksCount  = links
            root.codesCount  = codes
            root.colorsCount = colors
            root.wiped()
        }
    }

    // تفعيل/إيقاف محرك الحفظ (Daemon)
    Process {
        id: daemonProc
        running: false
        command: (SettingsManager.clipboardHistory && !root.paused)
            ? ["bash", "-c", "pgrep -f 'cliphist store' >/dev/null || wl-paste --watch cliphist store &"]
            : ["bash", "-c", "pkill -f 'cliphist store' 2>/dev/null; true"]
    }

    // تطبيق حد العناصر
    Process {
        id: trimProc
        running: false
        command: ["bash", "-c", "cliphist list | tail -n +" + (SettingsManager.clipboardMaxItems + 1) + " | awk '{print $1}' | xargs -I{} cliphist delete-query {} 2>/dev/null; true"]
    }

    // تطبيق مدة الاحتفاظ
    Process {
        id: retentionProc
        running: false
        command: {
            if (SettingsManager.clipboardRetention === "forever")
                return ["bash", "-c", "true"]

            var daysMap = { "1d": 1, "7d": 7, "30d": 30 }
            var days = daysMap[SettingsManager.clipboardRetention] || 0

            return ["bash", "-c",
                "cutoff=$(date -d '-" + days + " days' +%s 2>/dev/null || date -v-" + days + "d +%s)\n" +
                "cliphist list | awk -v c=$cutoff 'NR>c*100' | awk '{print $1}' | xargs -I{} cliphist delete-query {} 2>/dev/null; true"
            ]
        }
    }

    Process {
        id: clearOnExitProc
        running: false
        command: ["bash", "-c", "cliphist wipe && rm -f /tmp/cliphist_prev_*.png"]
    }

    // ==========================================
    // ===== الدوال العامة (Public API) =====
    // ==========================================
    function refresh() {
        root._tmpImages = 0
        root._tmpLinks  = 0
        root._tmpCodes  = 0
        root._tmpColors = 0

        if (!SettingsManager.clipboardHistory) {
            clipModel.clear()
            root.imagesCount = 0
            root.linksCount  = 0
            root.codesCount  = 0
            root.colorsCount = 0
            return
        }
        clipModel.clear()
        fetchProc.running = false
        fetchProc.running = true
    }

    function copy(clipId) {
        root.lastCopiedId = clipId
        copyProc.selectedId = clipId
        copyProc.running    = false
        copyProc.running    = true
    }

    function copyPinned(itemObj) {
        root.lastCopiedId = itemObj.clipId
        if (itemObj.isImage && itemObj.imgPath !== "") {
            Quickshell.execDetached({
                command: ["bash", "-c", `cat "${itemObj.imgPath}" | wl-copy --type image/png`]
            })
        } else {
            copyTextProc.rawText = itemObj.content
            copyTextProc.running = false
            copyTextProc.running = true
        }
        root.itemCopied(itemObj.clipId)
    }

    function deleteItem(clipId) {
        for (let i = 0; i < clipModel.count; i++) {
            if (clipModel.get(i).clipId === clipId) {
                const it = clipModel.get(i)
                if (it.contentType === "image") root.imagesCount = Math.max(0, root.imagesCount - 1)
                else if (it.contentType === "link" || it.contentType === "email") root.linksCount = Math.max(0, root.linksCount - 1)
                else if (it.contentType === "code") root.codesCount = Math.max(0, root.codesCount - 1)
                else if (it.contentType === "color") root.colorsCount = Math.max(0, root.colorsCount - 1)
                clipModel.remove(i)
                break
            }
        }
        deleteSingleComp.createObject(root, { targetClipId: clipId, running: true })
    }

    function openLink(url) {
        let targetUrl = url.trim()
        if (targetUrl.startsWith("www.")) targetUrl = "https://" + targetUrl
        else if (/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(targetUrl)) targetUrl = "mailto:" + targetUrl
        Quickshell.execDetached({ command: ["xdg-open", targetUrl] })
    }

    function ocrImage(imgPath) {
        if (!imgPath || imgPath === "") return
        Quickshell.execDetached({
            command: [
                "bash", "-c",
                `TEXT=$(tesseract "${imgPath}" stdout -l eng+ara 2>/dev/null || tesseract "${imgPath}" stdout 2>/dev/null); ` +
                `if [ -n "$(echo "$TEXT" | tr -d '[:space:]')" ]; then ` +
                `  printf '%s' "$TEXT" | wl-copy && notify-send -a 'Clipboard' -i edit-paste 'تم استخراج النص (OCR) 📝' "$TEXT"; ` +
                `else ` +
                `  notify-send -a 'Clipboard' -i dialog-warning 'لم يتم العثور على نص' 'الصورة لا تحتوي على نص واضح'; ` +
                `fi`
            ]
        })
    }

    function editImage(imgPath) {
        if (!imgPath || imgPath === "") return
        Quickshell.execDetached({
            command: [
                "bash", "-c",
                `if command -v satty >/dev/null 2>&1; then satty -f "${imgPath}"; ` +
                `elif command -v swappy >/dev/null 2>&1; then swappy -f "${imgPath}"; ` +
                `else notify-send -i dialog-warning 'المحرر غير متوفر' 'ثبّت satty أو swappy'; fi`
            ]
        })
    }

    function togglePause() {
        root.paused = !root.paused
        daemonProc.running = false
        daemonProc.running = true
    }

    function wipe() {
        wipeProc.running = false
        wipeProc.running = true
    }

    function clearHistory() {
        wipe()
    }

    // ==========================================
    // ===== مراقبة الإعدادات =====
    // ==========================================
    Connections {
        target: SettingsManager

        function onClipboardHistoryChanged() {
            daemonProc.running = false
            daemonProc.running = true
            root.refresh()
        }
        function onClipboardMaxItemsChanged() {
            trimProc.running = false
            trimProc.running = true
        }
        function onClipboardRetentionChanged() {
            retentionProc.running = false
            retentionProc.running = true
        }
        function onClipboardSaveImagesChanged()      { root.refresh() }
        function onClipboardIgnorePasswordsChanged() { root.refresh() }
        function on_ReadyChanged() {
            if (SettingsManager._ready)
                root.loadPinned()
        }
        function onSettingsReloaded() { root.loadPinned() }
        function onSettingsReset()    { root.loadPinned() }
    }

    Component.onCompleted: {
        loadPinned()
        retentionProc.running = true
        daemonProc.running = true
        refresh()
    }

    Component.onDestruction: {
        if (SettingsManager.clipboardClearOnExit)
            clearOnExitProc.running = true
    }
}