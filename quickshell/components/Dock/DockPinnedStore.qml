pragma Singleton
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property string filePath: (Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")) + "/quickshell/dock_pinned.json"

    property string _pinnedJson: "[]"
    property var    pinnedApps:  []
    property bool   _ready:      false
    property bool   _isSaving:   false
    property bool   _dirty:      false

    FileView {
        id: pinnedFile
        path: root.filePath
        blockLoading: true
        atomicWrites: true
        watchChanges: false

        onLoaded: {
            root._load()
            root._ready = true
        }
        onLoadFailed: error => {
            root._load()
            root._ready = true
            if (error === FileViewError.FileNotFound) {
                root._flushSave()
            } else {
                console.warn("DockPinned: failed to load", path, "error:", error)
            }
        }
        onSaved: {
            root._isSaving = false
            if (root._dirty)
                root._flushSave()
        }
        onSaveFailed: error => {
            root._isSaving = false
            console.warn("DockPinned: failed to save", path, "error:", error)
        }

        JsonAdapter {
            id: adapter
            property alias pinnedJson: root._pinnedJson
        }
    }

    Component.onCompleted: {
        if (pinnedFile.loaded && !root._ready) {
            root._load()
            root._ready = true
        }
    }

    Component.onDestruction: {
        if (root._ready && root._dirty)
            root._flushSave()
    }

    function _load() {
        let arr = []
        try { arr = JSON.parse(_pinnedJson) } catch (e) {}
        pinnedApps = Array.isArray(arr) ? arr : []
    }

    function _flushSave() {
        if (root._isSaving) {
            root._dirty = true
            return
        }
        root._isSaving = true
        root._dirty = false
        pinnedFile.writeAdapter()
    }

    function _save() {
        _pinnedJson = JSON.stringify(pinnedApps)
        if (root._ready)
            _flushSave()
    }

    function isPinned(appId): bool {
        return pinnedApps.some(a => a.appId === appId)
    }

    function pin(appId, iconName, exec) {
        if (isPinned(appId)) return
        pinnedApps = [...pinnedApps, { appId, iconName, exec }]
        _save()
    }

    function unpin(appId) {
        if (!isPinned(appId)) return
        pinnedApps = pinnedApps.filter(a => a.appId !== appId)
        _save()
    }

    function togglePin(appId, iconName, exec) {
        isPinned(appId) ? unpin(appId) : pin(appId, iconName, exec)
    }

    function movePin(appId, toIndex) {
        let arr = pinnedApps.slice()
        const fromIndex = arr.findIndex(p => p.appId === appId)
        if (fromIndex === -1 || fromIndex === toIndex) return
        const [item] = arr.splice(fromIndex, 1)
        const clamped = Math.max(0, Math.min(toIndex, arr.length))
        arr.splice(clamped, 0, item)
        pinnedApps = arr
        _save()
    }
}