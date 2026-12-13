// DesktopIconsLogic.qml
// كل المنطق البرمجي لأيقونات سطح المكتب (بدون أي واجهة عرض)
//
// ── تعديل إصلاح الفليكر مع تعدد الشاشات + خيار إظهار الأيقونات على كل الشاشات ──
// 1) registerHostItem/unregisterHostItem بدل الكتابة المباشرة على hostItem،
//    مع دعم isPrimary لضمان أن الشاشة الأساسية هي دائماً المرجع الثابت
//    لحسابات المواضع (findNearestFreeSpot / arrangeIconsAligned...)، بصرف
//    النظر عن ترتيب اكتمال تحميل الشاشات الأخرى.
// 2) المؤقتات الدورية (فحص سطح المكتب / حالة المجلدات الفارغة / السلة)
//    مركزية هنا فتعمل مرة واحدة فقط بصرف النظر عن عدد نسخ DesktopIconsLayer
//    (نسخة واحدة لكل شاشة عند تفعيل "إظهار على كل الشاشات").
// 3) خاصية جديدة قابلة للحفظ: desktopIconsOnAllScreens (تتحكم بها
//    DesktopBackground.qml لتقرر إن كانت طبقة الأيقونات تُنشأ على كل شاشة
//    أو فقط على الشاشة الأساسية).
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.services

