pragma Singleton
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import qs.services

Singleton {
    id: wallpaperService

    // ===== الحالة العامة =====
    property var    wallpaperList:    []
    property int    currentIndex:     0
    property string currentWallpaper: ""
    property bool   applying:         false
    property bool   matugenRunning:   matugenProc.running

    // ===== API عام =====
    function loadFiles() {
        listProc.running = false
        listProc.running = true
    }

    function applyWallpaper(index) {
        if (wallpaperList.length === 0) return
        const idx = (index + wallpaperList.length) % wallpaperList.length
        currentIndex = idx
        applyProc.apply(wallpaperList[idx])
    }

    function applyByName(fileName) {
        const idx = wallpaperList.indexOf(fileName)
        if (idx >= 0) currentIndex = idx
        applyProc.apply(fileName)
    }

    function prevWallpaper() { applyWallpaper(currentIndex - 1) }
    function nextWallpaper() { applyWallpaper(currentIndex + 1) }

    function reapplyTheme() {
        reapplyProc.running = false
        reapplyProc.running = true
    }

    // ===== جلب الخلفية الحالية =====
    Process {
        id: fetchCurrent
        running: true
        command: ["bash", "-c", "awww query 2>/dev/null | grep -oP 'image: \\K.*' | head -1 | tr -d '\\n'"]
        stdout: SplitParser {
            onRead: function(line) {
                const l = line.trim()
                if (l === "") return
                wallpaperService.currentWallpaper = l
                const name = l.split("/").pop()
                const idx  = wallpaperService.wallpaperList.indexOf(name)
                if (idx >= 0) wallpaperService.currentIndex = idx
            }
        }
    }

    // ===== قراءة ملفات المجلد =====
    Process {
        id: listProc
        running: true
        command: ["bash", "-c", "ls -A \"" + SettingsManager.wallpaperDir + "\""]
        stdout: StdioCollector {
            onStreamFinished: {
                const exts  = [".jpg", ".jpeg", ".png", ".webp"]
                const files = text.trim().split('\n')
                    .filter(f => f !== "" && exts.some(e => f.toLowerCase().endsWith(e)))
                wallpaperService.wallpaperList = files

                const name = wallpaperService.currentWallpaper.split("/").pop()
                const idx  = files.indexOf(name)
                wallpaperService.currentIndex = idx >= 0 ? idx : 0
            }
        }
    }

    // ===== تطبيق الخلفية =====
    Process {
        id: applyProc

        function resolveAwwwType(rawType, angle) {
            if (rawType === "slide") {
                if (angle >= 45 && angle < 135)       return "top"
                else if (angle >= 135 && angle < 225) return "right"
                else if (angle >= 225 && angle < 315) return "bottom"
                return "left"
            }
            if (rawType === "fade") return "simple"
            return rawType
        }

        function resolveBezier(bezierKey) {
            const map = {
                "linear": ".0,.0,1.0,1.0",
                "cubic":  ".22,1,.36,1",
                "spring": ".34,1.56,.64,1",
                "sine":   ".37,0,.63,1"
            }
            return map[bezierKey] || ".22,1,.36,1"
        }

        function apply(fileName) {
            const fullPath = SettingsManager.wallpaperDir + "/" + fileName
            const safePath = fullPath.replace(/'/g, "'\\''")
            const rawType  = SettingsManager.wallpaperTransition || "grow"
            const angle    = SettingsManager.wallpaperTransitionAngle ?? 45
            const awwwType = resolveAwwwType(rawType, angle)
            const dur      = rawType === "none" ? 0 : SettingsManager.wallpaperTransitionDuration
            const fps      = SettingsManager.wallpaperTransitionFps || 60
            const pos      = SettingsManager.wallpaperTransitionPos || "center"
            const bezier   = resolveBezier(SettingsManager.wallpaperTransitionBezier)

            wallpaperService.applying         = true
            wallpaperService.currentWallpaper = fullPath

            let cmd = "awww img '" + safePath + "'" +
                      " --transition-type "     + awwwType +
                      " --transition-duration " + dur +
                      " --transition-fps "      + fps +
                      " --transition-bezier "   + bezier

            if (rawType === "wipe" || rawType === "wave") {
                cmd += " --transition-angle " + angle
            }
            if (rawType === "grow" || rawType === "outer") {
                cmd += " --transition-pos " + pos
            }

            command = ["bash", "-c", cmd + " 2>/dev/null"]
            running = false
            running = true
        }

        onRunningChanged: {
            if (!running) {
                wallpaperService.applying = false
                if (SettingsManager.autoTheme)
                    matugenDelay.start()
            }
        }
    }

    // ===== تأخير matugen بعد انتهاء الانتقال =====
    Timer {
        id:       matugenDelay
        interval: Math.round(SettingsManager.wallpaperTransitionDuration * 1000) + 200
        running:  false
        repeat:   false
        onTriggered: matugenProc.running = true
    }

    // ===== matugen عند تغيير الخلفية =====
    Process {
        id:      matugenProc
        running: false
        command: [
            "bash", "-c",
            "matugen image '" + wallpaperService.currentWallpaper.replace(/'/g, "'\\''") + "'" +
            " --type " + SettingsManager.colorScheme +
            (SettingsManager.darkMode ? " --mode dark" : " --mode light") +
            " --source-color-index 0" +
            " 2>/dev/null"
        ]
    }

    // ===== matugen عند تغيير النمط أو الوضع =====
    Process {
        id:      reapplyProc
        running: false
        command: [
            "bash", "-c",
            "matugen image '" + wallpaperService.currentWallpaper.replace(/'/g, "'\\''") + "'" +
            " --type " + SettingsManager.colorScheme +
            (SettingsManager.darkMode ? " --mode dark" : " --mode light") +
            " --source-color-index 0" +
            " 2>/dev/null"
        ]
    }

    // ===== التغيير التلقائي =====
    Timer {
        id:       autoTimer
        interval: {
            const v = parseInt(SettingsManager.wallpaperAutoInterval)
            return (isNaN(v) || v <= 0) ? 1800000 : v
        }
        running:  SettingsManager.wallpaperAutoChange
        repeat:   true
        onTriggered: {
            if (wallpaperService.wallpaperList.length === 0) return
            if (SettingsManager.wallpaperShuffle)
                wallpaperService.applyWallpaper(
                    Math.floor(Math.random() * wallpaperService.wallpaperList.length)
                )
            else
                wallpaperService.nextWallpaper()
        }
    }

    Connections {
        target: SettingsManager
        function onWallpaperDirChanged() { wallpaperService.loadFiles() }
        function onWallpaperAutoIntervalChanged() {
            const v = parseInt(SettingsManager.wallpaperAutoInterval)
            autoTimer.interval = (isNaN(v) || v <= 0) ? 1800000 : v
            if (SettingsManager.wallpaperAutoChange) autoTimer.restart()
        }
        function onWallpaperAutoChangeChanged() {
            if (SettingsManager.wallpaperAutoChange) autoTimer.restart()
            else autoTimer.stop()
        }
    }
}