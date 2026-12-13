// QuickSettingsService.qml
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Networking
import qs.services
import qs.themes 1.0

Singleton {
    id: service

    // ═══════════════════ الخصائص والتخطيط ═══════════════════
    readonly property var tileDefs: [
        "network", "bluetooth", "dnd", "nightlight", "darkmode",
        "recording", "screenshot", "colorpicker", "keyboard", 
        "airplane", "hotspot", "battery"
    ]
    property var tileOrder: tileDefs.slice()
    property var tileSizes: ({})
    property bool editMode: false
    property var removedTiles: []
    
    readonly property var containerDefs: ["sliders", "tiles", "media"]
    property var containerOrder: containerDefs.slice()
    property int tilesColumns: 4
    property var containerSizes: ({
        sliders: { width: 0, height: 118 },
        tiles: { width: 0, height: 250 },
        media: { width: 0, height: 60 }
    })



    // ═══════════════════ دوال التعديل والترتيب ═══════════════════
    function toggleEditMode() { service.editMode = !service.editMode }
    
    function reorderTile(key, newIndex) {
        let a = service.tileOrder.slice(), old = a.indexOf(key)
        if (old < 0) return
        a.splice(old, 1); a.splice(Math.max(0, Math.min(a.length, newIndex)), 0, key)
        service.tileOrder = a; SettingsManager.qsTileOrderStr = a.join(",")
    }
    
    function setTileSize(key, span) {
        let s = Object.assign({}, service.tileSizes); s[key] = Math.max(1, Math.min(4, Math.round(span)))
        service.tileSizes = s; SettingsManager.qsTileSizesStr = JSON.stringify(s)
    }
    
    function addTile(key) {
        if (service.tileDefs.indexOf(key) < 0 || service.tileOrder.indexOf(key) >= 0) return
        let a = service.tileOrder.slice(); a.push(key)
        service.tileOrder = a; SettingsManager.qsTileOrderStr = a.join(",")
        if (service.removedTiles.indexOf(key) >= 0) {
            const r = service.removedTiles.filter(k => k !== key)
            service.removedTiles = r; SettingsManager.qsRemovedTilesStr = r.join(",")
        }
    }
    
    function removeTile(key) {
        let a = service.tileOrder.slice()
        const idx = a.indexOf(key)
        if (idx < 0) return
        a.splice(idx, 1); service.tileOrder = a; SettingsManager.qsTileOrderStr = a.join(",")
        if (service.tileSizes[key] !== undefined) {
            let s = Object.assign({}, service.tileSizes)
            delete s[key]; service.tileSizes = s; SettingsManager.qsTileSizesStr = JSON.stringify(s)
        }
        if (service.removedTiles.indexOf(key) < 0) {
            const r = service.removedTiles.concat([key])
            service.removedTiles = r; SettingsManager.qsRemovedTilesStr = r.join(",")
        }
    }
    
    function reorderContainer(key, newIndex) {
        let a = service.containerOrder.slice(), old = a.indexOf(key)
        if (old < 0) return
        a.splice(old, 1); a.splice(Math.max(0, Math.min(a.length, newIndex)), 0, key)
        service.containerOrder = a; SettingsManager.qsContainerOrderStr = a.join(",")
    }
    
    function setTilesColumns(n) {
        service.tilesColumns = Math.max(2, Math.min(4, Math.round(n)))
        SettingsManager.qsTilesColumns = service.tilesColumns
    }
    
    function setContainerSize(key, width, height) {
        let s = Object.assign({}, service.containerSizes)
        s[key] = { width: Math.max(260, Math.round(width)), height: Math.max(46, Math.round(height)) }
        service.containerSizes = s; SettingsManager.qsContainerSizesStr = JSON.stringify(s)
    }

    // ═══════════════════ أفعال النظام والأزرار الأساسية ═══════════════════
    readonly property var brightnessMonitor: {
        const n = Hyprland.focusedMonitor?.name
        return Brightness.monitors.find(m => m.screen.name === n) ?? Brightness.monitors[0] ?? null
    }
    readonly property real brightnessValue: service.brightnessMonitor?.multipliedBrightness ?? 0.5
    readonly property bool recordingActive: ScreenRecordService.recording

    function toggleDarkMode() { MaterialColors.toggleTheme() }
    function toggleRecording() {
        // يمكنك ربطها بمصدر التسجيل الخاص بك (استخدم أوامر الإيقاف والتشغيل المناسبة لنظامك)
        if (ScreenRecordService.recording) Quickshell.execCommand(["killall", "wf-recorder"]) 
        else Quickshell.execDetached(["qs", "ipc", "call", "screen", "record"])
    }
    function toggleWifi() { Networking.wifiEnabled = !Networking.wifiEnabled }
    function toggleBluetooth() { BluetoothManager.toggleBluetooth() }
    function setVolume(v) { AudioManager.setOutputVolume(v) }
    function setBrightness(v) { if (service.brightnessMonitor) service.brightnessMonitor.setBrightness(v) }
    function toggleMute() { AudioManager.toggleOutputMute() }
    function toggleMediaPlay() { MusicService.togglePlay() }
    function openFullSettings() { SettingsController.open() }
    function openPowerMenu() { PowerMenuController.open() }

    // ═══════════════════ زر لقطة الشاشة ═══════════════════
    property bool isTakingScreenshot: false
    property Timer screenshotResetTimer: Timer {
        interval: 1000
        onTriggered: service.isTakingScreenshot = false
    }
    function takeScreenshot() {
        service.isTakingScreenshot = true
        Quickshell.execDetached(["qs", "ipc", "call", "screen", "capture"])
        service.screenshotResetTimer.restart()
    }

    // ═══════════════════ زر اختيار اللون ═══════════════════
    property bool isPickingColor: false
    property string lastColor: "#FFFFFF"
    property int colorCopiedTick: 0

    property Process colorPickerProc: Process {
        command: ["hyprpicker", "-a"]
        stdout: StdioCollector {
            id: colorPickerStdout
            onStreamFinished: {
                const hex = colorPickerStdout.text.trim()
                if (hex.startsWith("#")) service.lastColor = hex
                service.isPickingColor = false
            }
        }
        onStarted: service.isPickingColor = true
        onExited: service.isPickingColor = false
    }

    function pickColor() {
        if (!service.isPickingColor) {
            service.colorPickerProc.running = false
            service.colorPickerProc.running = true
        } else {
            Quickshell.execCommand(["wl-copy", service.lastColor])
            service.colorCopiedTick += 1
        }
    }

    // ═══════════════════ زر إضاءة لوحة المفاتيح + الوضع التلقائي ═══════════════════
    property string kbdBacklightDevice: ""
    property int kbdBacklightLevel: 0
    property int kbdBacklightMaxLevel: 0
    property int kbdBacklightLastOnLevel: 1
    property bool kbdBacklightAuto: false
    property int kbdAutoTimeoutMs: 10000
    property bool _softwareAutoActive: false
    property real _kbdLastManualSetTime: 0
    property int _kbdLevelBeforeKeyPress: 0

    property Process kbdDetectProc: Process {
        command: ["brightnessctl", "-l", "-m", "-c", "leds"]
        stdout: StdioCollector {
            id: kbdStdout
            onStreamFinished: {
                const text = kbdStdout.text ?? ""
                const lines = text.split("\n").map(l => l.trim()).filter(l => l.length > 0)
                const line = lines.find(l => l.toLowerCase().includes("kbd_backlight"))
                if (!line) { service.kbdBacklightMaxLevel = 0; return }
                const parts = line.split(",")
                if (parts.length >= 5) {
                    service.kbdBacklightDevice = parts[0]
                    const newLevel = parseInt(parts[2]) || 0
                    const newMax = parseInt(parts[4]) || 0
                    service.kbdBacklightLevel = newLevel
                    service.kbdBacklightMaxLevel = newMax
                    if (newLevel > 0) service.kbdBacklightLastOnLevel = newLevel
                } else { service.kbdBacklightMaxLevel = 0 }
            }
        }
    }

    property FileView kbdBrightnessWatcher: FileView {
        id: kbdWatcher
        path: service.kbdBacklightDevice ? ("/sys/class/leds/" + service.kbdBacklightDevice + "/brightness") : ""
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            if (Date.now() - service._kbdLastManualSetTime < 500) return
            const raw = kbdWatcher.text().trim()
            const v = parseInt(raw)
            if (!isNaN(v)) {
                if (service.kbdBacklightLevel !== v) {
                    service.kbdBacklightLevel = v
                    // عند انتقال العتاد إلى مستوى يدوي (1 أو 2)، ألغِ وضع تلقائي
                    if (v > 0) {
                        service.kbdBacklightAuto = false
                        service._softwareAutoActive = false
                        service.kbdAutoIdleTimer.stop()
                    }
                }
                if (v > 0) service.kbdBacklightLastOnLevel = v
            }
        }
    }

    property Timer kbdFileRereadTimer: Timer {
        interval: 400
        running: service.kbdBacklightDevice !== ""
        repeat: true
        triggeredOnStart: false
        onTriggered: kbdWatcher.reload()
    }

    function _applyHardwareKbdLevel(level) {
        if (!service.kbdBacklightDevice) return
        const clamped = Math.max(0, Math.min(service.kbdBacklightMaxLevel, Math.round(level)))
        service._kbdLastManualSetTime = Date.now()
        service.kbdBacklightLevel = clamped
        if (clamped > 0) service.kbdBacklightLastOnLevel = clamped
        Quickshell.execDetached(["brightnessctl", "-d", service.kbdBacklightDevice, "set", String(clamped)])
    }

    // مؤقت يتحقق بعد 180ms من ضغطة Fn+Space لمعرفة الحالة الجديدة بدقة
    property Timer kbdHardwareKeyCheckTimer: Timer {
        interval: 180
        repeat: false
        onTriggered: {
            kbdWatcher.reload()
            // إذا كان المستوى قبل الضغطة 0 وبعدها لا يزال 0 ولم يكن تلقائياً مسبقاً -> تفعيل تلقائي
            if (service._kbdLevelBeforeKeyPress === 0 && service.kbdBacklightLevel === 0 && !service.kbdBacklightAuto) {
                service.kbdBacklightAuto = true
                service._softwareAutoActive = false
                service.kbdAutoIdleTimer.stop()
            } else if (service.kbdBacklightLevel === 0) {
                // إذا كان المستوى قبل الضغطة > 0 (مثلاً 2) وأصبح 0 -> هذا إيقاف كامل
                service.kbdBacklightAuto = false
                service._softwareAutoActive = false
                service.kbdAutoIdleTimer.stop()
            } else {
                // المستوى 1 أو 2
                service.kbdBacklightAuto = false
                service._softwareAutoActive = false
                service.kbdAutoIdleTimer.stop()
            }
        }
    }

    // مؤقت الخمول للوضع التلقائي المُفعّل من الواجهة
    property Timer kbdAutoIdleTimer: Timer {
        interval: service.kbdAutoTimeoutMs
        repeat: false
        onTriggered: {
            if (service.kbdBacklightAuto && service._softwareAutoActive && service.kbdBacklightLevel > 0) {
                service._applyHardwareKbdLevel(0)
            }
        }
    }

    // مراقب أحداث لوحة المفاتيح
    property Process kbdActivityMonitor: Process {
        running: service.kbdBacklightDevice !== ""
        command: ["bash", "-c", "exec libinput debug-events --show-keycodes 2>/dev/null"]
        stdout: SplitParser {
            onRead: line => {
                if (line.indexOf("KEYBOARD_KEY") === -1) return

                // 1. عند الضغط على زر إضاءة لوحة المفاتيح (KEY_UNKNOWN 240)
                if (line.indexOf("KEY_UNKNOWN (240)") !== -1) {
                    if (line.indexOf("pressed") !== -1) {
                        service._kbdLevelBeforeKeyPress = service.kbdBacklightLevel
                        service.kbdHardwareKeyCheckTimer.restart()
                    }
                    return
                }

                // 2. نشاط الكتابة العادي عند تفعيل الوضع التلقائي من القائمة
                if (service.kbdBacklightAuto && service._softwareAutoActive) {
                    if (service.kbdBacklightLevel === 0) {
                        service._applyHardwareKbdLevel(service.kbdBacklightLastOnLevel || 1)
                    }
                    service.kbdAutoIdleTimer.restart()
                }
            }
        }
        onExited: kbdMonitorRestartTimer.restart()
    }

    property Timer kbdMonitorRestartTimer: Timer {
        interval: 1000
        repeat: false
        onTriggered: {
            if (service.kbdBacklightDevice !== "" && !service.kbdActivityMonitor.running) {
                service.kbdActivityMonitor.running = true
            }
        }
    }

    function setKbdBacklightAuto(enabled) {
        if (!service.kbdBacklightDevice) return
        const state = Boolean(enabled)
        service.kbdBacklightAuto = state
        service._softwareAutoActive = state
        if (state) {
            service._applyHardwareKbdLevel(service.kbdBacklightLastOnLevel || 1)
            service.kbdAutoIdleTimer.restart()
        } else {
            service.kbdAutoIdleTimer.stop()
        }
    }

    function setKbdBacklightLevel(level) {
        if (!service.kbdBacklightDevice) return
        if (level < 0) {
            setKbdBacklightAuto(true)
            return
        }
        service.kbdBacklightAuto = false
        service._softwareAutoActive = false
        service.kbdAutoIdleTimer.stop()
        _applyHardwareKbdLevel(level)
    }

    function toggleKbdBacklight() {
        if (service.kbdBacklightAuto || service.kbdBacklightLevel > 0) {
            setKbdBacklightAuto(false)
            _applyHardwareKbdLevel(0)
        } else {
            setKbdBacklightAuto(true)
        }
    }

    function refreshKbdBacklight() { service.kbdDetectProc.running = true }

    // ═══════════════════ زر وضع الطيران ═══════════════════
    property bool airplaneModeEnabled: false

    property Process airplaneDetectProc: Process {
        command: ["rfkill", "-J"]
        environment: ({ "LC_ALL": "C", "LANG": "C" })
        stdout: StdioCollector {
            id: airplaneStdout
            onStreamFinished: {
                const text = airplaneStdout.text ?? ""
                try {
                    const data = JSON.parse(text)
                    const list = data.rfkilldevices ?? []
                    if (list.length === 0) { service.airplaneModeEnabled = false; return }
                    const allBlocked = list.every(d => String(d.soft ?? "").trim().toLowerCase() === "blocked")
                    service.airplaneModeEnabled = allBlocked
                } catch (e) { console.warn("[QuickSettings] فشل تحليل rfkill:", text) }
            }
        }
    }

    property Process airplaneSetProc: Process {
        property bool blocking: true
        command: blocking ? ["rfkill", "block", "all"] : ["rfkill", "unblock", "all"]
        environment: ({ "LC_ALL": "C", "LANG": "C" })
        onExited: service.airplaneDetectProc.running = true
    }

    function toggleAirplaneMode() {
        const newState = !service.airplaneModeEnabled
        service.airplaneModeEnabled = newState
        service.airplaneSetProc.blocking = newState
        service.airplaneSetProc.running = false
        service.airplaneSetProc.running = true
    }
    
    function refreshAirplaneMode() { service.airplaneDetectProc.running = true }

    // ═══════════════════ نقطة الاتصال (Hotspot) ═══════════════════
    property bool   hotspotActive:  false
    property bool   hotspotBusy:    false
    property int    hotspotClients: 0
    property string hotspotError:   ""
    readonly property string hotspotIface: NetworkManager.adapter ? NetworkManager.adapter.name : "wlan0"

    property QtObject hotspotSettings: QtObject {
        property string ssid:     SettingsManager.hotspotSsid
        property string password: SettingsManager.hotspotPassword
        property string band:     SettingsManager.hotspotBand
    }

    readonly property bool hotspotValid: hotspotSettings.ssid.trim().length >= 1 && hotspotSettings.ssid.trim().length <= 32 && hotspotSettings.password.length >= 8

    function setHotspotConfig(ssid, password, band) {
        hotspotSettings.ssid = ssid.trim()
        hotspotSettings.password = password
        hotspotSettings.band = band
    }

    function toggleHotspot() {
        if (service.hotspotBusy) return
        service.hotspotError = ""
        if (service.hotspotActive) {
            service.hotspotBusy = true
            service.hotspotStopProc.running = false
            service.hotspotStopProc.running = true
            return
        }
        if (!service.hotspotValid) {
            service.hotspotError = "SSID أو كلمة المرور غير صالحة"
            return
        }
        service.hotspotBusy = true
        service.hotspotStartProc.running = false
        service.hotspotStartProc.running = true
    }

    function refreshHotspot() { service.hotspotStatusProc.running = true }

    property Process hotspotStartProc: Process {
        command: ["nmcli", "dev", "wifi", "hotspot", "ifname", service.hotspotIface, "ssid", service.hotspotSettings.ssid.trim(), "password", service.hotspotSettings.password, "band", service.hotspotSettings.band]
        stdout: SplitParser { onRead: line => { const l = line.toLowerCase(); if (l.includes("error") || l.includes("failed")) service.hotspotError = line.trim() } }
        stderr: SplitParser { onRead: line => { if (line.trim() !== "") service.hotspotError = line.trim() } }
        onExited: code => {
            service.hotspotBusy = false; service.hotspotActive = (code === 0)
            if (code === 0) service.hotspotError = ""
            else if (service.hotspotError === "") service.hotspotError = "فشل التشغيل (" + code + ")"
        }
    }

    property Process hotspotStopProc: Process {
        command: ["bash", "-c", `nmcli con down Hotspot 2>/dev/null; nmcli con down Hotspot-1 2>/dev/null; sleep 0.3; nmcli -t -f NAME,UUID,TYPE con show | grep ':wifi:' | grep -iE '^[Hh]otspot' | cut -d: -f2 | xargs -r -I{} nmcli con delete uuid {} 2>/dev/null`]
        onExited: { service.hotspotBusy = false; service.hotspotActive = false; service.hotspotClients = 0 }
    }

    property Process hotspotStatusProc: Process {
        command: ["bash", "-c", "nmcli -t -f NAME,TYPE,STATE con show --active | grep -i hotspot | head -1"]
        stdout: StdioCollector {
            id: hotspotStatusOut
            onStreamFinished: { if (!service.hotspotBusy) service.hotspotActive = (hotspotStatusOut.text ?? "").trim() !== "" }
        }
    }

    property Process hotspotClientsProc: Process {
        command: ["bash", "-c", "iw dev " + service.hotspotIface + " station dump 2>/dev/null | grep -c Station"]
        stdout: StdioCollector {
            id: hotspotClientsOut
            onStreamFinished: {
                const n = parseInt((hotspotClientsOut.text ?? "").trim())
                service.hotspotClients = isNaN(n) ? 0 : n
            }
        }
    }

    property Timer hotspotPollTimer: Timer {
        interval: 6000; repeat: true; running: service.hotspotActive; triggeredOnStart: true
        onTriggered: {
            if (!service.hotspotBusy) service.hotspotStatusProc.running = true
            if (service.hotspotActive) service.hotspotClientsProc.running = true
        }
    }

    // ═══════════════════ تهيئة عند الإقلاع ═══════════════════
    function _applySavedLayout() {
        removedTiles = SettingsManager.qsRemovedTilesStr
            ? SettingsManager.qsRemovedTilesStr.split(",").filter(k => k.length > 0)
            : []
        if (SettingsManager.qsTileOrderStr) {
            const savedList = SettingsManager.qsTileOrderStr.split(",")
            tileOrder = savedList.filter(k => tileDefs.indexOf(k) >= 0)
                .concat(tileDefs.filter(k => savedList.indexOf(k) < 0 && removedTiles.indexOf(k) < 0))
        } else {
            tileOrder = tileDefs.slice()
        }
        if (SettingsManager.qsTileSizesStr) {
            try { tileSizes = JSON.parse(SettingsManager.qsTileSizesStr) } catch (e) {}
        } else {
            tileSizes = ({})
        }
        if (SettingsManager.qsContainerOrderStr) {
            containerOrder = SettingsManager.qsContainerOrderStr.split(",").filter(k => containerDefs.indexOf(k) >= 0)
        } else {
            containerOrder = containerDefs.slice()
        }
        tilesColumns = (SettingsManager.qsTilesColumns >= 2 && SettingsManager.qsTilesColumns <= 4)
            ? SettingsManager.qsTilesColumns
            : 4
        if (SettingsManager.qsContainerSizesStr) {
            try { containerSizes = Object.assign(containerSizes, JSON.parse(SettingsManager.qsContainerSizesStr)) } catch (e) {}
        }
    }

    Connections {
        target: SettingsManager
        function on_ReadyChanged() {
            if (SettingsManager._ready)
                service._applySavedLayout()
        }
        function onSettingsReloaded() { service._applySavedLayout() }
        function onSettingsReset()    { service._applySavedLayout() }
    }

    Component.onCompleted: {
        if (SettingsManager._ready)
            _applySavedLayout()
        kbdDetectProc.running = true
        airplaneDetectProc.running = true
    }
}
