// IdleService.qml
pragma Singleton
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.services

Singleton {
    id: idleService

    property bool screenOff:  false
    property bool locked:     false
    property bool dimmed:     false
    property bool inhibited:  false

    readonly property bool idleMonitorAvailable: {
        try { return typeof IdleMonitor !== "undefined" }
        catch (e) { return false }
    }

    property bool _enableGate: true

    function _rearmMonitors() {
        _enableGate = false
        Qt.callLater(() => { _enableGate = true })
    }

    property var _dimMonitor:       null
    property var _screenOffMonitor: null
    property var _lockMonitor:      null
    property var _wakeMonitor:      null

    function _createMonitors() {
        if (!idleMonitorAvailable) {
            console.warn("IdleService: IdleMonitor غير متاح — إدارة الطاقة معطّلة")
            return
        }

        const qml = `
            import QtQuick
            import Quickshell.Wayland
            IdleMonitor {
                enabled: false
                respectInhibitors: true
                timeout: 0
            }
        `

        try {
            _dimMonitor = Qt.createQmlObject(qml, idleService, "DimMonitor")
            _dimMonitor.timeout = Qt.binding(() =>
                Math.max(1, Math.round(SettingsManager.screenTimeout * 0.75))
            )
            _dimMonitor.enabled = Qt.binding(() =>
                idleService._enableGate    &&
                SettingsManager.dimOnIdle  &&
                !idleService.inhibited     &&
                idleService.idleMonitorAvailable
            )
            _dimMonitor.isIdleChanged.connect(() => {
                if (_dimMonitor.isIdle) {
                    idleService.dimmed = true
                    dimProc.running    = false
                    dimProc.running    = true
                } else {
                    idleService.dimmed = false
                    undimProc.running  = false
                    undimProc.running  = true
                    idleService._rearmMonitors()
                }
            })

            _screenOffMonitor = Qt.createQmlObject(qml, idleService, "ScreenOffMonitor")
            _screenOffMonitor.timeout = Qt.binding(() =>
                Math.max(1, SettingsManager.screenTimeout)
            )
            _screenOffMonitor.enabled = Qt.binding(() =>
                idleService._enableGate &&
                !idleService.inhibited  &&
                idleService.idleMonitorAvailable
            )
            _screenOffMonitor.isIdleChanged.connect(() => {
                if (_screenOffMonitor.isIdle) {
                    idleService.screenOff = true
                    screenOffProc.running = false
                    screenOffProc.running = true
                } else {
                    idleService.screenOff = false
                    screenOnProc.running  = false
                    screenOnProc.running  = true
                    idleService._rearmMonitors()
                }
            })

            _lockMonitor = Qt.createQmlObject(qml, idleService, "LockMonitor")
            _lockMonitor.timeout = Qt.binding(() =>
                Math.max(1, SettingsManager.screenTimeout + 5)
            )
            _lockMonitor.enabled = Qt.binding(() =>
                idleService._enableGate     &&
                SettingsManager.lockOnSleep &&
                !idleService.inhibited      &&
                idleService.idleMonitorAvailable
            )
            _lockMonitor.isIdleChanged.connect(() => {
                if (_lockMonitor.isIdle) {
                    idleService.lockNow()
                } else {
                    idleService._rearmMonitors()
                }
            })

            console.info("IdleService: تم تهيئة مراقبي الخمول بنجاح")

        } catch (e) {
            console.warn("IdleService: خطأ في إنشاء IdleMonitors:", e)
        }
    }

    // ===== إنشاء مراقب الإيقاظ اليدوي =====
    function _createWakeMonitor() {
        if (!idleMonitorAvailable) return

        if (_wakeMonitor) {
            _wakeMonitor.destroy()
            _wakeMonitor = null
        }

        const qml = `
            import QtQuick
            import Quickshell.Wayland
            IdleMonitor {
                enabled: true
                respectInhibitors: false
                timeout: 1
            }
        `

        try {
            _wakeMonitor = Qt.createQmlObject(qml, idleService, "WakeMonitor")
            _wakeMonitor.isIdleChanged.connect(() => {
                if (!_wakeMonitor.isIdle && idleService.screenOff) {
                    idleService.screenOff = false
                    screenOnProc.running  = false
                    screenOnProc.running  = true
                    _wakeMonitor.destroy()
                    _wakeMonitor = null
                    idleService._rearmMonitors()
                }
            })
        } catch (e) {
            console.warn("IdleService: خطأ في إنشاء WakeMonitor:", e)
        }
    }

    // ===== مؤقت التهيئة الآمنة بعد جاهزية Wayland =====
    Timer {
        id: initDelayTimer
        interval: 1000
        repeat: false
        onTriggered: idleService._createMonitors()
    }

    Component.onCompleted: initDelayTimer.start()

    Connections {
        target: SettingsManager
        function onScreenTimeoutChanged() { idleService._rearmMonitors() }
        function onDimOnIdleChanged()     { idleService._rearmMonitors() }
        function onLockOnSleepChanged()   { idleService._rearmMonitors() }
    }

    // ===== دوال عامة =====
    // ===== دوال عامة =====
    function lockNow() {
        lockProc.running = false
        lockProc.running = true
    }

    function screenOffNow() {
        screenOff             = true
        screenOffProc.running = false
        screenOffProc.running = true
        wakeMonitorTimer.restart()
    }

    function screenOnNow() {
        wakeMonitorTimer.stop()
        if (_wakeMonitor) {
            _wakeMonitor.destroy()
            _wakeMonitor = null
        }
        screenOff            = false
        screenOnProc.running = false
        screenOnProc.running = true
        _rearmMonitors()
    }

    function toggleInhibit() {
        inhibited = !inhibited
        _rearmMonitors()
    }

    // ===== تأخير إنشاء WakeMonitor (بعد إطفاء الشاشة فعلاً) =====
    Timer {
        id: wakeMonitorTimer
        interval: 1500
        repeat: false
        onTriggered: {
            if (idleService.screenOff)
                idleService._createWakeMonitor()
        }
    }

    // ===== مستمع systemd-logind: قفل الشاشة قبل الإسبات/السكون وإيقاظها بعده =====
    Process {
        id: sleepInhibitorWatcher
        running: true
        command: [
            "bash", "-c",
            "python3 -c '" +
            "import os, subprocess, sys\n" +
            "def acquire():\n" +
            "    r, w = os.pipe()\n" +
            "    os.set_inheritable(r, True)\n" +
            "    p = subprocess.Popen([\"systemd-inhibit\", \"--what=sleep\", \"--who=Quickshell\", \"--why=Lock screen before sleep/hibernate\", \"--mode=delay\", \"cat\"], stdin=r, stdout=subprocess.DEVNULL)\n" +
            "    os.close(r)\n" +
            "    return p, w\n" +
            "inh, w = acquire()\n" +
            "mon = subprocess.Popen([\"gdbus\", \"monitor\", \"--system\", \"--dest\", \"org.freedesktop.login1\", \"--object-path\", \"/org/freedesktop/login1\"], stdout=subprocess.PIPE, text=True)\n" +
            "for line in mon.stdout:\n" +
            "    if \"PrepareForSleep (true,)\" in line:\n" +
            "        print(\"SLEEP\", flush=True)\n" +
            "        sys.stdin.readline()\n" +
            "        if w is not None:\n" +
            "            os.close(w)\n" +
            "            inh.wait()\n" +
            "            w = None\n" +
            "    elif \"PrepareForSleep (false,)\" in line:\n" +
            "        print(\"WAKE\", flush=True)\n" +
            "        if w is None:\n" +
            "            inh, w = acquire()\n" +
            "'"
        ]
        stdout: SplitParser {
            onRead: data => {
                const msg = data.trim()
                if (msg === "SLEEP") {
                    if (SettingsManager.lockOnSleep) {
                        idleService.lockNow()
                    }
                    releaseSleepTimer.restart()
                } else if (msg === "WAKE") {
                    idleService.screenOnNow()
                }
            }
        }
    }

    Timer {
        id: releaseSleepTimer
        interval: 450
        onTriggered: sleepInhibitorWatcher.write("OK\n")
    }

    // ===== العمليات =====
    Process {
        id: dimProc
        running: false
        command: ["bash", "-c", "brightnessctl -s set 5% 2>/dev/null"]
    }

    Process {
        id: undimProc
        running: false
        command: ["bash", "-c", "brightnessctl -r 2>/dev/null"]
    }

    Process {
        id: screenOffProc
        running: false
        command: ["hyprctl", "dispatch", "hl.dsp.dpms(\"off\")"]
    }

    Process {
        id: screenOnProc
        running: false
        command: ["hyprctl", "dispatch", "hl.dsp.dpms(\"on\")"]
    }

    Process {
        id: lockProc
        running: false
        command: ["qs", "ipc", "call", "lockscreen", "lock"]
        onExited: (code) => {
            if (code === 0) {
                idleService.locked = true
            } else {
                // في حال فشل IPC، تحقق من الحالة الفعلية
                syncLockStateProc.running = true
            }
        }
    }

    // مزامنة الحالة الفعلية للقفل عند الحاجة
    Process {
        id: syncLockStateProc
        running: false
        command: ["qs", "ipc", "call", "lockscreen", "isLocked"]
        stdout: SplitParser {
            onRead: line => {
                const val = line.trim().toLowerCase()
                if (val === "true" || val === "false") {
                    idleService.locked = (val === "true")
                }
            }
        }
    }

    // مراقبة إشارة Unlock من systemd-logind لضمان عدم بقاء الحالة عالقة أبداً
    Process {
        id: sessionUnlockWatcher
        running: true
        command: [
            "bash", "-c",
            "gdbus monitor --system --dest org.freedesktop.login1 2>/dev/null | grep --line-buffered 'org.freedesktop.login1.Session.Unlock'"
        ]
        stdout: SplitParser {
            onRead: line => {
                if (line.indexOf("Unlock") !== -1) {
                    idleService.locked = false
                    idleService.dimmed = false
                    idleService.screenOff = false
                }
            }
        }
    }

    Process {
        id: inhibitProc
        running: idleService.inhibited
        command: [
            "bash", "-c",
            "systemd-inhibit --what=idle --who=QuickShell --why='User requested' --mode=block sleep infinity 2>/dev/null"
        ]
    }
}