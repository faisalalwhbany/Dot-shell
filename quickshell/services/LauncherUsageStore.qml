// LauncherUsageStore.qml
pragma Singleton
import QtQuick
import Quickshell
import qs.services

Singleton {
    id: root

    readonly property var counts: {
        try { return JSON.parse(SettingsManager.launcherUsageJson) || {} }
        catch(e) { return {} }
    }

    function bump(appId) {
        let current = Object.assign({}, root.counts)
        let prev    = current[appId] || { count: 0, last: 0 }
        current[appId] = { count: prev.count + 1, last: Date.now() }
        SettingsManager.launcherUsageJson = JSON.stringify(current)
    }

    function remove(appId) {
        if (!appId || !root.counts[appId]) return
        let current = Object.assign({}, root.counts)
        delete current[appId]
        SettingsManager.launcherUsageJson = JSON.stringify(current)
    }

    function clearAll() {
        SettingsManager.launcherUsageJson = "{}"
    }
}