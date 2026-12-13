// VpnManager.qml
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    // ══════════════════════════════════════════
    // ── الحالة العامة ──
    // ══════════════════════════════════════════
    property bool      connected:      false
    property bool      connecting:     false
    property string    activeName:     ""
    property string    activeIp:       ""
    property string    vpnType:        ""
    property ListModel vpnList:        ListModel {}
    property bool      loaded:         false
    property bool      _silentRefresh: false

    // ── حالة الاستيراد ──
    property bool   importing:      false
    property string importError:    ""
    property bool   importSuccess:  false

    // ── إحصائيات الاتصال ──
    property string activeIface:    ""
    property string activeGateway:  ""
    property string activeDns:      ""
    property string activeProto:    ""
    property int    activePing:     -1
    property real   speedRx:        0
    property real   speedTx:        0
    property real   _lastRx:        0
    property real   _lastTx:        0
    property real   totalRx:        0
    property real   totalTx:        0
    property int    connSeconds:    0

    // ── أدوات الحماية ──
    property bool killSwitchOn:   false
    property bool dnsLeakProtect: false
    property bool autoReconnect:  false

    Component.onCompleted: refresh()

    // ══════════════════════════════════════════
    // ── Helpers ──
    // ══════════════════════════════════════════
    function formatSpeed(b) {
        if (b < 1024)    return b.toFixed(0) + " B/s"
        if (b < 1048576) return (b / 1024).toFixed(1) + " KB/s"
        return (b / 1048576).toFixed(2) + " MB/s"
    }
    function formatBytes(b) {
        if (b < 1048576)    return (b / 1024).toFixed(1) + " KB"
        if (b < 1073741824) return (b / 1048576).toFixed(2) + " MB"
        return (b / 1073741824).toFixed(2) + " GB"
    }
    function formatDuration(s) {
        var h   = Math.floor(s / 3600)
        var m   = Math.floor((s % 3600) / 60)
        var sec = s % 60
        if (h > 0) return h + ":" + String(m).padStart(2,"0") + ":" + String(sec).padStart(2,"0")
        return String(m).padStart(2,"0") + ":" + String(sec).padStart(2,"0")
    }
    function protoIcon(p) {
        var l = (p || "").toLowerCase()
        if (l.includes("wireguard")) return "󰖂"
        if (l.includes("openvpn"))   return "󰦝"
        if (l.includes("ipsec"))     return "󰒃"
        if (l.includes("pptp"))      return "󰌘"
        return "󰦝"
    }
    function pingColor() {
        if (activePing < 0)   return "#888888"
        if (activePing < 50)  return "#4CAF50"
        if (activePing < 150) return "#FF9800"
        return "#F44336"
    }

    // ══════════════════════════════════════════
    // ── API العام ──
    // ══════════════════════════════════════════

    function refresh() {
        if (!root._silentRefresh) root.loaded = false
        listProc._incoming = []
        listProc.running   = true
        sysVpnProc.running = true
    }

    function silentRefresh() {
        root._silentRefresh = true
        listProc._incoming  = []
        listProc.running    = true
        sysVpnProc.running  = true
    }

    function connect(name) {
        root.connecting    = true
        actionProc.command = ["bash", "-c", "nmcli con up id \"" + name + "\""]
        actionProc.running = true
    }

    function disconnect(name) {
        root.connecting = true
        if (root.vpnType === "system") {
            actionProc.command = ["bash", "-c",
                "pkill -x protonvpn 2>/dev/null || " +
                "ip link set " + name + " down 2>/dev/null || " +
                "nmcli con down id \"" + name + "\" 2>/dev/null"
            ]
        } else {
            actionProc.command = ["bash", "-c", "nmcli con down id \"" + name + "\""]
        }
        actionProc.running = true
    }

    function fetchIp(name) {
        ipProc.command = ["bash", "-c",
            "nmcli -t -f IP4.ADDRESS con show \"" + name + "\" | head -1 | cut -d: -f2 | cut -d/ -f1"
        ]
        ipProc.running = true
    }

    function importFile(filePath) {
        root.importing     = true
        root.importError   = ""
        root.importSuccess = false
        importProc._output = ""
        importProc.command = ["bash", "-c",
            "nmcli connection import type openvpn file \""   + filePath + "\" 2>&1 || " +
            "nmcli connection import type wireguard file \"" + filePath + "\" 2>&1 || " +
            "nmcli connection import type vpnc file \""      + filePath + "\" 2>&1"
        ]
        importProc.running = true
    }

    function openEditor() {
        editorProc.running = true
    }

    function addManual(type, name, server, port, user, password) {
        var finalName = name.trim() || (type + "-" + server.trim())
        var cmd = ""
        if (type === "wireguard") {
            cmd = "nmcli con add type wireguard con-name '" + finalName + "' ifname wg0 2>/dev/null"
        } else if (type === "pptp") {
            cmd = "nmcli con add type vpn vpn-type pptp con-name '" + finalName + "' " +
                  "vpn.data 'gateway=" + server.trim() + ",user=" + user.trim() + "' 2>/dev/null"
        } else if (type === "l2tp") {
            cmd = "nmcli con add type vpn vpn-type l2tp con-name '" + finalName + "' " +
                  "vpn.data 'gateway=" + server.trim() + ",user=" + user.trim() + "' 2>/dev/null"
        } else {
            cmd = "nmcli con add type vpn vpn-type openvpn con-name '" + finalName + "' " +
                  "vpn.data 'remote=" + server.trim() + ",port=" + (port.trim() || "1194") + ",username=" + user.trim() + "' " +
                  "vpn.secrets 'password=" + password.trim() + "' 2>/dev/null"
        }
        addManualProc.command = ["bash", "-c", cmd]
        addManualProc.running = true
    }

    function applyKillSwitch(enable) {
        killSwitchProc.command = ["bash", "-c", enable
            ? "nft add table inet vpn_kill 2>/dev/null; " +
              "nft add chain inet vpn_kill output '{ type filter hook output priority 0; policy drop; }' 2>/dev/null; " +
              "nft add rule  inet vpn_kill output oifname '" + root.activeIface + "' accept 2>/dev/null; " +
              "nft add rule  inet vpn_kill output oifname lo accept 2>/dev/null"
            : "nft delete table inet vpn_kill 2>/dev/null || true"
        ]
        killSwitchProc.running = true
    }

    function applyDnsLeak(enable) {
        if (root.activeName === "") return
        dnsLeakProc.command = ["bash", "-c", enable
            ? "nmcli con mod '" + root.activeName + "' ipv4.dns '1.1.1.1 1.0.0.1' ipv4.ignore-auto-dns yes 2>/dev/null"
            : "nmcli con mod '" + root.activeName + "' ipv4.dns '' ipv4.ignore-auto-dns no 2>/dev/null"
        ]
        dnsLeakProc.running = true
    }

    function _updateSpeed() {
        if (root.activeIface === "") return
        vpnSpeedProc.command = ["bash", "-c",
            "awk -v i='" + root.activeIface + ":' '$1==i{print $2,$10}' /proc/net/dev"
        ]
        vpnSpeedProc.running = true
    }

    function _updatePing() {
        if (root.activeGateway === "") return
        vpnPingProc.command = ["bash", "-c",
            "ping -c1 -W1 " + root.activeGateway + " 2>/dev/null | grep -oP 'time=\\K[0-9.]+' | head -1"
        ]
        vpnPingProc.running = true
    }

    function _fetchIfaceDetails() {
        if (root.activeIface === "") return
        vpnDetailProc.command = ["bash", "-c",
            "nmcli -t -e no dev show '" + root.activeIface + "' 2>/dev/null"
        ]
        vpnDetailProc.running = true
    }

    function _resetStats() {
        activeIface = ""; activeGateway = ""; activeDns = ""; activeProto = ""
        activePing  = -1; speedRx = 0; speedTx = 0
        _lastRx = 0; _lastTx = 0; totalRx = 0; totalTx = 0; connSeconds = 0
        if (killSwitchOn) { killSwitchOn = false; applyKillSwitch(false) }
    }

    function _confirmDisconnect() {
        disconnectConfirmTimer.restart()
    }

    onConnectedChanged: {
        if (!connected) {
            _resetStats()
        } else {
            Qt.callLater(() => vpnIfaceProc.running = true)
        }
    }

    // ══════════════════════════════════════════
    // ── Timers ──
    // ══════════════════════════════════════════

    property var _watchTimer: Timer {
        interval: 8000; repeat: true; running: true
        onTriggered: {
            if (!root.connecting && !root.importing)
                root.silentRefresh()
        }
    }

    property var _statsTimer: Timer {
        interval: 1000; repeat: true
        running: root.connected && root.activeIface !== ""
        onTriggered: { root.connSeconds++; root._updateSpeed() }
    }

    property var _pingTimer: Timer {
        interval: 10000; repeat: true; running: root.connected
        onTriggered: root._updatePing()
    }

    property var _ifaceRetryTimer: Timer {
        interval: 3000; repeat: true
        running: root.connected && root.activeIface === ""
        onTriggered: vpnIfaceProc.running = true
    }

    property var _autoReconnectTimer: Timer {
        interval: 10000; repeat: true
        running: root.autoReconnect && !root.connected && !root.connecting
        onTriggered: {
            if (root.activeName !== "") root.connect(root.activeName)
        }
    }

    // تأخير قبل تأكيد الانقطاع — يمنع false positive
    property var _disconnectConfirmTimer: Timer {
        id: disconnectConfirmTimer
        interval: 1500; repeat: false
        onTriggered: disconnectConfirmProc.running = true
    }

    // ══════════════════════════════════════════
    // ── Processes ──
    // ══════════════════════════════════════════

    // ── 1. قائمة اتصالات VPN ──
    property var _listProc: Process {
        id: listProc
        command: ["bash", "-c", "nmcli -t -e no -f NAME,TYPE,ACTIVE con show | grep vpn"]
        running: false
        property var  _incoming:    []
        property bool _foundActive: false

        onRunningChanged: {
            if (running) { _incoming = []; _foundActive = false }
        }

        stdout: SplitParser {
            onRead: function(line) {
                var parts = line.split(":")
                if (parts.length < 3) return
                var name   = parts[0]
                var active = parts[2] === "yes"
                listProc._incoming.push({ name: name, active: active, vpnType: "vpn" })
                if (active) listProc._foundActive = true
            }
        }

        onExited: {
            var incoming = _incoming

            // ── استخراج الاتصال النشط ──
            var newActive = ""
            for (var a = 0; a < incoming.length; a++) {
                if (incoming[a].active) { newActive = incoming[a].name; break }
            }

            if (newActive !== "" && !root.connected) {
                // اتصال جديد نشط
                root.connected  = true
                root.activeName = newActive
                root.vpnType    = "nmcli"
            } else if (newActive !== "" && newActive !== root.activeName && root.vpnType === "nmcli") {
                // تغيّر الاتصال النشط
                root.activeName = newActive
                root.activeIp   = ""
            } else if (newActive === "" && root.connected && root.vpnType === "nmcli") {
                // لا يوجد اتصال نشط — تحقق مزدوج قبل تحديث الحالة
                root._confirmDisconnect()
            }
            // إذا لم يتغير شيء: لا تلمس أي property

            // ── تحديث ListModel بذكاء ──
            for (var i = root.vpnList.count - 1; i >= 0; i--) {
                var found = false
                for (var f = 0; f < incoming.length; f++) {
                    if (incoming[f].name === root.vpnList.get(i).name) { found = true; break }
                }
                if (!found) root.vpnList.remove(i)
            }

            for (var j = 0; j < incoming.length; j++) {
                var item = incoming[j]
                var idx  = -1
                for (var k = 0; k < root.vpnList.count; k++) {
                    if (root.vpnList.get(k).name === item.name) { idx = k; break }
                }
                if (idx === -1) {
                    root.vpnList.append(item)
                } else if (root.vpnList.get(idx).active !== item.active) {
                    root.vpnList.setProperty(idx, "active", item.active)
                }
            }

            root._silentRefresh = false
            if (root.vpnType !== "system") root.loaded = true
            if (root.activeName !== "" && root.vpnType === "nmcli" && root.activeIp === "")
                root.fetchIp(root.activeName)
        }
    }

    // ── 2. كشف VPN النظام ──
    property var _sysVpnProc: Process {
        id: sysVpnProc
        command: ["bash", "-c",
            "ip -o link show | awk -F': ' '{print $2}' | grep -E '^(tun|tap|proton|wg|pvpn)[0-9]*$' | head -1"
        ]
        running: false
        property string _iface: ""

        stdout: SplitParser {
            onRead: function(line) {
                var iface = line.trim()
                if (iface !== "") sysVpnProc._iface = iface
            }
        }

        onRunningChanged: {
            if (!running) {
                if (_iface !== "") {
                    if (!root.connected) {
                        root.connected  = true
                        root.vpnType    = "system"
                        root.activeName = _iface
                        root.loaded     = true
                    }
                    sysVpnIpProc.command = ["bash", "-c",
                        "ip -4 addr show " + _iface + " | grep -oP '(?<=inet )\\d+\\.\\d+\\.\\d+\\.\\d+'"
                    ]
                    sysVpnIpProc.running = true
                    _iface = ""
                } else if (root.connected && root.vpnType === "system") {
                    // واجهة النظام اختفت — قطع اتصال
                    root._confirmDisconnect()
                }
            }
        }
    }

    // ── 3. جلب IP من واجهة النظام ──
    property var _sysVpnIpProc: Process {
        id: sysVpnIpProc
        running: false
        stdout: SplitParser {
            onRead: function(line) {
                var ip = line.trim()
                if (ip !== "" && ip !== root.activeIp) root.activeIp = ip
            }
        }
    }

    // ── 4. جلب IP من NetworkManager ──
    property var _ipProc: Process {
        id: ipProc
        running: false
        stdout: SplitParser {
            onRead: function(line) {
                var ip = line.trim()
                if (ip !== "" && ip !== root.activeIp) root.activeIp = ip
            }
        }
    }

    // ── 5. تنفيذ اتصال / قطع ──
    property var _actionProc: Process {
        id: actionProc
        running: false
        onExited: function(exitCode) {
            if (exitCode !== 0)
                console.warn("VpnManager: nmcli exited with code", exitCode)
        }
        onRunningChanged: {
            if (!running) {
                root.connecting = false
                // انتظر قليلاً ثم تحقق — nmcli قد لا ينهي التغيير فوراً
                Qt.callLater(() => {
                    root._silentRefresh = true
                    listProc._incoming  = []
                    listProc.running    = true
                })
            }
        }
    }

    // ── 6. تأكيد الانقطاع ──
    property var _disconnectConfirmProc: Process {
        id: disconnectConfirmProc
        command: ["bash", "-c",
            "nmcli -t -e no -f NAME,ACTIVE con show | awk -F: '$2==\"yes\"' | grep -Ev 'wifi|ethernet|bridge|loopback' | head -1"
        ]
        running: false
        property bool _foundActive: false

        onRunningChanged: {
            if (running) _foundActive = false
        }

        stdout: SplitParser {
            onRead: function(line) {
                if (line.trim() !== "") _foundActive = true
            }
        }

        onExited: {
            if (!_foundActive) {
                // تأكيد فعلي للانقطاع
                if (root.connected) {
                    root.connected  = false
                    root.activeName = ""
                    root.activeIp   = ""
                    root.vpnType    = ""
                }
                for (var i = 0; i < root.vpnList.count; i++) {
                    if (root.vpnList.get(i).active)
                        root.vpnList.setProperty(i, "active", false)
                }
            }
            // إذا وُجد اتصال نشط: الحالة صحيحة — لا تتدخل
        }
    }

    // ── 7. استيراد ملف VPN ──
    property var _importProc: Process {
        id: importProc
        running: false
        property string _output: ""

        stdout: SplitParser {
            onRead: function(line) { importProc._output += line + "\n" }
        }

        onRunningChanged: {
            if (!running) {
                root.importing = false
                var out = importProc._output.toLowerCase()
                if (out.includes("error") || out.includes("failed")) {
                    root.importError = importProc._output.trim()
                } else {
                    root.importSuccess = true
                    Qt.callLater(() => { root.importSuccess = false })
                    root._silentRefresh = true
                    listProc._incoming  = []
                    listProc.running    = true
                }
                importProc._output = ""
            }
        }
    }

    // ── 8. فتح محرر الاتصالات ──
    property var _editorProc: Process {
        id: editorProc
        command: ["bash", "-c", "nm-connection-editor &"]
        running: false
    }

    // ── 9. إضافة اتصال يدوي ──
    property var _addManualProc: Process {
        id: addManualProc
        running: false
        property int _exitCode: 0
        onExited: (code) => { _exitCode = code }
        onRunningChanged: {
            if (!running && _exitCode === 0) {
                root._silentRefresh = true
                listProc._incoming  = []
                listProc.running    = true
            }
        }
    }

    // ── 10. جلب الواجهة النشطة ──
    property var _vpnIfaceProc: Process {
        id: vpnIfaceProc
        command: ["bash", "-c",
            "nmcli -t -e no -f DEVICE,TYPE,STATE dev | grep -E ':vpn:|:tun:|:wireguard:' | head -1"
        ]
        running: false
        stdout: SplitParser {
            onRead: function(line) {
                var p = line.trim().split(":")
                if (p.length >= 1 && p[0] !== "" && p[0] !== root.activeIface)
                    root.activeIface = p[0]
            }
        }
        onExited: {
            if (root.activeIface === "") vpnIfaceFallbackProc.running = true
            else Qt.callLater(() => root._fetchIfaceDetails())
        }
    }

    property var _vpnIfaceFallbackProc: Process {
        id: vpnIfaceFallbackProc
        command: ["bash", "-c",
            "ip route get 8.8.8.8 2>/dev/null | grep -oP 'dev \\K\\S+' | head -1"
        ]
        running: false
        stdout: SplitParser {
            onRead: function(line) {
                var iface = line.trim()
                if (iface !== "" && iface !== "lo" && iface !== "wlan0" && iface !== root.activeIface) {
                    root.activeIface = iface
                    Qt.callLater(() => root._fetchIfaceDetails())
                }
            }
        }
    }

    // ── 11. تفاصيل الواجهة ──
    property var _vpnDetailProc: Process {
        id: vpnDetailProc
        running: false
        stdout: SplitParser {
            onRead: function(line) {
                var idx = line.indexOf(":")
                if (idx < 0) return
                var key = line.substring(0, idx).trim()
                var val = line.substring(idx + 1).trim()
                if (key === "IP4.GATEWAY"  && val !== root.activeGateway) root.activeGateway = val
                if (key === "IP4.DNS[1]"   && val !== root.activeDns)     root.activeDns     = val
                if (key === "GENERAL.TYPE" && val !== root.activeProto)   root.activeProto   = val
            }
        }
        onExited: Qt.callLater(() => root._updatePing())
    }

    // ── 12. سرعة الشبكة ──
    property var _vpnSpeedProc: Process {
        id: vpnSpeedProc
        running: false
        stdout: SplitParser {
            onRead: function(line) {
                var p = line.trim().split(" ")
                if (p.length < 2) return
                var rx = parseFloat(p[0]), tx = parseFloat(p[1])
                if (root._lastRx > 0) {
                    root.speedRx  = Math.max(0, rx - root._lastRx)
                    root.speedTx  = Math.max(0, tx - root._lastTx)
                    root.totalRx += root.speedRx
                    root.totalTx += root.speedTx
                }
                root._lastRx = rx; root._lastTx = tx
            }
        }
    }

    // ── 13. Ping ──
    property var _vpnPingProc: Process {
        id: vpnPingProc
        running: false
        stdout: SplitParser {
            onRead: function(line) {
                var v = parseFloat(line.trim())
                var p = isNaN(v) ? -1 : Math.round(v)
                if (p !== root.activePing) root.activePing = p
            }
        }
    }

    // ── 14. Kill Switch ──
    property var _killSwitchProc: Process {
        id: killSwitchProc
        running: false
    }

    // ── 15. حماية DNS ──
    property var _dnsLeakProc: Process {
        id: dnsLeakProc
        running: false
    }
}