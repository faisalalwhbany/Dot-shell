// M3FolderAppsModel.qml
// طبقة منطق إدارة التطبيقات: المزامنة مع قاعدة بيانات سطح المكتب، الإضافة،
// الحذف، إعادة الترتيب، الفرز، وتشغيل التطبيقات. لا يحتوي على أي واجهة
// بصرية، ويُستخدم كخاصية داخل M3AppFolderWidget.qml.
import QtQuick
import Quickshell
import Quickshell.Io

QtObject {
    id: appsLogic

    required property var ownerRoot
    required property var folderAppsModel     // ListModel يُمرَّر من الملف الرئيسي
    required property var availableAppsModel  // ListModel يُمرَّر من الملف الرئيسي

    function getSystemApps() {
        if (typeof DesktopEntries !== "undefined" && DesktopEntries.applications) {
            return DesktopEntries.applications.values
        }
        return []
    }

    function _sortApps(list) {
        const r = ownerRoot
        const mode = r.sortMode
        let out = list.slice()

        if (mode === 1) {
            out.sort((a, b) => a.name.localeCompare(b.name, "ar"))
        } else if (mode === 2) {
            out.sort((a, b) => {
                const ta = r.appLastUsed[a.id] || 0
                const tb = r.appLastUsed[b.id] || 0
                return tb - ta
            })
        } else if (mode === 3) {
            out.sort((a, b) => {
                const ca = r.appUsageCounts[a.id] || 0
                const cb = r.appUsageCounts[b.id] || 0
                return cb - ca
            })
        }
        // mode === 0 → يدوي، يحافظ على ترتيب folderAppIds كما هو

        if (r.reverseOrder) out.reverse()
        return out
    }

    function syncFolderApps() {
        const r = ownerRoot
        folderAppsModel.clear()
        if (r.folderAppIds.length === 0) return

        const allApps = getSystemApps()
        let entries = []

        for (const id of r.folderAppIds) {
            const cleanId = String(id).trim()
            const appInfo = allApps.find(app => String(app.id).trim() === cleanId)
            if (appInfo) {
                entries.push({
                    id: appInfo.id,
                    name: appInfo.name,
                    icon: appInfo.icon || "application-x-executable",
                    genericName: appInfo.genericName || ""
                })
            } else {
                entries.push({
                    id: id,
                    name: id.replace(".desktop", ""),
                    icon: "application-x-executable",
                    genericName: "",
                    missing: true
                })
            }
        }

        entries = _sortApps(entries)
        for (const e of entries) {
            folderAppsModel.append({
                id: e.id,
                name: e.name,
                icon: e.icon,
                genericName: e.genericName || "",
                missing: !!e.missing
            })
        }
    }

    // ملاحظة إصلاح: الاستدعاءات أدناه كانت تمرّر `r._searchFieldText()` وهي
    // دالة غير موجودة أصلاً على root (بقيّة من إعادة هيكلة سابقة)، فكانت
    // تفشل بصمت وتمنع تحديث قائمة "التطبيقات المتاحة" تماماً بعد كل إضافة
    // أو حذف. الإصلاح: نستخدم root.currentSearchText (خاصية حقيقية محدَّثة
    // مباشرة من حقل البحث في M3AddAppsOverlay.qml) بدل الدالة الوهمية.
    function removeApp(appId) {
        const r = ownerRoot
        const index = r.folderAppIds.indexOf(appId)
        if (index !== -1) {
            var newIds = [...r.folderAppIds]
            newIds.splice(index, 1)
            r.folderAppIds = newIds
            r.updateAvailableAppsList(r.currentSearchText)
            r.appRemoved(appId)
        }
    }

    function requestRemoveApp(appId, appName) {
        const r = ownerRoot
        if (!r.confirmBeforeDelete) {
            removeApp(appId)
            r.showStatus("تمت إزالة " + appName)
            return
        }
        r.openDeleteConfirm(appId, appName)
    }

    function addApp(appId) {
        const r = ownerRoot
        if (r.folderAppIds.includes(appId)) return
        var newIds = [...r.folderAppIds]
        newIds.push(appId)
        r.folderAppIds = newIds
        r.updateAvailableAppsList(r.currentSearchText)
        r.appAdded(appId)
    }

    function moveApp(fromIndex, toIndex) {
        const r = ownerRoot
        if (fromIndex === toIndex) return
        if (fromIndex < 0 || fromIndex >= folderAppsModel.count) return
        if (toIndex < 0 || toIndex >= folderAppsModel.count) return

        var newIds = [...r.folderAppIds]
        const moved = newIds.splice(fromIndex, 1)[0]
        newIds.splice(toIndex, 0, moved)

        // التبديل اليدوي ينقل تلقائياً لوضع الترتيب اليدوي كي لا يُعاد الفرز فوراً
        r.sortMode = 0

        // تحديث الـ ListModel مباشرة دون تدمير العناصر أثناء السحب
        r._isReordering = true
        try {
            folderAppsModel.move(fromIndex, toIndex, 1)
            r.folderAppIds = newIds
        } finally {
            r._isReordering = false
        }
    }

    function updateAvailableAppsList(searchText) {
        const r = ownerRoot
        availableAppsModel.clear()
        const allApps = getSystemApps()
        const searchLower = (searchText || "").toLowerCase()

        let matches = []
        for (let i = 0; i < allApps.length; i++) {
            const app = allApps[i]
            if (!app.name) continue
            if (app.noDisplay) continue
            if (r.folderAppIds.includes(app.id)) continue

            if (searchLower === "" || app.name.toLowerCase().includes(searchLower)
                    || (app.genericName && app.genericName.toLowerCase().includes(searchLower))) {
                matches.push({ id: app.id, name: app.name, icon: app.icon || "application-x-executable", genericName: app.genericName || "" })
            }
        }

        matches = matches.slice().sort((a, b) => a.name.localeCompare(b.name, "ar"))
        for (const m of matches) {
            availableAppsModel.append(m)
        }
    }

    function recordUsage(appId) {
        const r = ownerRoot
        var counts = Object.assign({}, r.appUsageCounts)
        counts[appId] = (counts[appId] || 0) + 1
        r.appUsageCounts = counts

        var last = Object.assign({}, r.appLastUsed)
        last[appId] = Date.now()
        r.appLastUsed = last

        if (r.sortMode === 2 || r.sortMode === 3) syncFolderApps()
    }

    property Process launchProc: Process {
        running: false
        onExited: (code) => {
            if (code !== 0) ownerRoot.showStatus("فشل تشغيل التطبيق")
        }
    }

    function launchApp(appId) {
        const r = ownerRoot
        const allApps = getSystemApps()
        const appInfo = allApps.find(app => app.id === appId)

        if (!appInfo) {
            r.showStatus("لم يتم العثور على التطبيق")
            return
        }

        if (typeof appInfo.execute === "function") {
            appInfo.execute()
        } else if (typeof appInfo.launch === "function") {
            appInfo.launch()
        } else if (appInfo.execString) {
            let cmd = appInfo.execString.replace(/%[a-zA-Z]/g, "").trim()
            launchProc.command = ["/bin/sh", "-c", cmd]
            launchProc.running = true
        } else {
            r.showStatus("تعذّر تشغيل هذا التطبيق")
            return
        }

        recordUsage(appId)
        r.appLaunched(appId)
        if (r.closeOnLaunch) r.isExpanded = false
    }
}