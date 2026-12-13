// NetworkSettings.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import Quickshell.Networking
import qs.themes 1.0
import qs.components.Settings
import qs.services
import qs.modules

Item {
    id: root
    Layout.fillWidth: true
    Layout.fillHeight: true

    readonly property bool isAr: Qt.locale().name.indexOf("ar") === 0
    function tr(arText, enText) { return isAr ? arText : enText }

    readonly property var liveNetworks: NetworkManager.adapter ? NetworkManager.adapter.networks.values : []
    readonly property bool connected: NetworkManager.connected
    readonly property var activeNet: NetworkManager.activeNetwork

    property int filterMode: 0
    property bool weakFilter: false
    property int activeNavIndex: 0
    property bool isAutoScrolling: false

    readonly property var filteredNetworks: {
        var list = liveNetworks
        if (weakFilter) list = list.filter(n => n.signalStrength > 0.2)
        if (filterMode === 2) list = list.filter(n => n.security && n.security !== "")
        return list
    }

    property real speedRx: 0
    property real speedTx: 0
    property real _lastRx: 0
    property real _lastTx: 0

    property string currentDns: ""
    property bool autoConnectState: true
    property bool autoRetryState: true

    readonly property var dnsPresets: [
        { label: "Cloudflare", value: "1.1.1.1"      },
        { label: "Google",     value: "8.8.8.8"      },
        { label: "Quad9",      value: "9.9.9.9"      },
        { label: "AdGuard",    value: "94.140.14.14" }
    ]

    readonly property var navCategories: [
        { ar: "الواي فاي",  en: "Wi-Fi",    icon: "wifi",              targetItem: wifiMasterCard },
        { ar: "الاتصالات",  en: "Links",    icon: "settings_ethernet", targetItem: linksSection },
        { ar: "نقطة اتصال", en: "Hotspot",  icon: "wifi_tethering",    targetItem: hotspotSection },
        { ar: "الشبكات",    en: "Networks", icon: "wifi_find",         targetItem: availableSection },
        { ar: "المحول",     en: "Adapter",  icon: "developer_board",   targetItem: adapterSection }
    ]

    function formatSpeed(bytes) {
        if (bytes < 1024)    return bytes.toFixed(0) + " B/s"
        if (bytes < 1048576) return (bytes / 1024).toFixed(1) + " KB/s"
        return (bytes / 1048576).toFixed(2) + " MB/s"
    }

    function isSavedNetwork(name) {
        return NetworkManager.savedNetworks.some(s => s.name === name)
    }

    function getSavedUuid(name) {
        var entry = NetworkManager.savedNetworks.find(s => s.name === name)
        return entry ? entry.uuid : ""
    }

    Timer {
        interval: 1000; repeat: true; running: root.connected
        onTriggered: speedProc.running = true
    }

    Process {
        id: speedProc
        command: ["bash", "-c",
            "awk '/" + (NetworkManager.adapter ? NetworkManager.adapter.name : "wlan0") + "/{print $2, $10}' /proc/net/dev"
        ]
        stdout: SplitParser {
            onRead: function(line) {
                var p = line.trim().split(" ")
                if (p.length < 2) return
                var rx = parseFloat(p[0]), tx = parseFloat(p[1])
                if (root._lastRx > 0) {
                    root.speedRx = Math.max(0, rx - root._lastRx)
                    root.speedTx = Math.max(0, tx - root._lastTx)
                }
                root._lastRx = rx; root._lastTx = tx
            }
        }
    }

    Process {
        id: currentDnsProc
        command: ["bash", "-c",
            "nmcli -t -f IP4.DNS device show " + (NetworkManager.adapter ? NetworkManager.adapter.name : "") + " | head -1"
        ]
        running: false
        stdout: SplitParser {
            onRead: function(line) {
                var val = (line.split(":")[1] ?? "").trim()
                if (val !== "") root.currentDns = val
            }
        }
    }

    Process {
        id: autoConnectProc
        command: ["bash", "-c",
            `nmcli -t -f connection.autoconnect,connection.autoconnect-retries con show "${NetworkManager.ssid}"`
        ]
        running: false
        stdout: SplitParser {
            onRead: function(line) {
                if (line.indexOf("connection.autoconnect:") === 0) {
                    root.autoConnectState = line.split(":")[1].trim() !== "no"
                } else if (line.indexOf("connection.autoconnect-retries:") === 0) {
                    var val = line.split(":")[1].trim()
                    root.autoRetryState = val !== "0"
                }
            }
        }
    }

    onConnectedChanged: {
        if (connected) {
            currentDnsProc.running = true
            autoConnectProc.running = true
        }
    }

    NumberAnimation {
        id: scrollAnim
        target: scrollArea
        property: "contentY"
        duration: 400
        easing.type: Easing.OutCubic
        onStopped: root.isAutoScrolling = false
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        // =====================================================================
        // شريط التنقل السريع العائم (Expressive Pill Navigation Bar)
        // =====================================================================
        Item {
            Layout.fillWidth: true
            height: 62
            z: 5

            Rectangle {
                anchors.fill: parent
                anchors.leftMargin: 60
                anchors.rightMargin: 60
                anchors.topMargin: 8
                anchors.bottomMargin: 6
                radius: 24
                color: Qt.alpha(Theme.m3_surfaceContainer, 0.92)
                border.color: Qt.alpha(Theme.m3_outlineVariant, 0.35)
                border.width: 1

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: 5
                    spacing: 4

                    Repeater {
                        model: root.navCategories
                        delegate: Rectangle {
                            id: navChip
                            required property var modelData
                            required property int index
                            readonly property bool active: root.activeNavIndex === index

                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            radius: navMouse.containsPress ? 12 : 19
                            scale: navMouse.containsPress ? 0.95 : 1.0
                            color: active
                                   ? Theme.m3_primaryContainer
                                   : (navMouse.containsMouse ? Qt.alpha(Theme.m3_surfaceContainerHighest, 0.75) : "transparent")
                            border.color: active ? Qt.alpha(Theme.m3_primary, 0.4) : "transparent"
                            border.width: 1

                            Behavior on color  { ColorAnimation  { duration: 160 } }
                            Behavior on radius { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                            Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                            RowLayout {
                                anchors.centerIn: parent
                                spacing: 6

                                MaterialSymbol {
                                    icon: navChip.modelData.icon
                                    size: 16
                                    filled: navChip.active
                                    iconWeight: navChip.active ? 600 : 400
                                    color: navChip.active ? Theme.m3_onPrimaryContainer : Theme.m3_onSurfaceVariant
                                }

                                Text {
                                    text: root.isAr ? navChip.modelData.ar : navChip.modelData.en
                                    font.pixelSize: 11
                                    font.weight: navChip.active ? Font.Black : Font.DemiBold
                                    color: navChip.active ? Theme.m3_onPrimaryContainer : Theme.m3_onSurfaceVariant
                                    elide: Text.ElideRight
                                }
                            }

                            MouseArea {
                                id: navMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    root.activeNavIndex = navChip.index
                                    root.isAutoScrolling = true
                                    const maxScroll = Math.max(0, scrollArea.contentHeight - scrollArea.height)
                                    const targetPos = navChip.modelData.targetItem ? Math.max(0, navChip.modelData.targetItem.y - 10) : 0
                                    scrollAnim.to = Math.min(maxScroll, targetPos)
                                    scrollAnim.restart()
                                }
                            }
                        }
                    }
                }
            }
        }

        // =====================================================================
        // منطقة التمرير الرئيسية
        // =====================================================================
        Flickable {
            id: scrollArea
            Layout.fillWidth: true
            Layout.fillHeight: true
            contentWidth: width
            contentHeight: mainCol.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            flickableDirection: Flickable.VerticalFlick

            onContentYChanged: {
                if (root.isAutoScrolling) return
                const currentY = contentY + 80
                let foundIdx = 0
                for (let i = root.navCategories.length - 1; i >= 0; i--) {
                    const item = root.navCategories[i].targetItem
                    if (item && currentY >= item.y) {
                        foundIdx = i
                        break
                    }
                }
                if (root.activeNavIndex !== foundIdx) {
                    root.activeNavIndex = foundIdx
                }
            }

            ScrollBar.vertical: ScrollBar {
                id: vBar
                policy: ScrollBar.AsNeeded
                width: 6
                contentItem: Rectangle {
                    radius: 3
                    color: Qt.alpha(Theme.m3_primary, vBar.pressed ? 0.65 : (vBar.hovered ? 0.42 : 0.22))
                    Behavior on color { ColorAnimation { duration: 150 } }
                }
                background: Rectangle { color: "transparent" }
            }

            ColumnLayout {
                id: mainCol
                width: scrollArea.width
                spacing: 12

                Item { height: 2 }

                // ── تفعيل الواي فاي ──
                ContentCard {
                    id: wifiMasterCard
                    cardTitle: Translations.t("wifi_title")
                    cardIcon: Networking.wifiEnabled ? "wifi" : "wifi_off"
                    cardBadge: Networking.wifiEnabled ? "ON" : "OFF"
                    elevated: true
                    accentColor: Networking.wifiEnabled ? Theme.m3_primary : Theme.m3_outline

                    SwitchOption {
                        title: Translations.t("wifi_enable")
                        description: Translations.t("wifi_enable_desc")
                        icon: Networking.wifiEnabled ? "󰖩" : "󰖪"
                        checked: Networking.wifiEnabled
                        onToggled: (v) => { Networking.wifiEnabled = v }
                    }
                }

                // ── الشبكة الحالية + السرعة ──
                NetCurrentCard {
                    visible: Networking.wifiEnabled
                    connected: root.connected
                    activeNet: root.activeNet
                    speedRx: root.speedRx
                    speedTx: root.speedTx
                    formatSpeed: root.formatSpeed
                }

                // ── الربط بالبلوتوث والشبكة السلكية ──
                NetBluetoothTetherCard {
                    id: linksSection
                }

                NetEthernetCard {}

                // ── نقطة الاتصال (Hotspot) ──
                NetHotspotCard {
                    id: hotspotSection
                    visible: Networking.wifiEnabled
                }

                // ── إعدادات DNS ──
                NetDnsCard {
                    visible: Networking.wifiEnabled && root.connected
                    currentDns: root.currentDns
                    dnsPresets: root.dnsPresets
                    onDnsChanged: (val) => { root.currentDns = val }
                }

                // ── إعدادات VPN ──
                NetVpnCard {
                    visible: Networking.wifiEnabled
                }

                // ── تفضيلات الاتصال ──
                NetPrefsCard {
                    visible: Networking.wifiEnabled
                    autoConnectState: root.autoConnectState
                    autoRetryState: root.autoRetryState
                    weakFilter: root.weakFilter
                    onAutoConnectToggled: (v) => { root.autoConnectState = v }
                    onAutoRetryToggled:   (v) => { root.autoRetryState = v }
                    onWeakFilterToggled:  (v) => { root.weakFilter = v }
                }

                // ── الشبكات المتاحة ──
                NetAvailableCard {
                    id: availableSection
                    visible: Networking.wifiEnabled
                    filterMode: root.filterMode
                    filteredNetworks: root.filteredNetworks
                    isSavedNetwork: root.isSavedNetwork
                    getSavedUuid: root.getSavedUuid
                    onFilterSelected:    (m) => { root.filterMode = m }
                    onCurrentDnsUpdated: (v) => { root.currentDns = v }
                    onPasswordRequired: function(ssid, uuid, isSaved) {
                        passwordDialog.targetSsid = ssid
                        passwordDialog.targetUuid = uuid
                        passwordDialog.isSaved = isSaved
                        passwordDialog.isOpen = true
                    }
                }

                // ── معلومات محول الشبكة ──
                NetAdapterCard {
                    id: adapterSection
                }

                Item { height: 24 }
            }
        }
    }

    // ── نافذة كلمة المرور ──
    NetPasswordDialog {
        id: passwordDialog
        anchors.fill: parent
        z: 100
    }
}