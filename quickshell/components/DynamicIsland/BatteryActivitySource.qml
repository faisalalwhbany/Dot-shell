// BatteryActivitySource.qml
// يربط BatteryManager بسجل الأنشطة + تنبيهات (انخفاض / حرجة / اكتمال الشحن /
// توصيل الشاحن / فصل الشاحن).
//
// ── alwaysVisible ──
// تتحكّم فيما إذا كانت بطاقة البطارية تظهر دائماً في الجزيرة أم تقتصر على
// حالات الشحن/الحرجة/التنبيه. نشاط واحد بمعرّف ثابت "battery.status".
//
// ── التنبيهات ──
// كل تنبيه يُطلق مرة واحدة عند تجاوز الحد، ولا يُعاد إلا بعد إعادة التسلّح
// (ارتفاع النسبة hysteresis فوق الحد أو توصيل الشاحن). أول startupGraceMs
// بعد تشغيل الشل لا تُطلق تنبيهات، والحالات القائمة وقتها تُعتبر مُطلَقة.
// تنبيها التوصيل والفصل يُطلقان عند تغيّر فعلي في حالة الشاحن فقط (مع
// plugDebounceMs لتجاهل الارتعاش).
//
// ── tone (جديد) ──
// حالة لونية تُمرَّر في meta.tone:
// critical | low | full | charging | unplugged | normal
//
// ── الربط بالإعدادات (في DynamicIsland.qml) ──
//   BatteryActivitySource {
//       lowAlertEnabled:      SettingsManager.batteryLowAlert
//       criticalAlertEnabled: SettingsManager.batteryCriticalAlert
//       fullAlertEnabled:     SettingsManager.batteryFullAlert
//       plugAlertEnabled:     SettingsManager.batteryPlugAlert
//       unplugAlertEnabled:   SettingsManager.batteryUnplugAlert
//       lowThreshold:         SettingsManager.batteryLowThreshold
//       criticalThreshold:    SettingsManager.batteryCriticalThreshold
//       fullThreshold:        SettingsManager.batteryFullThreshold
//       soundEnabled:         SettingsManager.batteryAlertSound
//   }
//
// ── تركيز صريح ──
// الإشارة stateChanged تُطلَق عند تحوّلات الحالة الجوهرية وعند كل تنبيه،
// ليستدعي DynamicIsland.qml الدالة queueController.focus() صراحة.
// الإشارة alertFired تُستخدم لإرسال الإشعار المحلي إلى notifSource.postLocal.

import QtQuick
import Quickshell.Io
import qs.services

