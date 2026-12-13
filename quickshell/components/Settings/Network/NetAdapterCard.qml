// NetAdapterCard.qml
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.themes 1.0
import qs.components.Settings
import qs.services
import qs.modules

ContentCard {
    id: root
    cardTitle: Translations.t("net_adapter_title")
    cardSubtitle: root.adapterVendor !== "" ? root.adapterVendor : (root.loading ? Translations.t("loading") : "")
    cardIcon: (root.adapterBand !== "" || root.adapterFreq !== "") ? "wifi" : "lan"
    cardBadge: root.adapterState.includes("100")
               ? Translations.t("net_state_active")
               : (root.adapterName !== "" ? root.adapterName : "")
    accentColor: Theme.m3_secondary
    collapsible: true
    contentSpacing: 8

    // ══════════════════════════════════════
    // ── Properties ──
    // ══════════════════════════════════════
    property string adapterName:    ""
    property string adapterMac:     ""
    property string adapterDriver:  ""
    property string adapterVendor:  ""
    property string adapterModel:   ""
    property string adapterBus:     ""
    property string adapterSpeed:   ""
    property string adapterMtu:     ""
    property string adapterState:   ""
    property string adapterIp4:     ""
    property string adapterIp6:     ""
    property string adapterGateway: ""
    property string adapterDns1:    ""
    property string adapterDns2:    ""
    property string adapterRxBytes: ""
    property string adapterTxBytes: ""
    property string adapterRxPkts:  ""
    property string adapterTxPkts:  ""
    property string adapterRxErr:   ""
    property string adapterTxErr:   ""
    property string adapterBand:    ""
    property string adapterFreq:    ""
    property string adapterBssid:   ""
    property string adapterMode:    ""
    property string adapterPciId:   ""
    property bool   loaded:         false
    property bool   loading:        false

    // ══════════════════════════════════════
    // ── Helpers ──
    // ══════════════════════════════════════
    function formatBytes(b) {
        if (isNaN(b) || b < 0) return "—"
        if (b < 1024)       return b.toFixed(0) + " B"
        if (b < 1048576)    return (b / 1024).toFixed(1) + " KB"
        if (b < 1073741824) return (b / 1048576).toFixed(2) + " MB"
        return (b / 1073741824).toFixed(2) + " GB"
    }

    function loadAdapterInfo() {
        var iface = NetworkManager.adapter ? NetworkManager.adapter.name : ""
        if (iface === "") return

        adapterInfoProc.command = ["bash", "-c",
            "nmcli -t -e no dev show " + iface + " 2>/dev/null"
        ]
        udevProc.command = ["bash", "-c",
            "udevadm info /sys/class/net/" + iface + " 2>/dev/null"
        ]
        lspciProc.command = ["bash", "-c",
            "lspci -vmm 2>/dev/null"
        ]
        statsProc.command = ["bash", "-c",
            "cat /proc/net/dev 2>/dev/null"
        ]
        wifiProc.command = ["bash", "-c",
            "iw dev " + iface + " link 2>/dev/null; " +
            "iw dev " + iface + " info 2>/dev/null"
        ]
        sysProc.command = ["bash", "-c",
            "cat /sys/class/net/" + iface + "/speed  2>/dev/null; echo 'SPEED_END';" +
            "cat /sys/class/net/" + iface + "/mtu    2>/dev/null; echo 'MTU_END';" +
            "cat /sys/class/net/" + iface + "/address 2>/dev/null; echo 'MAC_END'"
        ]

        adapterInfoProc.running = true
    }

    Component.onCompleted: loadAdapterInfo()

    Timer {
        interval: 15000; repeat: true; running: true
        onTriggered: root.loadAdapterInfo()
    }

    // ── 1. nmcli ──
    Process {
        id: adapterInfoProc
        running: false
        property string _buf: ""

        onRunningChanged: {
            if (running) { root.loading = true; root.loaded = false; _buf = "" }
        }

        stdout: SplitParser {
            onRead: function(line) { adapterInfoProc._buf += line + "\n" }
        }

        onExited: {
            var lines = adapterInfoProc._buf.split("\n")
            for (var i = 0; i < lines.length; i++) {
                var idx = lines[i].indexOf(":")
                if (idx < 0) continue
                var k = lines[i].substring(0, idx).trim()
                var v = lines[i].substring(idx + 1).trim()
                if      (k === "GENERAL.DEVICE")  root.adapterName    = v
                else if (k === "GENERAL.HWADDR")  root.adapterMac     = v
                else if (k === "GENERAL.STATE")   root.adapterState   = v
                else if (k === "GENERAL.MTU")     root.adapterMtu     = v
                else if (k === "IP4.ADDRESS[1]")  root.adapterIp4     = v
                else if (k === "IP6.ADDRESS[1]")  root.adapterIp6     = v
                else if (k === "IP4.GATEWAY")     root.adapterGateway = v
                else if (k === "IP4.DNS[1]")      root.adapterDns1    = v
                else if (k === "IP4.DNS[2]")      root.adapterDns2    = v
            }
            adapterInfoProc._buf = ""
            udevProc.running     = true
        }
    }

    // ── 2. udevadm ──
    Process {
        id: udevProc
        running: false
        property string _buf: ""

        onRunningChanged: { if (running) _buf = "" }

        stdout: SplitParser {
            onRead: function(line) { udevProc._buf += line + "\n" }
        }

        onExited: {
            var lines = udevProc._buf.split("\n")
            for (var i = 0; i < lines.length; i++) {
                var l = lines[i].trim()
                if (!l.startsWith("E: ")) continue
                var eq = l.indexOf("=")
                if (eq < 0) continue
                var k = l.substring(3, eq).trim()
                var v = l.substring(eq + 1).trim()

                if      (k === "ID_VENDOR_FROM_DATABASE")    root.adapterVendor = v
                else if (k === "ID_MODEL_FROM_DATABASE")     root.adapterModel  = v
                else if ((k === "ID_NET_DRIVER" || k === "DRIVER") && root.adapterDriver === "")
                    root.adapterDriver = v
                else if (k === "ID_VENDOR_ID" && root.adapterPciId === "")
                    root.adapterPciId = v
                else if (k === "ID_MODEL_ID")
                    root.adapterPciId = root.adapterPciId + ":" + v
                else if (k === "ID_PATH" && root.adapterBus === "")
                    root.adapterBus = v
                else if (k === "ID_VENDOR" && root.adapterVendor === "")
                    root.adapterVendor = v
                else if (k === "ID_MODEL" && root.adapterModel === "")
                    root.adapterModel  = v
            }
            udevProc._buf     = ""
            lspciProc.running = true
        }
    }

    // ── 3. lspci -vmm ──
    Process {
        id: lspciProc
        running: false
        property string _buf: ""

        onRunningChanged: { if (running) _buf = "" }

        stdout: SplitParser {
            onRead: function(line) { lspciProc._buf += line + "\n" }
        }

        onExited: {
            var lines = lspciProc._buf.split("\n")
            var blockVendor = ""; var blockDevice = ""; var blockSlot = ""

            for (var i = 0; i < lines.length; i++) {
                var l  = lines[i].trim()
                var eq = l.indexOf(":")
                if (eq < 0) continue
                var k = l.substring(0, eq).trim()
                var v = l.substring(eq + 1).trim()

                if (k === "Slot")   { blockSlot = v; blockVendor = ""; blockDevice = "" }
                if (k === "Vendor") blockVendor = v
                if (k === "Device") blockDevice = v
                if (k === "SDevice" && root.adapterModel === "") {
                    if (blockVendor.toLowerCase().includes("intel") &&
                        (blockDevice.toLowerCase().includes("wifi") ||
                         blockDevice.toLowerCase().includes("wireless") ||
                         blockDevice.toLowerCase().includes("network"))) {
                        if (root.adapterVendor === "") root.adapterVendor = blockVendor
                        if (root.adapterModel  === "") root.adapterModel  = blockDevice
                        if (root.adapterBus    === "") root.adapterBus    = blockSlot
                    }
                }
            }

            if (root.adapterModel === "" && root.adapterPciId !== "") {
                lspciDirectProc.running = true
            } else {
                statsProc.running = true
            }
            lspciProc._buf = ""
        }
    }

    // ── 3b. lspci -nn مباشر ──
    Process {
        id: lspciDirectProc
        running: false
        property string _buf: ""

        onRunningChanged: { if (running) _buf = "" }

        stdout: SplitParser {
            onRead: function(line) { lspciDirectProc._buf += line + "\n" }
        }

        onExited: {
            var lines = lspciDirectProc._buf.split("\n")
            for (var i = 0; i < lines.length; i++) {
                var l = lines[i].trim()
                if (l.toLowerCase().indexOf("network")  >= 0 ||
                    l.toLowerCase().indexOf("wifi")     >= 0 ||
                    l.toLowerCase().indexOf("wireless") >= 0) {
                    var match = l.match(/:\s+(.+?)\s+\[[\da-f]{4}:[\da-f]{4}\]/i)
                    if (match && match[1]) {
                        var full  = match[1].trim()
                        var words = full.split(" ")
                        if (root.adapterVendor === "") root.adapterVendor = words.slice(0, 2).join(" ")
                        if (root.adapterModel  === "") root.adapterModel  = full
                    }
                    break
                }
            }
            lspciDirectProc._buf = ""
            statsProc.running    = true
        }
    }

    // ── 4. /proc/net/dev ──
    Process {
        id: statsProc
        running: false
        property string _buf: ""

        onRunningChanged: { if (running) _buf = "" }

        stdout: SplitParser {
            onRead: function(line) { statsProc._buf += line + "\n" }
        }

        onExited: {
            var iface = NetworkManager.adapter ? NetworkManager.adapter.name : ""
            var lines = statsProc._buf.split("\n")
            for (var i = 0; i < lines.length; i++) {
                var l = lines[i].trim()
                if (l.indexOf(iface + ":") === 0) {
                    var parts = l.replace(iface + ":", "").trim().split(/\s+/)
                    if (parts.length >= 16) {
                        root.adapterRxBytes = root.formatBytes(parseFloat(parts[0]))
                        root.adapterRxPkts  = parts[1]
                        root.adapterRxErr   = parts[2]
                        root.adapterTxBytes = root.formatBytes(parseFloat(parts[8]))
                        root.adapterTxPkts  = parts[9]
                        root.adapterTxErr   = parts[10]
                    }
                    break
                }
            }
            statsProc._buf  = ""
            sysProc.running = true
        }
    }

    // ── 5. /sys/class/net ──
    Process {
        id: sysProc
        running: false
        property string _buf: ""
        property int    _step: 0

        onRunningChanged: { if (running) { _buf = ""; _step = 0 } }

        stdout: SplitParser {
            onRead: function(line) {
                var l = line.trim()
                if (l === "SPEED_END") { sysProc._step = 1; return }
                if (l === "MTU_END")   { sysProc._step = 2; return }
                if (l === "MAC_END")   { return }
                if (sysProc._step === 0 && l !== "" && l !== "-1") {
                    var sp = parseInt(l)
                    if (!isNaN(sp) && sp > 0) root.adapterSpeed = sp + " Mb/s"
                } else if (sysProc._step === 1 && l !== "" && root.adapterMtu === "") {
                    root.adapterMtu = l
                } else if (sysProc._step === 2 && l !== "" && root.adapterMac === "") {
                    root.adapterMac = l.toUpperCase()
                }
            }
        }

        onExited: { sysProc._buf = ""; wifiProc.running = true }
    }

    // ── 6. iw dev ──
    Process {
        id: wifiProc
        running: false
        property string _buf: ""

        onRunningChanged: { if (running) _buf = "" }

        stdout: SplitParser {
            onRead: function(line) { wifiProc._buf += line + "\n" }
        }

        onExited: {
            var lines = wifiProc._buf.split("\n")
            for (var i = 0; i < lines.length; i++) {
                var l = lines[i].trim()
                if (l.indexOf("freq:") === 0) {
                    var freq = parseFloat(l.replace("freq:", "").trim())
                    root.adapterFreq = freq + " MHz"
                    root.adapterBand = freq >= 5000 ? "5 GHz / 6 GHz"
                                     : freq >= 2400 ? "2.4 GHz" : ""
                } else if (l.indexOf("Connected to") === 0) {
                    root.adapterBssid = l.split(" ")[2] || ""
                } else if (l.indexOf("tx bitrate:") === 0) {
                    var sp = l.replace("tx bitrate:", "").trim()
                    if (root.adapterSpeed === "" || root.adapterSpeed === "—")
                        root.adapterSpeed = sp.split(" ").slice(0, 2).join(" ")
                } else if (l.indexOf("type") === 0) {
                    root.adapterMode = l.replace("type", "").trim()
                } else if (l.indexOf("channel") === 0) {
                    var chMatch = l.match(/channel\s+(\d+)/)
                    if (chMatch)
                        root.adapterMode = (root.adapterMode !== "" ? root.adapterMode + " • " : "") + "Ch " + chMatch[1]
                }
            }
            wifiProc._buf = ""
            root.loaded   = true
            root.loading  = false
        }
    }

    // ══════════════════════════════════════
    // ── رأس المحول (Hero Adapter Banner) ──
    // ══════════════════════════════════════
    Rectangle {
        Layout.fillWidth: true
        Layout.leftMargin: 4; Layout.rightMargin: 4
        height: 96
        radius: 22
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.0; color: Qt.alpha(Theme.m3_secondaryContainer, 0.58) }
            GradientStop { position: 1.0; color: Qt.alpha(Theme.m3_tertiaryContainer, 0.30) }
        }
        border.color: Qt.alpha(Theme.m3_secondary, 0.32)
        border.width: 1

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 16; anchors.rightMargin: 16
            spacing: 14

            Rectangle {
                width: 56; height: 56; radius: 18
                color: Theme.m3_secondary
                MaterialSymbol {
                    anchors.centerIn: parent
                    icon: (root.adapterBand !== "" || root.adapterFreq !== "") ? "wifi" : "settings_ethernet"
                    size: 26
                    filled: true
                    color: Theme.m3_onSecondary
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 4

                RowLayout {
                    spacing: 8
                    Text {
                        text: root.adapterName !== "" ? root.adapterName
                            : (NetworkManager.adapter ? NetworkManager.adapter.name : "—")
                        font.pixelSize: 16
                        font.weight: Font.Black
                        color: Theme.m3_onSurface
                    }

                    Rectangle {
                        height: 22; implicitWidth: stateLbl.implicitWidth + 14; radius: 11
                        color: root.adapterState.includes("100")
                            ? Theme.m3_secondary
                            : Qt.alpha(Theme.m3_onSurface, 0.1)
                        Text {
                            id: stateLbl; anchors.centerIn: parent
                            text: root.adapterState.includes("100") ? Translations.t("net_state_active")
                                : root.adapterState !== "" ? root.adapterState : "—"
                            font.pixelSize: 10; font.weight: Font.Black
                            color: root.adapterState.includes("100")
                                ? Theme.m3_onSecondary
                                : Theme.m3_onSurfaceVariant
                        }
                    }

                    Rectangle {
                        visible: root.adapterDriver !== ""
                        height: 22; implicitWidth: driverLbl.implicitWidth + 12; radius: 11
                        color: Theme.m3_tertiaryContainer
                        border.color: Qt.alpha(Theme.m3_tertiary, 0.3)
                        border.width: 1
                        Text {
                            id: driverLbl; anchors.centerIn: parent
                            text: root.adapterDriver
                            font.pixelSize: 10; font.weight: Font.Black
                            color: Theme.m3_onTertiaryContainer
                        }
                    }
                }

                Text {
                    text: root.adapterVendor !== "" ? root.adapterVendor
                        : (root.loading ? Translations.t("loading") : "—")
                    font.pixelSize: 12; font.weight: Font.Bold
                    color: Theme.m3_onSecondaryContainer
                    elide: Text.ElideRight; Layout.fillWidth: true
                }

                Text {
                    visible: root.adapterModel !== ""
                    text: root.adapterModel
                    font.pixelSize: 11
                    color: Theme.m3_onSurfaceVariant
                    elide: Text.ElideRight; Layout.fillWidth: true
                }
            }

            Rectangle {
                width: 40; height: 40
                radius: reloadAdMouse.containsPress ? 12 : 20
                scale: reloadAdMouse.containsPress ? 0.92 : 1.0
                color: reloadAdMouse.containsMouse
                    ? Theme.m3_secondary
                    : Qt.alpha(Theme.m3_secondary, 0.15)
                border.color: Qt.alpha(Theme.m3_secondary, 0.35)
                border.width: 1

                Behavior on color  { ColorAnimation  { duration: 150 } }
                Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                MaterialSymbol {
                    anchors.centerIn: parent
                    icon: "refresh"
                    size: 19
                    iconWeight: 600
                    color: reloadAdMouse.containsMouse ? Theme.m3_onSecondary : Theme.m3_secondary
                    RotationAnimator on rotation {
                        running: root.loading; from: 0; to: 360
                        duration: 900; loops: Animation.Infinite; easing.type: Easing.Linear
                    }
                }

                MouseArea {
                    id: reloadAdMouse
                    anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: root.loadAdapterInfo()
                }
            }
        }
    }

    // ══════════════════════════════════════
    // ── عناوين الشبكة ──
    // ══════════════════════════════════════
    ExpandableCard {
        Layout.fillWidth: true
        Layout.leftMargin: 4; Layout.rightMargin: 4
        expanded: false
        headerIcon: "language"
        headerTitle: Translations.t("net_addresses")
        headerSubtitle: root.adapterIp4 !== "" ? root.adapterIp4.split("/")[0] : "—"
        headerBadge: root.adapterIp4 !== "" ? "IPv4" : ""
        accentColor: Theme.m3_primary

        ColumnLayout {
            Layout.fillWidth: true; spacing: 4
            AdapterInfoRow { icon: "public";  label: "IPv4";                        value: root.adapterIp4     !== "" ? root.adapterIp4     : "—"; copyable: true;  accent: Theme.m3_primary }
            AdapterInfoRow { icon: "hub";     label: "IPv6";                        value: root.adapterIp6     !== "" ? root.adapterIp6     : "—"; copyable: true;  accent: Theme.m3_secondary }
            AdapterInfoRow { icon: "router";  label: Translations.t("net_gateway"); value: root.adapterGateway !== "" ? root.adapterGateway : "—"; copyable: true;  accent: Theme.m3_primary }
            Rectangle { Layout.fillWidth: true; height: 1; color: Qt.alpha(Theme.m3_outlineVariant, 0.25) }
            AdapterInfoRow { icon: "dns";     label: "DNS 1";                       value: root.adapterDns1    !== "" ? root.adapterDns1    : "—"; copyable: true;  accent: Theme.m3_tertiary }
            AdapterInfoRow { icon: "dns";     label: "DNS 2";                       value: root.adapterDns2    !== "" ? root.adapterDns2    : "—"; copyable: true;  accent: Theme.m3_tertiary }
            Rectangle { Layout.fillWidth: true; height: 1; color: Qt.alpha(Theme.m3_outlineVariant, 0.25) }
            AdapterInfoRow { icon: "memory";  label: "MAC";                         value: root.adapterMac     !== "" ? root.adapterMac     : "—"; copyable: true;  accent: Theme.m3_secondary }
        }
    }

    // ══════════════════════════════════════
    // ── مواصفات المحول ──
    // ══════════════════════════════════════
    ExpandableCard {
        Layout.fillWidth: true
        Layout.leftMargin: 4; Layout.rightMargin: 4
        expanded: false
        headerIcon: "developer_board"
        headerTitle: Translations.t("net_adapter_specs")
        headerSubtitle: root.adapterDriver !== "" ? "Driver: " + root.adapterDriver : "—"
        headerBadge: root.adapterSpeed !== "" ? root.adapterSpeed : ""
        accentColor: Theme.m3_secondary

        ColumnLayout {
            Layout.fillWidth: true; spacing: 4
            AdapterInfoRow { icon: "developer_board"; label: Translations.t("net_model");  value: root.adapterModel  !== "" ? root.adapterModel  : "—"; accent: Theme.m3_secondary }
            AdapterInfoRow { icon: "factory";         label: Translations.t("net_vendor"); value: root.adapterVendor !== "" ? root.adapterVendor : "—"; accent: Theme.m3_secondary }
            AdapterInfoRow { icon: "code";            label: "Driver";                     value: root.adapterDriver !== "" ? root.adapterDriver : "—"; accent: Theme.m3_primary }
            AdapterInfoRow { icon: "tag";             label: "PCI ID";                     value: root.adapterPciId  !== "" ? root.adapterPciId  : "—"; copyable: true; accent: Theme.m3_tertiary }
            AdapterInfoRow { icon: "cable";           label: "Bus/Path";                   value: root.adapterBus    !== "" ? root.adapterBus    : "—"; accent: Theme.m3_secondary }
            Rectangle { Layout.fillWidth: true; height: 1; color: Qt.alpha(Theme.m3_outlineVariant, 0.25) }
            AdapterInfoRow { icon: "speed";           label: Translations.t("net_speed");  value: root.adapterSpeed  !== "" ? root.adapterSpeed  : "—"; accent: Theme.m3_primary }
            AdapterInfoRow { icon: "straighten";      label: "MTU";                        value: root.adapterMtu    !== "" ? root.adapterMtu    : "—"; accent: Theme.m3_secondary }
        }
    }

    // ══════════════════════════════════════
    // ── إحصائيات البيانات ──
    // ══════════════════════════════════════
    ExpandableCard {
        Layout.fillWidth: true
        Layout.leftMargin: 4; Layout.rightMargin: 4
        expanded: false
        headerIcon: "analytics"
        headerTitle: Translations.t("net_stats")
        headerSubtitle: "RX: " + (root.adapterRxBytes !== "" ? root.adapterRxBytes : "—") +
                        "  •  TX: " + (root.adapterTxBytes !== "" ? root.adapterTxBytes : "—")
        accentColor: Theme.m3_tertiary

        ColumnLayout {
            Layout.fillWidth: true; spacing: 10

            GridLayout {
                Layout.fillWidth: true; columns: 2; columnSpacing: 8; rowSpacing: 8
                Repeater {
                    model: [
                        { icon: "download",       labelKey: "net_rx",      value: root.adapterRxBytes, clr: Theme.m3_primary },
                        { icon: "upload",         labelKey: "net_tx",      value: root.adapterTxBytes, clr: Theme.m3_tertiary },
                        { icon: "move_to_inbox",  labelKey: "net_rx_pkts", value: root.adapterRxPkts,  clr: Theme.m3_secondary },
                        { icon: "outbox",         labelKey: "net_tx_pkts", value: root.adapterTxPkts,  clr: Theme.m3_secondary },
                        { icon: "error_outline",  labelKey: "net_rx_err",  value: root.adapterRxErr,   clr: Theme.m3_error },
                        { icon: "warning_amber",  labelKey: "net_tx_err",  value: root.adapterTxErr,   clr: Theme.m3_error }
                    ]
                    delegate: Rectangle {
                        required property var modelData
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        height: 76
                        radius: 18
                        color: Qt.alpha(modelData.clr, 0.10)
                        border.color: Qt.alpha(modelData.clr, 0.22)
                        border.width: 1

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 12; anchors.rightMargin: 12
                            spacing: 10

                            Rectangle {
                                width: 36; height: 36; radius: 12
                                color: Qt.alpha(modelData.clr, 0.16)
                                MaterialSymbol {
                                    anchors.centerIn: parent
                                    icon: modelData.icon
                                    size: 18
                                    filled: true
                                    color: modelData.clr
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 2
                                Text {
                                    text: modelData.value !== "" ? modelData.value : "—"
                                    font.pixelSize: 13
                                    font.weight: Font.Black
                                    color: Theme.m3_onSurface
                                    elide: Text.ElideRight
                                    Layout.fillWidth: true
                                }
                                Text {
                                    text: Translations.t(modelData.labelKey)
                                    font.pixelSize: 10
                                    font.weight: Font.Medium
                                    color: Theme.m3_onSurfaceVariant
                                    elide: Text.ElideRight
                                    Layout.fillWidth: true
                                }
                            }
                        }
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: statHintRow.implicitHeight + 14
                radius: 14
                color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.45)
                border.color: Qt.alpha(Theme.m3_outlineVariant, 0.25); border.width: 1

                RowLayout {
                    id: statHintRow
                    anchors.fill: parent; anchors.margins: 8; spacing: 8
                    MaterialSymbol { icon: "info"; size: 15; color: Theme.m3_onSurfaceVariant }
                    Text {
                        Layout.fillWidth: true
                        text: Translations.t("net_stats_hint")
                        font.pixelSize: 11
                        color: Theme.m3_onSurfaceVariant
                        wrapMode: Text.WordWrap
                    }
                }
            }
        }
    }

    // ══════════════════════════════════════
    // ── معلومات Wi-Fi ──
    // ══════════════════════════════════════
    ExpandableCard {
        Layout.fillWidth: true
        Layout.leftMargin: 4; Layout.rightMargin: 4
        visible: root.adapterBand !== "" || root.adapterFreq !== "" || root.adapterBssid !== ""
        expanded: false
        headerIcon: "wifi"
        headerTitle: Translations.t("net_wifi_info")
        headerSubtitle: root.adapterBand !== "" ? root.adapterBand : (root.adapterFreq !== "" ? root.adapterFreq : "—")
        headerBadge: root.adapterFreq !== "" ? root.adapterFreq : ""
        accentColor: Theme.m3_primary

        ColumnLayout {
            Layout.fillWidth: true; spacing: 4
            AdapterInfoRow { icon: "wifi_tethering"; label: Translations.t("net_band");    value: root.adapterBand  !== "" ? root.adapterBand  : "—"; accent: Theme.m3_primary }
            AdapterInfoRow { icon: "sensors";        label: Translations.t("net_freq");    value: root.adapterFreq  !== "" ? root.adapterFreq  : "—"; accent: Theme.m3_secondary }
            AdapterInfoRow { icon: "speed";          label: Translations.t("net_tx_rate"); value: root.adapterSpeed !== "" ? root.adapterSpeed : "—"; accent: Theme.m3_tertiary }
            AdapterInfoRow { icon: "router";         label: "BSSID";                       value: root.adapterBssid !== "" ? root.adapterBssid : "—"; copyable: true; accent: Theme.m3_primary }
            AdapterInfoRow { icon: "settings_input_antenna"; label: Translations.t("net_mode"); value: root.adapterMode !== "" ? root.adapterMode : "—"; accent: Theme.m3_secondary }
        }
    }

    // ══════════════════════════════════════
    // ── مكون AdapterInfoRow ──
    // ══════════════════════════════════════
    component AdapterInfoRow: Rectangle {
        id: adRow
        property string icon:     ""
        property string label:    ""
        property string value:    "—"
        property bool   copyable: false
        property color  accent:   Theme.m3_primary
        property bool   copied:   false

        Layout.fillWidth: true
        height: 44
        radius: 14
        color: rowHover.containsMouse && copyable
            ? Qt.alpha(accent, 0.08) : "transparent"
        Behavior on color { ColorAnimation { duration: 150 } }

        Timer {
            id: adCopyTimer
            interval: 1500
            onTriggered: adRow.copied = false
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 10; anchors.rightMargin: 8
            spacing: 10

            Rectangle {
                width: 28; height: 28; radius: 9
                color: Qt.alpha(adRow.accent, 0.13)
                MaterialSymbol {
                    anchors.centerIn: parent
                    icon: adRow.icon
                    size: 16
                    filled: true
                    color: adRow.accent
                }
            }

            Text {
                text: adRow.label
                font.pixelSize: 12
                font.weight: Font.Medium
                color: Theme.m3_onSurfaceVariant
                Layout.preferredWidth: 82
                elide: Text.ElideRight
            }

            Text {
                text: adRow.value
                font.pixelSize: 12
                font.weight: Font.Bold
                font.family: adRow.copyable && adRow.value !== "—" ? "monospace" : Appearance.fontchang
                color: adRow.value !== "—" ? Theme.m3_onSurface : Qt.alpha(Theme.m3_onSurface, 0.35)
                Layout.fillWidth: true
                elide: Text.ElideRight
            }

            Rectangle {
                visible: adRow.copyable && adRow.value !== "—"
                width: 30; height: 30; radius: 10
                color: adRow.copied
                       ? Theme.m3_primary
                       : (copyBtnM.containsMouse ? Qt.alpha(adRow.accent, 0.16) : "transparent")
                Behavior on color { ColorAnimation { duration: 150 } }

                MaterialSymbol {
                    anchors.centerIn: parent
                    icon: adRow.copied ? "check" : "content_copy"
                    size: 15
                    iconWeight: 600
                    color: adRow.copied ? Theme.m3_onPrimary : Theme.m3_onSurfaceVariant
                }

                MouseArea {
                    id: copyBtnM
                    anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        Quickshell.execDetached(["wl-copy", adRow.value])
                        adRow.copied = true
                        adCopyTimer.restart()
                    }
                }
            }
        }

        MouseArea {
            id: rowHover
            anchors.fill: parent
            z: -1
            hoverEnabled: true
            cursorShape: adRow.copyable && adRow.value !== "—" ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: {
                if (adRow.copyable && adRow.value !== "—") {
                    Quickshell.execDetached(["wl-copy", adRow.value])
                    adRow.copied = true
                    adCopyTimer.restart()
                }
            }
        }
    }
}