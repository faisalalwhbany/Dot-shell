//services/Brightness.qml
pragma Singleton
pragma ComponentBehavior: Bound

import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import QtQuick

Singleton {
    id: root
    signal brightnessChanged()

    property var ddcMonitors: []
    readonly property list<BrightnessMonitor> monitors: Quickshell.screens.map(screen => monitorComp.createObject(root, { screen }))

    function getMonitorForScreen(screen: ShellScreen): var {
        return monitors.find(m => m.screen === screen)
    }

    function increaseBrightness(): void {
        const focusedName = Hyprland.focusedMonitor.name
        const monitor = monitors.find(m => focusedName === m.screen.name)
        if (monitor)
            monitor.setBrightness(monitor.brightness + 0.05)
    }

    function decreaseBrightness(): void {
        const focusedName = Hyprland.focusedMonitor.name
        const monitor = monitors.find(m => focusedName === m.screen.name)
        if (monitor)
            monitor.setBrightness(monitor.brightness - 0.05)
    }

    reloadableId: "brightness"

    // ── حماية لمنع قراءة أحداث udev أثناء الكتابة من داخل الشريط ──
    property bool _writingInternally: false
    Timer {
        id: internalWriteCooldown
        interval: 800
        onTriggered: root._writingInternally = false
    }

    // ── مراقب تغييرات الكيبورد الخارجية عبر udevadm ──
    Process {
        id: udevMonitor
        running: true
        command: ["stdbuf", "-oL", "udevadm", "monitor", "--udev", "--subsystem-match=backlight"]
        stdout: SplitParser {
            splitMarker: "\n"
            onRead: line => {
                if (!root._writingInternally && !setProc.running && setProc.pending === null
                        && line.indexOf("change") !== -1) {
                    externalPollTimer.restart()
                }
            }
        }
    }

    Timer {
        id: externalPollTimer
        interval: 50
        onTriggered: {
            if (root._writingInternally || setProc.running || setProc.pending !== null)
                return
            for (const m of root.monitors) {
                if (m.isInternalPanel) {
                    m.pollExternalBrightness()
                }
            }
        }
    }

    onMonitorsChanged: {
        ddcMonitors = []
        ddcProc.running = true
    }

    Process {
        id: ddcProc
        command: ["ddcutil", "detect", "--brief"]
        stdout: SplitParser {
            splitMarker: "\n\n"
            onRead: data => {
                if (data.startsWith("Display ")) {
                    const lines = data.split("\n").map(l => l.trim())
                    root.ddcMonitors.push({
                        model: lines.find(l => l.startsWith("Monitor:")).split(":")[2],
                        busNum: lines.find(l => l.startsWith("I2C bus:")).split("/dev/i2c-")[1]
                    })
                }
            }
        }
        onExited: root.ddcMonitorsChanged()
    }

    // ── عملية كتابة واحدة متسلسلة: تمنع تسابق الأوامر وتعارض ترتيب وصولها ──
    Process {
        id: setProc
        property var pending: null   // آخر أمر ينتظر التنفيذ (يُستبدل بالأحدث)

        onExited: {
            if (pending !== null) {
                const next = pending
                pending = null
                command = next
                running = true
            } else {
                internalWriteCooldown.restart()
            }
        }

        function run(cmd) {
            root._writingInternally = true
            internalWriteCooldown.restart()
            if (running) {
                pending = cmd
                return
            }
            pending = null
            command = cmd
            running = true
        }
    }

    component BrightnessMonitor: QtObject {
        id: monitor

        required property ShellScreen screen

        readonly property bool isInternalPanel: {
            const n = (screen.name || "").toLowerCase()
            return n.indexOf("edp") === 0 || n.indexOf("lvds") === 0 || n.indexOf("dsi") === 0
        }

        function _normalized(s) {
            return (s || "").toString().trim().toLowerCase().replace(/\s+/g, " ")
        }

        readonly property var _ddcMatch: {
            if (monitor.isInternalPanel) return null
            const myModel = monitor._normalized(screen.model)
            if (myModel === "") return null
            return root.ddcMonitors.find(m =>
                monitor._normalized(m.model) === myModel &&
                !root.monitors.slice(0, root.monitors.indexOf(monitor))
                    .some(mon => mon.busNum === m.busNum))
                ?? null
        }

        readonly property bool isDdc: !!monitor._ddcMatch
        readonly property string busNum: monitor._ddcMatch ? monitor._ddcMatch.busNum : ""
        readonly property bool controllable: monitor.isInternalPanel || monitor.isDdc

        property int rawMaxBrightness: 100
        // أدنى قيمة خام مسموحة (1 = الحد الأدنى للعتاد)
        property int minRawBrightness: 1
        property real brightness: 0.5
        property real brightnessMultiplier: 1.0
        property real multipliedBrightness: Math.max(0, Math.min(1, brightness * brightnessMultiplier))
        property bool ready: false
        property bool animateChanges: !monitor.isDdc

        // متغير داخلي يفصل بين قراءة النظام والكتابة إليه
        property bool _updatingFromExternal: false

        onBrightnessChanged: {
            if (!monitor.ready || !monitor.controllable) return
            if (monitor._updatingFromExternal) {
                root.brightnessChanged()
                return
            }
            root.brightnessChanged()
            if (monitor.animateChanges)
                syncBrightness()
            else
                setTimer.restart()
        }

        // عند تغيير المعامل نعيد المزامنة أيضاً
        onBrightnessMultiplierChanged: {
            if (!monitor.ready || !monitor.controllable || monitor._updatingFromExternal) return
            if (monitor.animateChanges)
                syncBrightness()
            else
                setTimer.restart()
        }

        property var setTimer: Timer {
            id: setTimer
            interval: monitor.isDdc ? 300 : 0
            onTriggered: syncBrightness()
        }

        function initialize() {
            monitor.ready = false
            if (!monitor.controllable) {
                monitor.ready = true
                return
            }
            initProc.command = isDdc
                ? ["ddcutil", "-b", busNum, "getvcp", "10", "--brief"]
                : ["sh", "-c", `echo "a b c $(brightnessctl g) $(brightnessctl m)"`]
            initProc.running = true
        }

        function pollExternalBrightness() {
            if (!monitor.controllable || monitor.isDdc || root._writingInternally) return
            if (extProc.running) extProc.running = false
            extProc.running = true
        }

        // brightnessctl -m: القيمة الحالية والقصوى بدقة بدون أخطاء تقريب
        readonly property Process extProc: Process {
            command: ["brightnessctl", "-m"]
            stdout: SplitParser {
                splitMarker: "\n"
                onRead: line => {
                    // صيغة المخرجات: device,backlight,current,percent%,max
                    if (root._writingInternally || setProc.running || setProc.pending !== null)
                        return
                    const cols = line.trim().split(",")
                    if (cols.length >= 5) {
                        const cur = parseFloat(cols[2])
                        const max = parseFloat(cols[4])
                        if (max > 0 && !isNaN(cur)) {
                            monitor.rawMaxBrightness = max
                            const ratio = Math.max(0, Math.min(1, cur / max))
                            // تجاهل الفرق الناتج عن التقريب فقط
                            if (Math.abs(ratio - monitor.brightness) * max < 1)
                                return
                            monitor._updatingFromExternal = true
                            monitor.brightness = ratio
                            monitor._updatingFromExternal = false
                        }
                    }
                }
            }
        }

        readonly property Process initProc: Process {
            stdout: SplitParser {
                onRead: data => {
                    const [, , , current, max] = data.split(" ")
                    monitor.rawMaxBrightness = parseInt(max)
                    monitor._updatingFromExternal = true
                    monitor.brightness = parseInt(current) / monitor.rawMaxBrightness
                    monitor._updatingFromExternal = false
                    monitor.ready = true
                }
            }
        }

        // ✅ الإصلاح: الحساب مباشرة من brightness و brightnessMultiplier
        // لأن multipliedBrightness لا تكون قد تحدّثت بعد داخل onBrightnessChanged
        function syncBrightness() {
            if (!monitor.controllable || monitor._updatingFromExternal) return

            const brightnessValue = Math.max(0, Math.min(1, monitor.brightness * monitor.brightnessMultiplier))
            const rawValue = Math.max(Math.round(brightnessValue * monitor.rawMaxBrightness),
                                      monitor.minRawBrightness)
            setProc.run(isDdc
                ? ["ddcutil", "-b", busNum, "setvcp", "10", rawValue.toString()]
                : ["brightnessctl", "set", rawValue.toString()])
        }

        function setBrightness(value: real): void {
            if (!monitor.controllable) return
            value = Math.max(0, Math.min(1, value))
            monitor.brightness = value
        }

        Component.onCompleted: initialize()
        onBusNumChanged: initialize()
    }

    Component { id: monitorComp; BrightnessMonitor {} }
}