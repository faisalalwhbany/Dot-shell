// BluetoothActivitySource.qml
import QtQuick
import Quickshell
import qs.services

QtObject {
    id: source

    required property var registry
    readonly property string activityId: "bluetooth.device"
    property int holdDuration: 4000
    property bool notifyEnabled: true

    property var _knownConnected: ({})
    property bool _initialized: false
    property int _ticks: 0

    signal stateChanged(string id)

    Component.onCompleted: {
        pollTimer.start()
    }

    function sendDesktopNotification(title, body, iconName) {
        if (!source.notifyEnabled) return
        Quickshell.execDetached([
            "notify-send",
            "-a", "Bluetooth",
            "-i", iconName || "bluetooth",
            "-u", "normal",
            "-t", "4000",
            title,
            body
        ])
    }

    function publishDeviceConnected(info) {
        const hasBat = info.battery !== undefined
        const sub = hasBat ? ("متّصل — البطارية " + info.battery + "%") : "متّصل"

        registry.publish({
            id: source.activityId,
            kind: "bluetooth",
            persistent: false,
            priority: 50,
            dismissible: true,
            title: info.name,
            subtitle: hasBat ? ("متّصل — " + info.battery + "%") : "متّصل",
            progress: hasBat ? info.battery / 100 : 0,
            meta: {
                connected: true,
                battery: info.battery,
                address: info.address,
                icon: info.icon
            }
        })

        source.sendDesktopNotification(info.name, sub, "bluetooth-active")
        holdTimer.restart()
        source.stateChanged(source.activityId)
    }

    function publishDeviceDisconnected(info) {
        registry.publish({
            id: source.activityId,
            kind: "bluetooth",
            persistent: false,
            priority: 50,
            dismissible: true,
            title: info.name,
            subtitle: "انقطع الاتصال",
            progress: 0,
            meta: {
                connected: false,
                address: info.address,
                icon: info.icon
            }
        })

        source.sendDesktopNotification(info.name, "انقطع الاتصال", "bluetooth-disabled")
        holdTimer.restart()
        source.stateChanged(source.activityId)
    }

    function checkDevices() {
        const adapter = BluetoothManager.adapter
        if (!adapter || !adapter.devices || !adapter.devices.values)
            return

        const values = adapter.devices.values
        const current = {}

        for (let i = 0; i < values.length; i++) {
            const dev = values[i]
            if (dev && dev.connected) {
                const key = dev.address || dev.name || ("idx_" + i)
                const hasBat = dev.batteryAvailable ?? false
                const batPct = hasBat ? Math.round((dev.battery ?? 0) * 100) : undefined
                current[key] = {
                    address: dev.address || "",
                    name: dev.name || "جهاز بلوتوث",
                    icon: BluetoothManager.getDeviceIcon(dev),
                    battery: batPct
                }
            }
        }

        // أول دورتين (1.2 ثانية) لتسجيل الأجهزة المتصلة مسبقاً عند الإقلاع بصمت
        if (!source._initialized) {
            source._knownConnected = current
            source._ticks += 1
            if (source._ticks >= 2)
                source._initialized = true
            return
        }

        const prev = source._knownConnected

        // اكتشاف أي جهاز اتصل للتو
        for (const addr in current) {
            if (!(addr in prev)) {
                source.publishDeviceConnected(current[addr])
            }
        }

        // اكتشاف أي جهاز انفصل للتو
        for (const addr in prev) {
            if (!(addr in current)) {
                source.publishDeviceDisconnected(prev[addr])
            }
        }

        source._knownConnected = current
    }

    property Timer pollTimer: Timer {
        interval: 600
        repeat: true
        onTriggered: source.checkDevices()
    }

    property Timer holdTimer: Timer {
        interval: source.holdDuration
        onTriggered: source.registry.end(source.activityId)
    }
}