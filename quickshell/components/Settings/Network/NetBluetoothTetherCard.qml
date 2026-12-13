// NetBluetoothTetherCard.qml
pragma ComponentBehavior: Bound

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
    cardTitle: Translations.t("net_bt_tether_title")
    cardSubtitle: root.btConnected
                  ? (root.tetherDevice ? root.tetherDevice.name : Translations.t("bluetooth"))
                  : (!BluetoothManager.enabled ? Translations.t("bt_disabled") : Translations.t("disconnected"))
    cardIcon: root.btConnected ? "bluetooth_connected" : "settings_bluetooth"
    cardBadge: root.btConnected ? (root.btIp !== "" ? root.btIp : "PAN") : ""
    accentColor: root.btConnected ? Theme.m3_secondary : Theme.m3_primary
    collapsible: true
    contentSpacing: 10

    property bool   expanded:       false
    property real   btSpeedRx:      0
    property real   btSpeedTx:      0
    property real   _lastBtRx:      0
    property real   _lastBtTx:      0
    property string btIface:        ""
    property string btKernelIface:  ""
    property string btIp:           ""
    property bool   btConnected:    false
    property bool   btLoading:      false
    property bool   copiedIp:       false
    property bool   copiedMac:      false

    readonly property var tetherDevice: BluetoothManager.connectedDevice ?? null

    function formatSpeed(bytes) {
        if (bytes < 1024)    return bytes.toFixed(0) + " B/s"
        if (bytes < 1048576) return (bytes / 1024).toFixed(1) + " KB/s"
        return (bytes / 1048576).toFixed(2) + " MB/s"
    }

    function runDetailProc() {
        btDetailProc.command = ["bash", "-c",
            "nmcli -t -e no dev show '" + root.btIface + "' 2>/dev/null"
        ]
        btDetailProc.running = true
    }

    function runSpeedProc() {
        if (root.btKernelIface === "") {
            btKernelIfaceProc.running = true
            return
        }
        btSpeedProc.command = ["bash", "-c",
            "awk -v iface='" + root.btKernelIface + ":' " +
            "'$1==iface{print $2, $10}' /proc/net/dev"
        ]
        btSpeedProc.running = true
    }

    function tetherConnect() {
        if (!root.tetherDevice) return
        root.btLoading = true
        btTetherProc.command = ["bash", "-c",
            "nmcli dev connect '" + root.tetherDevice.address + "'"
        ]
        btTetherProc.running = true
    }

    function tetherDisconnect() {
        root.btLoading = true
        btTetherProc.command = ["bash", "-c",
            root.btIface !== ""
                ? "nmcli dev disconnect '" + root.btIface + "'"
                : "nmcli dev disconnect '" + (root.tetherDevice ? root.tetherDevice.address : "") + "'"
        ]
        btTetherProc.running = true
    }

    Timer {
        id: copyResetTimer
        interval: 1500
        onTriggered: {
            root.copiedIp = false
            root.copiedMac = false
        }
    }

    // ══════════════════════════════════════
    // Processes
    // ══════════════════════════════════════
    Process {
        id: btIfaceProc
        command: ["bash", "-c",
            "nmcli -t -e no -f DEVICE,TYPE,STATE dev | grep ':bt:' | head -1"
        ]
        running: false
        stdout: SplitParser {
            onRead: function(line) {
                line = line.trim()
                if (line === "") return
                var lastColon       = line.lastIndexOf(":")
                var state           = line.substring(lastColon + 1)
                var rest            = line.substring(0, lastColon)
                var secondLastColon = rest.lastIndexOf(":")
                var device          = rest.substring(0, secondLastColon)
                root.btIface     = device
                root.btConnected = state.startsWith("connected")
                if (root.btConnected) {
                    Qt.callLater(() => root.runDetailProc())
                    Qt.callLater(() => btKernelIfaceProc.running = true)
                } else {
                    root.btIp          = ""
                    root.btKernelIface = ""
                    root.btSpeedRx     = 0
                    root.btSpeedTx     = 0
                    root._lastBtRx     = 0
                    root._lastBtTx     = 0
                }
            }
        }
    }

    Process {
        id: btKernelIfaceProc
        command: ["bash", "-c",
            "ip route get 8.8.8.8 2>/dev/null | grep -oP 'dev \\K\\S+' | head -1"
        ]
        running: false
        stdout: SplitParser {
            onRead: function(line) {
                var iface = line.trim()
                if (iface !== "" && iface !== "lo" && iface !== "wlan0")
                    root.btKernelIface = iface
            }
        }
        onExited: (code) => {
            if (root.btKernelIface === "")
                btKernelIfaceFallbackProc.running = true
        }
    }

    Process {
        id: btKernelIfaceFallbackProc
        command: ["bash", "-c",
            "ip -o link show | awk -F': ' '{print $2}' | grep -E '^(enp|usb|eth|bnep|pan)' | head -1"
        ]
        running: false
        stdout: SplitParser {
            onRead: function(line) {
                var iface = line.trim()
                if (iface !== "") root.btKernelIface = iface
            }
        }
    }

    Process {
        id: btDetailProc
        running: false
        stdout: SplitParser {
            onRead: function(line) {
                var idx = line.indexOf(":")
                if (idx < 0) return
                var key = line.substring(0, idx).trim()
                var val = line.substring(idx + 1).trim()
                if (key === "IP4.ADDRESS[1]")
                    root.btIp = val.split("/")[0]
            }
        }
    }

    Process {
        id: btTetherProc
        running: false
        onExited: {
            root.btLoading = false
            Qt.callLater(() => btIfaceProc.running = true)
        }
    }

    Process {
        id: btSpeedProc
        running: false
        stdout: SplitParser {
            onRead: function(line) {
                var p = line.trim().split(" ")
                if (p.length < 2) return
                var rx = parseFloat(p[0])
                var tx = parseFloat(p[1])
                if (root._lastBtRx > 0) {
                    root.btSpeedRx = Math.max(0, rx - root._lastBtRx)
                    root.btSpeedTx = Math.max(0, tx - root._lastBtTx)
                }
                root._lastBtRx = rx
                root._lastBtTx = tx
            }
        }
    }

    Timer {
        interval: 1000; repeat: true
        running: root.btConnected && root.btKernelIface !== ""
        onTriggered: root.runSpeedProc()
    }

    Timer {
        interval: 3000; repeat: true; running: true
        onTriggered: btIfaceProc.running = true
    }

    Component.onCompleted: btIfaceProc.running = true

    // ══════════════════════════════════════
    // UI
    // ══════════════════════════════════════
    ExpandableCard {
        id: tetherCard
        Layout.fillWidth: true
        Layout.leftMargin: 4; Layout.rightMargin: 4
        radius: 22

        expanded:        root.expanded
        useCustomHeader: true
        accentColor:     root.btConnected ? Theme.m3_secondary : Theme.m3_primary

        color: root.btConnected
            ? Qt.alpha(Theme.m3_secondaryContainer, 0.45)
            : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.48)
        border.color: root.btConnected
            ? Qt.alpha(Theme.m3_secondary, 0.42)
            : Qt.alpha(Theme.m3_outlineVariant, 0.28)

        customHeaderComponent: Component {
            Rectangle {
                height: 88
                implicitWidth: tetherCard.width
                radius: 22
                color: "transparent"

                Rectangle {
                    anchors.fill: parent
                    radius: 22
                    color: expandToggle.containsMouse ? Qt.alpha(Theme.m3_onSurface, 0.04) : "transparent"
                    Behavior on color { ColorAnimation { duration: 150 } }
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 16; anchors.rightMargin: 16
                    spacing: 14

                    // ── أيقونة الحالة ──
                    Rectangle {
                        width: 52; height: 52; radius: 18
                        color: root.btConnected
                            ? Theme.m3_secondary
                            : Qt.alpha(Theme.m3_onSurface, 0.08)
                        Behavior on color { ColorAnimation { duration: 250 } }

                        MaterialSymbol {
                            anchors.centerIn: parent
                            icon: root.btConnected ? "bluetooth_connected" : "bluetooth"
                            size: 25
                            filled: root.btConnected
                            iconWeight: 600
                            color: root.btConnected ? Theme.m3_onSecondary : Theme.m3_onSurfaceVariant
                        }
                    }

                    // ── نص الحالة ──
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 4

                        Text {
                            text: root.btConnected
                                ? (root.tetherDevice ? root.tetherDevice.name : Translations.t("bluetooth"))
                                : (!BluetoothManager.enabled ? Translations.t("bt_disabled") : Translations.t("disconnected"))
                            font.pixelSize: 16
                            font.weight: Font.Black
                            color: root.btConnected ? Theme.m3_onSecondaryContainer : Theme.m3_onSurface
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                        }

                        RowLayout {
                            spacing: 8
                            visible: root.btConnected

                            Rectangle {
                                height: 22
                                implicitWidth: statusPillRow.implicitWidth + 14
                                radius: 11
                                color: Qt.alpha(Theme.m3_secondary, 0.16)

                                RowLayout {
                                    id: statusPillRow
                                    anchors.centerIn: parent
                                    spacing: 5
                                    Rectangle {
                                        width: 7; height: 7; radius: 3.5
                                        color: "#4CAF50"
                                        SequentialAnimation on opacity {
                                            running: root.btConnected; loops: Animation.Infinite
                                            NumberAnimation { to: 0.3; duration: 800; easing.type: Easing.InOutSine }
                                            NumberAnimation { to: 1.0; duration: 800; easing.type: Easing.InOutSine }
                                        }
                                    }
                                    Text {
                                        text: Translations.t("connected")
                                        font.pixelSize: 11; font.weight: Font.Bold
                                        color: Theme.m3_secondary
                                    }
                                }
                            }

                            Text {
                                text: root.btIp !== "" ? root.btIp : Translations.t("net_getting_ip")
                                font.pixelSize: 12
                                font.weight: Font.Bold
                                font.family: root.btIp !== "" ? "monospace" : Appearance.fontchang
                                color: Theme.m3_onSecondaryContainer
                            }
                        }

                        Text {
                            visible: !root.btConnected
                            text: !BluetoothManager.enabled
                                ? Translations.t("bt_enable_first")
                                : (!BluetoothManager.connected
                                    ? Translations.t("net_bt_no_device")
                                    : Translations.t("net_bt_tap_connect"))
                            font.pixelSize: 12
                            color: Theme.m3_onSurfaceVariant
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                        }
                    }

                    // ── زر اتصال سريع بالإنترنت عبر البلوتوث عند وجود جهاز مقترن ──
                    Rectangle {
                        visible: !root.btConnected && BluetoothManager.connected && root.tetherDevice !== null
                        height: 36
                        implicitWidth: quickConnRow.implicitWidth + 22
                        radius: quickConnMouse.containsPress ? 11 : 18
                        scale: quickConnMouse.containsPress ? 0.94 : 1.0
                        color: quickConnMouse.containsMouse ? Theme.m3_primary : Theme.m3_primaryContainer
                        border.color: Qt.alpha(Theme.m3_primary, 0.4); border.width: 1

                        Behavior on color  { ColorAnimation  { duration: 150 } }
                        Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                        Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                        RowLayout {
                            id: quickConnRow
                            anchors.centerIn: parent
                            spacing: 6
                            MaterialSymbol {
                                icon: root.btLoading ? "progress_activity" : "bluetooth"
                                size: 15
                                color: quickConnMouse.containsMouse ? Theme.m3_onPrimary : Theme.m3_onPrimaryContainer
                                RotationAnimator on rotation {
                                    running: root.btLoading; from: 0; to: 360; duration: 900; loops: Animation.Infinite
                                }
                            }
                            Text {
                                text: root.btLoading ? Translations.t("loading") : Translations.t("connect")
                                font.pixelSize: 12; font.weight: Font.Black
                                color: quickConnMouse.containsMouse ? Theme.m3_onPrimary : Theme.m3_onPrimaryContainer
                            }
                        }

                        MouseArea {
                            id: quickConnMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            enabled: !root.btLoading
                            onClicked: root.tetherConnect()
                        }
                    }

                    // ── سهم التوسع ──
                    Rectangle {
                        width: 34; height: 34; radius: 17
                        color: root.expanded
                            ? Qt.alpha(Theme.m3_secondary, 0.16)
                            : (expandToggle.containsMouse ? Qt.alpha(Theme.m3_onSurface, 0.08) : "transparent")
                        Behavior on color { ColorAnimation { duration: 200 } }

                        MaterialSymbol {
                            anchors.centerIn: parent
                            icon: "expand_more"
                            size: 19
                            iconWeight: 600
                            color: root.expanded ? Theme.m3_secondary : Theme.m3_onSurfaceVariant
                            rotation: root.expanded ? 180 : 0
                            Behavior on color    { ColorAnimation  { duration: 250 } }
                            Behavior on rotation { NumberAnimation { duration: 360; easing.type: Easing.OutBack; easing.amplitude: 0.45 } }
                        }
                    }
                }

                MouseArea {
                    id: expandToggle
                    anchors.fill: parent
                    z: -1
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: (mouse) => {
                        mouse.accepted = true
                        root.expanded = !root.expanded
                    }
                }
            }
        }

        // ── المحتوى الموسّع ──
        ColumnLayout {
            Layout.fillWidth: true
            Layout.leftMargin: 14; Layout.rightMargin: 14
            Layout.bottomMargin: 8
            spacing: 10

            // 1. الجهاز المتصل عبر البلوتوث
            Rectangle {
                Layout.fillWidth: true
                radius: 18; height: 68
                visible: BluetoothManager.connected
                color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.5)
                border.color: Qt.alpha(Theme.m3_outlineVariant, 0.28); border.width: 1

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 14; anchors.rightMargin: 14
                    spacing: 12

                    Rectangle {
                        width: 42; height: 42; radius: 14
                        color: Qt.alpha(Theme.m3_primary, 0.14)
                        Text {
                            anchors.centerIn: parent
                            text: root.tetherDevice ? BluetoothManager.getDeviceIcon(root.tetherDevice) : "󰂯"
                            font.pixelSize: 20; color: Theme.m3_primary
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true; spacing: 2
                        Text {
                            text: BluetoothManager.connectedDevice
                                ? (BluetoothManager.connectedDevice.name || Translations.t("unknown"))
                                : Translations.t("bt_no_device")
                            font.pixelSize: 13; font.weight: Font.Black
                            color: Theme.m3_onSurface
                            elide: Text.ElideRight
                        }
                        Text {
                            text: BluetoothManager.connectedDevice ? BluetoothManager.getDeviceStatus(BluetoothManager.connectedDevice) : ""
                            font.pixelSize: 11
                            color: Theme.m3_onSurfaceVariant
                        }
                    }

                    Rectangle {
                        visible: BluetoothManager.batteryAvailable
                        height: 24; implicitWidth: btBattRow.implicitWidth + 14; radius: 12
                        color: Qt.alpha(BluetoothManager.batteryColor, 0.15)
                        RowLayout {
                            id: btBattRow
                            anchors.centerIn: parent
                            spacing: 4
                            Text { text: BluetoothManager.batteryIcon; font.pixelSize: 14; color: BluetoothManager.batteryColor }
                            Text { text: BluetoothManager.batteryPercent + "%"; font.pixelSize: 11; font.weight: Font.Black; color: BluetoothManager.batteryColor }
                        }
                    }
                }
            }

            // 2. بطاقتا سرعة الشبكة
            RowLayout {
                Layout.fillWidth: true
                visible: root.btConnected
                spacing: 8

                Rectangle {
                    Layout.fillWidth: true; Layout.preferredWidth: 1
                    height: 68; radius: 18
                    color: Qt.alpha(Theme.m3_primaryContainer, 0.35)
                    border.color: Qt.alpha(Theme.m3_primary, 0.25); border.width: 1

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 14; anchors.rightMargin: 14
                        spacing: 12

                        Rectangle {
                            width: 38; height: 38; radius: 13
                            color: Theme.m3_primary
                            MaterialSymbol { anchors.centerIn: parent; icon: "download"; size: 19; filled: true; color: Theme.m3_onPrimary }
                        }

                        ColumnLayout {
                            spacing: 2
                            Text { text: Translations.t("download"); font.pixelSize: 11; font.weight: Font.Medium; color: Theme.m3_onSurfaceVariant }
                            Text { text: root.formatSpeed(root.btSpeedRx); font.pixelSize: 14; font.weight: Font.Black; color: Theme.m3_onSurface }
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true; Layout.preferredWidth: 1
                    height: 68; radius: 18
                    color: Qt.alpha(Theme.m3_tertiaryContainer, 0.35)
                    border.color: Qt.alpha(Theme.m3_tertiary, 0.25); border.width: 1

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 14; anchors.rightMargin: 14
                        spacing: 12

                        Rectangle {
                            width: 38; height: 38; radius: 13
                            color: Theme.m3_tertiary
                            MaterialSymbol { anchors.centerIn: parent; icon: "upload"; size: 19; filled: true; color: Theme.m3_onTertiary }
                        }

                        ColumnLayout {
                            spacing: 2
                            Text { text: Translations.t("upload"); font.pixelSize: 11; font.weight: Font.Medium; color: Theme.m3_onSurfaceVariant }
                            Text { text: root.formatSpeed(root.btSpeedTx); font.pixelSize: 14; font.weight: Font.Black; color: Theme.m3_onSurface }
                        }
                    }
                }
            }

            // 3. تفاصيل الاتصال
            Rectangle {
                Layout.fillWidth: true
                radius: 20
                visible: root.btConnected
                color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.45)
                border.color: Qt.alpha(Theme.m3_outlineVariant, 0.28); border.width: 1
                implicitHeight: btInfoCol.implicitHeight + 28

                ColumnLayout {
                    id: btInfoCol
                    anchors.left: parent.left; anchors.right: parent.right
                    anchors.top: parent.top; anchors.margins: 14
                    spacing: 10

                    RowLayout {
                        spacing: 8
                        MaterialSymbol { icon: "info"; size: 16; filled: true; color: Theme.m3_secondary }
                        Text { text: Translations.t("net_conn_details"); font.pixelSize: 13; font.weight: Font.Black; color: Theme.m3_onSurface }
                    }

                    Rectangle { Layout.fillWidth: true; height: 1; color: Qt.alpha(Theme.m3_outlineVariant, 0.25) }

                    // صف عنوان IP
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        Text { text: Translations.t("net_ip"); font.pixelSize: 12; color: Theme.m3_onSurfaceVariant; Layout.preferredWidth: 86 }
                        Text {
                            text: root.btIp !== "" ? root.btIp : "—"
                            font.pixelSize: 12; font.weight: Font.Bold; font.family: "monospace"
                            color: root.btIp !== "" ? Theme.m3_onSurface : Theme.m3_onSurfaceVariant
                            Layout.fillWidth: true
                        }
                        Rectangle {
                            width: 30; height: 30; radius: 10
                            visible: root.btIp !== ""
                            color: root.copiedIp ? Theme.m3_primary : (copyBtIpBtn.containsMouse ? Qt.alpha(Theme.m3_onSurface, 0.1) : "transparent")
                            Behavior on color { ColorAnimation { duration: 150 } }
                            MaterialSymbol {
                                anchors.centerIn: parent
                                icon: root.copiedIp ? "check" : "content_copy"
                                size: 15
                                color: root.copiedIp ? Theme.m3_onPrimary : Theme.m3_onSurfaceVariant
                            }
                            MouseArea {
                                id: copyBtIpBtn; anchors.fill: parent
                                hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    Quickshell.execDetached(["wl-copy", root.btIp])
                                    root.copiedIp = true
                                    copyResetTimer.restart()
                                }
                            }
                        }
                    }

                    // صف واجهة النواة
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        Text { text: Translations.t("net_iface"); font.pixelSize: 12; color: Theme.m3_onSurfaceVariant; Layout.preferredWidth: 86 }
                        Text {
                            text: root.btKernelIface !== "" ? root.btKernelIface : "—"
                            font.pixelSize: 12; font.weight: Font.Bold; font.family: "monospace"
                            color: root.btKernelIface !== "" ? Theme.m3_onSurface : Theme.m3_onSurfaceVariant
                            Layout.fillWidth: true
                        }
                    }

                    // صف MAC
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        Text { text: "MAC"; font.pixelSize: 12; color: Theme.m3_onSurfaceVariant; Layout.preferredWidth: 86 }
                        Text {
                            text: root.tetherDevice ? (root.tetherDevice.address || "—") : "—"
                            font.pixelSize: 12; font.weight: Font.Bold; font.family: "monospace"
                            color: Theme.m3_onSurface; Layout.fillWidth: true
                        }
                        Rectangle {
                            width: 30; height: 30; radius: 10
                            visible: !!(root.tetherDevice && root.tetherDevice.address)
                            color: root.copiedMac ? Theme.m3_primary : (copyBtMacBtn.containsMouse ? Qt.alpha(Theme.m3_onSurface, 0.1) : "transparent")
                            Behavior on color { ColorAnimation { duration: 150 } }
                            MaterialSymbol {
                                anchors.centerIn: parent
                                icon: root.copiedMac ? "check" : "content_copy"
                                size: 15
                                color: root.copiedMac ? Theme.m3_onPrimary : Theme.m3_onSurfaceVariant
                            }
                            MouseArea {
                                id: copyBtMacBtn; anchors.fill: parent
                                hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    Quickshell.execDetached(["wl-copy", root.tetherDevice.address])
                                    root.copiedMac = true
                                    copyResetTimer.restart()
                                }
                            }
                        }
                    }
                }
            }

            // 4. أزرار التحديث والفصل
            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Rectangle {
                    Layout.fillWidth: true; Layout.preferredWidth: 1
                    height: 44
                    radius: refreshBtBtn.containsPress ? 12 : 22
                    scale: refreshBtBtn.containsPress ? 0.95 : 1.0
                    color: refreshBtBtn.containsMouse
                        ? Qt.alpha(Theme.m3_onSurface, 0.1)
                        : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.7)
                    border.color: Qt.alpha(Theme.m3_outlineVariant, 0.35); border.width: 1

                    Behavior on color  { ColorAnimation  { duration: 150 } }
                    Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                    Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                    RowLayout {
                        anchors.centerIn: parent
                        spacing: 7
                        MaterialSymbol {
                            icon: "refresh"
                            size: 17
                            color: Theme.m3_onSurface
                            RotationAnimator on rotation {
                                running: btIfaceProc.running; from: 0; to: 360; duration: 900; loops: Animation.Infinite
                            }
                        }
                        Text {
                            text: Translations.t("refresh")
                            font.pixelSize: 13; font.weight: Font.Bold
                            color: Theme.m3_onSurface
                        }
                    }
                    MouseArea {
                        id: refreshBtBtn
                        anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: btIfaceProc.running = true
                    }
                }

                Rectangle {
                    Layout.fillWidth: true; Layout.preferredWidth: 1
                    height: 44
                    radius: disconnectBtBtn.containsPress ? 12 : 22
                    scale: disconnectBtBtn.containsPress ? 0.95 : 1.0
                    visible: root.btConnected || BluetoothManager.connected
                    color: disconnectBtBtn.containsMouse
                        ? Theme.m3_error
                        : Qt.alpha(Theme.m3_error, 0.14)
                    border.color: Qt.alpha(Theme.m3_error, 0.38); border.width: 1

                    Behavior on color  { ColorAnimation  { duration: 150 } }
                    Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                    Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                    RowLayout {
                        anchors.centerIn: parent
                        spacing: 7
                        MaterialSymbol {
                            icon: "link_off"
                            size: 17
                            color: disconnectBtBtn.containsMouse ? Theme.m3_onError : Theme.m3_error
                        }
                        Text {
                            text: root.btLoading ? Translations.t("loading") : Translations.t("disconnect")
                            font.pixelSize: 13; font.weight: Font.Black
                            color: disconnectBtBtn.containsMouse ? Theme.m3_onError : Theme.m3_error
                        }
                    }
                    MouseArea {
                        id: disconnectBtBtn
                        anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        enabled: !root.btLoading
                        onClicked: root.btConnected ? root.tetherDisconnect() : BluetoothManager.disconnectDevice()
                    }
                }
            }
        }
    }
}