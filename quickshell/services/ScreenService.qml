// ScreenService.qml
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.services

Singleton {
    id: screenService

    // ══════════════════════════════════════════
    // ===== مسارات الملفات =====
    // ══════════════════════════════════════════
    readonly property string homePath:              Quickshell.env("HOME")
    readonly property string configuratorPath:      homePath + "/.config/quickshell/scripts/hyprconfigurator.py"
    readonly property string shellOverridesPath:    homePath + "/.config/hypr/Overrides/shellOverrides/main.lua"
    readonly property string monitorsConfigPath:    homePath + "/.config/hypr/Overrides/shellOverrides/monitors.lua"
    readonly property string primaryMonitorFilePath: homePath + "/.config/quickshell/primary_monitor.json"

    // ══════════════════════════════════════════
    // ===== خصائص الشاشات =====
    // ══════════════════════════════════════════
    property var monitors:      []
    property int activeMonitor: 0

    // آخر شاشة جُعلت مرآة (يبقى حتى لو اختفت الشاشة من "monitors" الحالية)
    property string _lastMirroredMonitor: ""

    // ─── القيم الحقيقية من hyprctl ───
    readonly property string _rawName:        monitors[activeMonitor]?.name          ?? ""
    readonly property int    _rawWidth:       monitors[activeMonitor]?.width         ?? 0
    readonly property int    _rawHeight:      monitors[activeMonitor]?.height        ?? 0
    readonly property real   _rawRefreshRate: monitors[activeMonitor]?.refreshRate   ?? 60.0
    readonly property real   _rawScale:       monitors[activeMonitor]?.scale         ?? 1.0
    readonly property int    _rawX:           monitors[activeMonitor]?.x             ?? 0
    readonly property int    _rawY:           monitors[activeMonitor]?.y             ?? 0
    readonly property int    _rawTransform:   monitors[activeMonitor]?.transform     ?? 0
    readonly property bool   _rawVrr:         monitors[activeMonitor]?.vrr           ?? false
    readonly property bool   _rawHdr:         monitors[activeMonitor]?.hdr           ?? false

    // ─── القيم المعروضة في الـ UI (pending buffer) ───
    property string currentName:        _rawName
    property int    currentWidth:       _rawWidth
    property int    currentHeight:      _rawHeight
    property real   currentRefreshRate: _rawRefreshRate
    property real   currentScale:       _rawScale
    property int    currentX:           _rawX
    property int    currentY:           _rawY
    property int    currentTransform:   _rawTransform
    property bool   currentVrr:         _rawVrr
    property bool   currentHdr:         _rawHdr
    property bool   currentFocused:     monitors[activeMonitor]?.focused       ?? false
    property string currentMake:        monitors[activeMonitor]?.make          ?? ""
    property string currentModel:       monitors[activeMonitor]?.model         ?? ""
    property var    currentModes:       monitors[activeMonitor]?.availableModes ?? []
    property bool   currentDisabled:    monitors[activeMonitor]?.disabled      ?? false

    // مؤقت لتمرير موضع X/Y لـ saveAfterApplyTimer
    property string _pendingSavePosX: ""
    property string _pendingSavePosY: ""

    // ─── مزامنة الـ buffer مع القيم الحقيقية ───
    onActiveMonitorChanged: _syncFromRaw()

    on_RawNameChanged:        { if (!applyMonitorProc.running) _syncFromRaw() }
    on_RawScaleChanged:       { if (!applyMonitorProc.running) _syncFromRaw() }
    on_RawTransformChanged:   { if (!applyMonitorProc.running) _syncFromRaw() }
    on_RawVrrChanged:         { if (!applyMonitorProc.running) _syncFromRaw() }
    on_RawRefreshRateChanged: { if (!applyMonitorProc.running) _syncFromRaw() }
    on_RawWidthChanged:       { if (!applyMonitorProc.running) _syncFromRaw() }
    on_RawHeightChanged:      { if (!applyMonitorProc.running) _syncFromRaw() }
    on_RawXChanged:           { if (!applyMonitorProc.running) _syncFromRaw() }
    on_RawYChanged:           { if (!applyMonitorProc.running) _syncFromRaw() }

    function _syncFromRaw() {
        currentName        = _rawName
        currentWidth       = _rawWidth
        currentHeight      = _rawHeight
        currentRefreshRate = _rawRefreshRate
        currentScale       = _rawScale
        currentX           = _rawX
        currentY           = _rawY
        currentTransform   = _rawTransform
        currentVrr         = _rawVrr
        currentHdr         = _rawHdr
        currentFocused     = monitors[activeMonitor]?.focused       ?? false
        currentMake        = monitors[activeMonitor]?.make          ?? ""
        currentModel       = monitors[activeMonitor]?.model         ?? ""
        currentModes       = monitors[activeMonitor]?.availableModes ?? []
        currentDisabled    = monitors[activeMonitor]?.disabled      ?? false
    }

    // ══════════════════════════════════════════
    // ===== أدوات بناء استدعاءات hl.monitor(...) عبر "hyprctl eval" =====
    // ══════════════════════════════════════════
    function _luaValue(v) {
        if (typeof v === "boolean") return v ? "true" : "false"
        if (typeof v === "number")  return String(v)
        return "\"" + String(v).replace(/"/g, "\\\"") + "\""
    }

    function _buildMonitorCall(fields) {
        const parts = []
        for (const k in fields) {
            if (fields[k] === undefined || fields[k] === null) continue
            parts.push(k + "=" + screenService._luaValue(fields[k]))
        }
        return "hl.monitor({" + parts.join(",") + "})"
    }

    // تطبيق فوري عبر "hyprctl eval" فقط — بلا كتابة ملف وبلا "hyprctl reload"
    function _applyLive(fields, proc) {
        const expr = screenService._buildMonitorCall(fields)
        // ▼ إضافة "-r" لإجبار إعادة حساب الحالة الكاملة فور تنفيذ eval ▼
        proc.command = ["hyprctl", "-r", "eval", expr]
        proc.running = false
        proc.running = true
    }

    // حفظ دائم (لشاشة واحدة، بلا إشعار إن لم يُطلب)
    function _persistFields(name, fields, notifyMsg) {
        const cfg = monitorsConfigPath
        const luaLine = screenService._buildMonitorCall(fields)
        persistProc.command = ["bash", "-c",
            "touch \"" + cfg + "\"; " +
            "grep -v 'output=\"" + name + "\"' \"" + cfg + "\" > /tmp/_mon.tmp 2>/dev/null; mv /tmp/_mon.tmp \"" + cfg + "\"; " +
            "echo " + JSON.stringify(luaLine) + " >> \"" + cfg + "\"; " +
            "hyprctl reload 2>/dev/null" +
            (notifyMsg ? ("; notify-send '󰍹 الشاشات' " + JSON.stringify(notifyMsg) + " --icon=display") : "")
        ]
        persistProc.running = false
        persistProc.running = true
    }

    // ══════════════════════════════════════════
    // ===== الشاشة الأساسية (Primary) — ملف JSON مستقل خاص بهذه الخدمة =====
    // ══════════════════════════════════════════
    property string primaryMonitorName: primaryMonitorAdapter.name

    property FileView primaryMonitorFile: FileView {
        id: primaryMonitorFileView
        path: screenService.primaryMonitorFilePath
        watchChanges: true
        onFileChanged: reload()
        onLoadFailed: (error) => {
            if (error === FileViewError.FileNotFound) {
                setText(JSON.stringify({ name: "" }, null, 2))
            }
        }

        JsonAdapter {
            id: primaryMonitorAdapter
            property string name: ""
        }
    }

    readonly property var primaryMonitorInfo: {
        if (primaryMonitorName !== "") {
            const found = monitors.find(m => m.name === primaryMonitorName)
            if (found) return found
        }
        return monitors.find(m => m.focused === true) || monitors[0] || null
    }

    function setPrimaryMonitor(name) {
        if (!name || name === primaryMonitorName) return
        primaryMonitorAdapter.name = name
        identifyNotifyProc.command = ["notify-send", "󰍹 الشاشات", "تم تعيين " + name + " كشاشة أساسية", "--icon=display"]
        identifyNotifyProc.running = false
        identifyNotifyProc.running = true
    }

    function isPrimary(name) {
        return primaryMonitorInfo ? primaryMonitorInfo.name === name : false
    }

    // ══════════════════════════════════════════
    // ===== دوال الشاشات =====
    // ══════════════════════════════════════════
    function fetchMonitors() {
        fetchMonitorsProc.running = false
        fetchMonitorsProc.running = true
    }

    // تطبيق فوري على الجلسة الحالية بدون reload كامل — عبر "hyprctl eval hl.monitor(...)"
    function applyMonitor(name, res, hz, x, y, scale, transform, vrr) {
        // ─── Optimistic update فوري للـ UI (فقط إن كانت الشاشة النشطة حالياً) ───
        if (name === currentName) {
            const scaleNum     = parseFloat(scale)
            const transformNum = parseInt(transform) || 0
            const vrrBool      = (vrr === true || vrr === "true" || vrr === 1)
            currentScale       = scaleNum
            currentTransform   = transformNum
            currentVrr         = vrrBool
            currentX           = parseInt(x) || 0
            currentY           = parseInt(y) || 0
            const resParts     = String(res).split("x")
            if (resParts.length === 2) {
                currentWidth  = parseInt(resParts[0]) || currentWidth
                currentHeight = parseInt(resParts[1]) || currentHeight
            }
            currentRefreshRate = parseFloat(hz)
        }

        const hzClean       = parseFloat(hz).toString()
        const scaleClean    = parseFloat(scale)
        const px            = parseInt(x) || 0
        const py            = parseInt(y) || 0
        const transformNum2 = parseInt(transform) || 0
        const vrrBool2      = (vrr === true || vrr === "true" || vrr === 1)

        const fields = {
            output:   name,
            mode:     res + "@" + hzClean,
            position: px + "x" + py,
            scale:    scaleClean
        }
        if (transformNum2 > 0) fields.transform = transformNum2
        if (vrrBool2)           fields.vrr = true

        _applyLive(fields, applyMonitorProc)
    }

    // تطبيق فوري + حفظ دائم تلقائياً في خطوة واحدة
    function applyAndSave(name, res, hz, x, y, scale, transform, vrr) {
        _pendingSavePosX = String(x)
        _pendingSavePosY = String(y)
        applyMonitor(name, res, hz, x, y, scale, transform, vrr)
        saveAfterApplyTimer.restart()
    }

    // ── تحديد موضع حر (x, y) لشاشة بالاسم — تُستخدم من واجهة السحب المرئي ──
    // تحافظ على كل خصائصها الأخرى (الدقة، المقياس، الدوران، VRR) كما هي.
    function setMonitorPosition(name, x, y) {
        const m = monitors.find(mm => mm.name === name)
        if (!m) return
        const px = Math.round(x)
        const py = Math.round(y)

        // ▼▼▼ تحديث فوري لمصفوفة monitors نفسها — لأي شاشة، بلا شرط currentName ▼▼▼
        const idx = monitors.findIndex(mm => mm.name === name)
        if (idx >= 0) {
            const updated = monitors.slice()
            updated[idx] = Object.assign({}, updated[idx], { x: px, y: py })
            monitors = updated
        }
        // ▲▲▲ نهاية التحديث الفوري ▲▲▲

        applyMonitor(m.name, m.width + "x" + m.height, m.refreshRate, px, py, m.scale, m.transform || 0, m.vrr === true)

        const fields = {
            output: m.name,
            mode: m.width + "x" + m.height + "@" + parseFloat(m.refreshRate).toString(),
            position: px + "x" + py,
            scale: parseFloat(m.scale || 1)
        }
        if ((m.transform || 0) > 0) fields.transform = m.transform
        if (m.vrr === true) fields.vrr = true
        _persistFields(m.name, fields, null)
    }

    function disableMonitor(name) {
        if (!name) return
        _applyLive({ output: name, disabled: true }, disableMonitorProc)
        _persistFields(name, { output: name, disabled: true }, "تم تعطيل " + name)
    }

    // ── إعادة تفعيل شاشة معطَّلة سابقاً ──
    function enableMonitor(name, res, hz, x, y, scale) {
        if (!name) return
        const fields = { output: name, disabled: false }
        fields.mode     = res ? (res + (hz ? "@" + parseFloat(hz).toString() : "")) : "preferred"
        fields.position = (x !== undefined && y !== undefined) ? ((parseInt(x) || 0) + "x" + (parseInt(y) || 0)) : "auto"
        fields.scale    = scale ? parseFloat(scale) : 1

        _applyLive(fields, enableMonitorProc)
        _persistFields(name, fields, "تم تفعيل " + name)
    }

    // ── إظهار اسم/دقة كل شاشة متصلة مؤقتاً ──
    signal identifyRequested()
    function identifyMonitors() {
        identifyRequested()
        if (monitors.length === 0) return
        const cmds = monitors.map(m =>
            "notify-send " + JSON.stringify("󰍹 " + m.name) +
            " " + JSON.stringify(m.width + "x" + m.height + "  @ (" + m.x + "," + m.y + ")" +
                (screenService.isPrimary(m.name) ? "  •  أساسية" : "")) +
            " --icon=display -t 3000"
        )
        identifyProc.command = ["bash", "-c", cmds.join(" ; ")]
        identifyProc.running = false
        identifyProc.running = true
    }

    // ── ترتيب كل الشاشات النشطة أفقياً بلا تداخل ──
    function arrangeHorizontally() {
        const active = monitors.filter(m => m.disabled !== true)
        if (active.length === 0) return
        let cursorX = 0
        for (const m of active) {
            const scaleVal = m.scale || 1
            const logicalW = Math.round(m.width / scaleVal)
            applyMonitor(m.name, m.width + "x" + m.height, m.refreshRate, cursorX, 0, scaleVal, m.transform || 0, m.vrr === true)
            cursorX += logicalW
        }
        saveAllTimer.restart()
    }

    // ── تبديل موضعي شاشتين دفعة واحدة ──
    function swapPositions(nameA, nameB) {
        const a = monitors.find(m => m.name === nameA)
        const b = monitors.find(m => m.name === nameB)
        if (!a || !b) return
        applyMonitor(a.name, a.width + "x" + a.height, a.refreshRate, b.x, b.y, a.scale, a.transform || 0, a.vrr === true)
        applyMonitor(b.name, b.width + "x" + b.height, b.refreshRate, a.x, a.y, b.scale, b.transform || 0, b.vrr === true)
        saveAllTimer.restart()
    }

    // ── جعل شاشة تعرض نفس محتوى شاشة أخرى (مرآة) — تطبيق حي فقط، بلا حفظ/reload ──
    function setMirrorOf(name, sourceName) {
        if (!name || !sourceName || name === sourceName) return
        _lastMirroredMonitor = name
        const fields = { output: name, mode: "preferred", position: "auto", scale: 1, mirror: sourceName }
        _applyLive(fields, mirrorProc)
    }

    // ── إلغاء المرآة عن شاشة محدَّدة بالاسم مباشرة (mirror="" فارغ) ──
    function clearMirror(name) {
        if (!name) return
        const fields = { output: name, mode: "preferred", position: "auto", scale: 1, mirror: "" }
        _applyLive(fields, mirrorProc)
        if (_lastMirroredMonitor === name) _lastMirroredMonitor = ""
    }

    // ── إلغاء آخر مرآة معروفة ──
    function clearAnyMirror() {
        const target = _lastMirroredMonitor || currentName
        if (!target) return
        clearMirror(target)
    }

    // حفظ دائم لشاشة واحدة في ملف Lua + reload
    function saveMonitorConfig(posX, posY) {
        if (!currentName) return
        const px       = parseInt(posX) || currentX
        const py       = parseInt(posY) || currentY
        const hzClean  = parseFloat(currentRefreshRate).toString()
        const scaleNum = parseFloat(currentScale)

        const fields = {
            output:   currentName,
            mode:     currentWidth + "x" + currentHeight + "@" + hzClean,
            position: px + "x" + py,
            scale:    scaleNum
        }
        if (currentTransform > 0) fields.transform = currentTransform
        if (currentVrr)            fields.vrr = true

        _persistFields(currentName, fields, "تم حفظ إعدادات " + currentName)
    }

    // ── حفظ إعدادات كل الشاشات دفعة واحدة ──
    function saveAllMonitors() {
        if (monitors.length === 0) return
        const lines = monitors
            .filter(m => m.disabled !== true)
            .map(m => {
                const fields = {
                    output:   m.name,
                    mode:     m.width + "x" + m.height + "@" + parseFloat(m.refreshRate).toString(),
                    position: m.x + "x" + m.y,
                    scale:    parseFloat(m.scale || 1)
                }
                if ((m.transform || 0) > 0) fields.transform = m.transform
                if (m.vrr === true)         fields.vrr = true
                return screenService._buildMonitorCall(fields)
            })

        const script = "printf '%s\\n' " + lines.map(l => JSON.stringify(l)).join(" ") +
            " > \"" + monitorsConfigPath + "\"; hyprctl reload 2>/dev/null; " +
            "notify-send '󰍹 الشاشات' 'تم حفظ ترتيب كل الشاشات' --icon=display"

        saveAllProc.command = ["bash", "-c", script]
        saveAllProc.running = false
        saveAllProc.running = true
    }

    // ══════════════════════════════════════════
    // ===== خصائص الوضع الليلي =====
    // ══════════════════════════════════════════
    property bool   nightModeEnabled:   SettingsManager.nightModeEnabled   ?? false
    property int    nightModeTemp:      SettingsManager.nightModeTemp      ?? 3500
    property bool   nightModeScheduled: SettingsManager.nightModeScheduled ?? false
    property string nightModeStartTime: SettingsManager.nightModeStartTime ?? "22:00"
    property string nightModeEndTime:   SettingsManager.nightModeEndTime   ?? "07:00"
    property string currentTime:        "00:00"
    property bool   isNightTime:        false

    // ══════════════════════════════════════════
    // ===== خصائص وضع القراءة =====
    // ══════════════════════════════════════════
    property bool readingModeEnabled: SettingsManager.readingModeEnabled ?? false

    // ══════════════════════════════════════════
    // ===== مراقبة التغييرات =====
    // ══════════════════════════════════════════
    onNightModeEnabledChanged: {
        SettingsManager.nightModeEnabled = nightModeEnabled
        applyNightMode(nightModeEnabled)
    }
    onNightModeTempChanged: {
        SettingsManager.nightModeTemp = nightModeTemp
        if (nightModeEnabled) applyNightMode(true)
    }
    onNightModeScheduledChanged: { SettingsManager.nightModeScheduled = nightModeScheduled }
    onNightModeStartTimeChanged: { SettingsManager.nightModeStartTime = nightModeStartTime }
    onNightModeEndTimeChanged:   { SettingsManager.nightModeEndTime   = nightModeEndTime   }
    onReadingModeEnabledChanged: {
        SettingsManager.readingModeEnabled = readingModeEnabled
        applyReadingMode(readingModeEnabled)
    }

    // ══════════════════════════════════════════
    // ===== دوال الوضع الليلي =====
    // ══════════════════════════════════════════
    function checkNightTime() {
        const now   = new Date()
        const hhmm  = now.getHours() * 60 + now.getMinutes()
        const p1    = nightModeStartTime.split(":").map(Number)
        const p2    = nightModeEndTime.split(":").map(Number)
        const start = (p1[0] ?? 0) * 60 + (p1[1] ?? 0)
        const end   = (p2[0] ?? 0) * 60 + (p2[1] ?? 0)
        currentTime = now.getHours().toString().padStart(2, "0") + ":" +
                      now.getMinutes().toString().padStart(2, "0")
        isNightTime = start > end
            ? (hhmm >= start || hhmm < end)
            : (hhmm >= start && hhmm < end)
    }

    function applyNightMode(enable) {
        if (enable) {
            nightKillProc.running = false
            nightKillProc.running = true
            nightStartTimer.restart()
        } else {
            nightStartTimer.stop()
            nightStartProc.running = false
            nightKillProc.running  = false
            nightKillProc.running  = true
        }
    }

    // ══════════════════════════════════════════
    // ===== دوال وضع القراءة =====
    // ══════════════════════════════════════════
    function applyReadingMode(enable) {
        if (enable) {
            createShaderProc.running = false
            createShaderProc.running = true
        } else {
            readingOffProc.running = false
            readingOffProc.running = true
        }
    }

    // ══════════════════════════════════════════
    // ===== التهيئة =====
    // ══════════════════════════════════════════
    Component.onCompleted: {
        fetchMonitorsProc.running = true
        checkNightTime()
        if (nightModeEnabled)   applyNightMode(true)
        if (readingModeEnabled) applyReadingMode(true)
    }

    // ══════════════════════════════════════════
    // ===== المؤقتات =====
    // ══════════════════════════════════════════
    Timer {
        id: nightStartTimer
        interval: 300; repeat: false
        onTriggered: {
            nightStartProc.command = ["hyprsunset", "-t", screenService.nightModeTemp.toString()]
            nightStartProc.running = false
            nightStartProc.running = true
        }
    }

    Timer {
        interval: 60000; repeat: true
        running: screenService.nightModeScheduled
        triggeredOnStart: true
        onTriggered: {
            screenService.checkNightTime()
            const should = screenService.isNightTime
            if (should !== screenService.nightModeEnabled)
                screenService.nightModeEnabled = should
        }
    }

    // تأخير 100ms بين applyMonitor و saveMonitorConfig
    Timer {
        id: saveAfterApplyTimer
        interval: 100; repeat: false
        onTriggered: screenService.saveMonitorConfig(
            screenService._pendingSavePosX,
            screenService._pendingSavePosY)
    }

    // تأخير قصير يجمع عمليات تطبيق متعددة قبل الحفظ الجماعي
    Timer {
        id: saveAllTimer
        interval: 250; repeat: false
        onTriggered: screenService.saveAllMonitors()
    }

    // تأخير 2 ثانية قبل إعادة جلب بيانات الشاشات
    Timer {
        id: syncDelayTimer
        interval: 2000; repeat: false
        onTriggered: {
            fetchMonitorsProc.running = false
            fetchMonitorsProc.running = true
        }
    }

    // ══════════════════════════════════════════
    // ===== العمليات — الوضع الليلي =====
    // ══════════════════════════════════════════
    Process { id: nightStartProc; running: false }
    Process { id: nightKillProc; command: ["pkill", "-f", "hyprsunset"]; running: false }

    // ══════════════════════════════════════════
    // ===== العمليات — وضع القراءة =====
    // ══════════════════════════════════════════
    Process {
        id: createShaderProc
        running: false
        command: ["bash", "-c",
            "d=\"" + screenService.homePath + "/.config/hypr/shaders\"; " +
            "f=\"$d/grayscale.glsl\"; mkdir -p \"$d\"; " +
            "printf '#version 300 es\\nprecision highp float;\\n" +
            "in vec2 v_texcoord;\\nuniform sampler2D tex;\\nout vec4 fragColor;\\n" +
            "void main(){\\n" +
            "    vec4 c = texture(tex, v_texcoord);\\n" +
            "    float g = dot(c.rgb, vec3(0.299, 0.587, 0.114));\\n" +
            "    fragColor = vec4(vec3(g), c.a);\\n" +
            "}\\n' > \"$f\"; " +
            "python3 \"" + screenService.configuratorPath + "\"" +
            " --file \"" + screenService.shellOverridesPath + "\"" +
            " --set decoration:screen_shader \"$f\" 2>/dev/null; " +
            "hyprctl reload 2>/dev/null"
        ]
    }

    Process {
        id: readingOffProc
        running: false
        command: ["bash", "-c",
            "python3 \"" + screenService.configuratorPath + "\"" +
            " --file \"" + screenService.shellOverridesPath + "\"" +
            " --reset decoration:screen_shader 2>/dev/null; " +
            "hyprctl reload 2>/dev/null"
        ]
    }

    // ══════════════════════════════════════════
    // ===== العمليات — الشاشات =====
    // ══════════════════════════════════════════
    Process {
        id: fetchMonitorsProc
        running: false
        command: ["bash", "-c", "hyprctl -j monitors all 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: {
                try   { screenService.monitors = JSON.parse(text) }
                catch (e) { console.warn("ScreenService:", e) }
            }
        }
    }

    Process {
        id: applyMonitorProc
        running: false
        onRunningChanged: {
            if (!running) syncDelayTimer.restart()
        }
    }

    Process {
        id: disableMonitorProc
        running: false
        onRunningChanged: {
            if (!running) {
                fetchMonitorsProc.running = false
                fetchMonitorsProc.running = true
            }
        }
    }

    Process {
        id: enableMonitorProc
        running: false
        onRunningChanged: {
            if (!running) {
                fetchMonitorsProc.running = false
                fetchMonitorsProc.running = true
            }
        }
    }

    Process {
        id: mirrorProc
        running: false
        onRunningChanged: {
            if (!running) {
                fetchMonitorsProc.running = false
                fetchMonitorsProc.running = true
            }
        }
    }

    Process {
        id: persistProc
        running: false
        onRunningChanged: {
            if (!running) {
                fetchMonitorsProc.running = false
                fetchMonitorsProc.running = true
            }
        }
    }

    Process {
        id: saveAllProc
        running: false
        onRunningChanged: {
            if (!running) {
                fetchMonitorsProc.running = false
                fetchMonitorsProc.running = true
            }
        }
    }

    Process { id: identifyProc; running: false }
    Process { id: identifyNotifyProc; running: false }
}