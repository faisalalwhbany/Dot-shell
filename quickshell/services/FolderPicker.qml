// FolderPicker.qml
pragma Singleton
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import qs.themes 1.0


Singleton {
    id: folderPicker

    property bool   isOpen:      false
    property string currentPath: "/home"
    property string inputText:   ""

    // callback يُستدعى عند اختيار مجلد
    property var onSelected: null

    function open(initialPath) {
        currentPath = initialPath
        inputText   = initialPath
        isOpen      = true
        listDir(initialPath)
    }

    function close() {
        isOpen = false
    }

    function listDir(path) {
        folderLister.command = [
            "bash", "-c",
            "ls -A --group-directories-first '" + path + "' 2>/dev/null | head -200"
        ]
        folderLister.running = false
        folderLister.running = true
    }

    function goUp() {
        const parts = currentPath.split("/").filter(p => p !== "")
        if (parts.length === 0) return
        parts.pop()
        const newPath = parts.length === 0 ? "/" : "/" + parts.join("/")
        currentPath   = newPath
        inputText     = newPath
        listDir(newPath)
    }

    function selectCurrent() {
        if (onSelected) onSelected(currentPath)
        close()
    }

    // ===== Processes =====
    Process {
        id: folderLister
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split('\n').filter(l => l !== "")
                typeChecker.command = [
                    "bash", "-c",
                    "for f in " + lines.map(l =>
                        "'" + folderPicker.currentPath + "/" + l + "'"
                    ).join(" ") + "; do [ -d \"$f\" ] && echo \"d:$(basename $f)\" || echo \"f:$(basename $f)\"; done"
                ]
                typeChecker.running = false
                typeChecker.running = true
            }
        }
    }

    Process {
        id: typeChecker
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split('\n').filter(l => l !== "")
                entriesModel.clear()
                lines.forEach(l => entriesModel.append({
                    name:  l.substring(2),
                    isDir: l.startsWith("d:")
                }))
            }
        }
    }

    property alias entries: entriesModel

    ListModel { id: entriesModel }
}
