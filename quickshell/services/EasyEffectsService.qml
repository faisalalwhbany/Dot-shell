// EasyEffectsService.qml
pragma Singleton
import QtCore
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property bool   available:          false
    property bool   bypassed:           false
    property var    outputPresets:      []
    property var    inputPresets:       []
    property string activeOutputPreset: ""
    property string activeInputPreset:  ""

    property string editingPresetName: ""
    property string editingPresetType: "output"
    property var    editingPresetData: null

    property int _dataVersion: 0

    readonly property string _localPath:   StandardPaths.home + "/.local/share/easyeffects/"
    readonly property string _basePath:    StandardPaths.home + "/.config/easyeffects/"
    readonly property string _flatpakPath: StandardPaths.home + "/.var/app/com.github.wwmm.easyeffects/config/easyeffects/"
    property string _presetsBasePath: ""

    property string _pendingPreset: ""

    // ── مستوى الصوت اللحظي والصوت الرئيسي ──
    property real peakLevel: -60.0
    property real volume:    100.0

    // ══════════════════════════════════════════════════
    // ── API
    // ══════════════════════════════════════════════════

    function toggleBypass() {
        _bypassToggle.command = ["easyeffects", "-b", bypassed ? "2" : "1"]
        _bypassToggle.running = true
    }

    function setBypass(enable) {
        _bypassToggle.command = ["easyeffects", "-b", enable ? "1" : "2"]
        _bypassToggle.running = true
    }

    function loadOutputPreset(name) {
        if (!name || name.trim() === "") return
        if (_loadPreset.running) return
        root.activeOutputPreset = name
        root._pendingPreset = name
        _ensureService.running = true
    }

    function loadInputPreset(name) {
        if (!name || name.trim() === "") return
        if (_loadPreset.running) return
        root.activeInputPreset = name
        root._pendingPreset = name
        _ensureService.running = true
    }

    function refresh() {
        _bypassState.running   = true
        _listPresets.running   = true
        _activePresets.running = true
    }

    function openApp() {
        Quickshell.execDetached(["easyeffects"])
    }

    function startService() {
        root._pendingPreset = ""
        _startService.running = true
    }

    function stopService() {
        _stopService.running = true
    }

    function setVolume(val) {
        const clamped = Math.max(0, Math.min(100, val))
        root.volume = clamped
        _setVolume.command = ["bash", "-c",
            `pactl set-sink-volume @DEFAULT_SINK@ ${Math.round(clamped)}%`]
        _setVolume.running = true
    }

    // أضف هاتين الدالتين في قسم API

    function enableAutoStart() {
        // ينشئ ملف .desktop في autostart
        const desktopEntry =
            "[Desktop Entry]\\n" +
            "Type=Application\\n" +
            "Name=EasyEffects\\n" +
            "Exec=easyeffects --gapplication-service\\n" +
            "StartupNotify=false\\n" +
            "Terminal=false\\n" +
            "X-GNOME-Autostart-enabled=true\\n"

        const autostartDir  = StandardPaths.home + "/.config/autostart/"
        const desktopFile   = autostartDir + "easyeffects-service.desktop"

        _autoStartWrite.command = ["bash", "-c",
            `mkdir -p "${autostartDir}" && printf "${desktopEntry}" > "${desktopFile}"`]
        _autoStartWrite.running = true
    }

    function disableAutoStart() {
        const desktopFile = StandardPaths.home + "/.config/autostart/easyeffects-service.desktop"
        _autoStartWrite.command = ["rm", "-f", desktopFile]
        _autoStartWrite.running = true
    }



    // ══════════════════════════════════════════════════
    // ── إدارة البريسيتات
    // ══════════════════════════════════════════════════

    function createPreset(name, type) {
        if (!name || name.trim() === "") return
        const dir  = _presetsBasePath + type + "/"
        const file = dir + name.trim() + ".json"
        const json = JSON.stringify(_emptyPresetTemplate(name.trim()), null, 2)
        _writeFile.command = ["bash", "-c",
            `mkdir -p "${dir}" && echo '${json.replace(/'/g, "'\\''")}' > "${file}"`]
        _writeFile.running = true
        Qt.callLater(() => _listPresets.running = true)
    }

    function deletePreset(name, type) {
        if (!name) return
        const file = _presetsBasePath + type + "/" + name + ".json"
        _writeFile.command = ["rm", "-f", file]
        _writeFile.running = true
        Qt.callLater(() => { _listPresets.running = true; _activePresets.running = true })
    }

    function openPresetForEdit(name, type) {
        root.editingPresetName = name
        root.editingPresetType = type
        root.editingPresetData = null
        root._dataVersion++
        const file = _presetsBasePath + type + "/" + name + ".json"
        _readPreset.command = ["cat", file]
        _readPreset.running = true
    }

    function saveEditingPreset() {
        if (!editingPresetData || editingPresetName === "") return
        const dir  = _presetsBasePath + editingPresetType + "/"
        const file = dir + editingPresetName + ".json"
        const json = JSON.stringify(editingPresetData, null, 2)
        _writeFile.command = ["bash", "-c",
            `echo '${json.replace(/'/g, "'\\''")}' > "${file}"`]
        _writeFile.running = true
        if ((editingPresetType === "output" && editingPresetName === activeOutputPreset) ||
            (editingPresetType === "input"  && editingPresetName === activeInputPreset)) {
            Qt.callLater(() => {
                root._pendingPreset = editingPresetName
                _ensureService.running = true
            })
        }
    }

    function _emptyPresetTemplate(name) {
        const freqs = [32, 64, 125, 250, 500, 1000, 2000, 4000, 8000, 16000]
        const makeBands = () => {
            const b = {}
            freqs.forEach((f, i) => {
                b["band" + i] = {
                    "frequency": f, "gain": 0.0, "mode": "RLC (BT)",
                    "mute": false, "q": 1.5, "slope": "x1",
                    "solo": false, "type": "Bell"
                }
            })
            return b
        }
        return {
            "output": {
                "blocklist": [],
                "plugins_order": ["equalizer"],
                "equalizer": {
                    "input-gain": 0.0,
                    "left":  makeBands(),
                    "right": makeBands(),
                    "mode": "IIR",
                    "num-bands": 10,
                    "output-gain": 0.0,
                    "split-channels": false
                }
            }
        }
    }

    // ══════════════════════════════════════════════════
    // ── مزامنة bypassed
    // ══════════════════════════════════════════════════

    onBypassedChanged: {
        SettingsManager.audioEffects = !bypassed
    }

    // ══════════════════════════════════════════════════
    // ── Initialization
    // ══════════════════════════════════════════════════

    property bool _initialized: false
    function initialize() {
        if (_initialized) return
        _initialized = true
        _checkAvail.running = true
    }

    // ══════════════════════════════════════════════════
    // ── Processes
    // ══════════════════════════════════════════════════

    Process {
        id: _checkAvail
        command: ["which", "easyeffects"]
        running: false
        onExited: (code) => {
            root.available = (code === 0)
            if (root.available) {
                _detectPath.running = true
                const savedBypassed = !SettingsManager.audioEffects
                _bypassToggle.command = ["easyeffects", "-b", savedBypassed ? "1" : "2"]
                _bypassToggle.running = true
            }
        }
    }

    Process {
        id: _detectPath
        command: ["bash", "-c",
            `if   [ -d "${root._localPath}output"   ]; then echo "local"
             elif [ -d "${root._flatpakPath}output"  ]; then echo "flatpak"
             elif [ -d "${root._basePath}output"     ]; then echo "native"
             else echo "local"; fi`]
        running: false
        stdout: SplitParser {
            onRead: data => {
                const which = data.trim()
                if      (which === "flatpak") root._presetsBasePath = root._flatpakPath
                else if (which === "native")  root._presetsBasePath = root._basePath
                else                          root._presetsBasePath = root._localPath
                console.log("[EasyEffects] presetsBasePath:", root._presetsBasePath)
                _bypassState.running   = true
                _listPresets.running   = true
                _activePresets.running = true
                _getVolume.running     = true
            }
        }
    }

    Process {
        id: _ensureService
        command: ["pgrep", "-x", "easyeffects"]
        running: false
        onExited: (code) => {
            if (code === 0) {
                _loadPreset.command = ["easyeffects", "-l", root._pendingPreset]
                _loadPreset.running = true
            } else {
                _startService.running = true
            }
        }
    }

    Process {
        id: _startService
        command: ["easyeffects", "--gapplication-service"]
        running: false
        onExited: { _serviceWait.restart() }
    }

    Timer {
        id: _serviceWait
        interval: 1200; repeat: false
        onTriggered: {
            if (root._pendingPreset !== "") {
                _loadPreset.command = ["easyeffects", "-l", root._pendingPreset]
                _loadPreset.running = true
            } else {
                root.available = true
                _bypassState.running   = true
                _listPresets.running   = true
                _activePresets.running = true
            }
        }
    }

    Process {
        id: _stopService
        command: ["pkill", "-x", "easyeffects"]
        running: false
        onExited: {
            root.available          = false
            root.bypassed           = false
            root.activeOutputPreset = ""
            root.activeInputPreset  = ""
            root._pendingPreset     = ""
            root.peakLevel          = -60.0
        }
    }

    Process {
        id: _bypassState
        command: ["easyeffects", "-b", "3"]
        running: false
        environment: ({ LANG: "C.UTF-8", LC_ALL: "C.UTF-8" })
        stdout: SplitParser {
            onRead: data => { root.bypassed = (data.trim() === "1") }
        }
    }

    Process {
        id: _bypassToggle
        running: false
        onExited: { _bypassState.running = true }
    }

    Process {
        id: _loadPreset
        running: false
        onExited: { _refreshDelay.restart() }
    }

    Process {
        id: _writeFile
        running: false
        onExited: { _listPresets.running = true }
    }

    Timer {
        id: _refreshDelay
        interval: 150; repeat: false
        onTriggered: {
            _activePresets.running = true
            _bypassState.running   = true
        }
    }

    Process {
        id: _listPresets
        command: ["easyeffects", "-p"]
        running: false
        property string _buf: ""
        environment: ({ LANG: "C.UTF-8", LC_ALL: "C.UTF-8" })
        stdout: SplitParser { onRead: data => { _listPresets._buf += data + "\n" } }
        onExited: {
            const txt   = _listPresets._buf
            _listPresets._buf = ""
            const lines = txt.split("\n")
            let isOut = false, isIn = false
            let outList = [], inList = []

            for (const line of lines) {
                const t = line.trim()
                if (t === "") continue
                if (t.toLowerCase().startsWith("output")) { isOut = true; isIn = false; continue }
                if (t.toLowerCase().startsWith("input"))  { isIn = true; isOut = false; continue }
                if (t.toLowerCase().startsWith("no "))    continue

                const tabIdx = t.indexOf("\t")
                const name   = tabIdx >= 0 ? t.substring(tabIdx + 1).trim() : t
                const prefix = tabIdx >= 0 ? t.substring(0, tabIdx).trim() : ""
                if (tabIdx >= 0 && !/^\d+$/.test(prefix)) continue
                if (name === "") continue

                if      (isOut) outList.push(name)
                else if (isIn)  inList.push(name)
            }

            root.outputPresets = outList
            root.inputPresets  = inList
        }
    }

    Process {
        id: _activePresets
        command: ["easyeffects", "-a"]
        running: false
        property string _buf: ""
        environment: ({ LANG: "C.UTF-8", LC_ALL: "C.UTF-8" })
        stdout: SplitParser { onRead: data => { _activePresets._buf += data + "\n" } }
        onExited: {
            const txt = _activePresets._buf
            _activePresets._buf = ""
            for (const line of txt.split("\n")) {
                const t = line.trim().toLowerCase()
                if (t.includes("output")) {
                    const p = line.split(":")
                    if (p.length > 1) root.activeOutputPreset = p[1].trim()
                } else if (t.includes("input")) {
                    const p = line.split(":")
                    if (p.length > 1) root.activeInputPreset = p[1].trim()
                }
            }
        }
    }

    Process {
        id: _readPreset
        running: false
        property string _buf: ""
        stdout: SplitParser { onRead: data => { _readPreset._buf += data + "\n" } }
        onExited: (code) => {
            if (code !== 0) { _readPreset._buf = ""; return }
            try {
                root.editingPresetData = JSON.parse(_readPreset._buf)
                root._dataVersion++
            } catch(e) {
                root.editingPresetData = null
                console.log("[EasyEffects] parse error:", e)
            }
            _readPreset._buf = ""
        }
    }

    Process {
        id: _getVolume
        command: ["bash", "-c",
            "pactl get-sink-volume @DEFAULT_SINK@ | grep -oP '\\d+(?=%)' | head -1"]
        running: false
        property string _buf: ""
        stdout: SplitParser { onRead: data => { _getVolume._buf += data } }
        onExited: {
            const v = parseInt(_getVolume._buf.trim())
            _getVolume._buf = ""
            if (!isNaN(v)) root.volume = Math.min(100, v)
        }
    }

    Process {
        id: _setVolume
        running: false
    }

    Process {
        id: _peakLevelQuery
        command: ["bash", "-c",
            "pactl get-sink-volume @DEFAULT_SINK@ | grep -oP '\\d+(?=%)' | head -1"]
        running: false
        property string _buf: ""
        stdout: SplitParser { onRead: data => { _peakLevelQuery._buf += data } }
        onExited: {
            const pct = parseInt(_peakLevelQuery._buf.trim())
            _peakLevelQuery._buf = ""
            if (!isNaN(pct) && pct > 0)
                root.peakLevel = 20 * Math.log(pct / 100) / Math.LN10
            else
                root.peakLevel = -60.0
        }
    }

    // أضف هذا Process
    Process {
        id: _autoStartWrite
        running: false
    }
    // أضف في EasyEffectsService.qml — Process جديد
    Process {
        id: _checkAutoStart
        command: ["test", "-f",
            StandardPaths.home + "/.config/autostart/easyeffects-service.desktop"]
        running: false
        onExited: (code) => {
            SettingsManager.easyEffectsAutoStart = (code === 0)
        }
    }

// استدعه في _detectPath بعد اكتشاف المسار
// أضف هذا السطر في stdout SplitParser الخاص بـ _detectPath:
// _checkAutoStart.running = true

    // ══════════════════════════════════════════════════
    // ── Timers
    // ══════════════════════════════════════════════════

    Timer {
        interval: 5000; running: root.available; repeat: true
        onTriggered: {
            _bypassState.running   = true
            _activePresets.running = true
        }
    }

    Timer {
        interval: 200
        running: root.available && !root.bypassed
        repeat: true
        onTriggered: {
            if (!_peakLevelQuery.running)
                _peakLevelQuery.running = true
        }
    }

    Timer {
        interval: 3000; running: root.available; repeat: true
        onTriggered: {
            if (!_getVolume.running)
                _getVolume.running = true
        }
    }
}