Singleton {
    id: logic

    property Item hostItem: null

    // ── قائمة كل نسخ DesktopIconsLayer المسجّلة (نسخة واحدة لكل شاشة) ──
    // hostItem يبقى دائماً النسخة "الأساسية" (isPrimary=true) إن وُجدت،
    // وإلا أول نسخة سُجّلت؛ إن أُزيلت، ننتقل للتالية في القائمة.
    property var _registeredHosts: []
    property Item _primaryHost: null

    function registerHostItem(item, isPrimary) {
        if (!item) return
        if (_registeredHosts.indexOf(item) === -1) {
            _registeredHosts.push(item)
        }
        if (isPrimary === true) {
            _primaryHost = item
            hostItem = item
        } else if (!hostItem) {
            hostItem = item
        }
    }

    function unregisterHostItem(item) {
        if (!item) return
        const idx = _registeredHosts.indexOf(item)
        if (idx !== -1) _registeredHosts.splice(idx, 1)
        if (_primaryHost === item) _primaryHost = null
        if (hostItem === item) {
            hostItem = _primaryHost ? _primaryHost : (_registeredHosts.length > 0 ? _registeredHosts[0] : null)
        }
    }

    // ── إظهار الأيقونات على كل الشاشات المتصلة (بدل الشاشة الأساسية فقط) ──
    property alias desktopIconsOnAllScreens: adapter.showOnAllScreens
    function setIconsOnAllScreens(enabled) {
        adapter.showOnAllScreens = enabled === true
    }
    function toggleIconsOnAllScreens() {
        adapter.showOnAllScreens = !adapter.showOnAllScreens
    }

    property string storagePath: Quickshell.env("HOME") + "/.config/quickshell/desktop_icons.json"
    property string desktopFolderPath: Quickshell.env("HOME") + "/Desktop"

    property alias icons: adapter.icons
    property alias iconSize: adapter.iconSize
    property alias currentAlignSide: adapter.currentAlignSide

    property bool iconsLoaded: false
    property bool trashEmpty: true
    readonly property real minIconSize: 64
    readonly property real maxIconSize: 160
    property bool _isPasting: false

    property string draggedIconName: ""
    property real draggedOriginX: 0
    property real draggedOriginY: 0
    property string swapTargetName: ""
    property real swapTargetOriginX: 0
    property real swapTargetOriginY: 0
    property real swapTargetDisplacedX: 0
    property real swapTargetDisplacedY: 0

    property var clipboardIcon: null
    property bool clipboardIsCut: false

    // ── فحوصات دورية موحدة (نُقلت من DesktopIconsLayer لتعمل مرة واحدة فقط) ──
    // تعمل فقط عند وجود مضيف مسجَّل وتحميل الأيقونات، بصرف النظر عن عدد الشاشات.
    property Timer _trashRefreshLoopTimer: Timer {
        interval: 15000
        running: logic.iconsLoaded && logic.hostItem !== null
        repeat: true
        triggeredOnStart: true
        onTriggered: logic.refreshTrashState()
    }

    property Timer _folderEmptyLoopTimer: Timer {
        interval: 2000
        running: logic.iconsLoaded && logic.hostItem !== null
        repeat: true
        onTriggered: logic.refreshFolderEmptyStates()
    }

    property Timer _desktopScanLoopTimer: Timer {
        interval: 2000
        running: logic.iconsLoaded && logic.hostItem !== null
        repeat: true
        onTriggered: logic.scanDesktopFolder()
    }

    // ── مراقب حافظة النظام لإظهار/إخفاء زر اللصق ──
    property bool _hasSystemClipboardContent: false
    property Timer systemClipboardWatcher: Timer {
        interval: 1500
        running: true
        repeat: true
        onTriggered: {
            checkSystemClipboardProcess.running = false
            checkSystemClipboardProcess.running = true
        }
    }

    property Process checkSystemClipboardProcess: Process {
        id: checkClip
        command: ["sh", "-c",
            "if command -v wl-paste >/dev/null 2>&1; then " +
            "if wl-paste -l 2>/dev/null | grep -qE 'x-special/gnome-copied-files|text/uri-list'; then echo YES; else echo NO; fi; " +
            "elif command -v xclip >/dev/null 2>&1; then " +
            "if xclip -selection clipboard -o -t TARGETS 2>/dev/null | grep -qE 'x-special/gnome-copied-files|text/uri-list'; then echo YES; else echo NO; fi; " +
            "else echo NO; fi"
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                logic._hasSystemClipboardContent = this.text.trim() === "YES"
            }
        }
    }

    property string emptyFolderIconName: "folder"
    property string fullFolderIconName: "folder-open"

    signal trashEmptied()

    function _commit(list) {
        adapter.icons = list
    }

    property Timer _writeDebounce: Timer {
        interval: 400
        onTriggered: fileView.writeAdapter()
    }

    property FileView fileView: FileView {
        id: fileView
        path: logic.storagePath
        watchChanges: true
        onFileChanged: reload()
        onAdapterUpdated: logic._writeDebounce.restart()
        onLoaded: {
            logic.iconsLoaded = true
            logic.ensureTrashIconExists()
            logic.migrateFileIconNames()
            logic.migrateRunInTerminalFlag()
        }
        onLoadFailed: (error) => {
            if (error === FileViewError.FileNotFound) {
                setText(JSON.stringify({ icons: [] }, null, 2))
            }
            logic.iconsLoaded = true
            logic.ensureTrashIconExists()
            logic.migrateFileIconNames()
            logic.migrateRunInTerminalFlag()
        }

        JsonAdapter {
            id: adapter
            property var icons: []
            property real iconSize: 88
            property string currentAlignSide: "left"
            property bool showOnAllScreens: true
        }
    }

    signal filePropertiesReady(var info)

    property Process filePropertiesProcess: Process {
        id: propsProc
        property string targetPath: ""
        property bool targetIsDir: false
        command: ["sh", "-c",
            "p=" + JSON.stringify(targetPath) + "; " +
            "if [ ! -e \"$p\" ]; then echo 'NOTFOUND'; exit 0; fi; " +
            "sz=$(du -sb \"$p\" 2>/dev/null | cut -f1); " +
            "cnt=''; " +
            "if [ -d \"$p\" ]; then cnt=$(find \"$p\" -mindepth 1 2>/dev/null | wc -l); fi; " +
            "perm=$(stat -c '%A' \"$p\" 2>/dev/null); " +
            "owner=$(stat -c '%U' \"$p\" 2>/dev/null); " +
            "grp=$(stat -c '%G' \"$p\" 2>/dev/null); " +
            "mtime=$(stat -c '%y' \"$p\" 2>/dev/null); " +
            "ctime=$(stat -c '%w' \"$p\" 2>/dev/null); " +
            "[ \"$ctime\" = '-' ] && ctime=$(stat -c '%z' \"$p\" 2>/dev/null); " +
            "mime=$(file --mime-type -b \"$p\" 2>/dev/null); " +
            "echo \"OK|$sz|$cnt|$perm|$owner|$grp|$mtime|$ctime|$mime\""
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                const text = this.text.trim()
                if (text === "NOTFOUND" || text.length === 0) {
                    logic.filePropertiesReady({ found: false })
                    return
                }
                const parts = text.split("|")
                logic.filePropertiesReady({
                    found: true,
                    sizeBytes: parseInt(parts[1]) || 0,
                    itemCount: parts[2] !== undefined ? parts[2] : "",
                    permissions: parts[3] || "",
                    owner: parts[4] || "",
                    group: parts[5] || "",
                    modified: parts[6] || "",
                    created: parts[7] || "",
                    mimeType: parts[8] || ""
                })
            }
        }
    }

    function fetchFileProperties(path, isDir) {
        filePropertiesProcess.targetPath = path
        filePropertiesProcess.targetIsDir = isDir
        filePropertiesProcess.running = false
        filePropertiesProcess.running = true
    }

    function formatFileSize(bytes) {
        if (bytes === 0) return "0 بايت"
        const units = ["بايت", "كيلوبايت", "ميجابايت", "جيجابايت", "تيرابايت"]
        let i = 0
        let size = bytes
        while (size >= 1024 && i < units.length - 1) { size /= 1024; i++ }
        return (i === 0 ? size : size.toFixed(2)) + " " + units[i]
    }

    function reloadFromDisk() { fileView.reload() }

    property Process trashCheckProcess: Process {
        command: ["sh", "-c", "ls -A ~/.local/share/Trash/files 2>/dev/null | head -c 1"]
        stdout: StdioCollector {
            onStreamFinished: {
                logic.trashEmpty = this.text.length === 0
            }
        }
    }

    function refreshTrashState() {
        trashCheckProcess.running = false
        trashCheckProcess.running = true
    }

    function ensureTrashIconExists() {
        if (!logic.iconsLoaded) return
        refreshTrashState()
        const exists = icons.some(i => i.isTrash === true)
        if (exists) return
        const freeSpot = findNearestFreeSpot(20, 20, null)
        const list = icons.slice()
        list.push({ name: "سلة المهملات", isTrash: true, x: freeSpot.x, y: freeSpot.y, dateAdded: 0 })
        _commit(list)
    }

    function openSystemTrash() {
        Quickshell.execDetached(["sh", "-c",
            "gio open trash:/// 2>/dev/null || nautilus trash:/// 2>/dev/null || " +
            "dolphin trash:/ 2>/dev/null || nemo trash:/// 2>/dev/null || " +
            "pcmanfm trash:/// 2>/dev/null || thunar trash:/// 2>/dev/null || xdg-open trash:/// 2>/dev/null"
        ])
    }

    function emptyTrash() {
        Quickshell.execDetached(["sh", "-c",
            "gio trash --empty 2>/dev/null || rm -rf ~/.local/share/Trash/files/* ~/.local/share/Trash/info/* 2>/dev/null"
        ])
        trashEmptied()
        trashEmptyRefreshTimer.restart()
    }

    property Timer trashEmptyRefreshTimer: Timer {
        interval: 500
        onTriggered: logic.refreshTrashState()
    }

    function restoreFromTrash() { openSystemTrash() }

    function moveToRealTrash(path) {
        if (!path) return
        Quickshell.execDetached(["sh", "-c",
            "gio trash " + JSON.stringify(path) + " 2>/dev/null " +
            "|| kioclient5 move " + JSON.stringify(path) + " trash:/ 2>/dev/null " +
            "|| mv " + JSON.stringify(path) + " ~/.local/share/Trash/files/ 2>/dev/null"
        ])
        trashEmptyRefreshTimer.restart()
    }

    signal folderDeleteConfirmationNeeded(string name, string path, int itemCount)

    property Process folderEmptyCheckProcess: Process {
        id: emptyCheckProc
        property string checkPath: ""
        property string checkName: ""
        command: ["sh", "-c", "find " + JSON.stringify(checkPath) + " -mindepth 1 2>/dev/null | wc -l"]
        stdout: StdioCollector {
            onStreamFinished: {
                const count = parseInt(this.text.trim()) || 0
                if (count > 0) {
                    logic.folderDeleteConfirmationNeeded(emptyCheckProc.checkName, emptyCheckProc.checkPath, count)
                } else {
                    logic._finalizeDeleteToTrash(emptyCheckProc.checkName, emptyCheckProc.checkPath)
                }
            }
        }
    }

    function requestDeleteToTrash(name, path, isFolder) {
        if (!path) {
            removeIcon(name)
            return
        }
        if (isFolder === true) {
            emptyCheckProc.checkPath = path
            emptyCheckProc.checkName = name
            emptyCheckProc.running = false
            emptyCheckProc.running = true
        } else {
            _finalizeDeleteToTrash(name, path)
        }
    }

    function _finalizeDeleteToTrash(name, path) {
        moveToRealTrash(path)
        removeIcon(name)
    }

    function confirmFolderDelete(name, path) {
        _finalizeDeleteToTrash(name, path)
    }

    function _iconNameForFile(name) {
        const ext = _fileExtension(name)
        const map = {
            "png": "image-x-generic", "jpg": "image-x-generic", "jpeg": "image-x-generic",
            "gif": "image-x-generic", "bmp": "image-x-generic", "svg": "image-x-generic",
            "webp": "image-x-generic", "ico": "image-x-generic", "tiff": "image-x-generic",
            "pdf": "application-pdf",
            "doc": "x-office-document", "docx": "x-office-document", "odt": "x-office-document", "rtf": "x-office-document",
            "xls": "x-office-spreadsheet", "xlsx": "x-office-spreadsheet", "ods": "x-office-spreadsheet", "csv": "x-office-spreadsheet",
            "ppt": "x-office-presentation", "pptx": "x-office-presentation", "odp": "x-office-presentation",
            "mp3": "audio-x-generic", "wav": "audio-x-generic", "flac": "audio-x-generic", "ogg": "audio-x-generic", "m4a": "audio-x-generic",
            "mp4": "video-x-generic", "mkv": "video-x-generic", "webm": "video-x-generic", "avi": "video-x-generic", "mov": "video-x-generic",
            "zip": "package-x-generic", "tar": "package-x-generic", "gz": "package-x-generic",
            "rar": "package-x-generic", "7z": "package-x-generic", "xz": "package-x-generic",
            "txt": "text-x-generic", "md": "text-x-generic", "log": "text-x-generic",
            "sh": "text-x-script", "py": "text-x-script", "js": "text-x-script", "qml": "text-x-script",
            "c": "text-x-script", "cpp": "text-x-script", "h": "text-x-script",
            "json": "application-json", "xml": "text-x-generic", "html": "text-html", "css": "text-css"
        }
        return map[ext] || "text-x-generic"
    }

    // ── تشغيل أمر تطبيق مع تسجيل الاستخدام إن كان مرتبطًا بـ appId حقيقي ──
    function _sanitizeExecTokens(exec) {
        const arr = Array.isArray(exec) ? exec : [exec]
        return arr
            .map(tok => String(tok).replace(/%[uUfFick]/g, "").trim())
            .filter(tok => tok.length > 0)
    }

    function launchExec(exec, runInTerminal, appId) {
        if (!exec || exec.length === 0) return
        const cleanExec = _sanitizeExecTokens(exec)
        if (cleanExec.length === 0) return

        if (appId) LauncherUsageStore.bump(appId)

        const cmdStr = cleanExec.join(" ")
        if (runInTerminal === true) {
            Quickshell.execDetached(["sh", "-c",
                "for t in kitty alacritty foot wezterm gnome-terminal konsole xfce4-terminal xterm; do " +
                "command -v \"$t\" >/dev/null 2>&1 && exec \"$t\" -e sh -c " + JSON.stringify(cmdStr) + "; done"
            ])
        } else {
            Quickshell.execDetached(cleanExec)
        }
    }
    // دالة جديدة: تشغيل تطبيق فعلي عبر appId (نفس آلية الدوك واللانشر)
    function launchApp(appId, fallbackExec, fallbackRunInTerminal) {
        if (appId) {
            const app = DesktopEntries.byId(appId)
            if (app) {
                LauncherUsageStore.bump(appId)
                app.execute()
                return
            }
        }
        // احتياطي فقط لو لم يوجد appId أو لم يُعثر على التطبيق
        launchExec(fallbackExec, fallbackRunInTerminal, appId)
    }

    function migrateFileIconNames() {
        let changed = false
        const updated = icons.map(i => {
            if (i.isFile === true) {
                const correctIcon = _iconNameForFile(i.name)
                if (i.iconName !== correctIcon) {
                    changed = true
                    return Object.assign({}, i, { iconName: correctIcon })
                }
            }
            return i
        })
        if (changed) _commit(updated)
    }

    function migrateRunInTerminalFlag() {
        let changed = false
        const updated = icons.map(i => {
            if (i.runInTerminal === undefined && i.exec && i.exec.length > 0 && !i.isFolder && !i.isFile && !i.isTrash) {
                const app = DesktopEntries.applications.values.find(a =>
                    JSON.stringify(a.command) === JSON.stringify(i.exec))
                if (app) {
                    changed = true
                    return Object.assign({}, i, { runInTerminal: app.runInTerminal === true })
                }
            }
            return i
        })
        if (changed) _commit(updated)
    }

    function _isImageFile(name) {
        const ext = _fileExtension(name)
        return ["png", "jpg", "jpeg", "gif", "bmp", "webp", "svg", "ico", "tiff"].indexOf(ext) !== -1
    }

    function addIcon(entry) {
        let defaultX = 20, defaultY = 20
        if (currentAlignSide === "right" && entry.x === undefined) {
            defaultX = Math.max(4, hostItem.width - iconSize - 20)
        }
        const desiredX = entry.x !== undefined ? entry.x : defaultX
        const desiredY = entry.y !== undefined ? entry.y : defaultY
        const freeSpot = findNearestFreeSpot(desiredX, desiredY, null)
        const list = icons.slice()
        list.push({
            name: entry.name || "",
            iconName: entry.iconName || "",
            iconSource: entry.iconSource || "",
            exec: entry.exec || [],
            isFolder: entry.isFolder === true,
            isFile: entry.isFile === true,
            path: entry.path || "",
            x: freeSpot.x,
            y: freeSpot.y,
            dateAdded: entry.dateAdded !== undefined ? entry.dateAdded : Date.now(),
            appId: entry.appId || null
        })
        _commit(list)
    }

    function removeIcon(name) {
        _commit(icons.filter(i => i.name !== name || i.isTrash === true))
    }

    function renameIcon(oldName, newName) {
        if (!newName || newName.trim().length === 0) return
        const trimmed = newName.trim()
        if (trimmed === oldName) return

        const info = icons.find(i => i.name === oldName && i.isTrash !== true)
        if (!info) return

        if ((info.isFolder === true || info.isFile === true) && info.path) {
            const parts = info.path.split("/")
            parts[parts.length - 1] = trimmed
            const newPath = parts.join("/")
            renameWorkerProcess.oldPath = info.path
            renameWorkerProcess.newPath = newPath
            renameWorkerProcess.oldName = oldName
            renameWorkerProcess.newName = trimmed
            renameWorkerProcess.running = false
            renameWorkerProcess.running = true
        } else {
            _commit(icons.map(i => (i.name === oldName && i.isTrash !== true)
                ? Object.assign({}, i, { name: trimmed }) : i))
        }
    }

    property Process renameWorkerProcess: Process {
        id: renameWorker
        property string oldPath: ""
        property string newPath: ""
        property string oldName: ""
        property string newName: ""
        command: ["sh", "-c", "mv " + JSON.stringify(oldPath) + " " + JSON.stringify(newPath) + " 2>/dev/null; echo $?"]
        stdout: StdioCollector {
            onStreamFinished: {
                const success = this.text.trim() === "0"
                if (success) {
                    logic._commit(logic.icons.map(i => (i.name === renameWorker.oldName && i.isTrash !== true)
                        ? Object.assign({}, i, { name: renameWorker.newName, path: renameWorker.newPath }) : i))
                }
            }
        }
    }

    function addAppById(id) {
        const app = DesktopEntries.byId(id)
        if (!app) { console.warn("DesktopIconsLogic: app not found:", id); return }
        addIcon({
            name: app.name,
            iconName: app.icon,
            exec: app.command,
            runInTerminal: app.runInTerminal === true,
            appId: id
        })
    }

    function createNewFolder() {
        let baseName = "مجلد جديد", name = baseName, counter = 2
        while (icons.some(i => i.name === name)) { name = baseName + " " + counter; counter++ }
        const fullPath = desktopFolderPath + "/" + name
        Quickshell.execDetached(["sh", "-c", "mkdir -p " + JSON.stringify(fullPath)])
        addIcon({ name: name, isFolder: true, path: fullPath, iconName: "folder", exec: [] })
    }

    function createNewFile() {
        let baseName = "ملف جديد", name = baseName + ".txt", counter = 2
        while (icons.some(i => i.name === name)) { name = baseName + " " + counter + ".txt"; counter++ }
        const fullPath = desktopFolderPath + "/" + name
        Quickshell.execDetached(["sh", "-c",
            "mkdir -p " + JSON.stringify(desktopFolderPath) + " && touch " + JSON.stringify(fullPath)])
        addIcon({ name: name, isFile: true, path: fullPath, iconName: logic._iconNameForFile(name), exec: [] })
    }

    function addExistingPath(fullPath, isDir) {
        if (!fullPath) return
        const parts = fullPath.split("/")
        const baseName = parts[parts.length - 1] || fullPath
        addIcon({
            name: baseName, isFolder: isDir === true, isFile: isDir !== true,
            path: fullPath,
            iconName: isDir === true ? "folder" : logic._iconNameForFile(baseName),
            exec: []
        })
    }

    function openFolderOrFile(path) {
        if (!path) return
        Quickshell.execDetached(["sh", "-c",
            "gio open " + JSON.stringify(path) + " 2>/dev/null || xdg-open " + JSON.stringify(path) + " 2>/dev/null"])
    }

    function _buildFolderEmptyCommand(items) {
        const cmds = items.map(it =>
            "e=$(ls -A " + JSON.stringify(it.path) + " 2>/dev/null | head -c 1); " +
            "printf '%s|%s\\n' " + JSON.stringify(it.name) + " \"${e:+full}\""
        ).join("; ")
        return cmds.length > 0 ? cmds : "true"
    }

    property Process batchFolderEmptyProcess: Process {
        id: batchFolderEmptyProc
        property var items: []
        command: ["sh", "-c", logic._buildFolderEmptyCommand(items)]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = this.text.split("\n").map(s => s.trim()).filter(s => s.length > 0)
                const stateMap = {}
                for (const line of lines) {
                    const sep = line.lastIndexOf("|")
                    if (sep === -1) continue
                    const name = line.substring(0, sep)
                    const full = line.substring(sep + 1) === "full"
                    stateMap[name] = full ? logic.fullFolderIconName : logic.emptyFolderIconName
                }
                logic._commit(logic.icons.map(i =>
                    (stateMap[i.name] !== undefined && i.iconName !== stateMap[i.name])
                        ? Object.assign({}, i, { iconName: stateMap[i.name] }) : i))
            }
        }
    }

    function refreshFolderEmptyStates() {
        const items = icons.filter(i => i.isFolder === true && i.path)
                            .map(i => ({ name: i.name, path: i.path }))
        if (items.length === 0) return
        batchFolderEmptyProcess.items = items
        batchFolderEmptyProcess.running = false
        batchFolderEmptyProcess.running = true
    }

    property Process desktopScanProcess: Process {
        command: ["sh", "-c",
            "find " + JSON.stringify(desktopFolderPath) + " -mindepth 1 -maxdepth 1 -printf '%p|%y\\n' 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = this.text.split("\n").map(s => s.trim()).filter(s => s.length > 0)
                logic._reconcileDesktopFolder(lines)
            }
        }
    }

    function scanDesktopFolder() {
        desktopScanProcess.running = false
        desktopScanProcess.running = true
    }

    function _reconcileDesktopFolder(lines) {
        const diskPaths = []
        for (const line of lines) {
            const sep = line.lastIndexOf("|")
            if (sep === -1) continue
            diskPaths.push(line.substring(0, sep))
        }

        let list = icons.slice()
        let changed = false

        const before = list.length
        list = list.filter(i => {
            if ((i.isFolder === true || i.isFile === true) && i.path) {
                return diskPaths.indexOf(i.path) !== -1
            }
            return true
        })
        if (list.length !== before) changed = true

        const existingPaths = list.filter(i => (i.isFolder === true || i.isFile === true) && i.path)
                                .map(i => i.path)

        const defaultX = currentAlignSide === "right"
            ? Math.max(4, hostItem.width - iconSize - 20)
            : 20

        for (const line of lines) {
            const sep = line.lastIndexOf("|")
            if (sep === -1) continue
            const p = line.substring(0, sep)
            const type = line.substring(sep + 1)
            if (existingPaths.indexOf(p) !== -1) continue

            const parts = p.split("/")
            const baseName = parts[parts.length - 1] || p
            const isDir = type === "d"
            const freeSpot = findNearestFreeSpot(defaultX, 20, null)

            list.push({
                name: baseName,
                isFolder: isDir,
                isFile: !isDir,
                path: p,
                iconName: isDir ? "folder" : logic._iconNameForFile(baseName),
                exec: [],
                x: freeSpot.x,
                y: freeSpot.y,
                dateAdded: Date.now()
            })
            changed = true
        }

        if (changed) _commit(list)
    }

    function setIconSize(newSize) {
        adapter.iconSize = Math.max(minIconSize, Math.min(maxIconSize, newSize))
    }
    function increaseIconSize() { setIconSize(iconSize + 16) }
    function decreaseIconSize() { setIconSize(iconSize - 16) }

    function clearSwapTarget() { swapTargetName = "" }

    function rectsOverlap(x1, y1, x2, y2) {
        const s = iconSize, h = iconSize + 28
        return x1 < x2 + s && x1 + s > x2 && y1 < y2 + h && y1 + h > y2
    }

    function positionOverlaps(x, y, excludeNames) {
        const excludeList = Array.isArray(excludeNames) ? excludeNames : [excludeNames]
        for (let i = 0; i < icons.length; ++i) {
            const other = icons[i]
            if (excludeList.indexOf(other.name) !== -1) continue
            if (rectsOverlap(x, y, other.x, other.y)) return true
        }
        return false
    }

    function findNearestFreeSpot(desiredX, desiredY, excludeName) {
        return findNearestFreeSpotExcluding(desiredX, desiredY, [excludeName])
    }

    function findNearestFreeSpotExcluding(desiredX, desiredY, excludeNames) {
        const maxX = Math.max(4, hostItem.width - iconSize - 4)
        const maxY = Math.max(4, hostItem.height - (iconSize + 28) - 4)
        const clampedDesiredX = Math.min(Math.max(4, desiredX), maxX)
        const clampedDesiredY = Math.min(Math.max(4, desiredY), maxY)

        if (!positionOverlaps(clampedDesiredX, clampedDesiredY, excludeNames))
            return { x: clampedDesiredX, y: clampedDesiredY }

        const step = 12
        const maxRadius = Math.max(hostItem.width, hostItem.height)
        for (let radius = step; radius <= maxRadius; radius += step) {
            const steps = 16
            for (let a = 0; a < steps; ++a) {
                const angle = (2 * Math.PI * a) / steps
                const nx = Math.min(Math.max(4, desiredX + radius * Math.cos(angle)), maxX)
                const ny = Math.min(Math.max(4, desiredY + radius * Math.sin(angle)), maxY)
                if (!positionOverlaps(nx, ny, excludeNames)) return { x: nx, y: ny }
            }
        }
        return { x: clampedDesiredX, y: clampedDesiredY }
    }

    function updateIconPosition(name, newX, newY) {
        const freeSpot = findNearestFreeSpot(newX, newY, name)
        _commit(icons.map(i => i.name === name ? Object.assign({}, i, { x: freeSpot.x, y: freeSpot.y }) : i))
        return freeSpot
    }

    // ── نفس منطق السحب/الإزاحة الأصلي (بدون أي حالة إضافية) ──
    function updateSwapTarget(draggedName, cx, cy) {
        let found = null
        for (let i = 0; i < icons.length; ++i) {
            const it = icons[i]
            if (it.name === draggedName || it.isTrash === true) continue
            if (rectsOverlap(cx - iconSize / 2, cy - (iconSize + 28) / 2, it.x, it.y)) { found = it; break }
        }
        if (found) {
            if (swapTargetName !== found.name) {
                swapTargetName = found.name
                swapTargetOriginX = found.x
                swapTargetOriginY = found.y
                const spot = findNearestFreeSpotExcluding(found.x, found.y, [draggedName])
                swapTargetDisplacedX = spot.x
                swapTargetDisplacedY = spot.y
            }
        } else {
            swapTargetName = ""
        }
    }

    function swapIcons(draggedName, draggedNewPos, otherName, otherDisplacedPos) {
        _commit(icons.map(i => {
            if (i.name === draggedName) return Object.assign({}, i, { x: draggedNewPos.x, y: draggedNewPos.y })
            if (i.name === otherName) return Object.assign({}, i, { x: otherDisplacedPos.x, y: otherDisplacedPos.y })
            return i
        }))
    }

    function arrangeIconsAligned(side, sortedList) {
        currentAlignSide = side
        clearSwapTarget()
        const spacing = 20
        const cellW = iconSize + spacing
        const cellH = iconSize + 28 + spacing
        const rows = Math.max(1, Math.floor(hostItem.height / cellH))

        let col = 0, row = 0
        const list = (sortedList || icons).slice()

        for (let i = 0; i < list.length; ++i) {
            const posX = side === "right"
                ? (hostItem.width - spacing - iconSize - col * cellW)
                : (spacing + col * cellW)

            list[i] = Object.assign({}, list[i], { x: Math.max(4, posX), y: spacing + row * cellH })
            row++
            if (row >= rows) { row = 0; col++ }
        }
        _commit(list)
    }

    function alignIconsToRight() { arrangeIconsAligned("right") }
    function alignIconsToLeft() { arrangeIconsAligned("left") }

    function arrangeIconsAutomatically(sortedList) {
        arrangeIconsAligned(currentAlignSide, sortedList)
    }

    function sortByName() {
        arrangeIconsAutomatically(icons.slice().sort((a, b) =>
            (a.name || "").localeCompare(b.name || "", undefined, { sensitivity: "base" })))
    }
    function sortByDateAdded() {
        arrangeIconsAutomatically(icons.slice().sort((a, b) => (b.dateAdded || 0) - (a.dateAdded || 0)))
    }
    function sortByColor() {
        arrangeIconsAutomatically(icons.slice().sort((a, b) =>
            (a.colorHue !== undefined ? a.colorHue : 999) - (b.colorHue !== undefined ? b.colorHue : 999)))
    }

    function _typeRank(item) {
        if (item.isTrash === true) return -1
        if (item.isFolder === true) return 0
        if (item.isFile === true) return 1
        return 2
    }

    function _fileExtension(name) {
        if (!name) return ""
        const dot = name.lastIndexOf(".")
        if (dot <= 0) return ""
        return name.substring(dot + 1).toLowerCase()
    }

    function sortByType() {
        arrangeIconsAutomatically(icons.slice().sort((a, b) => {
            const ra = logic._typeRank(a), rb = logic._typeRank(b)
            if (ra !== rb) return ra - rb
            if (ra === 1) {
                const ea = logic._fileExtension(a.name), eb = logic._fileExtension(b.name)
                if (ea !== eb) return ea.localeCompare(eb)
            }
            return (a.name || "").localeCompare(b.name || "", undefined, { sensitivity: "base" })
        }))
    }

    function _buildSizeCommand(pathList) {
        const cmds = pathList.map(p =>
            "sz=$(du -sb " + JSON.stringify(p) + " 2>/dev/null | cut -f1); " +
            "printf '%s|%s\\n' " + JSON.stringify(p) + " \"${sz:-0}\""
        ).join("; ")
        return cmds.length > 0 ? cmds : "true"
    }

    property Process batchSizeProcess: Process {
        id: batchSizeProc
        property var pathList: []
        command: ["sh", "-c", logic._buildSizeCommand(pathList)]
        stdout: StdioCollector {
            onStreamFinished: {
                const sizeMap = {}
                const lines = this.text.split("\n").map(s => s.trim()).filter(s => s.length > 0)
                for (const line of lines) {
                    const sep = line.lastIndexOf("|")
                    if (sep === -1) continue
                    const p = line.substring(0, sep)
                    const sz = parseInt(line.substring(sep + 1)) || 0
                    sizeMap[p] = sz
                }
                const updated = logic.icons.map(i => {
                    if ((i.isFolder === true || i.isFile === true) && i.path && sizeMap[i.path] !== undefined) {
                        return Object.assign({}, i, { sizeBytes: sizeMap[i.path] })
                    }
                    return i
                })
                logic._commit(updated)
                logic.arrangeIconsAutomatically(updated.slice().sort((a, b) => {
                    const sa = a.sizeBytes !== undefined ? a.sizeBytes : -1
                    const sb = b.sizeBytes !== undefined ? b.sizeBytes : -1
                    if (sa === -1 && sb === -1) return (a.name || "").localeCompare(b.name || "")
                    if (sa === -1) return -1
                    if (sb === -1) return 1
                    return sb - sa
                }))
            }
        }
    }

    function sortBySize() {
        const paths = icons.filter(i => (i.isFolder === true || i.isFile === true) && i.path).map(i => i.path)
        if (paths.length === 0) {
            arrangeIconsAutomatically()
            return
        }
        batchSizeProcess.pathList = paths
        batchSizeProcess.running = false
        batchSizeProcess.running = true
    }

    function _buildMtimeCommand(pathList) {
        const cmds = pathList.map(p =>
            "t=$(stat -c '%Y' " + JSON.stringify(p) + " 2>/dev/null); " +
            "printf '%s|%s\\n' " + JSON.stringify(p) + " \"${t:-0}\""
        ).join("; ")
        return cmds.length > 0 ? cmds : "true"
    }

    property Process batchMtimeProcess: Process {
        id: batchMtimeProc
        property var pathList: []
        command: ["sh", "-c", logic._buildMtimeCommand(pathList)]
        stdout: StdioCollector {
            onStreamFinished: {
                const mtimeMap = {}
                const lines = this.text.split("\n").map(s => s.trim()).filter(s => s.length > 0)
                for (const line of lines) {
                    const sep = line.lastIndexOf("|")
                    if (sep === -1) continue
                    const p = line.substring(0, sep)
                    const t = parseInt(line.substring(sep + 1)) || 0
                    mtimeMap[p] = t
                }
                const updated = logic.icons.map(i => {
                    if ((i.isFolder === true || i.isFile === true) && i.path && mtimeMap[i.path] !== undefined) {
                        return Object.assign({}, i, { mtime: mtimeMap[i.path] })
                    }
                    return i
                })
                logic._commit(updated)
                logic.arrangeIconsAutomatically(updated.slice().sort((a, b) => {
                    const ma = a.mtime !== undefined ? a.mtime : (a.dateAdded ? a.dateAdded / 1000 : 0)
                    const mb = b.mtime !== undefined ? b.mtime : (b.dateAdded ? b.dateAdded / 1000 : 0)
                    return mb - ma
                }))
            }
        }
    }

    function sortByModifiedDate() {
        const paths = icons.filter(i => (i.isFolder === true || i.isFile === true) && i.path).map(i => i.path)
        if (paths.length === 0) {
            arrangeIconsAutomatically(icons.slice().sort((a, b) => (b.dateAdded || 0) - (a.dateAdded || 0)))
            return
        }
        batchMtimeProcess.pathList = paths
        batchMtimeProcess.running = false
        batchMtimeProcess.running = true
    }

    function setIconColorHue(name, hue) {
        _commit(icons.map(i => (i.name === name && i.colorHue !== hue) ? Object.assign({}, i, { colorHue: hue }) : i))
    }

    function copyIconToClipboard(name) {
        const info = icons.find(i => i.name === name)
        if (!info) return
        clipboardIcon = Object.assign({}, info)
        clipboardIsCut = false
        if ((info.isFolder === true || info.isFile === true) && info.path) {
            _writeSystemClipboard(info.path, "copy")
        }
    }

    function cutIconToClipboard(name) {
        const info = icons.find(i => i.name === name)
        if (!info) return
        clipboardIcon = Object.assign({}, info)
        clipboardIsCut = true
        if ((info.isFolder === true || info.isFile === true) && info.path) {
            _writeSystemClipboard(info.path, "cut")
        }
    }

    function _writeSystemClipboard(path, op) {
        const uri = "file://" + path
        const gnomeFormat = op + "\n" + uri
        Quickshell.execDetached(["sh", "-c",
            "if command -v wl-copy >/dev/null 2>&1; then " +
            "printf '%b' " + JSON.stringify(gnomeFormat) + " | wl-copy -t x-special/gnome-copied-files; " +
            "elif command -v xclip >/dev/null 2>&1; then " +
            "printf '%b' " + JSON.stringify(gnomeFormat) + " | xclip -selection clipboard -t x-special/gnome-copied-files; " +
            "printf '%b' " + JSON.stringify(uri) + " | xclip -selection clipboard -t text/uri-list; " +
            "fi"
        ])
    }

    function _clearSystemClipboard() {
        Quickshell.execDetached(["sh", "-c",
            "if command -v wl-copy >/dev/null 2>&1; then wl-copy -c; " +
            "elif command -v xclip >/dev/null 2>&1; then printf '' | xclip -selection clipboard -i; fi"
        ])
    }

    function hasClipboardIcon() { return clipboardIcon !== null }

    function pasteIconFromClipboard(px, py) {
        if (!clipboardIcon) return
        const src = clipboardIcon
        if (clipboardIsCut) {
            const freeSpot = findNearestFreeSpot(px, py, src.name)
            updateIconPosition(src.name, freeSpot.x, freeSpot.y)
            clipboardIcon = null; clipboardIsCut = false
            _clearSystemClipboard()
        } else {
            let newName = src.name + " - نسخة", counter = 2
            while (icons.some(i => i.name === newName)) { newName = src.name + " - نسخة " + counter; counter++ }
            addIcon({
                name: newName, iconName: src.iconName, iconSource: src.iconSource, exec: src.exec,
                isFolder: src.isFolder === true, isFile: src.isFile === true, path: src.path || "", x: px, y: py
            })
            // مسح الحافظة الداخلية بعد اللصق
            clipboardIcon = null
        }
    }

    property var _pasteQueue: []
    property int _pasteOffset: 0
    property string _pasteOp: "copy"

    property Process systemClipboardReadProcess: Process {
        id: sysClipRead
        property real pastePx: 20
        property real pastePy: 20
        command: ["sh", "-c",
            "op=''; list=''; " +
            "if command -v wl-paste >/dev/null 2>&1; then " +
            "if wl-paste -l 2>/dev/null | grep -q 'x-special/gnome-copied-files'; then " +
            "data=$(wl-paste --type x-special/gnome-copied-files 2>/dev/null); " +
            "op=$(printf '%s' \"$data\" | head -n1); list=$(printf '%s' \"$data\" | tail -n +2); " +
            "elif wl-paste -l 2>/dev/null | grep -q 'text/uri-list'; then " +
            "list=$(wl-paste --type text/uri-list 2>/dev/null); op='copy'; " +
            "fi; " +
            "elif command -v xclip >/dev/null 2>&1; then " +
            "data=$(xclip -selection clipboard -t x-special/gnome-copied-files -o 2>/dev/null); " +
            "if [ -n \"$data\" ]; then op=$(printf '%s' \"$data\" | head -n1); list=$(printf '%s' \"$data\" | tail -n +2); " +
            "else list=$(xclip -selection clipboard -t text/uri-list -o 2>/dev/null); op='copy'; fi; " +
            "fi; " +
            "printf 'OP:%s\\n' \"$op\"; printf '%s\\n' \"$list\""
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                logic._handleSystemClipboardResult(this.text, sysClipRead.pastePx, sysClipRead.pastePy)
            }
        }
    }

    function pasteFromSystemClipboard(px, py) {
        if (_isPasting) return
        _isPasting = true
        systemClipboardReadProcess.pastePx = px
        systemClipboardReadProcess.pastePy = py
        systemClipboardReadProcess.running = false
        systemClipboardReadProcess.running = true
    }

    function _handleSystemClipboardResult(text, px, py) {
        _isPasting = false

        const lines = text.split("\n").map(s => s.trim()).filter(s => s.length > 0)
        if (lines.length === 0) {
            pasteIconFromClipboard(px, py)
            return
        }

        let op = "copy"
        let uriLines = lines
        if (lines[0].indexOf("OP:") === 0) {
            op = (lines[0].substring(3).trim() || "copy")
            uriLines = lines.slice(1)
        }
        if (op !== "cut" && op !== "copy") op = "copy"

        const queue = []
        for (const uri of uriLines) {
            let path = uri.replace(/^file:\/\//, "")
            try { path = decodeURIComponent(path) } catch (e) {}
            if (!path) continue
            queue.push(path)
        }

        if (queue.length === 0) {
            pasteIconFromClipboard(px, py)
            return
        }

        _pasteQueue = queue
        _pasteOp = op
        _pasteOffset = 0
        _processNextPasteItem(px, py)
    }

    function pasteUnified(px, py) {
        if (clipboardIcon) {
            const src = clipboardIcon
            if (!src.isFolder && !src.isFile) {
                pasteIconFromClipboard(px, py)
                return
            }
            if (clipboardIsCut) {
                clipboardIcon = null
                clipboardIsCut = false
                pasteFromSystemClipboard(px, py)
            } else {
                pasteFromSystemClipboard(px, py)
            }
        } else {
            pasteFromSystemClipboard(px, py)
        }
    }

    function hasAnyClipboardContent() {
        return clipboardIcon !== null || _hasSystemClipboardContent
    }

    function _processNextPasteItem(px, py) {
        if (_pasteQueue.length === 0) return
        const srcPath = _pasteQueue.shift()
        const parts = srcPath.split("/")
        const baseName = parts[parts.length - 1] || srcPath

        let destName = baseName
        let destPath = desktopFolderPath + "/" + destName
        let counter = 2

        while (icons.some(i => i.path === destPath) || (destPath === srcPath && _pasteOp !== "cut")) {
            const dot = baseName.lastIndexOf(".")
            destName = dot > 0
                ? (baseName.substring(0, dot) + " - نسخة " + counter + baseName.substring(dot))
                : (baseName + " - نسخة " + counter)
            destPath = desktopFolderPath + "/" + destName
            counter++
        }

        pasteWorkerProcess.srcPath = srcPath
        pasteWorkerProcess.destPath = destPath
        pasteWorkerProcess.destName = destName
        pasteWorkerProcess.op = _pasteOp
        pasteWorkerProcess.targetPx = px
        pasteWorkerProcess.targetPy = py
        pasteWorkerProcess.running = false
        pasteWorkerProcess.running = true
    }

    property Process pasteWorkerProcess: Process {
        id: pasteWorker
        property string srcPath: ""
        property string destPath: ""
        property string destName: ""
        property string op: "copy"
        property real targetPx: 20
        property real targetPy: 20

        command: ["sh", "-c",
            "if [ -d " + JSON.stringify(srcPath) + " ]; then t=d; else t=f; fi; " +
            (op === "cut"
                ? ("mv " + JSON.stringify(srcPath) + " " + JSON.stringify(destPath) + " 2>/dev/null; ")
                : ("cp -r " + JSON.stringify(srcPath) + " " + JSON.stringify(destPath) + " 2>/dev/null; ")) +
            "echo $t"
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                const isDir = this.text.trim() === "d"
                logic._onPasteItemDone(isDir, pasteWorker.destPath, pasteWorker.destName,
                    pasteWorker.targetPx, pasteWorker.targetPy)
            }
        }
    }

    function _onPasteItemDone(isDir, destPath, destName, px, py) {
        const spot = findNearestFreeSpot(px + _pasteOffset * 20, py + _pasteOffset * 20, null)
        _pasteOffset++

        if (_pasteOp === "cut") {
            const srcIcon = icons.find(i => i.path === pasteWorker.srcPath)
            if (srcIcon) {
                removeIcon(srcIcon.name)
            }
            _clearSystemClipboard()
        }

        addIcon({
            name: destName,
            isFolder: isDir,
            isFile: !isDir,
            path: destPath,
            iconName: isDir ? "folder" : logic._iconNameForFile(destName),
            exec: [],
            x: spot.x,
            y: spot.y
        })
        if (_pasteQueue.length > 0) {
            _processNextPasteItem(px, py)
        } else {
            _isPasting = false
        }
    }

    function duplicateIcon(name) {
        const info = icons.find(i => i.name === name)
        if (!info) return
        let newName = info.name + " - نسخة", counter = 2
        while (icons.some(i => i.name === newName)) { newName = info.name + " - نسخة " + counter; counter++ }
        addIcon({
            name: newName, iconName: info.iconName, iconSource: info.iconSource, exec: info.exec,
            isFolder: info.isFolder === true, isFile: info.isFile === true, path: info.path || "",
            x: info.x + 24, y: info.y + 24
        })
    }

    function copyExecPathToSystemClipboard(exec) {
        if (!exec || exec.length === 0) return
        const path = Array.isArray(exec) ? exec.join(" ") : String(exec)
        Quickshell.execDetached(["sh", "-c",
            "printf '%s' " + JSON.stringify(path) + " | wl-copy 2>/dev/null || printf '%s' " + JSON.stringify(path) + " | xclip -selection clipboard 2>/dev/null"])
    }

    function copyPathToSystemClipboard(path) {
        if (!path) return
        Quickshell.execDetached(["sh", "-c",
            "printf '%s' " + JSON.stringify(path) + " | wl-copy 2>/dev/null || printf '%s' " + JSON.stringify(path) + " | xclip -selection clipboard 2>/dev/null"])
    }

    function revealExecInFileManager(exec) {
        if (!exec || exec.length === 0) return
        const bin = Array.isArray(exec) ? exec[0] : String(exec).split(" ")[0]
        Quickshell.execDetached(["sh", "-c",
            "p=$(command -v '" + bin + "' 2>/dev/null); [ -z \"$p\" ] && exit 0; " +
            "p=$(readlink -f \"$p\" 2>/dev/null || echo \"$p\"); d=$(dirname \"$p\"); " +
            "dbus-send --session --print-reply --dest=org.freedesktop.FileManager1 " +
            "/org/freedesktop/FileManager1 org.freedesktop.FileManager1.ShowItems " +
            "array:string:\"file://$p\" string:\"\" >/dev/null 2>&1; " +
            "if [ $? -ne 0 ]; then gio open \"$d\" 2>/dev/null || nautilus \"$d\" 2>/dev/null || " +
            "dolphin \"$d\" 2>/dev/null || nemo \"$d\" 2>/dev/null || thunar \"$d\" 2>/dev/null || xdg-open \"$d\" 2>/dev/null; fi"])
    }

    function revealPathInFileManager(path) {
        if (!path) return
        Quickshell.execDetached(["sh", "-c",
            "dbus-send --session --print-reply --dest=org.freedesktop.FileManager1 " +
            "/org/freedesktop/FileManager1 org.freedesktop.FileManager1.ShowItems " +
            "array:string:\"file://" + path + "\" string:\"\" >/dev/null 2>&1; " +
            "if [ $? -ne 0 ]; then gio open " + JSON.stringify(path) + " 2>/dev/null || xdg-open " + JSON.stringify(path) + " 2>/dev/null; fi"])
    }

    function refreshDesktop() {
        refreshTrashState()
        refreshFolderEmptyStates()
        reloadFromDisk()
    }

    function isAppIcon(item) {
        return !!item && item.isFolder !== true && item.isFile !== true &&
               item.isTrash !== true && item.isAppFolder !== true
    }

    // إنشاء مجلد تطبيقات جديد (فارغ أو بقائمة تطبيقات ابتدائية) — يُستدعى من قائمة السياق فقط
    function createAppFolder(appsList, atX, atY, folderName) {
        let baseName = folderName || "مجلد تطبيقات", name = baseName, counter = 2
        while (icons.some(i => i.name === name)) { name = baseName + " " + counter; counter++ }

        const freeSpot = findNearestFreeSpot(
            atX !== undefined ? atX : 20,
            atY !== undefined ? atY : 20,
            null
        )
        const list = icons.slice()
        list.push({
            name: name,
            isAppFolder: true,
            iconName: "folder",
            // نضمن وجود addedAt لكل تطبيق ابتدائي (لدعم الترتيب بتاريخ الإضافة لاحقًا)
            apps: (appsList || []).map(a => Object.assign({ addedAt: Date.now() }, a)),
            x: freeSpot.x,
            y: freeSpot.y,
            dateAdded: Date.now()
        })
        _commit(list)
        return name
    }

    // إضافة تطبيق إلى مجلد موجود (بدون إزالة أي أيقونة أخرى)
    function addAppToFolder(folderName, appEntry) {
        const idx = icons.findIndex(i => i.name === folderName && i.isAppFolder === true)
        if (idx === -1) return
        const folder = icons[idx]
        const apps = (folder.apps || []).slice()

        if (appEntry.appId && apps.some(a => a.appId === appEntry.appId)) return

        apps.push({
            appId: appEntry.appId || null,
            name: appEntry.name || "",
            iconName: appEntry.iconName || "",
            exec: appEntry.exec || [],
            runInTerminal: appEntry.runInTerminal === true,
            addedAt: Date.now()
        })

        const updated = icons.slice()
        updated[idx] = Object.assign({}, folder, { apps: apps })
        _commit(updated)
    }

    // إضافة تطبيق إلى مجلد موجود + إزالة الأيقونة المسحوبة من سطح المكتب،
    // في عملية _commit واحدة فقط (atomic). removedName = اسم الأيقونة
    // المسحوبة (مطابقة بالاسم، بنفس نمط removeIcon تماماً).
    function addAppToFolderAndRemove(folderName, appEntry, removedName) {
        const idx = icons.findIndex(i => i.name === folderName && i.isAppFolder === true)
        if (idx === -1) return
        const folder = icons[idx]
        const apps = (folder.apps || []).slice()

        const alreadyInside = appEntry.appId && apps.some(a => a.appId === appEntry.appId)
        if (!alreadyInside) {
            apps.push({
                appId: appEntry.appId || null,
                name: appEntry.name || "",
                iconName: appEntry.iconName || "",
                exec: appEntry.exec || [],
                runInTerminal: appEntry.runInTerminal === true,
                addedAt: Date.now()
            })
        }

        // إزالة الأيقونة المسحوبة بالاسم — نفس نمط removeIcon المستخدم في كل الملف
        let list = icons.filter(i => i.name !== removedName || i.isTrash === true)
        const newIdx = list.findIndex(i => i.name === folderName && i.isAppFolder === true)
        if (newIdx !== -1) {
            list[newIdx] = Object.assign({}, list[newIdx], { apps: apps })
        }
        _commit(list)
    }

    // إزالة تطبيق من داخل مجلد؛ تُرجع بيانات التطبيق المُزال أو null
    function removeAppFromFolder(folderName, appId) {
        const idx = icons.findIndex(i => i.name === folderName && i.isAppFolder === true)
        if (idx === -1) return null
        const folder = icons[idx]
        const apps = folder.apps || []
        const target = apps.find(a => a.appId === appId) || null
        const remaining = apps.filter(a => a.appId !== appId)

        const updated = icons.slice()
        updated[idx] = Object.assign({}, folder, { apps: remaining })
        _commit(updated)
        return target
    }

    // إخراج تطبيق واحد من المجلد وإعادته أيقونة مستقلة (تُستخدم من نافذة المجلد نفسها لإزالة عنصر واحد)
    function extractAppFromFolderToDesktop(folderName, appId, dropX, dropY) {
        const target = removeAppFromFolder(folderName, appId)
        if (!target) return
        addIcon({
            name: target.name,
            iconName: target.iconName,
            exec: target.exec,
            runInTerminal: target.runInTerminal === true,
            appId: target.appId,
            x: dropX,
            y: dropY
        })
    }

    // ── حذف مجلد التطبيقات بالكامل وإخراج كل تطبيقاته دفعة واحدة (عملية حفظ واحدة فقط) ──
    // يمنع تكرار الأيقونات؛ الإزالة بمطابقة الاسم (نفس نمط removeIcon) لا بالمرجع
    function deleteAppFolderAndExtractApps(folderName) {
        const idx = icons.findIndex(i => i.name === folderName && i.isAppFolder === true)
        if (idx === -1) { removeIcon(folderName); return }

        const folder = icons[idx]
        const apps = (folder.apps || []).slice()
        let list = icons.filter(i => !(i.name === folderName && i.isAppFolder === true))

        const iw = iconSize, ih = iconSize + 28
        const maxX = Math.max(4, hostItem.width - iw - 4)
        const maxY = Math.max(4, hostItem.height - ih - 4)

        function overlapsBuiltList(x, y) {
            for (let i = 0; i < list.length; ++i) {
                const o = list[i]
                if (x < o.x + iw && x + iw > o.x && y < o.y + ih && y + ih > o.y) return true
            }
            return false
        }
        function findSpotInBuiltList(desiredX, desiredY) {
            let cx = Math.min(Math.max(4, desiredX), maxX)
            let cy = Math.min(Math.max(4, desiredY), maxY)
            if (!overlapsBuiltList(cx, cy)) return { x: cx, y: cy }
            const step = 12
            const maxRadius = Math.max(hostItem.width, hostItem.height)
            for (let radius = step; radius <= maxRadius; radius += step) {
                const steps = 16
                for (let a = 0; a < steps; ++a) {
                    const angle = (2 * Math.PI * a) / steps
                    const nx = Math.min(Math.max(4, desiredX + radius * Math.cos(angle)), maxX)
                    const ny = Math.min(Math.max(4, desiredY + radius * Math.sin(angle)), maxY)
                    if (!overlapsBuiltList(nx, ny)) return { x: nx, y: ny }
                }
            }
            return { x: cx, y: cy }
        }

        for (const a of apps) {
            let newName = a.name || "تطبيق", counter = 2
            while (list.some(i => i.name === newName)) {
                newName = (a.name || "تطبيق") + " " + counter
                counter++
            }
            const spot = findSpotInBuiltList(folder.x, folder.y)
            list.push({
                name: newName,
                iconName: a.iconName || "",
                exec: a.exec || [],
                isFolder: false,
                isFile: false,
                path: "",
                x: spot.x,
                y: spot.y,
                dateAdded: Date.now(),
                appId: a.appId || null,
                runInTerminal: a.runInTerminal === true
            })
        }

        _commit(list)
    }

    function _folderIndex(folderName) {
        return icons.findIndex(i => i.name === folderName && i.isAppFolder === true)
    }

    function _patchAppFolder(folderName, patch) {
        const idx = _folderIndex(folderName)
        if (idx === -1) return
        const updated = icons.slice()
        updated[idx] = Object.assign({}, updated[idx], patch)
        _commit(updated)
    }

    function setAppFolderColorHue(folderName, hue) {
        const mode = hue === -1 ? "none" : (hue === -2 ? "auto" : "solid")
        _patchAppFolder(folderName, { colorHue: hue, colorMode: mode })
    }

    function resetAppFolderColor(folderName) {
        const idx = _folderIndex(folderName)
        if (idx === -1) return
        const updated = icons.slice()
        const clone = Object.assign({}, updated[idx])
        delete clone.colorHue
        delete clone.colorHue2
        clone.colorMode = "none"
        updated[idx] = clone
        _commit(updated)
    }

    function setAppFolderColorGradient(folderName, hue1, hue2) {
        _patchAppFolder(folderName, { colorMode: "gradient", colorHue: hue1, colorHue2: hue2 })
    }

    function setAppFolderCornerStyle(folderName, style) {
        const valid = ["square", "rounded", "circle"].indexOf(style) !== -1 ? style : "rounded"
        _patchAppFolder(folderName, { cornerStyle: valid })
    }

    // ── تعيين شكل المجلد الجديد (أي مفتاح من IconShapeRegistry.shapeGetters) ──
    function setAppFolderShape(folderName, shapeKey) {
        const valid = (shapeKey && typeof shapeKey === "string" && shapeKey.length > 0) ? shapeKey : "circle"
        _patchAppFolder(folderName, { folderShape: valid })
    }

    function setAppFolderBgOpacity(folderName, opacityValue) {
        _patchAppFolder(folderName, { bgOpacity: Math.max(0.35, Math.min(1.0, opacityValue)) })
    }

    function setAppFolderGlow(folderName, enabled) {
        _patchAppFolder(folderName, { glowEnabled: enabled === true })
    }

    function setAppFolderSpacingMode(folderName, mode) {
        const valid = ["compact", "normal", "relaxed"].indexOf(mode) !== -1 ? mode : "normal"
        _patchAppFolder(folderName, { spacingMode: valid })
    }

    function setAppFolderGridColumns(folderName, columns) {
        _patchAppFolder(folderName, { gridColumns: Math.max(2, Math.min(4, columns)) })
    }

    function setAppFolderIconScale(folderName, scale) {
        const validScale = (scale === "s" || scale === "l") ? scale : "m"
        _patchAppFolder(folderName, { iconScale: validScale })
    }

    function setAppFolderSortMode(folderName, mode) {
        const idx = _folderIndex(folderName)
        if (idx === -1) return
        const folder = icons[idx]
        let apps = (folder.apps || []).slice()

        if (mode === "name") {
            apps.sort((a, b) => (a.name || "").localeCompare(b.name || "", undefined, { sensitivity: "base" }))
        } else if (mode === "dateAdded") {
            apps.sort((a, b) => (a.addedAt || 0) - (b.addedAt || 0))
        }
        // mode === "manual": يبقى الترتيب الحالي كما هو (لا إعادة فرز)

        _patchAppFolder(folderName, { apps: apps, sortMode: mode })
    }

    // إعادة كل خصائص التخصيص المتقدم إلى قيمها الافتراضية دفعة واحدة
    function resetAppFolderCustomization(folderName) {
        const idx = _folderIndex(folderName)
        if (idx === -1) return
        const updated = icons.slice()
        const clone = Object.assign({}, updated[idx])
        delete clone.colorHue
        delete clone.colorHue2
        delete clone.colorMode
        delete clone.cornerStyle
        delete clone.folderShape
        delete clone.bgOpacity
        delete clone.glowEnabled
        delete clone.spacingMode
        delete clone.gridColumns
        delete clone.iconScale
        updated[idx] = clone
        _commit(updated)
    }
}