// components/lockscreen/LockContext.qml
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pam

Scope {
    id: root
    signal unlocked()
    signal failed()

    // ===== الإعدادات المرتبطة بـ LockSettingsService (JSON مستقل) =====
    property string city: LockSettingsService.weatherCity
    property bool use24h: LockSettingsService.use24h
    property bool useArabicDigits: LockSettingsService.useArabicDigits
    property bool hideNotifContent: LockSettingsService.hideNotifContent
    property bool fingerprintEnabled: LockSettingsService.fingerprintEnabled
    readonly property string lang: Qt.locale().name.indexOf("ar") === 0 ? "ar" : "en"

    readonly property bool faceEnabled: LockSettingsService.faceEnabled && faceCfg.enabled
    readonly property int faceMaxRetries: LockSettingsService.faceRetries
    readonly property bool faceLowBatteryGuard: LockSettingsService.faceBatterySave
                                                && root.hasBattery
                                                && !root.batteryCharging
                                                && root.batteryPercent <= LockSettingsService.faceBatteryThreshold

    onCityChanged: {
        if (weatherProc && city.trim() !== "") {
            weatherProc.running = false
            weatherProc.running = true
        }
    }

    FileView {
        path: Quickshell.env("HOME") + "/.local/share/qsface/settings.json"
        watchChanges: true
        onFileChanged: reload()
        adapter: JsonAdapter {
            id: faceCfg
            property bool enabled: true
            property int retries: 3
            property bool battery_save: true
            property int auto_pause_battery: 15
        }
    }

    // ===== الترجمة =====
    readonly property var strings: ({
        faceScanning:  { ar: "جارٍ التعرف على الوجه...", en: "Scanning face..." },
        faceMatched:   { ar: "تم التحقق", en: "Face verified" },
        faceRetryHint: { ar: "تعذّر التعرف • انقر للإعادة", en: "Not recognized • Tap to retry" },
        wrong:         { ar: "كلمة المرور غير صحيحة", en: "Incorrect password" },
        retry:         { ar: "حاول مرة أخرى", en: "Try again" },
        multi:         { ar: "محاولات فاشلة متعددة", en: "Multiple failed attempts" },
        auth:          { ar: "جارٍ التحقق...", en: "Authenticating..." },
        enterPw:       { ar: "أدخل كلمة المرور للفتح", en: "Enter password to unlock" },
        typePw:        { ar: "اكتب كلمة المرور...", en: "Type password..." },
        startType:     { ar: "ابدأ الكتابة أو انقر للفتح...", en: "Start typing or click to unlock..." },
        hintLock:      { ar: "اكتب أو اسحب للأعلى للفتح", en: "Type or swipe up to unlock" },
        hintBounce:    { ar: "اضغط Esc للعودة للساعة", en: "Press Esc for ambient clock" },
        sleep:         { ar: "سكون", en: "Sleep" },
        reboot:        { ar: "إعادة", en: "Reboot" },
        off:           { ar: "إيقاف", en: "Off" },
        charging:      { ar: "قيد الشحن", en: "Charging" },
        offline:       { ar: "غير متصل", en: "Offline" },
        lockedFor:     { ar: "مقفل مؤقتًا", en: "Locked for" },
        sec:           { ar: "ث", en: "s" },
        fp:            { ar: "المس مستشعر البصمة", en: "Touch the fingerprint sensor" },
        face:          { ar: "انظر إلى الكاميرا", en: "Look at the camera" },
        inMin:         { ar: "بعد", en: "in" },
        min:           { ar: "د", en: "m" },
        hr:            { ar: "س", en: "h" },
        Fajr:          { ar: "الفجر", en: "Fajr" },
        Sunrise:       { ar: "الشروق", en: "Sunrise" },
        Dhuhr:         { ar: "الظهر", en: "Dhuhr" },
        Asr:           { ar: "العصر", en: "Asr" },
        Maghrib:       { ar: "المغرب", en: "Maghrib" },
        Isha:          { ar: "العشاء", en: "Isha" },
        notifs:        { ar: "الإشعارات", en: "Notifications" },
        clear:         { ar: "مسح", en: "Clear" },
        hidden:        { ar: "محتوى مخفي", en: "Content hidden" },
        moreNotifs:    { ar: "إشعارات أخرى", en: "more" }
    })
    function tr(k) { const s = strings[k]; return s ? (s[lang] || s.en) : k }
    function digits(s) {
        s = String(s)
        return useArabicDigits ? s.replace(/\d/g, d => "٠١٢٣٤٥٦٧٨٩"[d]) : s
    }
    function pad(n) { return n < 10 ? "0" + n : "" + n }
    function hourOf(d) {
        const h = d.getHours()
        return use24h ? pad(h) : pad(h % 12 === 0 ? 12 : h % 12)
    }

    // ===== حالة المصادقة =====
    property string currentText: ""
    property bool unlockInProgress: false
    property bool unlockSuccess: false
    property bool showFailure: false
    property bool showPassword: false
    property int failedAttempts: 0
    property int lockoutRemaining: 0
    property string errorMessage: tr("wrong")
    property string fpMessage: ""

    property string faceMessage: ""
    property bool faceStopped: false
    property bool faceFailedExhausted: false
    property int faceFails: 0
    readonly property bool faceScanning: faceEnabled && face.active && !faceStopped && !unlockSuccess
    readonly property string statusMessage:
        lockoutRemaining > 0 ? tr("lockedFor") + " " + digits(lockoutRemaining) + tr("sec")
        : unlockSuccess ? "✓"
        : unlockInProgress ? tr("auth")
        : showFailure ? errorMessage
        : (faceEnabled && faceMessage !== "" ? faceMessage
        : (fingerprintEnabled && fpMessage !== "" ? fpMessage : tr("enterPw")))

    // ===== بيانات النظام =====
    property string username: Quickshell.env("USER") || "User"
    property int batteryPercent: 100
    property bool batteryCharging: false
    property bool hasBattery: false
    property string networkName: "—"
    property bool networkConnected: true
    property bool capsLockOn: false
    property string kbLayout: "EN"
    property int volume: 0
    property bool muted: false

    // ===== الطقس =====
    property string weatherTemp: ""
    property string weatherIcon: ""

    onCurrentTextChanged: {
        if (currentText.length > 0 && showFailure && lockoutRemaining === 0)
            showFailure = false
        if (currentText.length > 0) stopFace()
    }

    function tryUnlock() {
        if (currentText === "" || unlockInProgress || unlockSuccess || lockoutRemaining > 0 || pam.active) return
        stopFace()
        unlockInProgress = true
        showFailure = false
        pam.start()
    }

    function finishUnlock() {
        if (unlockSuccess) return
        stopFace()
        unlockSuccess = true
        unlockInProgress = false
        unlockDelay.start()
    }

    function resetState() {
        currentText = ""
        unlockInProgress = false
        unlockSuccess = false
        showFailure = false
        showPassword = false
        fpMessage = ""
        faceMessage = ""
        faceFails = 0
        faceStopped = false
        faceFailedExhausted = false
    }

    function startFace(forceManual) {
        if (!faceEnabled || face.active || unlockSuccess || lockoutRemaining > 0) return
        if (!forceManual && faceLowBatteryGuard) {
            faceStopped = true
            faceFailedExhausted = false
            return
        }
        faceStopped = false
        faceFailedExhausted = false
        face.start()
    }

    function retryFaceManually() {
        faceFails = 0
        faceFailedExhausted = false
        startFace(true)
    }

    function stopFace() {
        faceStopped = true
        faceRetry.stop()
        faceMessage = ""
        if (face.active) face.abort()
    }

    function startFingerprint() {
        if (fingerprintEnabled && !fp.active && !unlockSuccess) fp.start()
    }

    // ===== أوامر النظام =====
    function powerOff() { Quickshell.execDetached(["systemctl", "poweroff"]) }
    function reboot()   { Quickshell.execDetached(["systemctl", "reboot"]) }
    function suspend()  { Quickshell.execDetached(["systemctl", "suspend"]) }
    function switchLayout() {
        Quickshell.execDetached(["hyprctl", "switchxkblayout", "all", "next"])
        sysPoller.restart()
    }
    function toggleMute() {
        muted = !muted
        Quickshell.execDetached(["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "toggle"])
    }
    function changeVolume(delta) {
        volume = Math.max(0, Math.min(100, volume + delta))
        Quickshell.execDetached(["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", volume + "%"])
    }

    Timer {
        id: unlockDelay
        interval: 450
        onTriggered: { root.failedAttempts = 0; root.unlocked() }
    }

    Timer {
        id: lockoutTimer
        interval: 1000; repeat: true
        onTriggered: {
            root.lockoutRemaining -= 1
            if (root.lockoutRemaining <= 0) {
                lockoutTimer.stop()
                root.showFailure = false
            }
        }
    }

    // ===== حالة النظام الدورية =====
    Process {
        id: sysProcess
        command: [
            "bash", "-c",
            "BAT_CAP=$(cat /sys/class/power_supply/BAT*/capacity 2>/dev/null | head -n1); " +
            "BAT_STAT=$(cat /sys/class/power_supply/BAT*/status 2>/dev/null | head -n1); " +
            "CAPS=$(cat /sys/class/leds/*capslock*/brightness 2>/dev/null | head -n1); " +
            "WIFI=$(nmcli -t -f active,ssid dev wifi 2>/dev/null | grep '^yes:' | cut -d: -f2 | head -n1); " +
            "KB=$(hyprctl devices -j 2>/dev/null | grep -oP '\"active_keymap\":\\s*\"\\K[^\"]+' | head -n1); " +
            "VOL=$(wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null); " +
            "printf '%s\\n%s\\n%s\\n%s\\n%s\\n%s\\n' \"$BAT_CAP\" \"$BAT_STAT\" \"$CAPS\" \"$WIFI\" \"$KB\" \"$VOL\""
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                const l = this.text.split("\n")
                if (l.length < 5) return
                const bCap = parseInt(l[0])
                root.hasBattery = !isNaN(bCap)
                if (root.hasBattery) {
                    root.batteryPercent = bCap
                    const st = l[1].trim()
                    root.batteryCharging = (st === "Charging" || st === "Full")
                }
                root.capsLockOn = (l[2].trim() === "1")
                const wifi = l[3].trim()
                root.networkConnected = wifi !== ""
                root.networkName = wifi !== "" ? wifi : root.tr("offline")
                const kb = (l[4] || "").trim()
                if (kb !== "") root.kbLayout = kb.toLowerCase().indexOf("arab") >= 0 ? "AR" : "EN"
                const v = (l[5] || "").trim()
                if (v.indexOf("Volume:") === 0) {
                    const f = parseFloat(v.split(/\s+/)[1])
                    if (!isNaN(f)) root.volume = Math.round(f * 100)
                    root.muted = v.indexOf("[MUTED]") >= 0
                }
            }
        }
    }

    Timer {
        id: sysPoller
        interval: 4000; repeat: true; running: true; triggeredOnStart: true
        onTriggered: if (!sysProcess.running) sysProcess.running = true
    }

    // ===== الطقس =====
    Process {
        id: weatherProc
        command: ["curl", "-sf", "--max-time", "8",
                  "https://wttr.in/" + root.city + "?format=%t|%c&lang=" + root.lang]
        stdout: StdioCollector {
            onStreamFinished: {
                const p = this.text.trim().split("|")
                if (p.length >= 2) {
                    root.weatherTemp = p[0].replace("+", "")
                    root.weatherIcon = p[1].trim()
                }
            }
        }
    }

    Timer {
        interval: 1800000; repeat: true; running: true; triggeredOnStart: true
        onTriggered: weatherProc.running = true
    }

    // ===== PAM: كلمة المرور =====
    PamContext {
        id: pam
        configDirectory: "pam"
        config: "password.conf"

        onPamMessage: { if (this.responseRequired) this.respond(root.currentText) }

        onCompleted: result => {
            root.unlockInProgress = false
            if (result == PamResult.Success) {
                root.finishUnlock()
            } else {
                root.currentText = ""
                root.failedAttempts += 1
                if (root.failedAttempts % 5 === 0) {
                    root.lockoutRemaining = 30 * Math.min(root.failedAttempts / 5, 6)
                    lockoutTimer.restart()
                }
                root.errorMessage = root.failedAttempts >= 3
                    ? root.tr("multi") + " (" + root.digits(root.failedAttempts) + ")"
                    : root.tr("wrong") + "، " + root.tr("retry")
                root.showFailure = true
                root.failed()
            }
        }
    }

    // ===== PAM: البصمة (اختياري) =====
    property int fpFails: 0
    PamContext {
        id: fp
        configDirectory: "pam"
        config: "fingerprint.conf"
        onPamMessage: root.fpMessage = root.tr("fp")
        onCompleted: result => {
            if (result == PamResult.Success) root.finishUnlock()
            else if (root.fingerprintEnabled && root.fpFails++ < 5) fpRetry.start()
        }
    }
    Timer { id: fpRetry; interval: 1200; onTriggered: root.startFingerprint() }

    // ===== PAM: الوجه (كاميرا IR) =====
    PamContext {
        id: face
        configDirectory: "pam"
        config: "face.conf"
        onActiveChanged: root.faceMessage = (active && !root.faceStopped) ? root.tr("faceScanning") : ""
        onCompleted: result => {
            if (root.faceStopped) return
            if (result == PamResult.Success) {
                root.faceFailedExhausted = false
                root.finishUnlock()
            } else if (root.faceEnabled && root.faceFails++ < root.faceMaxRetries) {
                faceRetry.start()
            } else {
                root.faceFailedExhausted = true
            }
        }
    }
    Timer { id: faceRetry; interval: 1500; onTriggered: root.startFace(false) }
}