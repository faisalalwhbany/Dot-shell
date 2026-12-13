// NetVpnCard.qml
pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import qs.themes 1.0
import qs.components.Settings
import qs.services
import qs.modules

ContentCard {
    id: root
    cardTitle: "VPN"
    cardSubtitle: root.vpnConnected
                  ? (root.vpnName + (root.vpnIp !== "" ? " • " + root.vpnIp : ""))
                  : Translations.t("vpn_title")
    cardIcon: root.vpnConnected ? "vpn_lock" : "shield"
    cardBadge: root.vpnConnected
               ? (VpnManager.activeProto !== "" ? VpnManager.activeProto.toUpperCase() : "ON")
               : (VpnManager.vpnList.count > 0 ? String(VpnManager.vpnList.count) : "")
    elevated: root.vpnConnected
    accentColor: root.vpnConnected ? Theme.m3_primary : Theme.m3_tertiary
    collapsible: true
    contentSpacing: 10

    readonly property bool   vpnConnected:  VpnManager.connected
    readonly property bool   vpnConnecting: VpnManager.connecting
    readonly property string vpnName:       VpnManager.activeName
    readonly property string vpnIp:         VpnManager.activeIp
    readonly property string vpnType:       VpnManager.vpnType
    readonly property bool   vpnLoaded:     VpnManager.loaded

    property string copiedDetailKey: ""
    Timer {
        id: vpnCopyTimer
        interval: 1500
        onTriggered: root.copiedDetailKey = ""
    }

    // ══════════════════════════════════════
    // ── بطاقة الحالة الرئيسية (Hero VPN Banner) ──
    // ══════════════════════════════════════
    Rectangle {
        Layout.fillWidth: true
        Layout.leftMargin: 4; Layout.rightMargin: 4
        height: 98
        radius: 22
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop {
                position: 0.0
                color: root.vpnConnected
                       ? Qt.alpha(Theme.m3_primaryContainer, 0.65)
                       : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.5)
            }
            GradientStop {
                position: 1.0
                color: root.vpnConnected
                       ? Qt.alpha(Theme.m3_tertiaryContainer, 0.35)
                       : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.4)
            }
        }
        border.color: root.vpnConnected
            ? Qt.alpha(Theme.m3_primary, 0.42)
            : Qt.alpha(Theme.m3_outlineVariant, 0.3)
        border.width: root.vpnConnected ? 1.5 : 1

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 16; anchors.rightMargin: 16
            spacing: 14

            // حاوية Squircle للأيقونة
            Item {
                width: 56; height: 56

                Rectangle {
                    anchors.fill: parent
                    radius: 20
                    visible: root.vpnConnected
                    color: "transparent"
                    border.color: Qt.alpha(Theme.m3_primary, 0.35)
                    border.width: 2

                    SequentialAnimation on scale {
                        running: root.vpnConnected
                        loops: Animation.Infinite
                        NumberAnimation { from: 0.96; to: 1.07; duration: 1200; easing.type: Easing.InOutSine }
                        NumberAnimation { from: 1.07; to: 0.96; duration: 1200; easing.type: Easing.InOutSine }
                    }
                }

                Rectangle {
                    anchors.fill: parent
                    anchors.margins: 2
                    radius: 18
                    color: root.vpnConnected ? Theme.m3_primary : Qt.alpha(Theme.m3_onSurface, 0.08)
                    Behavior on color { ColorAnimation { duration: 250 } }

                    MaterialSymbol {
                        anchors.centerIn: parent
                        icon: root.vpnConnected ? "vpn_lock" : "shield"
                        size: 26
                        filled: root.vpnConnected
                        color: root.vpnConnected ? Theme.m3_onPrimary : Theme.m3_onSurfaceVariant
                    }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 5

                RowLayout {
                    spacing: 8
                    Text {
                        text: root.vpnConnected ? root.vpnName : Translations.t("vpn_title")
                        font.pixelSize: 16
                        font.weight: Font.Black
                        color: root.vpnConnected ? Theme.m3_onPrimaryContainer : Theme.m3_onSurface
                        elide: Text.ElideRight
                    }

                    Rectangle {
                        height: 22; implicitWidth: badgeRow.implicitWidth + 14; radius: 11
                        color: root.vpnConnecting ? Theme.m3_tertiaryContainer
                            : root.vpnConnected   ? Qt.alpha(Theme.m3_primary, 0.16)
                            :                       Qt.alpha(Theme.m3_onSurface, 0.08)

                        RowLayout {
                            id: badgeRow; anchors.centerIn: parent; spacing: 5
                            Rectangle {
                                width: 7; height: 7; radius: 3.5
                                visible: root.vpnConnected || root.vpnConnecting
                                color: root.vpnConnecting ? Theme.m3_tertiary : "#4CAF50"
                                SequentialAnimation on opacity {
                                    running: root.vpnConnecting; loops: Animation.Infinite
                                    NumberAnimation { to: 0.3; duration: 500 }
                                    NumberAnimation { to: 1.0; duration: 500 }
                                }
                            }
                            Text {
                                text: root.vpnConnecting ? Translations.t("vpn_connecting")
                                    : root.vpnConnected  ? Translations.t("connected")
                                    :                      Translations.t("disconnected")
                                font.pixelSize: 10; font.weight: Font.Black
                                color: root.vpnConnecting ? Theme.m3_onTertiaryContainer
                                    : root.vpnConnected   ? Theme.m3_primary
                                    :                       Theme.m3_onSurfaceVariant
                            }
                        }
                    }

                    Rectangle {
                        visible: root.vpnConnected && VpnManager.activeProto !== ""
                        height: 22; implicitWidth: protoLbl.implicitWidth + 12; radius: 11
                        color: Theme.m3_tertiaryContainer
                        Text {
                            id: protoLbl; anchors.centerIn: parent
                            text: VpnManager.activeProto.toUpperCase()
                            font.pixelSize: 9; font.weight: Font.Black
                            color: Theme.m3_onTertiaryContainer
                        }
                    }
                }

                RowLayout {
                    spacing: 8
                    visible: root.vpnConnected

                    Text {
                        visible: root.vpnIp !== ""
                        text: root.vpnIp
                        font.pixelSize: 12; font.weight: Font.Bold; font.family: "monospace"
                        color: Theme.m3_primary
                    }

                    Rectangle {
                        width: 1; height: 11
                        color: Qt.alpha(Theme.m3_outline, 0.35)
                        visible: root.vpnIp !== "" && VpnManager.connSeconds > 0
                    }

                    RowLayout {
                        visible: VpnManager.connSeconds > 0
                        spacing: 4
                        MaterialSymbol { icon: "schedule"; size: 13; color: Theme.m3_onSurfaceVariant }
                        Text {
                            text: VpnManager.formatDuration(VpnManager.connSeconds)
                            font.pixelSize: 11; font.weight: Font.DemiBold
                            color: Theme.m3_onSurfaceVariant
                        }
                    }
                }

                Text {
                    visible: !root.vpnConnected && !root.vpnConnecting
                    text: root.vpnLoaded && VpnManager.vpnList.count === 0
                        ? Translations.t("vpn_no_configs")
                        : Translations.t("vpn_select_below")
                    font.pixelSize: 12
                    color: Theme.m3_onSurfaceVariant
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }
            }

            // زر قطع الاتصال أو استيراد ملف
            Rectangle {
                visible: root.vpnConnected
                height: 40; implicitWidth: discRow.implicitWidth + 24
                radius: discMouse.containsPress ? 11 : 20
                scale: discMouse.containsPress ? 0.94 : 1.0
                color: discMouse.containsMouse ? Theme.m3_error : Qt.alpha(Theme.m3_error, 0.15)
                border.color: Qt.alpha(Theme.m3_error, 0.38); border.width: 1

                Behavior on color  { ColorAnimation  { duration: 150 } }
                Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                RowLayout {
                    id: discRow; anchors.centerIn: parent; spacing: 6
                    MaterialSymbol { icon: "link_off"; size: 16; color: discMouse.containsMouse ? Theme.m3_onError : Theme.m3_error }
                    Text {
                        id: discLbl
                        text: Translations.t("disconnect")
                        font.pixelSize: 12; font.weight: Font.Black
                        color: discMouse.containsMouse ? Theme.m3_onError : Theme.m3_error
                    }
                }
                MouseArea {
                    id: discMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: VpnManager.disconnect(root.vpnName)
                }
            }

            Rectangle {
                visible: !root.vpnConnected
                height: 40; implicitWidth: importRow.implicitWidth + 24
                radius: importBtnMouse.containsPress ? 11 : 20
                scale: importBtnMouse.containsPress ? 0.94 : 1.0
                color: importBtnMouse.containsMouse ? Theme.m3_tertiary : Theme.m3_tertiaryContainer
                border.color: Qt.alpha(Theme.m3_tertiary, 0.4); border.width: 1

                Behavior on color  { ColorAnimation  { duration: 150 } }
                Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                RowLayout {
                    id: importRow; anchors.centerIn: parent; spacing: 6
                    MaterialSymbol { icon: "upload_file"; size: 16; filled: true; color: importBtnMouse.containsMouse ? Theme.m3_onTertiary : Theme.m3_onTertiaryContainer }
                    Text {
                        text: Translations.t("vpn_import")
                        font.pixelSize: 12; font.weight: Font.Black
                        color: importBtnMouse.containsMouse ? Theme.m3_onTertiary : Theme.m3_onTertiaryContainer
                    }
                }
                MouseArea {
                    id: importBtnMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: importDialog.isOpen = true
                }
            }
        }
    }

    // ══════════════════════════════════════
    // ── إحصائيات الاتصال ──
    // ══════════════════════════════════════
    Rectangle {
        Layout.fillWidth: true
        Layout.leftMargin: 4; Layout.rightMargin: 4
        visible: root.vpnConnected
        radius: 20
        color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.45)
        border.color: Qt.alpha(Theme.m3_outlineVariant, 0.28); border.width: 1
        implicitHeight: statsCol.implicitHeight + 28

        ColumnLayout {
            id: statsCol
            anchors.left: parent.left; anchors.right: parent.right
            anchors.top: parent.top; anchors.margins: 14
            spacing: 12

            RowLayout {
                Layout.fillWidth: true; spacing: 8
                MaterialSymbol { icon: "analytics"; size: 16; filled: true; color: Theme.m3_primary }
                Text { Layout.fillWidth: true; text: Translations.t("vpn_stats"); font.pixelSize: 13; font.weight: Font.Black; color: Theme.m3_onSurface }
                Rectangle {
                    visible: VpnManager.activePing >= 0
                    height: 24; implicitWidth: pingRow.implicitWidth + 14; radius: 12
                    color: VpnManager.activePing < 50  ? Qt.alpha("#4CAF50", 0.16)
                         : VpnManager.activePing < 150 ? Qt.alpha("#FF9800", 0.16)
                         :                               Qt.alpha(Theme.m3_error, 0.16)
                    RowLayout {
                        id: pingRow; anchors.centerIn: parent; spacing: 5
                        Rectangle { width: 7; height: 7; radius: 3.5; color: VpnManager.pingColor() }
                        Text { text: VpnManager.activePing + " ms"; font.pixelSize: 11; font.weight: Font.Black; color: VpnManager.pingColor() }
                    }
                }
            }

            GridLayout {
                Layout.fillWidth: true
                columns: 4; columnSpacing: 8; rowSpacing: 8
                Repeater {
                    model: [
                        { icon: "download",      labelKey: "vpn_download", value: VpnManager.formatSpeed(VpnManager.speedRx), clr: Theme.m3_primary },
                        { icon: "upload",        labelKey: "vpn_upload",   value: VpnManager.formatSpeed(VpnManager.speedTx), clr: Theme.m3_tertiary },
                        { icon: "move_to_inbox", labelKey: "vpn_total_dl", value: VpnManager.formatBytes(VpnManager.totalRx), clr: Theme.m3_secondary },
                        { icon: "outbox",        labelKey: "vpn_total_ul", value: VpnManager.formatBytes(VpnManager.totalTx), clr: Theme.m3_error }
                    ]
                    delegate: Rectangle {
                        required property var modelData
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        height: 74; radius: 16
                        color: Qt.alpha(modelData.clr, 0.10)
                        border.color: Qt.alpha(modelData.clr, 0.22); border.width: 1

                        ColumnLayout {
                            anchors.centerIn: parent; spacing: 4
                            MaterialSymbol { Layout.alignment: Qt.AlignHCenter; icon: modelData.icon; size: 19; filled: true; color: modelData.clr }
                            Text { Layout.alignment: Qt.AlignHCenter; text: modelData.value; font.pixelSize: 11; font.weight: Font.Black; color: Theme.m3_onSurface }
                            Text { Layout.alignment: Qt.AlignHCenter; text: Translations.t(modelData.labelKey); font.pixelSize: 9; color: Theme.m3_onSurfaceVariant }
                        }
                    }
                }
            }
        }
    }

    // ══════════════════════════════════════
    // ── تفاصيل الاتصال ──
    // ══════════════════════════════════════
    ExpandableCard {
        Layout.fillWidth: true; Layout.leftMargin: 4; Layout.rightMargin: 4
        visible: root.vpnConnected
        expanded: false
        headerIcon: "info"
        headerTitle: Translations.t("vpn_conn_details")
        headerSubtitle: VpnManager.activeIface !== "" ? Translations.t("vpn_iface") + ": " + VpnManager.activeIface : Translations.t("loading")
        accentColor: Theme.m3_primary

        ColumnLayout {
            Layout.fillWidth: true; spacing: 4
            Repeater {
                model: [
                    { icon: "public",   labelKey: "vpn_addr",     value: VpnManager.activeIp,      copy: true  },
                    { icon: "router",   labelKey: "vpn_gateway",  value: VpnManager.activeGateway, copy: true  },
                    { icon: "dns",      labelKey: "vpn_dns",      value: VpnManager.activeDns,     copy: true  },
                    { icon: "lan",      labelKey: "vpn_iface",    value: VpnManager.activeIface,   copy: false },
                    { icon: "shield",   labelKey: "vpn_proto",    value: VpnManager.activeProto,   copy: false },
                    { icon: "schedule", labelKey: "vpn_duration", value: VpnManager.formatDuration(VpnManager.connSeconds), copy: false }
                ]
                delegate: Rectangle {
                    required property var modelData
                    Layout.fillWidth: true; height: 44; radius: 14
                    visible: modelData.value !== ""
                    color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.4)

                    RowLayout {
                        anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 8; spacing: 10

                        Rectangle {
                            width: 28; height: 28; radius: 9
                            color: Qt.alpha(Theme.m3_primary, 0.14)
                            MaterialSymbol { anchors.centerIn: parent; icon: modelData.icon; size: 15; filled: true; color: Theme.m3_primary }
                        }

                        Text {
                            text: Translations.t(modelData.labelKey)
                            font.pixelSize: 12; color: Theme.m3_onSurfaceVariant
                            Layout.preferredWidth: 88
                        }

                        Text {
                            text: modelData.value || "—"
                            font.pixelSize: 12; font.weight: Font.Bold; font.family: "monospace"
                            color: Theme.m3_onSurface; Layout.fillWidth: true; elide: Text.ElideRight
                        }

                        Rectangle {
                            visible: modelData.copy && modelData.value !== ""
                            width: 30; height: 30; radius: 10
                            color: root.copiedDetailKey === modelData.labelKey
                                ? Theme.m3_primary
                                : (cpBtn.containsMouse ? Qt.alpha(Theme.m3_onSurface, 0.1) : "transparent")
                            Behavior on color { ColorAnimation { duration: 150 } }

                            MaterialSymbol {
                                anchors.centerIn: parent
                                icon: root.copiedDetailKey === modelData.labelKey ? "check" : "content_copy"
                                size: 15
                                color: root.copiedDetailKey === modelData.labelKey ? Theme.m3_onPrimary : Theme.m3_onSurfaceVariant
                            }

                            MouseArea {
                                id: cpBtn; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    Quickshell.execDetached(["wl-copy", modelData.value])
                                    root.copiedDetailKey = modelData.labelKey
                                    vpnCopyTimer.restart()
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // ══════════════════════════════════════
    // ── أدوات الحماية ──
    // ══════════════════════════════════════
    ExpandableCard {
        Layout.fillWidth: true; Layout.leftMargin: 4; Layout.rightMargin: 4
        expanded: false
        headerIcon: "verified_user"
        headerTitle: Translations.t("vpn_security_tools")
        headerSubtitle: "Kill Switch • DNS • " + Translations.t("vpn_auto_reconnect")
        accentColor: Theme.m3_tertiary

        ColumnLayout {
            Layout.fillWidth: true; spacing: 6

            SwitchOption {
                title: "Kill Switch"
                description: VpnManager.killSwitchOn
                    ? Translations.t("vpn_ks_on")
                    : Translations.t("vpn_ks_off")
                icon: "󰕨"
                checked: VpnManager.killSwitchOn
                onToggled: (val) => { VpnManager.killSwitchOn = val; VpnManager.applyKillSwitch(val) }
            }

            SwitchOption {
                title: Translations.t("vpn_dns_protect")
                description: VpnManager.dnsLeakProtect
                    ? Translations.t("vpn_dns_protect_on")
                    : Translations.t("vpn_dns_protect_off")
                icon: "󰇖"
                checked: VpnManager.dnsLeakProtect
                enabled: root.vpnConnected
                onToggled: (val) => { VpnManager.dnsLeakProtect = val; VpnManager.applyDnsLeak(val) }
            }

            SwitchOption {
                title: Translations.t("vpn_auto_reconnect")
                description: VpnManager.autoReconnect
                    ? Translations.t("vpn_auto_reconnect_on")
                    : Translations.t("vpn_auto_reconnect_off")
                icon: "󰑐"
                checked: VpnManager.autoReconnect
                onToggled: (val) => VpnManager.autoReconnect = val
            }

            Rectangle {
                Layout.fillWidth: true
                visible: VpnManager.killSwitchOn
                implicitHeight: ksWarnRow.implicitHeight + 16; radius: 14
                color: Qt.alpha(Theme.m3_errorContainer, 0.45)
                border.color: Qt.alpha(Theme.m3_error, 0.3); border.width: 1
                RowLayout {
                    id: ksWarnRow
                    anchors.fill: parent; anchors.margins: 10; spacing: 8
                    MaterialSymbol { icon: "warning"; size: 16; filled: true; color: Theme.m3_error }
                    Text { Layout.fillWidth: true; text: Translations.t("vpn_ks_warning"); font.pixelSize: 11; color: Theme.m3_onErrorContainer; wrapMode: Text.WordWrap }
                }
            }
        }
    }

    // ══════════════════════════════════════
    // ── قائمة الاتصالات ──
    // ══════════════════════════════════════
    ColumnLayout {
        Layout.fillWidth: true; Layout.leftMargin: 4; Layout.rightMargin: 4
        spacing: 8
        visible: VpnManager.vpnList.count > 0
        opacity: root.vpnLoaded ? 1.0 : 0.0
        Behavior on opacity { NumberAnimation { duration: 200 } }

        RowLayout {
            Layout.fillWidth: true; Layout.leftMargin: 4; spacing: 6

            Text {
                Layout.fillWidth: true
                text: Translations.t("vpn_available_conns")
                font.pixelSize: 12; font.weight: Font.Black
                color: Theme.m3_onSurfaceVariant
            }

            Rectangle {
                height: 30; implicitWidth: addVpnRow.implicitWidth + 18; radius: 15
                color: addVpnBtnM.containsMouse ? Theme.m3_primary : Theme.m3_primaryContainer
                border.color: Qt.alpha(Theme.m3_primary, 0.35); border.width: 1
                scale: addVpnBtnM.containsPress ? 0.94 : 1.0
                Behavior on color { ColorAnimation { duration: 150 } }
                Behavior on scale { NumberAnimation { duration: 160 } }

                RowLayout {
                    id: addVpnRow; anchors.centerIn: parent; spacing: 5
                    MaterialSymbol { icon: "add"; size: 15; iconWeight: 700; color: addVpnBtnM.containsMouse ? Theme.m3_onPrimary : Theme.m3_onPrimaryContainer }
                    Text { text: Translations.t("add"); font.pixelSize: 11; font.weight: Font.Black; color: addVpnBtnM.containsMouse ? Theme.m3_onPrimary : Theme.m3_onPrimaryContainer }
                }
                MouseArea { id: addVpnBtnM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: addVpnDialog.isOpen = true }
            }

            Rectangle {
                height: 30; implicitWidth: nmEdRow.implicitWidth + 18; radius: 15
                color: nmEditorMouse.containsMouse ? Theme.m3_secondaryContainer : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.7)
                border.color: Qt.alpha(Theme.m3_outlineVariant, 0.35); border.width: 1
                RowLayout {
                    id: nmEdRow; anchors.centerIn: parent; spacing: 5
                    MaterialSymbol { icon: "tune"; size: 14; color: Theme.m3_secondary }
                    Text { text: Translations.t("vpn_editor"); font.pixelSize: 11; font.weight: Font.Bold; color: Theme.m3_onSurface }
                }
                MouseArea { id: nmEditorMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: VpnManager.openEditor() }
            }

            Rectangle {
                width: 30; height: 30; radius: 15
                color: reloadMouse.containsMouse ? Qt.alpha(Theme.m3_onSurface, 0.1) : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.7)
                border.color: Qt.alpha(Theme.m3_outlineVariant, 0.35); border.width: 1
                MaterialSymbol {
                    anchors.centerIn: parent; icon: "refresh"; size: 15; color: Theme.m3_onSurfaceVariant
                    RotationAnimator on rotation { running: !root.vpnLoaded; from: 0; to: 360; duration: 900; loops: Animation.Infinite; easing.type: Easing.Linear }
                }
                MouseArea { id: reloadMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: VpnManager.refresh() }
            }
        }

        Repeater {
            model: VpnManager.vpnList
            delegate: Rectangle {
                id: vpnItem
                required property int    index
                required property string name
                required property bool   active
                required property string vpnType

                Layout.fillWidth: true
                readonly property bool isActive: vpnItem.active
                height: 66; radius: 20
                color: isActive
                    ? Qt.alpha(Theme.m3_primaryContainer, 0.52)
                    : (itemHover.containsMouse
                        ? Qt.alpha(Theme.m3_surfaceContainerHighest, 0.85)
                        : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.5))
                border.color: isActive ? Theme.m3_primary : Qt.alpha(Theme.m3_outlineVariant, 0.28)
                border.width: isActive ? 1.5 : 1

                Behavior on color { ColorAnimation { duration: 180 } }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 14; anchors.rightMargin: 12
                    spacing: 12

                    Rectangle {
                        width: 42; height: 42; radius: 14
                        color: vpnItem.isActive ? Theme.m3_primary : Qt.alpha(Theme.m3_onSurface, 0.08)
                        MaterialSymbol {
                            anchors.centerIn: parent
                            icon: vpnItem.isActive ? "vpn_lock" : "shield"
                            size: 20; filled: vpnItem.isActive
                            color: vpnItem.isActive ? Theme.m3_onPrimary : Theme.m3_onSurfaceVariant
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true; spacing: 3
                        RowLayout {
                            spacing: 6
                            Text {
                                text: vpnItem.name
                                font.pixelSize: 13; font.weight: vpnItem.isActive ? Font.Black : Font.Bold
                                color: Theme.m3_onSurface; elide: Text.ElideRight; Layout.maximumWidth: 160
                            }
                            Rectangle {
                                visible: vpnItem.vpnType !== ""
                                height: 18; implicitWidth: vtLbl.implicitWidth + 10; radius: 9
                                color: Theme.m3_tertiaryContainer
                                Text { id: vtLbl; anchors.centerIn: parent; text: vpnItem.vpnType.toUpperCase(); font.pixelSize: 8; font.weight: Font.Black; color: Theme.m3_onTertiaryContainer }
                            }
                        }
                        Text {
                            text: vpnItem.isActive
                                ? (VpnManager.activeIp !== "" ? VpnManager.activeIp : Translations.t("connected"))
                                : Translations.t("vpn_click_to_connect")
                            font.pixelSize: 11
                            font.family: (vpnItem.isActive && VpnManager.activeIp !== "") ? "monospace" : Appearance.fontchang
                            color: vpnItem.isActive ? Theme.m3_primary : Theme.m3_onSurfaceVariant
                        }
                    }

                    Rectangle {
                        height: 36; Layout.preferredWidth: 102
                        radius: actMouse.containsPress ? 11 : 18
                        scale: actMouse.containsPress ? 0.94 : 1.0
                        color: vpnItem.isActive
                            ? (actMouse.containsMouse ? Theme.m3_error : Qt.alpha(Theme.m3_error, 0.14))
                            : (actMouse.containsMouse ? Theme.m3_primary : Theme.m3_primaryContainer)
                        border.color: vpnItem.isActive ? Qt.alpha(Theme.m3_error, 0.35) : Qt.alpha(Theme.m3_primary, 0.35)
                        border.width: 1

                        Behavior on color  { ColorAnimation  { duration: 150 } }
                        Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                        Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                        Text {
                            anchors.centerIn: parent
                            text: vpnItem.isActive ? Translations.t("disconnect") : Translations.t("bt_connect")
                            font.pixelSize: 12; font.weight: Font.Black
                            color: vpnItem.isActive
                                ? (actMouse.containsMouse ? Theme.m3_onError : Theme.m3_error)
                                : (actMouse.containsMouse ? Theme.m3_onPrimary : Theme.m3_onPrimaryContainer)
                        }

                        MouseArea {
                            id: actMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: vpnItem.isActive
                                ? VpnManager.disconnect(vpnItem.name)
                                : VpnManager.connect(vpnItem.name)
                        }
                    }
                }
                MouseArea { id: itemHover; anchors.fill: parent; z: -1; hoverEnabled: true }
            }
        }
    }

    // ── قائمة فارغة ──
    Rectangle {
        Layout.fillWidth: true; Layout.leftMargin: 4; Layout.rightMargin: 4
        height: 112; radius: 20
        visible: root.vpnLoaded && VpnManager.vpnList.count === 0 && !root.vpnConnected
        color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.32)
        border.color: Qt.alpha(Theme.m3_outlineVariant, 0.25); border.width: 1

        ColumnLayout {
            anchors.centerIn: parent; spacing: 8
            MaterialSymbol { Layout.alignment: Qt.AlignHCenter; icon: "shield"; size: 26; color: Qt.alpha(Theme.m3_onSurfaceVariant, 0.45) }
            Text { Layout.alignment: Qt.AlignHCenter; text: Translations.t("vpn_empty"); font.pixelSize: 12; color: Theme.m3_onSurfaceVariant }
            Rectangle {
                Layout.alignment: Qt.AlignHCenter
                height: 36; implicitWidth: emptyAddRow.implicitWidth + 24; radius: 18
                color: emptyAddM.containsMouse ? Theme.m3_primary : Theme.m3_primaryContainer
                RowLayout {
                    id: emptyAddRow; anchors.centerIn: parent; spacing: 6
                    MaterialSymbol { icon: "add"; size: 16; color: emptyAddM.containsMouse ? Theme.m3_onPrimary : Theme.m3_onPrimaryContainer }
                    Text { text: Translations.t("vpn_add_conn"); font.pixelSize: 12; font.weight: Font.Black; color: emptyAddM.containsMouse ? Theme.m3_onPrimary : Theme.m3_onPrimaryContainer }
                }
                MouseArea { id: emptyAddM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: addVpnDialog.isOpen = true }
            }
        }
    }

    // ── مؤشر التحميل ──
    Rectangle {
        Layout.fillWidth: true; Layout.leftMargin: 4; Layout.rightMargin: 4
        height: showLoader ? 40 : 0; opacity: showLoader ? 1.0 : 0.0
        radius: 14; clip: true
        readonly property bool showLoader: !root.vpnLoaded || root.vpnConnecting
        color: Qt.alpha(Theme.m3_tertiaryContainer, 0.6)
        border.color: Qt.alpha(Theme.m3_tertiary, 0.25); border.width: 1
        Behavior on height  { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }
        Behavior on opacity { NumberAnimation { duration: 220 } }

        RowLayout {
            anchors.fill: parent; anchors.leftMargin: 14; anchors.rightMargin: 14; spacing: 10
            MaterialSymbol {
                icon: "progress_activity"; size: 18; color: Theme.m3_tertiary
                RotationAnimator on rotation { running: parent.parent.showLoader; from: 0; to: 360; duration: 900; loops: Animation.Infinite }
            }
            Text {
                Layout.fillWidth: true
                text: root.vpnConnecting ? Translations.t("vpn_changing_state") : Translations.t("vpn_loading")
                font.pixelSize: 12; font.weight: Font.Bold; color: Theme.m3_onTertiaryContainer
            }
        }
    }

    // ── نتيجة الاستيراد: نجاح ──
    Rectangle {
        Layout.fillWidth: true; Layout.leftMargin: 4; Layout.rightMargin: 4
        height: VpnManager.importSuccess ? 40 : 0; opacity: VpnManager.importSuccess ? 1.0 : 0.0
        radius: 14; clip: true
        color: Qt.alpha(Theme.m3_primaryContainer, 0.65)
        border.color: Qt.alpha(Theme.m3_primary, 0.3); border.width: 1
        Behavior on height  { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }
        Behavior on opacity { NumberAnimation { duration: 220 } }
        RowLayout {
            anchors.fill: parent; anchors.leftMargin: 14; anchors.rightMargin: 14; spacing: 10
            MaterialSymbol { icon: "check_circle"; size: 18; filled: true; color: Theme.m3_primary }
            Text { Layout.fillWidth: true; text: Translations.t("vpn_import_success"); font.pixelSize: 12; font.weight: Font.Bold; color: Theme.m3_onPrimaryContainer }
        }
    }

    // ── نتيجة الاستيراد: خطأ ──
    Rectangle {
        Layout.fillWidth: true; Layout.leftMargin: 4; Layout.rightMargin: 4
        height: VpnManager.importError !== "" ? errorCol.implicitHeight + 24 : 0
        opacity: VpnManager.importError !== "" ? 1.0 : 0.0
        radius: 14; clip: true
        color: Qt.alpha(Theme.m3_errorContainer, 0.65)
        border.color: Qt.alpha(Theme.m3_error, 0.35); border.width: 1
        Behavior on height  { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }
        Behavior on opacity { NumberAnimation { duration: 220 } }
        ColumnLayout {
            id: errorCol
            anchors.left: parent.left; anchors.right: parent.right
            anchors.top: parent.top; anchors.margins: 12; spacing: 6
            RowLayout {
                spacing: 8
                MaterialSymbol { icon: "error"; size: 17; filled: true; color: Theme.m3_error }
                Text { Layout.fillWidth: true; text: Translations.t("vpn_import_fail"); font.pixelSize: 12; font.weight: Font.Black; color: Theme.m3_onErrorContainer }
                Rectangle {
                    width: 26; height: 26; radius: 13
                    color: errCloseMouse.containsMouse ? Qt.alpha(Theme.m3_error, 0.15) : "transparent"
                    MaterialSymbol { anchors.centerIn: parent; icon: "close"; size: 14; color: Theme.m3_error }
                    MouseArea { id: errCloseMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: VpnManager.importError = "" }
                }
            }
            Text { Layout.fillWidth: true; text: VpnManager.importError; font.pixelSize: 10; font.family: "monospace"; color: Theme.m3_onErrorContainer; wrapMode: Text.WrapAnywhere }
        }
    }

    // ══════════════════════════════════════
    // ── حوار استيراد ملف VPN ──
    // ══════════════════════════════════════
    Item {
        id: importDialog
        property bool isOpen: false
        anchors.fill: parent; z: 100
        visible: opacity > 0
        opacity: isOpen ? 1.0 : 0.0
        Behavior on opacity { NumberAnimation { duration: 220; easing.type: Easing.InOutQuad } }

        Rectangle { anchors.fill: parent; color: Qt.rgba(0, 0, 0, 0.55); MouseArea { anchors.fill: parent; onClicked: { importDialog.isOpen = false; pathField.text = "" } } }

        Rectangle {
            anchors.centerIn: parent; width: 400
            height: importDialogCol.implicitHeight + 48
            radius: 28
            color: Theme.m3_surfaceContainerHigh
            border.color: Qt.alpha(Theme.m3_tertiary, 0.35); border.width: 1
            scale: importDialog.isOpen ? 1.0 : 0.88
            Behavior on scale { NumberAnimation { duration: 320; easing.type: Easing.OutBack; easing.overshoot: 1.1 } }

            ColumnLayout {
                id: importDialogCol
                anchors.top: parent.top; anchors.left: parent.left
                anchors.right: parent.right; anchors.margins: 24
                spacing: 16

                Rectangle {
                    Layout.alignment: Qt.AlignHCenter
                    width: 54; height: 54; radius: 18
                    color: Theme.m3_tertiaryContainer
                    MaterialSymbol { anchors.centerIn: parent; icon: "upload_file"; size: 26; filled: true; color: Theme.m3_onTertiaryContainer }
                }
                Text { Layout.alignment: Qt.AlignHCenter; text: Translations.t("vpn_import_dialog_title"); font.pixelSize: 18; font.weight: Font.Black; color: Theme.m3_onSurface }
                Text { Layout.alignment: Qt.AlignHCenter; Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; text: Translations.t("vpn_import_formats"); font.pixelSize: 12; color: Theme.m3_onSurfaceVariant; wrapMode: Text.WordWrap }

                Rectangle {
                    Layout.fillWidth: true; height: 50; radius: 16
                    color: Theme.m3_surfaceContainerHighest
                    border.color: pathField.activeFocus ? Theme.m3_tertiary : Qt.alpha(Theme.m3_outlineVariant, 0.45)
                    border.width: pathField.activeFocus ? 1.5 : 1
                    RowLayout {
                        anchors.fill: parent; anchors.leftMargin: 14; anchors.rightMargin: 10; spacing: 8
                        MaterialSymbol { icon: "folder_open"; size: 17; color: Theme.m3_tertiary }
                        TextField {
                            id: pathField
                            Layout.fillWidth: true; Layout.fillHeight: true
                            verticalAlignment: TextInput.AlignVCenter
                            font.pixelSize: 12; font.family: "monospace"; font.weight: Font.Bold
                            color: Theme.m3_onSurface; selectionColor: Qt.alpha(Theme.m3_tertiary, 0.35)
                            background: Item {}
                            placeholderText: "/home/user/vpn/config.ovpn"
                            placeholderTextColor: Qt.alpha(Theme.m3_onSurfaceVariant, 0.45)
                            onAccepted: { if (text.length > 4) { VpnManager.importFile(text.trim()); importDialog.isOpen = false; text = "" } }
                        }
                        Rectangle {
                            visible: pathField.text.length > 0; width: 26; height: 26; radius: 13
                            color: clearMouse.containsMouse ? Qt.alpha(Theme.m3_onSurface, 0.1) : "transparent"
                            MaterialSymbol { anchors.centerIn: parent; icon: "close"; size: 14; color: Theme.m3_onSurfaceVariant }
                            MouseArea { id: clearMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: pathField.text = "" }
                        }
                    }
                }

                RowLayout {
                    spacing: 6
                    MaterialSymbol { icon: "info"; size: 14; color: Theme.m3_onSurfaceVariant }
                    Text { Layout.fillWidth: true; text: Translations.t("vpn_import_hint"); font.pixelSize: 11; color: Theme.m3_onSurfaceVariant; wrapMode: Text.WordWrap }
                }

                RowLayout {
                    Layout.fillWidth: true; spacing: 10
                    Rectangle {
                        Layout.fillWidth: true; Layout.preferredWidth: 1
                        height: 44; radius: 22
                        color: cancelMouse.containsMouse ? Qt.alpha(Theme.m3_onSurface, 0.1) : Qt.alpha(Theme.m3_onSurface, 0.06)
                        scale: cancelMouse.containsPress ? 0.95 : 1.0
                        Behavior on color { ColorAnimation { duration: 150 } }
                        Behavior on scale { NumberAnimation { duration: 180 } }
                        Text { anchors.centerIn: parent; text: Translations.t("cancel"); font.pixelSize: 13; font.weight: Font.Bold; color: Theme.m3_onSurface }
                        MouseArea { id: cancelMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { importDialog.isOpen = false; pathField.text = "" } }
                    }
                    Rectangle {
                        Layout.fillWidth: true; Layout.preferredWidth: 1
                        height: 44; radius: 22
                        enabled: pathField.text.length > 4 && !VpnManager.importing
                        opacity: enabled ? 1.0 : 0.45
                        color: doImportMouse.containsMouse ? Theme.m3_tertiary : Theme.m3_tertiaryContainer
                        scale: doImportMouse.containsPress ? 0.95 : 1.0
                        Behavior on color { ColorAnimation { duration: 150 } }
                        Behavior on scale { NumberAnimation { duration: 180 } }
                        RowLayout {
                            anchors.centerIn: parent; spacing: 7
                            MaterialSymbol {
                                icon: VpnManager.importing ? "progress_activity" : "upload_file"
                                size: 17; filled: true
                                color: doImportMouse.containsMouse ? Theme.m3_onTertiary : Theme.m3_onTertiaryContainer
                                RotationAnimator on rotation { running: VpnManager.importing; from: 0; to: 360; duration: 900; loops: Animation.Infinite }
                            }
                            Text {
                                text: VpnManager.importing ? Translations.t("vpn_importing") : Translations.t("vpn_import")
                                font.pixelSize: 13; font.weight: Font.Black
                                color: doImportMouse.containsMouse ? Theme.m3_onTertiary : Theme.m3_onTertiaryContainer
                            }
                        }
                        MouseArea { id: doImportMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { VpnManager.importFile(pathField.text.trim()); importDialog.isOpen = false; pathField.text = "" } }
                    }
                }
            }
        }
    }

    // ══════════════════════════════════════
    // ── حوار إضافة اتصال VPN يدوي (Material 3 Expressive) ──
    // ══════════════════════════════════════
    Item {
        id: addVpnDialog
        property bool isOpen: false
        property string _name:     ""
        property string _type:     "openvpn"
        property string _server:   ""
        property string _port:     ""
        property string _user:     ""
        property string _password: ""
        property bool   _showPass: false
        property int    _step:     0
        property bool   _adding:   false
        property bool   _success:  false
        property bool   _failed:   false

        readonly property bool canAdvanceStep: {
            if (_step === 0) return _type !== ""
            if (_step === 1) return _server.trim().length > 2
            return _server.trim().length > 2 && !_adding
        }

        function reset() {
            _name = ""; _server = ""; _port = ""; _user = ""; _password = ""
            _showPass = false; _step = 0; _type = "openvpn"
            _adding = false; _success = false; _failed = false
        }

        function defaultPort() {
            if (_type === "openvpn")   return "1194"
            if (_type === "wireguard") return "51820"
            if (_type === "pptp")      return "1723"
            if (_type === "l2tp")      return "1701"
            return ""
        }

        function doAdd() {
            if (_adding || _server.trim().length <= 2) return
            _adding = true; _success = false; _failed = false
            VpnManager.addManual(
                _type,
                _name.trim(),
                _server.trim(),
                _port.trim() !== "" ? _port.trim() : defaultPort(),
                _user.trim(),
                _password
            )
        }

        anchors.fill: parent
        z: 110
        visible: opacity > 0
        opacity: isOpen ? 1.0 : 0.0
        Behavior on opacity { NumberAnimation { duration: 220; easing.type: Easing.InOutQuad } }

        onIsOpenChanged: {
            if (isOpen) forceActiveFocus()
        }

        Keys.onEscapePressed: {
            isOpen = false
            reset()
        }

        Connections {
            target: VpnManager
            function onLoadedChanged() {
                if (addVpnDialog._adding && VpnManager.loaded) {
                    addVpnDialog._adding  = false
                    addVpnDialog._success = true
                    statusHideTimer.restart()
                    Qt.callLater(() => {
                        addVpnDialog.isOpen = false
                        addVpnDialog.reset()
                    })
                }
            }
        }

        Timer {
            id: statusHideTimer
            interval: 3000
            onTriggered: {
                addVpnDialog._success = false
                addVpnDialog._failed = false
            }
        }

        // طبقة التعتيم الخلفية (Scrim)
        Rectangle {
            anchors.fill: parent
            color: Qt.rgba(0, 0, 0, 0.62)
            MouseArea {
                anchors.fill: parent
                onClicked: {
                    addVpnDialog.isOpen = false
                    addVpnDialog.reset()
                }
            }
        }

        // بطاقة الحوار الرئيسية
        Rectangle {
            anchors.centerIn: parent
            width: Math.min(parent.width - 32, 460)
            height: addCardContent.implicitHeight + 48
            radius: 30
            color: Theme.m3_surfaceContainerHigh
            border.color: Qt.alpha(Theme.m3_primary, 0.35)
            border.width: 1.5
            clip: true

            scale: addVpnDialog.isOpen ? 1.0 : 0.88
            Behavior on scale  { NumberAnimation { duration: 340; easing.type: Easing.OutBack; easing.overshoot: 1.1 } }
            Behavior on height { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }

            // إطار داخلي زجاجي رفيع (Glass Rim Highlight)
            Rectangle {
                anchors.fill: parent
                anchors.margins: 1
                radius: Math.max(0, parent.radius - 1)
                color: "transparent"
                border.color: Qt.alpha(Theme.m3_onSurface, 0.06)
                border.width: 1
                z: 2
            }

            ColumnLayout {
                id: addCardContent
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.margins: 24
                spacing: 16

                // ── 1. رأس الحوار ──
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 14

                    Rectangle {
                        width: 50; height: 50; radius: 17
                        color: Theme.m3_primaryContainer
                        border.color: Qt.alpha(Theme.m3_primary, 0.3)
                        border.width: 1

                        MaterialSymbol {
                            anchors.centerIn: parent
                            icon: "vpn_lock"
                            size: 25
                            filled: true
                            color: Theme.m3_onPrimaryContainer
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2

                        Text {
                            text: Translations.t("vpn_add_dialog_title")
                            font.pixelSize: 17
                            font.weight: Font.Black
                            color: Theme.m3_onSurface
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                        }

                        Text {
                            text: Translations.t("vpn_step") + " " + (addVpnDialog._step + 1) + " " + Translations.t("vpn_of") + " 3"
                            font.pixelSize: 11
                            font.weight: Font.Bold
                            color: Theme.m3_primary
                        }
                    }

                    Rectangle {
                        width: 36; height: 36
                        radius: closeBtnM.containsPress ? 11 : 18
                        scale: closeBtnM.containsPress ? 0.92 : 1.0
                        color: closeBtnM.containsMouse ? Qt.alpha(Theme.m3_onSurface, 0.1) : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.7)

                        Behavior on color  { ColorAnimation  { duration: 150 } }
                        Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                        Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                        MaterialSymbol {
                            anchors.centerIn: parent
                            icon: "close"
                            size: 17
                            color: Theme.m3_onSurfaceVariant
                        }

                        MouseArea {
                            id: closeBtnM
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                addVpnDialog.isOpen = false
                                addVpnDialog.reset()
                            }
                        }
                    }
                }

                // ── 2. مؤشر الخطوات التفاعلي (Expressive Interactive Stepper) ──
                Rectangle {
                    Layout.fillWidth: true
                    height: 44
                    radius: 22
                    color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.5)
                    border.color: Qt.alpha(Theme.m3_outlineVariant, 0.28)
                    border.width: 1

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 4
                        spacing: 4

                        Repeater {
                            model: [
                                { idx: 0, icon: "shield", label: Translations.t("vpn_type_label") },
                                { idx: 1, icon: "dns",    label: Translations.t("vpn_server") },
                                { idx: 2, icon: "key",    label: Translations.t("password") }
                            ]
                            delegate: Rectangle {
                                required property var modelData
                                readonly property bool isCurrent: addVpnDialog._step === modelData.idx
                                readonly property bool isDone: addVpnDialog._step > modelData.idx
                                readonly property bool canJump: modelData.idx <= addVpnDialog._step

                                Layout.fillWidth: true
                                Layout.preferredWidth: 1
                                Layout.fillHeight: true
                                radius: 18

                                color: isCurrent
                                       ? Theme.m3_primary
                                       : (isDone ? Qt.alpha(Theme.m3_primaryContainer, 0.75) : "transparent")

                                Behavior on color { ColorAnimation { duration: 200 } }

                                RowLayout {
                                    anchors.centerIn: parent
                                    spacing: 5

                                    MaterialSymbol {
                                        icon: isDone ? "check_circle" : modelData.icon
                                        size: 15
                                        filled: isCurrent || isDone
                                        color: isCurrent
                                               ? Theme.m3_onPrimary
                                               : (isDone ? Theme.m3_primary : Theme.m3_onSurfaceVariant)
                                    }

                                    Text {
                                        text: modelData.label
                                        font.pixelSize: 11
                                        font.weight: isCurrent || isDone ? Font.Black : Font.DemiBold
                                        color: isCurrent
                                               ? Theme.m3_onPrimary
                                               : (isDone ? Theme.m3_onPrimaryContainer : Theme.m3_onSurfaceVariant)
                                        elide: Text.ElideRight
                                    }
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    enabled: canJump
                                    cursorShape: canJump ? Qt.PointingHandCursor : Qt.ArrowCursor
                                    onClicked: addVpnDialog._step = modelData.idx
                                }
                            }
                        }
                    }
                }

                // ── 3. الخطوة 0: اختيار نوع البروتوكول ──
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 10
                    visible: addVpnDialog._step === 0

                    Text {
                        text: Translations.t("vpn_choose_type")
                        font.pixelSize: 12
                        font.weight: Font.Bold
                        color: Theme.m3_onSurfaceVariant
                    }

                    GridLayout {
                        Layout.fillWidth: true
                        columns: 2
                        columnSpacing: 8
                        rowSpacing: 8

                        Repeater {
                            model: [
                                { id: "openvpn",   label: "OpenVPN",    icon: "vpn_lock",    port: "1194",  descKey: "vpn_type_ovpn_desc"  },
                                { id: "wireguard", label: "WireGuard",  icon: "shield",      port: "51820", descKey: "vpn_type_wg_desc"    },
                                { id: "pptp",      label: "PPTP",       icon: "lan",         port: "1723",  descKey: "vpn_type_pptp_desc"  },
                                { id: "l2tp",      label: "L2TP/IPSec", icon: "shield_lock", port: "1701",  descKey: "vpn_type_l2tp_desc"  }
                            ]
                            delegate: Rectangle {
                                required property var modelData
                                readonly property bool sel: addVpnDialog._type === modelData.id

                                Layout.fillWidth: true
                                Layout.preferredWidth: 1
                                height: 82
                                radius: typeMouse.containsPress ? 14 : (sel ? 22 : 16)
                                scale: typeMouse.containsPress ? 0.96 : 1.0

                                color: sel
                                    ? Theme.m3_primaryContainer
                                    : (typeMouse.containsMouse
                                        ? Qt.alpha(Theme.m3_surfaceContainerHighest, 0.9)
                                        : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.55))
                                border.color: sel ? Theme.m3_primary : Qt.alpha(Theme.m3_outlineVariant, 0.35)
                                border.width: sel ? 1.5 : 1

                                Behavior on color        { ColorAnimation  { duration: 180 } }
                                Behavior on border.color { ColorAnimation  { duration: 180 } }
                                Behavior on radius       { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                                Behavior on scale        { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 12; anchors.rightMargin: 10
                                    spacing: 10

                                    // حاوية Squircle لأيقونة البروتوكول
                                    Rectangle {
                                        width: 40; height: 40; radius: 13
                                        color: sel ? Theme.m3_primary : Qt.alpha(Theme.m3_onSurface, 0.08)

                                        MaterialSymbol {
                                            anchors.centerIn: parent
                                            icon: modelData.icon
                                            size: 20
                                            filled: sel
                                            color: sel ? Theme.m3_onPrimary : Theme.m3_onSurfaceVariant
                                        }
                                    }

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 2

                                        RowLayout {
                                            spacing: 5
                                            Text {
                                                text: modelData.label
                                                font.pixelSize: 13
                                                font.weight: Font.Black
                                                color: sel ? Theme.m3_onPrimaryContainer : Theme.m3_onSurface
                                            }
                                        }

                                        Text {
                                            text: Translations.t(modelData.descKey)
                                            font.pixelSize: 10
                                            color: sel ? Qt.alpha(Theme.m3_onPrimaryContainer, 0.85) : Theme.m3_onSurfaceVariant
                                            elide: Text.ElideRight
                                            Layout.fillWidth: true
                                        }

                                        // شارة المنفذ الافتراضي
                                        Rectangle {
                                            height: 16
                                            implicitWidth: defPortTxt.implicitWidth + 10
                                            radius: 8
                                            color: sel ? Qt.alpha(Theme.m3_primary, 0.18) : Qt.alpha(Theme.m3_onSurface, 0.07)
                                            Text {
                                                id: defPortTxt
                                                anchors.centerIn: parent
                                                text: ":" + modelData.port
                                                font.pixelSize: 9
                                                font.family: "monospace"
                                                font.weight: Font.Bold
                                                color: sel ? Theme.m3_primary : Theme.m3_onSurfaceVariant
                                            }
                                        }
                                    }

                                    // مؤشر الاختيار الدائري
                                    Rectangle {
                                        width: 22; height: 22; radius: 11
                                        color: sel ? Theme.m3_primary : "transparent"
                                        border.color: sel ? Theme.m3_primary : Qt.alpha(Theme.m3_outline, 0.5)
                                        border.width: 2

                                        MaterialSymbol {
                                            anchors.centerIn: parent
                                            icon: "check"
                                            size: 13
                                            iconWeight: 700
                                            color: Theme.m3_onPrimary
                                            visible: sel
                                        }
                                    }
                                }

                                MouseArea {
                                    id: typeMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: addVpnDialog._type = modelData.id
                                }
                            }
                        }
                    }
                }

                // ── 4. الخطوة 1: بيانات الخادم والمنفذ ──
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 12
                    visible: addVpnDialog._step === 1

                    RowLayout {
                        Layout.fillWidth: true
                        Text {
                            Layout.fillWidth: true
                            text: Translations.t("vpn_server_data")
                            font.pixelSize: 12
                            font.weight: Font.Bold
                            color: Theme.m3_onSurfaceVariant
                        }

                        Rectangle {
                            height: 22
                            implicitWidth: step1ProtoTxt.implicitWidth + 12
                            radius: 11
                            color: Theme.m3_secondaryContainer
                            Text {
                                id: step1ProtoTxt
                                anchors.centerIn: parent
                                text: addVpnDialog._type.toUpperCase()
                                font.pixelSize: 10
                                font.weight: Font.Black
                                color: Theme.m3_onSecondaryContainer
                            }
                        }
                    }

                    VpnInputField {
                        Layout.fillWidth: true
                        label: Translations.t("vpn_conn_name_opt")
                        placeholder: addVpnDialog._type + "-server"
                        icon: "label"
                        value: addVpnDialog._name
                        onValueEdited: (t) => addVpnDialog._name = t
                    }

                    // صف مزدوج: عنوان الخادم (70%) + المنفذ (30%)
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        VpnInputField {
                            Layout.fillWidth: true
                            Layout.preferredWidth: 7
                            label: Translations.t("vpn_server_addr")
                            placeholder: "vpn.example.com"
                            icon: "dns"
                            value: addVpnDialog._server
                            onValueEdited: (t) => addVpnDialog._server = t
                        }

                        VpnInputField {
                            Layout.fillWidth: true
                            Layout.preferredWidth: 3
                            label: Translations.t("vpn_port")
                            placeholder: addVpnDialog.defaultPort()
                            icon: "tag"
                            value: addVpnDialog._port
                            onValueEdited: (t) => addVpnDialog._port = t
                        }
                    }

                    // تلميح WireGuard
                    Rectangle {
                        Layout.fillWidth: true
                        visible: addVpnDialog._type === "wireguard"
                        implicitHeight: wgHintRow.implicitHeight + 16
                        radius: 14
                        color: Qt.alpha(Theme.m3_tertiaryContainer, 0.45)
                        border.color: Qt.alpha(Theme.m3_tertiary, 0.28)
                        border.width: 1

                        RowLayout {
                            id: wgHintRow
                            anchors.fill: parent
                            anchors.margins: 10
                            spacing: 8

                            MaterialSymbol {
                                icon: "info"
                                size: 16
                                filled: true
                                color: Theme.m3_tertiary
                            }

                            Text {
                                Layout.fillWidth: true
                                text: Translations.t("vpn_wg_hint")
                                font.pixelSize: 11
                                color: Theme.m3_onTertiaryContainer
                                wrapMode: Text.WordWrap
                            }
                        }
                    }
                }

                // ── 5. الخطوة 2: المصادقة وملخص الإعدادات ──
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 12
                    visible: addVpnDialog._step === 2

                    Text {
                        text: Translations.t("vpn_auth_data")
                        font.pixelSize: 12
                        font.weight: Font.Bold
                        color: Theme.m3_onSurfaceVariant
                    }

                    VpnInputField {
                        Layout.fillWidth: true
                        label: Translations.t("username")
                        placeholder: "username"
                        icon: "person"
                        value: addVpnDialog._user
                        onValueEdited: (t) => addVpnDialog._user = t
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 6

                        Text {
                            text: Translations.t("password")
                            font.pixelSize: 11
                            font.weight: Font.Bold
                            color: Theme.m3_onSurfaceVariant
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            height: 50
                            radius: 16
                            color: passField.activeFocus
                                   ? Theme.m3_surfaceContainerHigh
                                   : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.75)
                            border.color: passField.activeFocus ? Theme.m3_primary : Qt.alpha(Theme.m3_outlineVariant, 0.45)
                            border.width: passField.activeFocus ? 1.5 : 1

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 12; anchors.rightMargin: 10
                                spacing: 10

                                Rectangle {
                                    width: 30; height: 30; radius: 10
                                    color: Qt.alpha(passField.activeFocus ? Theme.m3_primary : Theme.m3_onSurfaceVariant, 0.14)
                                    MaterialSymbol {
                                        anchors.centerIn: parent
                                        icon: "key"
                                        size: 16
                                        filled: passField.activeFocus
                                        color: passField.activeFocus ? Theme.m3_primary : Theme.m3_onSurfaceVariant
                                    }
                                }

                                TextField {
                                    id: passField
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    verticalAlignment: TextInput.AlignVCenter
                                    font.pixelSize: 13
                                    font.weight: Font.Bold
                                    color: Theme.m3_onSurface
                                    echoMode: addVpnDialog._showPass ? TextInput.Normal : TextInput.Password
                                    selectionColor: Qt.alpha(Theme.m3_primary, 0.35)
                                    background: Item {}
                                    placeholderText: "••••••••"
                                    placeholderTextColor: Qt.alpha(Theme.m3_onSurfaceVariant, 0.45)
                                    text: addVpnDialog._password
                                    onTextEdited: addVpnDialog._password = text
                                    onAccepted: addVpnDialog.doAdd()
                                }

                                Rectangle {
                                    width: 30; height: 30; radius: 10
                                    color: showPassM.containsMouse ? Qt.alpha(Theme.m3_onSurface, 0.1) : "transparent"
                                    MaterialSymbol {
                                        anchors.centerIn: parent
                                        icon: addVpnDialog._showPass ? "visibility_off" : "visibility"
                                        size: 16
                                        color: Theme.m3_onSurfaceVariant
                                    }
                                    MouseArea {
                                        id: showPassM
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: addVpnDialog._showPass = !addVpnDialog._showPass
                                    }
                                }
                            }
                        }
                    }

                    // بطاقة ملخص الإعدادات التعبيرية
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: summaryCol.implicitHeight + 22
                        radius: 18
                        color: Qt.alpha(Theme.m3_primaryContainer, 0.25)
                        border.color: Qt.alpha(Theme.m3_primary, 0.28)
                        border.width: 1

                        ColumnLayout {
                            id: summaryCol
                            anchors.left: parent.left; anchors.right: parent.right
                            anchors.top: parent.top; anchors.margins: 12
                            spacing: 8

                            RowLayout {
                                spacing: 6
                                MaterialSymbol { icon: "fact_check"; size: 16; filled: true; color: Theme.m3_primary }
                                Text {
                                    text: Translations.t("vpn_summary")
                                    font.pixelSize: 12
                                    font.weight: Font.Black
                                    color: Theme.m3_primary
                                }
                            }

                            Rectangle {
                                Layout.fillWidth: true
                                height: 1
                                color: Qt.alpha(Theme.m3_primary, 0.18)
                            }

                            GridLayout {
                                Layout.fillWidth: true
                                columns: 2
                                columnSpacing: 12
                                rowSpacing: 6

                                Repeater {
                                    model: [
                                        { icon: "shield", kKey: "vpn_type_label", v: addVpnDialog._type.toUpperCase() },
                                        { icon: "label",  kKey: "vpn_conn_name_opt", v: addVpnDialog._name !== "" ? addVpnDialog._name : (addVpnDialog._type + "-server") },
                                        { icon: "dns",    kKey: "vpn_server",     v: addVpnDialog._server || "—" },
                                        { icon: "tag",    kKey: "vpn_port",       v: addVpnDialog._port !== "" ? addVpnDialog._port : addVpnDialog.defaultPort() },
                                        { icon: "person", kKey: "username",       v: addVpnDialog._user || "—" }
                                    ]
                                    delegate: RowLayout {
                                        required property var modelData
                                        Layout.fillWidth: true
                                        Layout.preferredWidth: 1
                                        spacing: 6

                                        MaterialSymbol {
                                            icon: modelData.icon
                                            size: 13
                                            color: Theme.m3_primary
                                        }

                                        Text {
                                            text: modelData.v
                                            font.pixelSize: 11
                                            font.weight: Font.Bold
                                            font.family: "monospace"
                                            color: Theme.m3_onSurface
                                            elide: Text.ElideRight
                                            Layout.fillWidth: true
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // ── 6. شريط حالة الإضافة ──
                Rectangle {
                    Layout.fillWidth: true
                    visible: addVpnDialog._success || addVpnDialog._failed
                    height: visible ? 40 : 0
                    radius: 14
                    color: addVpnDialog._success ? Theme.m3_primaryContainer : Theme.m3_errorContainer
                    border.color: addVpnDialog._success ? Theme.m3_primary : Theme.m3_error
                    border.width: 1

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12; anchors.rightMargin: 12
                        spacing: 8

                        MaterialSymbol {
                            icon: addVpnDialog._success ? "check_circle" : "error"
                            size: 17
                            filled: true
                            color: addVpnDialog._success ? Theme.m3_onPrimaryContainer : Theme.m3_onErrorContainer
                        }

                        Text {
                            Layout.fillWidth: true
                            text: addVpnDialog._success ? Translations.t("vpn_add_success") : Translations.t("vpn_add_fail")
                            font.pixelSize: 12
                            font.weight: Font.Black
                            color: addVpnDialog._success ? Theme.m3_onPrimaryContainer : Theme.m3_onErrorContainer
                        }
                    }
                }

                // ── 7. أزرار التنقل السفلية ──
                RowLayout {
                    Layout.fillWidth: true
                    Layout.topMargin: 2
                    spacing: 10

                    // زر السابق أو إلغاء
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        height: 46
                        radius: backM.containsPress ? 12 : 23
                        scale: backM.containsPress ? 0.95 : 1.0
                        color: backM.containsMouse ? Qt.alpha(Theme.m3_onSurface, 0.1) : Qt.alpha(Theme.m3_onSurface, 0.06)

                        Behavior on color  { ColorAnimation  { duration: 150 } }
                        Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                        Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                        RowLayout {
                            anchors.centerIn: parent
                            spacing: 6

                            MaterialSymbol {
                                visible: addVpnDialog._step > 0
                                icon: LayoutMirroring.enabled ? "arrow_forward" : "arrow_back"
                                size: 16
                                color: Theme.m3_onSurface
                            }

                            Text {
                                text: addVpnDialog._step > 0 ? Translations.t("back") : Translations.t("cancel")
                                font.pixelSize: 13
                                font.weight: Font.Bold
                                color: Theme.m3_onSurface
                            }
                        }

                        MouseArea {
                            id: backM
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (addVpnDialog._step > 0) addVpnDialog._step--
                                else {
                                    addVpnDialog.isOpen = false
                                    addVpnDialog.reset()
                                }
                            }
                        }
                    }

                    // زر التالي أو إنشاء الاتصال
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        height: 46
                        radius: nextM.containsPress ? 12 : 23
                        enabled: addVpnDialog.canAdvanceStep
                        opacity: enabled ? 1.0 : 0.45
                        scale: nextM.containsPress ? 0.95 : 1.0
                        color: nextM.containsMouse ? Theme.m3_primary : Theme.m3_primaryContainer
                        border.color: Qt.alpha(Theme.m3_primary, 0.4)
                        border.width: 1

                        Behavior on color   { ColorAnimation  { duration: 150 } }
                        Behavior on radius  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                        Behavior on scale   { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                        Behavior on opacity { NumberAnimation { duration: 180 } }

                        RowLayout {
                            anchors.centerIn: parent
                            spacing: 7

                            MaterialSymbol {
                                icon: addVpnDialog._adding
                                      ? "progress_activity"
                                      : (addVpnDialog._step < 2
                                         ? (LayoutMirroring.enabled ? "arrow_back" : "arrow_forward")
                                         : "check")
                                size: 17
                                iconWeight: 700
                                color: nextM.containsMouse ? Theme.m3_onPrimary : Theme.m3_onPrimaryContainer
                                RotationAnimator on rotation {
                                    running: addVpnDialog._adding
                                    from: 0; to: 360; duration: 900; loops: Animation.Infinite
                                }
                            }

                            Text {
                                text: addVpnDialog._adding
                                    ? Translations.t("vpn_adding")
                                    : (addVpnDialog._step < 2 ? Translations.t("next") : Translations.t("vpn_add_btn"))
                                font.pixelSize: 13
                                font.weight: Font.Black
                                color: nextM.containsMouse ? Theme.m3_onPrimary : Theme.m3_onPrimaryContainer
                            }
                        }

                        MouseArea {
                            id: nextM
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (addVpnDialog._step < 2) addVpnDialog._step++
                                else addVpnDialog.doAdd()
                            }
                        }
                    }
                }
            }
        }
    }
}