pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Networking

Singleton {
    id: networkManager

    // ══════════════════════════════════════
    // WiFi Properties
    // ══════════════════════════════════════

    readonly property NetworkDevice adapter: Networking.devices.values[0] ?? null

    readonly property var activeNetwork: adapter
        ? adapter.networks.values.find(n => n.connected) ?? null
        : null

    readonly property bool connected: activeNetwork !== null

    readonly property string ssid: {
        if (!Networking.wifiEnabled) return "Wi-Fi Off"
        if (!connected || !activeNetwork) return "Disconnected"
        const name = activeNetwork.name
        return (typeof name === "string" && name !== "") ? name : "Disconnected"
    }

    readonly property int strength: activeNetwork
        ? Math.round(activeNetwork.signalStrength * 100)
        : 0

    readonly property string icon: {
        if (!Networking.wifiEnabled) return "󰤮"
        if (!connected || !activeNetwork) return "󰤫"
        const s = activeNetwork.signalStrength
        if (s > 0.75) return "󰤨"
        if (s > 0.50) return "󰤥"
        if (s > 0.25) return "󰤢"
        return "󰤟"
    }

    property var  savedNetworks: []
    property bool savedLoaded:   false

    property var _savedModel: ListModel { id: savedModel }
    readonly property alias savedNetworksModel: savedModel

    property var pendingNetwork: null

    // ══════════════════════════════════════
    // Ethernet Properties
    // ══════════════════════════════════════

    property string ethIface:     ""
    property bool   ethConnected: false
    property string ethIp:        ""
    property string ethGateway:   ""
    property string ethMac:       ""
    property string ethMethod:    ""
    property bool   ethLoading:   false

    // ══════════════════════════════════════
    // Init
    // ══════════════════════════════════════

    Component.onCompleted: {
        Qt.callLater(() => savedProc.running    = true)
        Qt.callLater(() => ethIfaceProc.running = true)
    }

    onConnectedChanged: {
        Qt.callLater(() => networkManager.refreshSaved())
    }

    // ══════════════════════════════════════
    // WiFi Functions
    // ══════════════════════════════════════

    function refreshSaved() {
        savedModel.clear()
        savedNetworks = []
        savedLoaded   = false
        savedProc.running = true
    }

    function connectToNetwork(ssid, password, onFail) {
        const ifname = adapter ? adapter.name : ""
        let cmd = ""
        if (ifname !== "") {
            cmd = password !== ""
                ? `nmcli device wifi connect "${ssid}" password "${password}" ifname ${ifname}`
                : `nmcli device wifi connect "${ssid}" ifname ${ifname}`
        } else {
            cmd = password !== ""
                ? `nmcli device wifi connect "${ssid}" password "${password}"`
                : `nmcli device wifi connect "${ssid}"`
        }
        shellProcess._onFail = onFail ?? null
        shellProcess.command = ["bash", "-c", cmd]
        shellProcess.running = true
    }

    function connectSaved(uuidOrName, onFail) {
        var isUuid = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i.test(uuidOrName)
        var cmd = isUuid
            ? `nmcli con up uuid "${uuidOrName}"`
            : `nmcli con up id "${uuidOrName}"`
        shellProcess._onFail = onFail ?? null
        shellProcess.command = ["bash", "-c", cmd]
        shellProcess.running = true
    }

    function forgetSaved(uuid) {
        forgetProcess.command = ["bash", "-c", `nmcli con delete uuid "${uuid}"`]
        forgetProcess.running = true
    }

    function applyDns(dnsValue) {
        dnsProcess.command = [
            "bash", "-c",
            `CON=$(nmcli -t -e no -f NAME,DEVICE con show --active | grep "${adapter ? adapter.name : ""}" | cut -d: -f1) && ` +
            `nmcli con mod "$CON" ipv4.dns "${dnsValue}" ipv4.ignore-auto-dns yes && ` +
            `nmcli con up "$CON"`
        ]
        dnsProcess.running = true
    }

    function resetDns() {
        dnsProcess.command = [
            "bash", "-c",
            `CON=$(nmcli -t -e no -f NAME,DEVICE con show --active | grep "${adapter ? adapter.name : ""}" | cut -d: -f1) && ` +
            `nmcli con mod "$CON" ipv4.dns "" ipv4.ignore-auto-dns no && ` +
            `nmcli con up "$CON"`
        ]
        dnsProcess.running = true
    }

    function openSettings() {
        settingsProcess.running = true
    }

    // ══════════════════════════════════════
    // Ethernet Functions
    // ══════════════════════════════════════

    function ethRefresh() {
        ethIfaceProc.running = true
    }

    function ethDisconnect() {
        networkManager.ethLoading = true
        ethCtrlProc.command = ["bash", "-c",
            "nmcli dev disconnect '" + networkManager.ethIface + "'"
        ]
        ethCtrlProc.running = true
    }

    function ethReconnect() {
        networkManager.ethLoading = true
        ethCtrlProc.command = ["bash", "-c",
            "CON=$(nmcli -t -e no -f NAME,DEVICE con show | grep '" + networkManager.ethIface + "' | head -1 | cut -d: -f1)" +
            " && nmcli con up \"$CON\""
        ]
        ethCtrlProc.running = true
    }

    function ethApplyDhcp() {
        networkManager.ethLoading = true
        ethCtrlProc.command = ["bash", "-c",
            "CON=$(nmcli -t -e no -f NAME,DEVICE con show --active | grep '" + networkManager.ethIface + "' | cut -d: -f1)" +
            " && nmcli con mod \"$CON\" ipv4.method auto ipv4.addresses \"\" ipv4.gateway \"\" ipv4.dns \"\"" +
            " && nmcli con up \"$CON\""
        ]
        ethCtrlProc.running = true
    }

    function ethApplyStatic(ip, gw, dns) {
        if (ip === "" || gw === "") return
        networkManager.ethLoading = true
        ethStaticProc.command = ["bash", "-c",
            "CON=$(nmcli -t -e no -f NAME,DEVICE con show --active | grep '" + networkManager.ethIface + "' | cut -d: -f1)" +
            " && nmcli con mod \"$CON\" ipv4.method manual" +
            " ipv4.addresses \"" + ip  + "/24\"" +
            " ipv4.gateway \""   + gw  + "\"" +
            " ipv4.dns \""       + dns + "\"" +
            " && nmcli con up \"$CON\""
        ]
        ethStaticProc.running = true
    }

    // ══════════════════════════════════════
    // WiFi Processes
    // ══════════════════════════════════════

    property var _savedProc: Process {
        id: savedProc
        command: ["bash", "-c", "nmcli -t -e no -f NAME,UUID,TYPE con show"]
        running: false
        stdout: SplitParser {
            onRead: function(line) {
                line = line.trim()
                if (line === "") return
                var parts = line.split(":")
                if (parts.length >= 3 && parts[2] === "802-11-wireless") {
                    var name = parts[0], uuid = parts[1]
                    if (name !== "" && uuid !== "") {
                        savedModel.append({ name: name, uuid: uuid })
                        networkManager.savedNetworks.push({ name: name, uuid: uuid })
                    }
                }
            }
        }
        onRunningChanged: {
            if (!running) networkManager.savedLoaded = true
        }
    }

    property var _shellProcess: Process {
        id: shellProcess
        property var _onFail: null
        onExited: (exitCode) => {
            if (exitCode !== 0) {
                if (_onFail) { _onFail(); _onFail = null }
            } else {
                Qt.callLater(() => networkManager.refreshSaved())
                _onFail = null
            }
        }
    }

    property var _forgetProcess: Process {
        id: forgetProcess
        onExited: (exitCode) => {
            if (exitCode === 0) Qt.callLater(() => networkManager.refreshSaved())
        }
    }

    property var _dnsProcess: Process {
        id: dnsProcess
        property bool applying: false
        onRunningChanged: applying = running
        onExited: (exitCode) => {
            if (exitCode !== 0) console.log("DNS apply failed:", exitCode)
        }
    }

    property var _settingsProcess: Process {
        id: settingsProcess
        command: ["nm-connection-editor"]
    }

    // ══════════════════════════════════════
    // Ethernet Processes
    // ══════════════════════════════════════

    // ── جلب الواجهة والحالة ──
    property var _ethIfaceProc: Process {
        id: ethIfaceProc
        command: ["bash", "-c",
            "nmcli -t -e no -f DEVICE,TYPE,STATE dev | grep ':ethernet:' | head -1"
        ]
        running: false
        stdout: SplitParser {
            onRead: function(line) {
                var parts = line.trim().split(":")
                if (parts.length < 3 || parts[0] === "") return

                networkManager.ethIface     = parts[0]
                networkManager.ethConnected = (parts[2] === "connected")

                if (networkManager.ethConnected) {
                    ethRetryTimer.stop()
                    Qt.callLater(() => ethDetailProc.running = true)
                }
            }
        }
    }

    // ── جلب IP, Gateway, MAC, Method ──
    property var _ethDetailProc: Process {
        id: ethDetailProc
        command: ["bash", "-c",
            "nmcli -t -e no dev show '" + networkManager.ethIface + "' 2>/dev/null ;" +
            " CON=$(nmcli -t -e no -f NAME,DEVICE con show --active 2>/dev/null | grep '" + networkManager.ethIface + "' | cut -d: -f1 | head -1) ;" +
            " [ -n \"$CON\" ] && nmcli -t -e no con show \"$CON\" 2>/dev/null | grep '^ipv4.method'"
        ]
        running: false
        stdout: SplitParser {
            onRead: function(line) {
                line = line.trim()
                if (line === "") return
                var idx = line.indexOf(":")
                if (idx < 0) return
                var key = line.substring(0, idx).trim()
                var val = line.substring(idx + 1).trim()
                if (key === "IP4.ADDRESS[1]") networkManager.ethIp      = val.split("/")[0]
                if (key === "IP4.GATEWAY")    networkManager.ethGateway = val
                if (key === "GENERAL.HWADDR") networkManager.ethMac     = val
                if (key === "ipv4.method")    networkManager.ethMethod  = val
            }
        }
    }

    // ── فصل / إعادة اتصال / DHCP ──
    property var _ethCtrlProc: Process {
        id: ethCtrlProc
        running: false
        onExited: {
            networkManager.ethLoading = false
            Qt.callLater(() => ethIfaceProc.running = true)
        }
    }

    // ── تطبيق Static IP ──
    property var _ethStaticProc: Process {
        id: ethStaticProc
        running: false
        onExited: {
            networkManager.ethLoading = false
            Qt.callLater(() => {
                ethIfaceProc.running  = true
                ethDetailProc.running = true
            })
        }
    }

    // ── مراقبة carrier فورية من kernel ──
    // ── مراقبة carrier فورية من kernel ──
    property var _ethCarrierTimer: Timer {
        id: ethCarrierTimer
        interval: 800; repeat: true
        running: true   // ← دائماً يعمل وليس مشروطاً بـ ethIface
        onTriggered: {
            if (networkManager.ethIface !== "")
                ethCarrierProc.running = true
            else
                // إذا لم نعرف الواجهة بعد — اسألها أولاً
                ethIfaceProc.running = true
        }
    }

    onEthConnectedChanged: {
    console.log("ethConnected changed:", networkManager.ethConnected, "iface:", networkManager.ethIface)
}

    property var _ethCarrierProc: Process {
    id: ethCarrierProc
    command: ["bash", "-c",
        "cat /sys/class/net/" + networkManager.ethIface + "/carrier 2>/dev/null || echo 0"
    ]
    running: false
    stdout: SplitParser {
        onRead: function(line) {
            var carrier = line.trim() === "1"

            if (!carrier && networkManager.ethConnected) {
                // فصل فوري + تحديث كامل مثل الزر
                networkManager.ethConnected = false
                networkManager.ethIp        = ""
                networkManager.ethGateway   = ""
                networkManager.ethMethod    = ""
                ethRetryTimer.stop()
                Qt.callLater(() => networkManager.ethRefresh())   // ← نفس عمل الزر
            } else if (carrier && !networkManager.ethConnected) {
                if (!ethRetryTimer.running)
                    ethRetryTimer.restart()
            }
        }
    }
}

    // ── يحاول كل ثانية حتى يُسجّل nmcli الاتصال (حد أقصى 15 محاولة) ──
    property var _ethRetryTimer: Timer {
        id: ethRetryTimer
        interval: 1000; repeat: true
        property int attempts: 0

        onTriggered: {
            attempts++
            ethIfaceProc.running = true
            if (networkManager.ethConnected || attempts >= 15) {
                attempts = 0
                stop()
            }
        }

        onRunningChanged: {
            if (!running) attempts = 0
        }
    }

    // ── تحديث دوري للتفاصيل (IP قد يتغير بـ DHCP) ──
    property var _ethDetailTimer: Timer {
        id: ethDetailTimer
        interval: 10000; repeat: true
        running: networkManager.ethConnected
        onTriggered: ethDetailProc.running = true
    }
}