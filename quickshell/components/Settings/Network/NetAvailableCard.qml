// NetAvailableCard.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell.Io
import qs.themes 1.0
import qs.components.Settings
import qs.services
import qs.modules

ContentCard {
    id: root
    cardTitle: Translations.t("net_available")
    cardIcon: "wifi_find"
    cardBadge: root.filterMode === 1
               ? String(NetworkManager.savedNetworksModel.count)
               : String(root.filteredNetworks.length)
    accentColor: Theme.m3_primary
    contentSpacing: 10

    required property int filterMode
    required property var filteredNetworks
    required property var isSavedNetwork
    required property var getSavedUuid

    signal filterSelected(int mode)
    signal currentDnsUpdated(string value)
    signal passwordRequired(string ssid, string uuid, bool isSaved)
    signal hiddenNetworkRequested()

    readonly property bool isScanning: !!(NetworkManager.adapter && NetworkManager.adapter.scannerEnabled)

    // ── صف المسح وزر الشبكة المخفية ──
    RowLayout {
        Layout.fillWidth: true
        Layout.leftMargin: 4; Layout.rightMargin: 4
        spacing: 8

        // زر المسح التعبيري
        Rectangle {
            Layout.fillWidth: true
            height: 48
            radius: scanMouse.containsPress ? 14 : 24
            scale: scanMouse.containsPress ? 0.96 : 1.0
            color: root.isScanning
                ? Theme.m3_primary
                : (scanMouse.containsMouse ? Theme.m3_primaryContainer : Qt.alpha(Theme.m3_primaryContainer, 0.78))
            border.color: Qt.alpha(Theme.m3_primary, 0.45)
            border.width: 1

            Behavior on color  { ColorAnimation  { duration: 180 } }
            Behavior on radius { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
            Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

            RowLayout {
                anchors.centerIn: parent
                spacing: 8

                MaterialSymbol {
                    icon: root.isScanning ? "stop_circle" : "refresh"
                    size: 19
                    filled: root.isScanning
                    iconWeight: 600
                    color: root.isScanning ? Theme.m3_onPrimary : Theme.m3_onPrimaryContainer

                    RotationAnimator on rotation {
                        running: root.isScanning
                        from: 0; to: 360; duration: 1200; loops: Animation.Infinite
                    }
                }

                Text {
                    text: root.isScanning
                        ? Translations.t("net_scanning")
                        : Translations.t("net_scan_new")
                    font.pixelSize: 13
                    font.weight: Font.Black
                    color: root.isScanning ? Theme.m3_onPrimary : Theme.m3_onPrimaryContainer
                }
            }

            MouseArea {
                id: scanMouse
                anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                onClicked: {
                    if (NetworkManager.adapter)
                        NetworkManager.adapter.scannerEnabled = !NetworkManager.adapter.scannerEnabled
                }
            }
        }

        // زر إضافة شبكة مخفية
        Rectangle {
            height: 48
            implicitWidth: hiddenBtnRow.implicitWidth + 24
            radius: hiddenBtnMouse.containsPress ? 14 : 24
            scale: hiddenBtnMouse.containsPress ? 0.94 : 1.0
            color: hiddenBtnMouse.containsMouse ? Theme.m3_secondary : Theme.m3_secondaryContainer
            border.color: Qt.alpha(Theme.m3_secondary, 0.4)
            border.width: 1

            Behavior on color  { ColorAnimation  { duration: 150 } }
            Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
            Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

            RowLayout {
                id: hiddenBtnRow
                anchors.centerIn: parent
                spacing: 6

                MaterialSymbol {
                    icon: "add_circle"
                    size: 18
                    filled: true
                    color: hiddenBtnMouse.containsMouse ? Theme.m3_onSecondary : Theme.m3_onSecondaryContainer
                }

                Text {
                    text: Translations.t("net_hidden")
                    font.pixelSize: 12
                    font.weight: Font.Black
                    color: hiddenBtnMouse.containsMouse ? Theme.m3_onSecondary : Theme.m3_onSecondaryContainer
                }
            }

            MouseArea {
                id: hiddenBtnMouse
                anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                onClicked: hiddenNetworkDialog.isOpen = true
                ToolTip.visible: containsMouse
                ToolTip.text: Translations.t("net_hidden_connect")
                ToolTip.delay: 500
            }
        }
    }

    // ── تبويبات الفلتر (Segmented Pill Bar متساوية الأعمدة) ──
    Rectangle {
        Layout.fillWidth: true
        Layout.leftMargin: 4; Layout.rightMargin: 4
        height: 44
        radius: 22
        color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.55)
        border.color: Qt.alpha(Theme.m3_outlineVariant, 0.25)
        border.width: 1

        RowLayout {
            anchors.fill: parent
            anchors.margins: 4
            spacing: 6

            Repeater {
                model: [
                    { labelKey: "net_filter_all",    icon: "wifi",         mode: 0 },
                    { labelKey: "net_filter_saved",  icon: "bookmark",     mode: 1 },
                    { labelKey: "net_filter_secure", icon: "lock",         mode: 2 }
                ]
                delegate: Rectangle {
                    id: filterTab
                    required property var modelData
                    readonly property bool active: root.filterMode === modelData.mode

                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    Layout.fillHeight: true
                    radius: tabMouse.containsPress ? 11 : 18
                    scale: tabMouse.containsPress ? 0.96 : 1.0
                    color: active
                        ? Theme.m3_secondaryContainer
                        : (tabMouse.containsMouse ? Qt.alpha(Theme.m3_onSurface, 0.06) : "transparent")
                    border.color: active ? Qt.alpha(Theme.m3_secondary, 0.35) : "transparent"
                    border.width: 1

                    Behavior on color  { ColorAnimation  { duration: 150 } }
                    Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                    Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                    RowLayout {
                        anchors.centerIn: parent
                        spacing: 6

                        MaterialSymbol {
                            icon: filterTab.modelData.icon
                            size: 16
                            filled: filterTab.active
                            iconWeight: filterTab.active ? 600 : 400
                            color: filterTab.active ? Theme.m3_onSecondaryContainer : Theme.m3_onSurfaceVariant
                        }

                        Text {
                            text: Translations.t(filterTab.modelData.labelKey)
                            font.pixelSize: 12
                            font.weight: filterTab.active ? Font.Black : Font.DemiBold
                            color: filterTab.active ? Theme.m3_onSecondaryContainer : Theme.m3_onSurfaceVariant
                        }
                    }

                    MouseArea {
                        id: tabMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.filterSelected(filterTab.modelData.mode)
                    }
                }
            }
        }
    }

    // ── شريط العدد + تحديث المحفوظة ──
    RowLayout {
        Layout.fillWidth: true
        Layout.leftMargin: 8; Layout.rightMargin: 8

        Text {
            text: root.filterMode === 1
                ? NetworkManager.savedNetworksModel.count + " " + Translations.t("net_saved_count")
                : root.filteredNetworks.length + " " + Translations.t("net_available_count")
            font.pixelSize: 11
            font.weight: Font.Bold
            color: Theme.m3_onSurfaceVariant
            Layout.fillWidth: true
        }

        Rectangle {
            visible: root.filterMode === 1
            height: 28; implicitWidth: refreshRow.implicitWidth + 16; radius: 14
            color: refreshMouse.containsMouse ? Qt.alpha(Theme.m3_primary, 0.16) : Qt.alpha(Theme.m3_primary, 0.08)
            Behavior on color { ColorAnimation { duration: 150 } }

            RowLayout {
                id: refreshRow
                anchors.centerIn: parent
                spacing: 5
                MaterialSymbol {
                    icon: "refresh"
                    size: 14
                    color: Theme.m3_primary
                    RotationAnimator on rotation {
                        running: !NetworkManager.savedLoaded
                        from: 0; to: 360; duration: 1000; loops: Animation.Infinite
                    }
                }
                Text {
                    text: Translations.t("refresh")
                    font.pixelSize: 11; font.weight: Font.Bold; color: Theme.m3_primary
                }
            }

            MouseArea {
                id: refreshMouse
                anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                onClicked: NetworkManager.refreshSaved()
            }
        }
    }

    // ── حالة فارغة تعبيرية ──
    Rectangle {
        Layout.fillWidth: true
        Layout.leftMargin: 4; Layout.rightMargin: 4
        height: 106
        radius: 20
        visible: root.filterMode === 1 ? NetworkManager.savedNetworksModel.count === 0 : root.filteredNetworks.length === 0
        color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.32)
        border.color: Qt.alpha(Theme.m3_outlineVariant, 0.25)
        border.width: 1

        ColumnLayout {
            anchors.centerIn: parent
            spacing: 8

            Rectangle {
                Layout.alignment: Qt.AlignHCenter
                width: 42; height: 42; radius: 15
                color: Qt.alpha(Theme.m3_primary, 0.1)
                MaterialSymbol {
                    anchors.centerIn: parent
                    icon: "wifi_off"
                    size: 22
                    color: Theme.m3_primary
                }
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: root.filterMode === 0 ? Translations.t("net_empty_all")
                    : root.filterMode === 1 ? (NetworkManager.savedLoaded ? Translations.t("net_empty_saved") : Translations.t("loading"))
                    : Translations.t("net_empty_secure")
                font.pixelSize: 13
                font.weight: Font.DemiBold
                color: Theme.m3_onSurfaceVariant
            }
        }
    }

    // ── قائمة الشبكات المحفوظة ──
    ColumnLayout {
        Layout.fillWidth: true
        Layout.leftMargin: 4; Layout.rightMargin: 4
        spacing: 8
        visible: root.filterMode === 1 && NetworkManager.savedNetworksModel.count > 0

        Repeater {
            model: NetworkManager.savedNetworksModel
            delegate: ExpandableCard {
                Layout.fillWidth: true
                headerIcon: "bookmark"
                headerTitle: model.name
                headerSubtitle: Translations.t("net_saved_network")
                accentColor: Theme.m3_secondary

                InfoRow { icon: "key"; label: "UUID"; value: model.uuid; copyable: true; monospaceValue: true; accentColor: Theme.m3_secondary }

                RowLayout {
                    Layout.fillWidth: true
                    Layout.topMargin: 4
                    spacing: 8

                    Rectangle {
                        Layout.fillWidth: true; Layout.preferredWidth: 1
                        height: 40
                        radius: savedConnBtn.containsPress ? 11 : 20
                        scale: savedConnBtn.containsPress ? 0.95 : 1.0
                        color: savedConnBtn.containsMouse ? Theme.m3_primary : Theme.m3_primaryContainer
                        border.color: Qt.alpha(Theme.m3_primary, 0.35); border.width: 1

                        Behavior on color  { ColorAnimation  { duration: 150 } }
                        Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                        Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                        RowLayout {
                            anchors.centerIn: parent; spacing: 6
                            MaterialSymbol { icon: "wifi"; size: 16; filled: true; color: savedConnBtn.containsMouse ? Theme.m3_onPrimary : Theme.m3_onPrimaryContainer }
                            Text { text: Translations.t("connect"); font.pixelSize: 12; font.weight: Font.Black; color: savedConnBtn.containsMouse ? Theme.m3_onPrimary : Theme.m3_onPrimaryContainer }
                        }

                        MouseArea {
                            id: savedConnBtn; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                NetworkManager.connectSaved(model.uuid, () => {
                                    root.passwordRequired(model.name, model.uuid, true)
                                })
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true; Layout.preferredWidth: 1
                        height: 40
                        radius: savedForgetBtn.containsPress ? 11 : 20
                        scale: savedForgetBtn.containsPress ? 0.95 : 1.0
                        color: savedForgetBtn.containsMouse ? Theme.m3_error : Qt.alpha(Theme.m3_error, 0.12)
                        border.color: Qt.alpha(Theme.m3_error, 0.35); border.width: 1

                        Behavior on color  { ColorAnimation  { duration: 150 } }
                        Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                        Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                        RowLayout {
                            anchors.centerIn: parent; spacing: 6
                            MaterialSymbol { icon: "delete"; size: 16; color: savedForgetBtn.containsMouse ? Theme.m3_onError : Theme.m3_error }
                            Text { text: Translations.t("forget"); font.pixelSize: 12; font.weight: Font.Black; color: savedForgetBtn.containsMouse ? Theme.m3_onError : Theme.m3_error }
                        }

                        MouseArea {
                            id: savedForgetBtn; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: NetworkManager.forgetSaved(model.uuid)
                        }
                    }
                }
            }
        }
    }

    // ── قائمة الشبكات المرئية ──
    ColumnLayout {
        Layout.fillWidth: true
        Layout.leftMargin: 4; Layout.rightMargin: 4
        spacing: 8
        visible: root.filterMode !== 1 && root.filteredNetworks.length > 0

        Repeater {
            model: root.filteredNetworks
            delegate: Item {
                id: netItem
                required property var modelData
                required property int index

                property string infoIp:      "—"
                property string infoNetmask: "—"
                property string infoGateway: "—"
                property string infoDns:     "—"
                property string infoMac:     "—"
                property bool   infoLoaded:  false

                readonly property bool isNetSaved: root.isSavedNetwork(modelData.name)
                readonly property bool isSecured: modelData.security !== undefined && modelData.security !== null && modelData.security !== ""

                Layout.fillWidth: true
                implicitHeight: netCard.implicitHeight

                Process {
                    id: nmInfoProc
                    command: ["bash", "-c",
                        "nmcli -t -f IP4.ADDRESS,IP4.GATEWAY,IP4.DNS,GENERAL.HWADDR device show " +
                        (NetworkManager.adapter ? NetworkManager.adapter.name : "")
                    ]
                    running: false
                    stdout: SplitParser {
                        onRead: function(line) {
                            if (line.indexOf("IP4.ADDRESS") === 0) {
                                var raw = line.split(":")[1] || "—"
                                var parts = raw.split("/")
                                netItem.infoIp      = parts[0] || "—"
                                netItem.infoNetmask = parts[1] ? ("/" + parts[1]) : "—"
                            } else if (line.indexOf("IP4.GATEWAY") === 0) {
                                netItem.infoGateway = line.split(":")[1] || "—"
                            } else if (line.indexOf("IP4.DNS[1]") === 0) {
                                netItem.infoDns = line.split(":")[1] || "—"
                            } else if (line.indexOf("GENERAL.HWADDR") === 0) {
                                netItem.infoMac = line.split(":").slice(1).join(":").trim() || "—"
                            }
                        }
                    }
                    onRunningChanged: {
                        if (!running) {
                            netItem.infoLoaded = true
                            if (netItem.infoDns !== "—") root.currentDnsUpdated(netItem.infoDns)
                        }
                    }
                }

                Timer {
                    interval: 30000; repeat: true
                    running: modelData.connected && netCard.expanded
                    onTriggered: { netItem.infoLoaded = false; nmInfoProc.running = true }
                }

                ExpandableCard {
                    id: netCard
                    width: parent.width
                    useCustomHeader: true
                    radius: 20

                    onToggled: function(exp) {
                        if (exp && modelData.connected && !netItem.infoLoaded)
                            nmInfoProc.running = true
                    }

                    color: modelData.connected
                        ? Qt.alpha(Theme.m3_secondaryContainer, 0.42)
                        : (netCard.expanded
                           ? Qt.alpha(Theme.m3_primaryContainer, 0.34)
                           : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.48))
                    border.color: modelData.connected
                        ? Qt.alpha(Theme.m3_secondary, 0.42)
                        : (netCard.expanded
                           ? Qt.alpha(Theme.m3_primary, 0.38)
                           : Qt.alpha(Theme.m3_outlineVariant, 0.28))

                    customHeaderComponent: Component {
                        Rectangle {
                            width: netCard.width
                            height: 68
                            color: "transparent"
                            radius: 20

                            Rectangle {
                                anchors.fill: parent; radius: 20
                                color: rowMouse.containsMouse ? Qt.alpha(Theme.m3_onSurface, 0.05) : "transparent"
                                Behavior on color { ColorAnimation { duration: 150 } }
                            }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 14; anchors.rightMargin: 14
                                spacing: 14

                                // حاوية Squircle لأيقونة الإشارة
                                Rectangle {
                                    Layout.preferredWidth: 44
                                    Layout.preferredHeight: 44
                                    radius: 15
                                    color: modelData.connected
                                        ? Theme.m3_secondary
                                        : (netItem.isNetSaved
                                           ? Qt.alpha(Theme.m3_primary, 0.14)
                                           : Qt.alpha(Theme.m3_onSurface, 0.08))
                                    Behavior on color { ColorAnimation { duration: 180 } }

                                    MaterialSymbol {
                                        anchors.centerIn: parent
                                        size: 21
                                        filled: modelData.connected
                                        color: modelData.connected
                                            ? Theme.m3_onSecondary
                                            : (netItem.isNetSaved ? Theme.m3_primary : Theme.m3_onSurfaceVariant)
                                        icon: {
                                            var s = modelData.signalStrength
                                            if (s > 0.75) return "signal_wifi_4_bar"
                                            if (s > 0.50) return "network_wifi_3_bar"
                                            if (s > 0.25) return "network_wifi_2_bar"
                                            return "network_wifi_1_bar"
                                        }
                                    }
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 3

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 6

                                        Text {
                                            Layout.maximumWidth: 260
                                            text: modelData.name || Translations.t("net_hidden")
                                            font.pixelSize: 14
                                            font.weight: modelData.connected ? Font.Black : Font.Bold
                                            color: Theme.m3_onSurface
                                            elide: Text.ElideRight
                                        }

                                        Rectangle {
                                            visible: !modelData.name || modelData.name === ""
                                            implicitWidth: hidLbl.implicitWidth + 10; height: 18; radius: 9
                                            color: Qt.alpha(Theme.m3_outline, 0.18)
                                            Text { id: hidLbl; anchors.centerIn: parent; text: Translations.t("net_hidden"); font.pixelSize: 9; font.weight: Font.Bold; color: Theme.m3_onSurfaceVariant }
                                        }

                                        Rectangle {
                                            visible: netItem.isNetSaved && !modelData.connected
                                            implicitWidth: savedTagTxt.implicitWidth + 12; height: 18; radius: 9
                                            color: Qt.alpha(Theme.m3_primary, 0.14)
                                            Text { id: savedTagTxt; anchors.centerIn: parent; text: Translations.t("net_filter_saved"); font.pixelSize: 9; font.weight: Font.Black; color: Theme.m3_primary }
                                        }

                                        Item { Layout.fillWidth: true }
                                    }

                                    RowLayout {
                                        spacing: 6

                                        Rectangle {
                                            visible: modelData.connected
                                            width: 7; height: 7; radius: 3.5
                                            color: "#4CAF50"
                                        }

                                        Text {
                                            visible: modelData.connected
                                            text: Translations.t("connected")
                                            font.pixelSize: 11; font.weight: Font.Bold
                                            color: Theme.m3_secondary
                                        }

                                        Rectangle {
                                            visible: modelData.connected
                                            width: 1; height: 10
                                            color: Qt.alpha(Theme.m3_outline, 0.35)
                                        }

                                        Text {
                                            text: Math.round(modelData.signalStrength * 100) + "%"
                                            font.pixelSize: 11; font.weight: Font.DemiBold
                                            color: Theme.m3_onSurfaceVariant
                                        }
                                    }
                                }

                                // شارة القفل
                                Rectangle {
                                    Layout.preferredWidth: 30
                                    Layout.preferredHeight: 30
                                    radius: 15
                                    opacity: netItem.isSecured ? 1.0 : 0.0
                                    color: Qt.alpha(Theme.m3_onSurface, 0.06)

                                    MaterialSymbol {
                                        anchors.centerIn: parent
                                        icon: "lock"
                                        size: 15
                                        color: Theme.m3_onSurfaceVariant
                                    }
                                }

                                // زر التوسيع الدائري
                                Rectangle {
                                    Layout.preferredWidth: 32
                                    Layout.preferredHeight: 32
                                    radius: 16
                                    color: netCard.expanded
                                        ? Qt.alpha(Theme.m3_primary, 0.16)
                                        : (rowMouse.containsMouse ? Qt.alpha(Theme.m3_onSurface, 0.06) : "transparent")

                                    MaterialSymbol {
                                        anchors.centerIn: parent
                                        icon: "expand_more"
                                        size: 18
                                        iconWeight: 600
                                        color: netCard.expanded ? Theme.m3_primary : Theme.m3_onSurfaceVariant
                                        rotation: netCard.expanded ? 180 : 0
                                        Behavior on color    { ColorAnimation  { duration: 200 } }
                                        Behavior on rotation { NumberAnimation { duration: 320; easing.type: Easing.OutBack } }
                                    }
                                }
                            }

                            MouseArea {
                                id: rowMouse
                                anchors.fill: parent; z: -1; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: { netCard.expanded = !netCard.expanded; netCard.toggled(netCard.expanded) }
                            }
                        }
                    }

                    // ── المحتوى الموسّع للشبكة ──
                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.leftMargin: 14; Layout.rightMargin: 14
                        Layout.bottomMargin: 8
                        spacing: 10

                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: infoInnerCol.implicitHeight + 20
                            radius: 16
                            color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.5)
                            border.color: Qt.alpha(Theme.m3_outlineVariant, 0.28); border.width: 1

                            ColumnLayout {
                                id: infoInnerCol
                                anchors.top: parent.top; anchors.left: parent.left; anchors.right: parent.right
                                anchors.margins: 10
                                spacing: 4

                                Text {
                                    text: Translations.t("net_details")
                                    font.pixelSize: 11; font.weight: Font.Black
                                    color: Theme.m3_primary
                                }

                                Rectangle { Layout.fillWidth: true; height: 1; color: Qt.alpha(Theme.m3_outlineVariant, 0.25) }

                                InfoRow { icon: "shield";            label: Translations.t("net_security"); value: netItem.isSecured ? modelData.security : Translations.t("net_open"); accentColor: Theme.m3_primary }
                                InfoRow { icon: "signal_wifi_4_bar"; label: Translations.t("net_signal");   value: Math.round(modelData.signalStrength * 100) + "%"; accentColor: Theme.m3_secondary }

                                Rectangle { visible: modelData.connected; Layout.fillWidth: true; height: 1; color: Qt.alpha(Theme.m3_outlineVariant, 0.25) }

                                Text {
                                    visible: modelData.connected && !netItem.infoLoaded
                                    text: Translations.t("net_fetching_info")
                                    font.pixelSize: 11; color: Theme.m3_onSurfaceVariant
                                }

                                InfoRow { visible: modelData.connected && netItem.infoLoaded; icon: "public"; label: Translations.t("net_ip");      value: netItem.infoIp;      valueColor: Theme.m3_primary; copyable: true; monospaceValue: true; accentColor: Theme.m3_primary }
                                InfoRow { visible: modelData.connected && netItem.infoLoaded; icon: "hub";    label: "Subnet";                      value: netItem.infoNetmask; monospaceValue: true; accentColor: Theme.m3_secondary }
                                InfoRow { visible: modelData.connected && netItem.infoLoaded; icon: "router"; label: Translations.t("net_gateway"); value: netItem.infoGateway; copyable: true; monospaceValue: true; accentColor: Theme.m3_primary }
                                InfoRow { visible: modelData.connected && netItem.infoLoaded; icon: "dns";    label: "DNS";                         value: netItem.infoDns;     copyable: true; monospaceValue: true; accentColor: Theme.m3_tertiary }
                                InfoRow { visible: modelData.connected && netItem.infoLoaded; icon: "memory"; label: "MAC";                         value: netItem.infoMac;     copyable: true; monospaceValue: true; accentColor: Theme.m3_secondary }
                            }
                        }

                        // صف أزرار الإجراءات
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            Rectangle {
                                visible: !modelData.connected
                                Layout.fillWidth: true; Layout.preferredWidth: 1
                                height: 42
                                radius: connBtn.containsPress ? 11 : 21
                                scale: connBtn.containsPress ? 0.95 : 1.0
                                color: connBtn.containsMouse ? Theme.m3_primary : Theme.m3_primaryContainer
                                border.color: Qt.alpha(Theme.m3_primary, 0.35); border.width: 1

                                Behavior on color  { ColorAnimation  { duration: 150 } }
                                Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                                Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                                RowLayout {
                                    anchors.centerIn: parent; spacing: 7
                                    MaterialSymbol { icon: "wifi"; size: 17; filled: true; color: connBtn.containsMouse ? Theme.m3_onPrimary : Theme.m3_onPrimaryContainer }
                                    Text { text: Translations.t("connect"); font.pixelSize: 13; font.weight: Font.Black; color: connBtn.containsMouse ? Theme.m3_onPrimary : Theme.m3_onPrimaryContainer }
                                }

                                MouseArea {
                                    id: connBtn; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        if (!modelData.security || modelData.security === "") {
                                            NetworkManager.connectToNetwork(modelData.name, "")
                                        } else if (netItem.isNetSaved) {
                                            NetworkManager.connectSaved(modelData.name, () => {
                                                root.passwordRequired(modelData.name, "", false)
                                            })
                                        } else {
                                            root.passwordRequired(modelData.name, "", false)
                                        }
                                        netCard.expanded = false
                                    }
                                }
                            }

                            Rectangle {
                                visible: modelData.connected
                                Layout.fillWidth: true; Layout.preferredWidth: 1
                                height: 42
                                radius: discBtn.containsPress ? 11 : 21
                                scale: discBtn.containsPress ? 0.95 : 1.0
                                color: discBtn.containsMouse ? Theme.m3_error : Qt.alpha(Theme.m3_error, 0.14)
                                border.color: Qt.alpha(Theme.m3_error, 0.35); border.width: 1

                                Behavior on color  { ColorAnimation  { duration: 150 } }
                                Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                                Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                                RowLayout {
                                    anchors.centerIn: parent; spacing: 7
                                    MaterialSymbol { icon: "wifi_off"; size: 17; color: discBtn.containsMouse ? Theme.m3_onError : Theme.m3_error }
                                    Text { text: Translations.t("disconnect"); font.pixelSize: 13; font.weight: Font.Black; color: discBtn.containsMouse ? Theme.m3_onError : Theme.m3_error }
                                }

                                MouseArea {
                                    id: discBtn; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: { modelData.disconnect(); netCard.expanded = false }
                                }
                            }

                            Rectangle {
                                visible: netItem.isNetSaved
                                Layout.fillWidth: true; Layout.preferredWidth: 1
                                height: 42
                                radius: forgetBtn.containsPress ? 11 : 21
                                scale: forgetBtn.containsPress ? 0.95 : 1.0
                                color: forgetBtn.containsMouse ? Qt.alpha(Theme.m3_onSurface, 0.12) : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.8)
                                border.color: Qt.alpha(Theme.m3_outlineVariant, 0.35); border.width: 1

                                Behavior on color  { ColorAnimation  { duration: 150 } }
                                Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                                Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                                RowLayout {
                                    anchors.centerIn: parent; spacing: 7
                                    MaterialSymbol { icon: "delete"; size: 17; color: Theme.m3_onSurfaceVariant }
                                    Text { text: Translations.t("forget"); font.pixelSize: 13; font.weight: Font.Bold; color: Theme.m3_onSurface }
                                }

                                MouseArea {
                                    id: forgetBtn; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        var uuid = root.getSavedUuid(modelData.name)
                                        if (uuid !== "") NetworkManager.forgetSaved(uuid)
                                        netCard.expanded = false
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // ══════════════════════════════════════
    // ── حوار الشبكة المخفية ──
    // ══════════════════════════════════════
    Item {
        id: hiddenNetworkDialog
        property bool   isOpen:     false
        property string _ssid:      ""
        property string _password:  ""
        property string _security:  "wpa"
        property bool   _showPass:  false
        property bool   _connecting: false
        property string _error:     ""

        function reset() {
            _ssid = ""; _password = ""; _security = "wpa"
            _showPass = false; _connecting = false; _error = ""
        }
        function doConnect() {
            if (_ssid.trim() === "") { _error = Translations.t("net_err_ssid"); return }
            _connecting = true; _error = ""
            if (_security === "none") {
                NetworkManager.connectToNetwork(_ssid.trim(), "")
            } else {
                if (_password.length < 8) { _connecting = false; _error = Translations.t("net_err_pass"); return }
                NetworkManager.connectToNetwork(_ssid.trim(), _password)
            }
            Qt.callLater(() => { isOpen = false; reset() })
        }

        anchors.fill: parent; z: 120
        visible: opacity > 0
        opacity: isOpen ? 1.0 : 0.0
        Behavior on opacity { NumberAnimation { duration: 220; easing.type: Easing.InOutQuad } }

        Rectangle {
            anchors.fill: parent; color: Qt.rgba(0, 0, 0, 0.58)
            MouseArea { anchors.fill: parent; onClicked: { hiddenNetworkDialog.isOpen = false; hiddenNetworkDialog.reset() } }
        }

        Rectangle {
            anchors.centerIn: parent; width: 400
            height: hiddenDialogCol.implicitHeight + 52
            radius: 28
            color: Theme.m3_surfaceContainerHigh
            border.color: Qt.alpha(Theme.m3_secondary, 0.35); border.width: 1
            scale: hiddenNetworkDialog.isOpen ? 1.0 : 0.88
            Behavior on scale { NumberAnimation { duration: 320; easing.type: Easing.OutBack; easing.overshoot: 1.1 } }

            ColumnLayout {
                id: hiddenDialogCol
                anchors.top: parent.top; anchors.left: parent.left
                anchors.right: parent.right; anchors.margins: 24
                spacing: 16

                // ── رأس الحوار ──
                RowLayout {
                    Layout.fillWidth: true; spacing: 14
                    Rectangle {
                        width: 50; height: 50; radius: 17
                        color: Theme.m3_secondaryContainer
                        MaterialSymbol { anchors.centerIn: parent; icon: "wifi_find"; size: 25; filled: true; color: Theme.m3_onSecondaryContainer }
                    }
                    ColumnLayout {
                        Layout.fillWidth: true; spacing: 2
                        Text { text: Translations.t("net_hidden_connect"); font.pixelSize: 16; font.weight: Font.Black; color: Theme.m3_onSurface }
                        Text { text: Translations.t("net_hidden_hint");    font.pixelSize: 11; color: Theme.m3_onSurfaceVariant; wrapMode: Text.WordWrap; Layout.fillWidth: true }
                    }
                    Rectangle {
                        width: 34; height: 34; radius: 17
                        color: hdCloseMouse.containsMouse ? Qt.alpha(Theme.m3_onSurface, 0.1) : "transparent"
                        MaterialSymbol { anchors.centerIn: parent; icon: "close"; size: 17; color: Theme.m3_onSurfaceVariant }
                        MouseArea { id: hdCloseMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { hiddenNetworkDialog.isOpen = false; hiddenNetworkDialog.reset() } }
                    }
                }

                // ── حقل SSID ──
                ColumnLayout {
                    Layout.fillWidth: true; spacing: 6
                    Text { text: Translations.t("net_ssid_label"); font.pixelSize: 11; font.weight: Font.Bold; color: Theme.m3_onSurfaceVariant }
                    Rectangle {
                        Layout.fillWidth: true; height: 48; radius: 16
                        color: Theme.m3_surfaceContainerHighest
                        border.color: ssidField.activeFocus ? Theme.m3_secondary : Qt.alpha(Theme.m3_outlineVariant, 0.45)
                        border.width: ssidField.activeFocus ? 1.5 : 1
                        RowLayout {
                            anchors.fill: parent; anchors.leftMargin: 14; anchors.rightMargin: 10; spacing: 8
                            MaterialSymbol { icon: "wifi"; size: 17; color: Theme.m3_secondary }
                            TextField {
                                id: ssidField
                                Layout.fillWidth: true; Layout.fillHeight: true
                                verticalAlignment: TextInput.AlignVCenter
                                font.pixelSize: 13; color: Theme.m3_onSurface
                                selectionColor: Qt.alpha(Theme.m3_secondary, 0.35)
                                background: Item {}
                                placeholderText: "MyHiddenNetwork"
                                placeholderTextColor: Qt.alpha(Theme.m3_onSurfaceVariant, 0.5)
                                text: hiddenNetworkDialog._ssid
                                onTextEdited: hiddenNetworkDialog._ssid = text
                                onAccepted: passField2.forceActiveFocus()
                            }
                            Rectangle {
                                visible: ssidField.text.length > 0; width: 26; height: 26; radius: 13
                                color: clrSsidM.containsMouse ? Qt.alpha(Theme.m3_onSurface, 0.1) : "transparent"
                                MaterialSymbol { anchors.centerIn: parent; icon: "close"; size: 14; color: Theme.m3_onSurfaceVariant }
                                MouseArea { id: clrSsidM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { ssidField.text = ""; hiddenNetworkDialog._ssid = "" } }
                            }
                        }
                    }
                }

                // ── نوع الأمان ──
                ColumnLayout {
                    Layout.fillWidth: true; spacing: 8
                    Text { text: Translations.t("net_security_type"); font.pixelSize: 11; font.weight: Font.Bold; color: Theme.m3_onSurfaceVariant }
                    RowLayout {
                        Layout.fillWidth: true; spacing: 8
                        Repeater {
                            model: [
                                { id: "wpa",  labelKey: "net_sec_wpa",  icon: "lock" },
                                { id: "wpa3", labelKey: "net_sec_wpa3", icon: "shield_lock" },
                                { id: "none", labelKey: "net_open",     icon: "lock_open" }
                            ]
                            delegate: Rectangle {
                                readonly property bool sel: hiddenNetworkDialog._security === modelData.id
                                Layout.fillWidth: true; Layout.preferredWidth: 1
                                height: 56
                                radius: secM.containsPress ? 11 : (sel ? 18 : 14)
                                scale: secM.containsPress ? 0.95 : 1.0
                                color: sel ? Theme.m3_secondaryContainer : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.65)
                                border.color: sel ? Theme.m3_secondary : Qt.alpha(Theme.m3_outlineVariant, 0.35)
                                border.width: sel ? 1.5 : 1

                                Behavior on color  { ColorAnimation  { duration: 150 } }
                                Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                                Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                                ColumnLayout {
                                    anchors.centerIn: parent; spacing: 4
                                    MaterialSymbol {
                                        Layout.alignment: Qt.AlignHCenter
                                        icon: modelData.icon; size: 18; filled: sel
                                        color: sel ? Theme.m3_onSecondaryContainer : Theme.m3_onSurfaceVariant
                                    }
                                    Text {
                                        Layout.alignment: Qt.AlignHCenter
                                        text: Translations.t(modelData.labelKey)
                                        font.pixelSize: 10; font.weight: sel ? Font.Black : Font.DemiBold
                                        color: sel ? Theme.m3_onSecondaryContainer : Theme.m3_onSurfaceVariant
                                    }
                                }
                                MouseArea { id: secM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: hiddenNetworkDialog._security = modelData.id }
                            }
                        }
                    }
                }

                // ── حقل كلمة المرور ──
                ColumnLayout {
                    Layout.fillWidth: true; spacing: 6
                    visible: hiddenNetworkDialog._security !== "none"
                    Text { text: Translations.t("password"); font.pixelSize: 11; font.weight: Font.Bold; color: Theme.m3_onSurfaceVariant }
                    Rectangle {
                        Layout.fillWidth: true; height: 48; radius: 16
                        color: Theme.m3_surfaceContainerHighest
                        border.color: passField2.activeFocus ? Theme.m3_secondary : Qt.alpha(Theme.m3_outlineVariant, 0.45)
                        border.width: passField2.activeFocus ? 1.5 : 1
                        RowLayout {
                            anchors.fill: parent; anchors.leftMargin: 14; anchors.rightMargin: 10; spacing: 8
                            MaterialSymbol { icon: "key"; size: 17; color: Theme.m3_secondary }
                            TextField {
                                id: passField2
                                Layout.fillWidth: true; Layout.fillHeight: true
                                verticalAlignment: TextInput.AlignVCenter
                                font.pixelSize: 13; color: Theme.m3_onSurface
                                echoMode: hiddenNetworkDialog._showPass ? TextInput.Normal : TextInput.Password
                                selectionColor: Qt.alpha(Theme.m3_secondary, 0.35)
                                background: Item {}
                                placeholderText: "••••••••"
                                placeholderTextColor: Qt.alpha(Theme.m3_onSurfaceVariant, 0.5)
                                text: hiddenNetworkDialog._password
                                onTextEdited: hiddenNetworkDialog._password = text
                                onAccepted: hiddenNetworkDialog.doConnect()
                            }
                            Rectangle {
                                width: 30; height: 30; radius: 10
                                color: showPassM2.containsMouse ? Qt.alpha(Theme.m3_onSurface, 0.1) : "transparent"
                                MaterialSymbol { anchors.centerIn: parent; icon: hiddenNetworkDialog._showPass ? "visibility_off" : "visibility"; size: 16; color: Theme.m3_onSurfaceVariant }
                                MouseArea { id: showPassM2; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: hiddenNetworkDialog._showPass = !hiddenNetworkDialog._showPass }
                            }
                        }
                    }
                    RowLayout {
                        spacing: 5
                        MaterialSymbol { icon: "info"; size: 13; color: Theme.m3_onSurfaceVariant }
                        Text { text: Translations.t("net_pass_hint"); font.pixelSize: 10; color: Theme.m3_onSurfaceVariant }
                    }
                }

                // ── رسالة الخطأ ──
                Rectangle {
                    Layout.fillWidth: true
                    visible: hiddenNetworkDialog._error !== ""
                    implicitHeight: errRow.implicitHeight + 16
                    radius: 14
                    color: Qt.alpha(Theme.m3_errorContainer, 0.65)
                    border.color: Qt.alpha(Theme.m3_error, 0.35); border.width: 1
                    RowLayout {
                        id: errRow
                        anchors.fill: parent; anchors.margins: 8; spacing: 8
                        MaterialSymbol { icon: "error"; size: 16; filled: true; color: Theme.m3_error }
                        Text { Layout.fillWidth: true; text: hiddenNetworkDialog._error; font.pixelSize: 11; font.weight: Font.Bold; color: Theme.m3_onErrorContainer; wrapMode: Text.WordWrap }
                    }
                }

                // ── أزرار التأكيد ──
                RowLayout {
                    Layout.fillWidth: true; spacing: 10

                    Rectangle {
                        Layout.fillWidth: true; Layout.preferredWidth: 1
                        height: 44; radius: 22
                        color: hdCancelM.containsMouse ? Qt.alpha(Theme.m3_onSurface, 0.1) : Qt.alpha(Theme.m3_onSurface, 0.06)
                        scale: hdCancelM.containsPress ? 0.95 : 1.0
                        Behavior on color { ColorAnimation { duration: 150 } }
                        Behavior on scale { NumberAnimation { duration: 180 } }
                        Text { anchors.centerIn: parent; text: Translations.t("cancel"); font.pixelSize: 13; font.weight: Font.Bold; color: Theme.m3_onSurface }
                        MouseArea { id: hdCancelM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { hiddenNetworkDialog.isOpen = false; hiddenNetworkDialog.reset() } }
                    }

                    Rectangle {
                        Layout.fillWidth: true; Layout.preferredWidth: 1
                        height: 44; radius: 22
                        enabled: hiddenNetworkDialog._ssid.trim().length > 0 && !hiddenNetworkDialog._connecting
                        opacity: enabled ? 1.0 : 0.45
                        color: hdConnM.containsMouse ? Theme.m3_secondary : Theme.m3_secondaryContainer
                        scale: hdConnM.containsPress ? 0.95 : 1.0
                        Behavior on color { ColorAnimation { duration: 150 } }
                        Behavior on scale { NumberAnimation { duration: 180 } }
                        RowLayout {
                            anchors.centerIn: parent; spacing: 7
                            MaterialSymbol {
                                icon: hiddenNetworkDialog._connecting ? "progress_activity" : "wifi"
                                size: 17; filled: true
                                color: hdConnM.containsMouse ? Theme.m3_onSecondary : Theme.m3_onSecondaryContainer
                                RotationAnimator on rotation { running: hiddenNetworkDialog._connecting; from: 0; to: 360; duration: 900; loops: Animation.Infinite }
                            }
                            Text {
                                text: hiddenNetworkDialog._connecting ? Translations.t("connecting") : Translations.t("connect")
                                font.pixelSize: 13; font.weight: Font.Black
                                color: hdConnM.containsMouse ? Theme.m3_onSecondary : Theme.m3_onSecondaryContainer
                            }
                        }
                        MouseArea { id: hdConnM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: hiddenNetworkDialog.doConnect() }
                    }
                }
            }
        }
    }
}