QtObject {
    id: source

    required property var registry
    readonly property string activityId: "battery.status"

    signal stateChanged(string id)
    signal alertFired(string kind, int percentage)

    property bool alwaysVisible: true

    // ── إعدادات التنبيهات ──
    property bool lowAlertEnabled: true
    property bool criticalAlertEnabled: true
    property bool fullAlertEnabled: true
    property bool plugAlertEnabled: true
    property bool unplugAlertEnabled: true
    property int lowThreshold: 20
    property int criticalThreshold: 10
    property int fullThreshold: 100
    property int hysteresis: 3
    property int startupGraceMs: 4000
    property int lowAlertMs: 8000
    property int criticalAlertMs: 12000
    property int fullAlertMs: 8000
    property int plugAlertMs: 4000
    property int plugDebounceMs: 800
    property bool soundEnabled: false
    property bool systemNotify: false
    property bool alertOnStartup: false

    property string soundLowFile: ""
    property string soundCriticalFile: ""
    property string soundFullFile: ""
    property string soundPlugFile: ""
    property string soundUnplugFile: ""

    // ── "" | "low" | "critical" | "full" | "plugged" | "unplugged" ──
    property string alertKind: ""
    property bool _ready: false
    property bool _lowFired: false
    property bool _critFired: false
    property bool _fullFired: false
    property string _plugState: ""
    property double _lastPlugAt: 0

    readonly property bool chargerActive: BatteryManager.isCharging || BatteryManager.isFullyCharged
    readonly property bool alertActive: alertKind !== ""
    readonly property bool plugAlertActive: alertKind === "plugged" || alertKind === "unplugged"
    readonly property bool shouldShow: source.alwaysVisible
        || source.chargerActive
        || BatteryManager.isCritical
        || source.alertActive

    readonly property bool _fullNow: BatteryManager.isFullyCharged
        || (BatteryManager.isCharging && BatteryManager.percentage >= source.fullThreshold)

    // ── الحالة اللونية ──
    readonly property string tone: {
        if (BatteryManager.isCritical || alertKind === "critical") return "critical"
        if (alertKind === "low") return "low"
        if (alertKind === "full" || _fullNow) return "full"
        if (chargerActive) return "charging"
        if (alertKind === "unplugged") return "unplugged"
        if (BatteryManager.percentage <= lowThreshold) return "low"
        return "normal"
    }

    function titleFor() {
        if (alertKind === "plugged")   return "تم توصيل الشاحن"
        if (alertKind === "unplugged") return "تم فصل الشاحن"
        if (alertKind === "full")      return "اكتمل الشحن"
        if (alertKind === "critical")  return "البطارية حرجة"
        if (alertKind === "low")       return "البطارية منخفضة"
        if (BatteryManager.isCharging) return "جارٍ الشحن"
        if (BatteryManager.isFullyCharged) return "مشحونة بالكامل"
        if (BatteryManager.isCritical) return "البطارية منخفضة جداً"
        return "البطارية"
    }

    function subtitleFor() {
        const p = BatteryManager.percentage
        const t = BatteryManager.timeRemainingText
        if (plugAlertActive)
            return t !== "جاري الحساب..." ? p + "% — " + t : p + "%"
        if (alertKind === "full")     return p + "% — يمكنك فصل الشاحن"
        if (alertKind === "critical") return p + "% — وصّل الشاحن الآن"
        if (alertKind === "low")      return p + "% — يُفضّل توصيل الشاحن"
        if (BatteryManager.isCharging) return t
        if (BatteryManager.isFullyCharged) return p + "%"
        if (BatteryManager.isCritical) return p + "% — " + t
        return BatteryManager.isDischarging && t !== "جاري الحساب..."
            ? p + "% — " + t
            : p + "%"
    }

    readonly property var snapshot: source.shouldShow ? {
        id: source.activityId,
        kind: "battery",
        persistent: source.chargerActive,
        priority: source.plugAlertActive ? 80
                : source.alertActive ? 95
                : (BatteryManager.isCritical ? 90 : (source.chargerActive ? 70 : 5)),
        dismissible: source.alertActive || !source.chargerActive,
        title: source.titleFor(),
        subtitle: source.subtitleFor(),
        progress: BatteryManager.percentage / 100,
        meta: {
            charging: source.chargerActive,
            low: BatteryManager.isCritical
                 || source.alertKind === "low"
                 || source.alertKind === "critical",
            tone: source.tone,
            alert: source.alertKind,
            percentage: BatteryManager.percentage,
            health: BatteryManager.batteryHealth,
            watts: BatteryManager.batteryWatts
        }
    } : null

    onSnapshotChanged: {
        if (snapshot) registry.publish(snapshot)
        else registry.end(activityId)
    }

    // ── منطق التنبيهات ──
    function fire(kind) {
        const enabled = kind === "full"      ? source.fullAlertEnabled
                      : kind === "critical"  ? source.criticalAlertEnabled
                      : kind === "plugged"   ? source.plugAlertEnabled
                      : kind === "unplugged" ? source.unplugAlertEnabled
                      :                        source.lowAlertEnabled
        if (!enabled) return

        source.alertKind = kind
        alertTimer.interval = kind === "critical" ? source.criticalAlertMs
                            : kind === "low" ? source.lowAlertMs
                            : (kind === "plugged" || kind === "unplugged") ? source.plugAlertMs
                            : source.fullAlertMs
        alertTimer.restart()
        source.alertFired(kind, BatteryManager.percentage)
        source.stateChanged(source.activityId)
        source.playSound(kind)
        source.sendSystemNotification(kind)
    }

    function clearAlert() {
        alertTimer.stop()
        source.alertKind = ""
    }

    function evaluate() {
        if (!source._ready) return
        const p = BatteryManager.percentage
        const charging = BatteryManager.isCharging || BatteryManager.isFullyCharged
        const h = source.hysteresis

        // إعادة التسلّح
        if (charging || p > source.lowThreshold + h)      source._lowFired = false
        if (charging || p > source.criticalThreshold + h) source._critFired = false
        if (!source._fullNow && (BatteryManager.isDischarging || p <= source.fullThreshold - h))
            source._fullFired = false

        // انخفاض / حرجة
        if (!charging && p > 0) {
            if (p <= source.criticalThreshold && !source._critFired) {
                source._critFired = true
                source._lowFired = true
                source.fire("critical")
            } else if (p <= source.lowThreshold && !source._lowFired) {
                source._lowFired = true
                source.fire("low")
            }
        }

        // اكتمال الشحن
        if (source._fullNow && !source._fullFired) {
            source._fullFired = true
            const justPlugged = Date.now() - source._lastPlugAt < 3000
            if (!justPlugged) source.fire("full")
        }

        // إنهاء تنبيه التوصيل/الفصل إذا انعكست الحالة
        if (source.alertKind === "plugged" && !charging) source.clearAlert()
        if (source.alertKind === "unplugged" && charging) source.clearAlert()

        // إنهاء التنبيه إذا زالت أسبابه
        if (source.alertKind === "full" && !source._fullNow) source.clearAlert()
        if ((source.alertKind === "low" || source.alertKind === "critical") && charging)
            source.clearAlert()
    }

    // ── توصيل / فصل الشاحن ──
    function evaluatePlug() {
        let cur = ""
        if (BatteryManager.isCharging || BatteryManager.isFullyCharged) cur = "plugged"
        else if (BatteryManager.isDischarging) cur = "unplugged"
        if (cur === "" || cur === source._plugState) return

        const previous = source._plugState
        source._plugState = cur
        if (!source._ready || previous === "") return

        source._lastPlugAt = Date.now()
        if (cur === "plugged") {
            source.fire("plugged")
        } else {
            if (BatteryManager.percentage > source.lowThreshold)
                source.fire("unplugged")
        }
    }

    property Timer plugDebounce: Timer {
        interval: source.plugDebounceMs
        repeat: false
        onTriggered: source.evaluatePlug()
    }

    property Timer alertTimer: Timer {
        repeat: false
        onTriggered: source.alertKind = ""
    }

    property Timer graceTimer: Timer {
        interval: source.startupGraceMs
        running: true
        repeat: false
        onTriggered: {
            const p = BatteryManager.percentage
            const charging = BatteryManager.isCharging || BatteryManager.isFullyCharged

            if (!source.alertOnStartup) {
                source._lowFired  = !charging && p > 0 && p <= source.lowThreshold
                source._critFired = !charging && p > 0 && p <= source.criticalThreshold
                source._fullFired = source._fullNow
            }

            source.evaluatePlug()
            source._ready = true
            if (source.alertOnStartup) source.evaluate()
        }
    }

    // ── صوت التنبيه ──
    property Process soundProc: Process {
        stderr: StdioCollector {
            onStreamFinished: if (text.trim() !== "") console.warn("[battery] sound:", text.trim())
        }
    }

    function playSound(kind) {
        if (!source.soundEnabled) return

        const custom = kind === "full"      ? source.soundFullFile
                     : kind === "critical"  ? source.soundCriticalFile
                     : kind === "plugged"   ? source.soundPlugFile
                     : kind === "unplugged" ? source.soundUnplugFile
                     :                        source.soundLowFile
        const name = kind === "full"      ? "complete"
                   : kind === "critical"  ? "dialog-error"
                   : kind === "plugged"   ? "power-plug"
                   : kind === "unplugged" ? "power-unplug"
                   :                        "dialog-warning"

        const script =
            'f="$1"; case "$f" in "~/"*) f="$HOME/${f#\\~/}";; esac; ' +
            '[ -f "$f" ] || f="/usr/share/sounds/freedesktop/stereo/$2.oga"; ' +
            '[ -f "$f" ] || { echo "sound file not found: $f" >&2; exit 1; }; ' +
            'if command -v pw-play >/dev/null; then pw-play "$f"; ' +
            'elif command -v paplay >/dev/null; then paplay "$f"; ' +
            'else canberra-gtk-play -f "$f"; fi'

        soundProc.running = false
        soundProc.command = ["bash", "-c", script, "_", custom, name]
        soundProc.running = true
    }

    property Process notifyProc: Process {}

    function sendSystemNotification(kind) {
        if (!source.systemNotify) return
        notifyProc.running = false
        notifyProc.command = ["notify-send", "-a", "Battery",
            "-u", kind === "critical" ? "critical" : "normal",
            "-i", BatteryManager.batteryIcon,
            source.titleFor(), source.subtitleFor()]
        notifyProc.running = true
    }

    // ── مراقبة BatteryManager ──
    property Connections stateConn: Connections {
        target: BatteryManager
        function onIsChargingChanged()     { if (source.snapshot) source.stateChanged(source.activityId); source.evaluate(); plugDebounce.restart() }
        function onIsFullyChargedChanged() { if (source.snapshot) source.stateChanged(source.activityId); source.evaluate(); plugDebounce.restart() }
        function onIsCriticalChanged()     { if (source.snapshot) source.stateChanged(source.activityId) }
        function onIsDischargingChanged()  { source.evaluate(); plugDebounce.restart() }
        function onPercentageChanged()     { source.evaluate() }
    }

    onLowThresholdChanged:      evaluate()
    onCriticalThresholdChanged: evaluate()
    onFullThresholdChanged:     evaluate()

    Component.onCompleted: if (snapshot) registry.publish(snapshot)
}