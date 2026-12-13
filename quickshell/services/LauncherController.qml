// LauncherController.qml
pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.services


Singleton {
    id: root


    // ══════════════════════════════════════════════════════════════
    // حالة الظهور
    // ══════════════════════════════════════════════════════════════
    property bool visible: false

    function show() { root.visible = true  }
    function hide() { root.visible = false }
    function toggle() { root.visible = !root.visible }


    // ══════════════════════════════════════════════════════════════
    // إعدادات العرض — مربوطة بـ SettingsManager
    // ══════════════════════════════════════════════════════════════
    property bool   isGridView:     SettingsManager.launcherIsGridView
    property int    columnCount:    SettingsManager.launcherColumnCount
    property bool   showFrequent:   SettingsManager.launcherShowFrequent
    property string sortMode:       SettingsManager.launcherSortMode
    property int    maxFrequent:    SettingsManager.launcherMaxFrequent
    property bool   showUsageBadge: SettingsManager.launcherShowUsageBadge
    property bool   animEnabled:    SettingsManager.launcherAnimationsEnabled
    property bool   showAppDesc:    SettingsManager.launcherShowAppDesc
    property int    iconSize:       SettingsManager.launcherIconSize
    property bool   closeOnLaunch:  SettingsManager.launcherCloseOnLaunch

    // مزامنة التغييرات إلى SettingsManager
    onIsGridViewChanged:   SettingsManager.launcherIsGridView   = isGridView
    onColumnCountChanged:  SettingsManager.launcherColumnCount  = columnCount
    onShowFrequentChanged: SettingsManager.launcherShowFrequent = showFrequent
    onSortModeChanged:     SettingsManager.launcherSortMode     = sortMode


    // ══════════════════════════════════════════════════════════════
    // نص البحث
    // ══════════════════════════════════════════════════════════════
    property string searchQuery: ""

    function clearSearch() { root.searchQuery = "" }

    // إعادة تعيين البحث عند الإغلاق
    onVisibleChanged: {
        if (!root.visible) root.searchQuery = ""
    }


    // ══════════════════════════════════════════════════════════════
    // بيانات الاستخدام (Usage Tracking)
    // ══════════════════════════════════════════════════════════════
    readonly property var usageCounts: {
        try   { return JSON.parse(SettingsManager.launcherUsageJson) || {} }
        catch(e) { return {} }
    }

    function bumpUsage(appId) {
        let current  = Object.assign({}, root.usageCounts)
        let prev     = current[appId] || { count: 0, last: 0 }
        current[appId] = { count: prev.count + 1, last: Date.now() }
        SettingsManager.launcherUsageJson = JSON.stringify(current)
    }


    // ══════════════════════════════════════════════════════════════
    // قائمة التطبيقات الأكثر استخداماً
    // ══════════════════════════════════════════════════════════════
    readonly property var frequentApps: {
        const u = root.usageCounts
        return [...DesktopEntries.applications.values]
            .filter(a => (u[a.id]?.count || 0) > 0)
            .sort((a, b) => (u[b.id]?.count || 0) - (u[a.id]?.count || 0))
            .slice(0, root.maxFrequent)
    }


    // ══════════════════════════════════════════════════════════════
    // قائمة التطبيقات المفلترة والمرتبة
    // ══════════════════════════════════════════════════════════════
    readonly property var filteredApps: {
        const q     = root.searchQuery.trim().toLowerCase()
        const all   = [...DesktopEntries.applications.values]
        const usage = root.usageCounts

        let list = all.map(app => {
            const stats = usage[app.id] || { count: 0, last: 0 }
            let score   = 0
            if (q !== "") {
                const name = (app.name    || "").toLowerCase()
                const desc = (app.comment || "").toLowerCase()
                if      (name === q)         score = 10000
                else if (name.startsWith(q)) score = 5000
                else if (name.includes(q))   score = 1000
                else if (desc.includes(q))   score = 200
                else return null
            }
            return { app, count: stats.count || 0, last: stats.last || 0, score }
        }).filter(Boolean)

        list.sort((a, b) => {
            if (a.score !== b.score)                             return b.score - a.score
            if (root.sortMode === "usage")  return b.count - a.count
            if (root.sortMode === "recent") return b.last  - a.last
            return (a.app.name || "").localeCompare(b.app.name || "")
        })

        return list.map(i => i.app)
    }


    // ══════════════════════════════════════════════════════════════
    // تنفيذ تطبيق
    // ══════════════════════════════════════════════════════════════
    function launchApp(app) {
        root.bumpUsage(app.id)
        app.execute()
        if (root.closeOnLaunch) root.hide()
    }


    // ══════════════════════════════════════════════════════════════
    // حسابات مساعدة
    // ══════════════════════════════════════════════════════════════
    function iconSizeForCell(cellWidth) {
        const base = Math.min(Math.floor(cellWidth * 0.50), 88)
        const s    = root.iconSize
        return s === 0 ? base * 0.7
             : s === 1 ? base * 0.85
             : s === 3 ? Math.min(base * 1.1, 96)
             :           base
    }

    function listAnimDelay(index)  {
        return root.animEnabled ? Math.min(index * 12, 280) : 0
    }

    function gridAnimDelay(index) {
        return root.animEnabled ? Math.min(index * 16, 380) : 0
    }
}