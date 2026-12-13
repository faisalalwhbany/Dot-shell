// NetEthernetCard.qml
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
    cardTitle: Translations.t("eth_title")
    cardSubtitle: NetworkManager.ethConnected
                  ? (NetworkManager.ethIface !== "" ? NetworkManager.ethIface : Translations.t("eth_label"))
                  : (NetworkManager.ethIface !== "" ? Translations.t("eth_cable_disconnected") : Translations.t("eth_no_iface"))
    cardIcon: "settings_ethernet"
    cardBadge: NetworkManager.ethConnected
               ? (NetworkManager.ethMethod === "manual" ? Translations.t("eth_static_ip") : "DHCP")
               : ""
    accentColor: NetworkManager.ethConnected ? Theme.m3_secondary : Theme.m3_primary
    collapsible: true
    contentSpacing: 10

    property bool   expanded:       false
    property bool   showStaticForm: false
    property string staticIp:       ""
    property string staticGw:       ""
    property string staticDns:      ""
    property bool   copiedIp:       false

    property real   ethSpeedRx: 0
    property real   ethSpeedTx: 0
    property real   _lastEthRx: 0
    property real   _lastEthTx: 0

    function formatSpeed(bytes) {
        if (bytes < 1024)    return bytes.toFixed(0) + " B/s"
        if (bytes < 1048576) return (bytes / 1024).toFixed(1) + " KB/s"
        return (bytes / 1048576).toFixed(2) + " MB/s"
    }

    Timer {
        id: ethCopyTimer
        interval: 1500
        onTriggered: root.copiedIp = false
    }

    property var _speedProc: Process {
        id: speedProc
        command: ["bash", "-c", "awk '/" + NetworkManager.ethIface + "/{print $2, $10}' /proc/net/dev"]
        running: false
        stdout: SplitParser {
            onRead: function(line) {
                var p = line.trim().split(" ")
                if (p.length < 2) return
                var rx = parseFloat(p[0]), tx = parseFloat(p[1])
                if (root._lastEthRx > 0) {
                    root.ethSpeedRx = Math.max(0, rx - root._lastEthRx)
                    root.ethSpeedTx = Math.max(0, tx - root._lastEthTx)
                }
                root._lastEthRx = rx
                root._lastEthTx = tx
            }
        }
    }

    Timer {
        interval: 1000
        repeat: true
        running: NetworkManager.ethConnected
        onTriggered: speedProc.running = true
    }

    // ══════════════════════════════════════
    // ExpandableCard — بطاقة الحالة (الرأس)
    // ══════════════════════════════════════
    ExpandableCard {
        id: ethCard
        Layout.fillWidth: true
        Layout.leftMargin: 4
        Layout.rightMargin: 4
        radius: 22

        expanded:        root.expanded
        useCustomHeader: true
        accentColor:     NetworkManager.ethConnected ? Theme.m3_secondary : Theme.m3_primary

        color: NetworkManager.ethConnected
            ? Qt.alpha(Theme.m3_secondaryContainer, 0.45)
            : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.48)
        border.color: NetworkManager.ethConnected
            ? Qt.alpha(Theme.m3_secondary, 0.42)
            : Qt.alpha(Theme.m3_outlineVariant, 0.28)

        customHeaderComponent: Component {
            Rectangle {
                height: 88
                implicitWidth: ethCard.width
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
                    anchors.leftMargin: 16
                    anchors.rightMargin: 16
                    spacing: 14

                    // ── أيقونة الحالة ──
                    Rectangle {
                        width: 52; height: 52; radius: 18
                        color: NetworkManager.ethConnected
                            ? Theme.m3_secondary
                            : Qt.alpha(Theme.m3_onSurface, 0.08)
                        Behavior on color { ColorAnimation { duration: 250 } }

                        MaterialSymbol {
                            anchors.centerIn: parent
                            icon: NetworkManager.ethConnected ? "settings_ethernet" : "link_off"
                            size: 25
                            filled: NetworkManager.ethConnected
                            iconWeight: 600
                            color: NetworkManager.ethConnected
                                ? Theme.m3_onSecondary
                                : Theme.m3_onSurfaceVariant
                        }
                    }

                    // ── نص الحالة ──
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 4

                        Text {
                            text: NetworkManager.ethConnected
                                ? (NetworkManager.ethIface !== "" ? NetworkManager.ethIface : Translations.t("eth_label"))
                                : Translations.t("disconnected")
                            font.pixelSize: 16
                            font.weight: Font.Black
                            color: NetworkManager.ethConnected ? Theme.m3_onSecondaryContainer : Theme.m3_onSurface
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                        }

                        RowLayout {
                            spacing: 8
                            visible: NetworkManager.ethConnected

                            Rectangle {
                                height: 22
                                implicitWidth: ethStatusRow.implicitWidth + 14
                                radius: 11
                                color: Qt.alpha(Theme.m3_secondary, 0.16)

                                RowLayout {
                                    id: ethStatusRow
                                    anchors.centerIn: parent
                                    spacing: 5
                                    Rectangle {
                                        width: 7; height: 7; radius: 3.5
                                        color: "#4CAF50"
                                        SequentialAnimation on opacity {
                                            running: NetworkManager.ethConnected
                                            loops: Animation.Infinite
                                            NumberAnimation { to: 0.3; duration: 800; easing.type: Easing.InOutSine }
                                            NumberAnimation { to: 1.0; duration: 800; easing.type: Easing.InOutSine }
                                        }
                                    }
                                    Text {
                                        text: Translations.t("connected")
                                        font.pixelSize: 11
                                        font.weight: Font.Bold
                                        color: Theme.m3_secondary
                                    }
                                }
                            }

                            Rectangle {
                                height: 22
                                implicitWidth: ethMethodTxt.implicitWidth + 12
                                radius: 11
                                color: Qt.alpha(Theme.m3_primary, 0.14)
                                Text {
                                    id: ethMethodTxt
                                    anchors.centerIn: parent
                                    text: NetworkManager.ethMethod === "manual"
                                        ? Translations.t("eth_static_ip")
                                        : Translations.t("eth_dhcp")
                                    font.pixelSize: 10
                                    font.weight: Font.Black
                                    color: Theme.m3_primary
                                }
                            }
                        }

                        Text {
                            visible: !NetworkManager.ethConnected
                            text: NetworkManager.ethIface !== ""
                                ? Translations.t("eth_cable_disconnected")
                                : Translations.t("eth_no_iface")
                            font.pixelSize: 12
                            color: Theme.m3_onSurfaceVariant
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                        }
                    }

                    // ── زر فصل/اتصال ──
                    Rectangle {
                        visible: NetworkManager.ethIface !== ""
                        height: 38
                        implicitWidth: ethActionRow.implicitWidth + 24
                        radius: ethActionBtn.containsPress ? 11 : 19
                        scale: ethActionBtn.containsPress ? 0.94 : 1.0
                        color: NetworkManager.ethConnected
                            ? (ethActionBtn.containsMouse ? Theme.m3_error : Qt.alpha(Theme.m3_error, 0.15))
                            : (ethActionBtn.containsMouse ? Theme.m3_primary : Theme.m3_primaryContainer)
                        border.color: NetworkManager.ethConnected
                            ? Qt.alpha(Theme.m3_error, 0.38)
                            : Qt.alpha(Theme.m3_primary, 0.38)
                        border.width: 1

                        Behavior on color  { ColorAnimation  { duration: 150 } }
                        Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                        Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                        RowLayout {
                            id: ethActionRow
                            anchors.centerIn: parent
                            spacing: 6

                            MaterialSymbol {
                                icon: NetworkManager.ethLoading
                                    ? "progress_activity"
                                    : (NetworkManager.ethConnected ? "link_off" : "link")
                                size: 16
                                color: NetworkManager.ethConnected
                                    ? (ethActionBtn.containsMouse ? Theme.m3_onError : Theme.m3_error)
                                    : (ethActionBtn.containsMouse ? Theme.m3_onPrimary : Theme.m3_onPrimaryContainer)
                                RotationAnimator on rotation {
                                    running: NetworkManager.ethLoading
                                    from: 0; to: 360; duration: 900; loops: Animation.Infinite
                                }
                            }

                            Text {
                                id: ethActionLbl
                                text: NetworkManager.ethLoading
                                    ? Translations.t("loading")
                                    : (NetworkManager.ethConnected
                                        ? Translations.t("disconnect")
                                        : Translations.t("connect"))
                                font.pixelSize: 12
                                font.weight: Font.Black
                                color: NetworkManager.ethConnected
                                    ? (ethActionBtn.containsMouse ? Theme.m3_onError : Theme.m3_error)
                                    : (ethActionBtn.containsMouse ? Theme.m3_onPrimary : Theme.m3_onPrimaryContainer)
                            }
                        }

                        MouseArea {
                            id: ethActionBtn
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            enabled: !NetworkManager.ethLoading
                            onClicked: (mouse) => {
                                mouse.accepted = true
                                NetworkManager.ethConnected
                                    ? NetworkManager.ethDisconnect()
                                    : NetworkManager.ethReconnect()
                            }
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

        // ══════════════════════════════════════
        // المحتوى القابل للطي
        // ══════════════════════════════════════
        ColumnLayout {
            Layout.fillWidth: true
            Layout.leftMargin: 14; Layout.rightMargin: 14
            Layout.bottomMargin: 8
            spacing: 10

            // ── بطاقتا السرعة ──
            RowLayout {
                Layout.fillWidth: true
                visible: NetworkManager.ethConnected
                spacing: 8

                Rectangle {
                    Layout.fillWidth: true; Layout.preferredWidth: 1
                    height: 68; radius: 18
                    color: Qt.alpha(Theme.m3_primaryContainer, 0.35)
                    border.color: Qt.alpha(Theme.m3_primary, 0.25)
                    border.width: 1

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 14; anchors.rightMargin: 14
                        spacing: 12

                        Rectangle {
                            width: 38; height: 38; radius: 13
                            color: Theme.m3_primary
                            MaterialSymbol {
                                anchors.centerIn: parent
                                icon: "download"; size: 19; filled: true
                                color: Theme.m3_onPrimary
                            }
                        }

                        ColumnLayout {
                            spacing: 2
                            Text {
                                text: Translations.t("download")
                                font.pixelSize: 11; font.weight: Font.Medium
                                color: Theme.m3_onSurfaceVariant
                            }
                            Text {
                                text: root.formatSpeed(root.ethSpeedRx)
                                font.pixelSize: 14; font.weight: Font.Black
                                color: Theme.m3_onSurface
                            }
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true; Layout.preferredWidth: 1
                    height: 68; radius: 18
                    color: Qt.alpha(Theme.m3_tertiaryContainer, 0.35)
                    border.color: Qt.alpha(Theme.m3_tertiary, 0.25)
                    border.width: 1

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 14; anchors.rightMargin: 14
                        spacing: 12

                        Rectangle {
                            width: 38; height: 38; radius: 13
                            color: Theme.m3_tertiary
                            MaterialSymbol {
                                anchors.centerIn: parent
                                icon: "upload"; size: 19; filled: true
                                color: Theme.m3_onTertiary
                            }
                        }

                        ColumnLayout {
                            spacing: 2
                            Text {
                                text: Translations.t("upload")
                                font.pixelSize: 11; font.weight: Font.Medium
                                color: Theme.m3_onSurfaceVariant
                            }
                            Text {
                                text: root.formatSpeed(root.ethSpeedTx)
                                font.pixelSize: 14; font.weight: Font.Black
                                color: Theme.m3_onSurface
                            }
                        }
                    }
                }
            }

            // ── تفاصيل الاتصال ──
            Rectangle {
                Layout.fillWidth: true
                radius: 20
                visible: NetworkManager.ethConnected
                color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.45)
                border.color: Qt.alpha(Theme.m3_outlineVariant, 0.28)
                border.width: 1
                implicitHeight: infoCol.implicitHeight + 28

                ColumnLayout {
                    id: infoCol
                    anchors.left: parent.left; anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: 14
                    spacing: 10

                    RowLayout {
                        spacing: 8
                        MaterialSymbol { icon: "info"; size: 16; filled: true; color: Theme.m3_secondary }
                        Text {
                            text: Translations.t("eth_connection_details")
                            font.pixelSize: 13; font.weight: Font.Black
                            color: Theme.m3_onSurface
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true; height: 1
                        color: Qt.alpha(Theme.m3_outlineVariant, 0.25)
                    }

                    // عنوان IP
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        Text {
                            text: Translations.t("ip_address")
                            font.pixelSize: 12
                            color: Theme.m3_onSurfaceVariant
                            Layout.preferredWidth: 86
                        }
                        Text {
                            text: NetworkManager.ethIp !== "" ? NetworkManager.ethIp : "—"
                            font.pixelSize: 12; font.weight: Font.Bold; font.family: "monospace"
                            color: NetworkManager.ethIp !== "" ? Theme.m3_onSurface : Theme.m3_onSurfaceVariant
                            Layout.fillWidth: true
                        }
                        Rectangle {
                            width: 30; height: 30; radius: 10
                            visible: NetworkManager.ethIp !== ""
                            color: root.copiedIp
                                ? Theme.m3_primary
                                : (copyIpBtn.containsMouse ? Qt.alpha(Theme.m3_onSurface, 0.1) : "transparent")
                            Behavior on color { ColorAnimation { duration: 150 } }
                            MaterialSymbol {
                                anchors.centerIn: parent
                                icon: root.copiedIp ? "check" : "content_copy"
                                size: 15
                                color: root.copiedIp ? Theme.m3_onPrimary : Theme.m3_onSurfaceVariant
                            }
                            MouseArea {
                                id: copyIpBtn
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    Quickshell.execDetached(["wl-copy", NetworkManager.ethIp])
                                    root.copiedIp = true
                                    ethCopyTimer.restart()
                                }
                            }
                        }
                    }

                    // البوابة
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        Text {
                            text: Translations.t("gateway")
                            font.pixelSize: 12
                            color: Theme.m3_onSurfaceVariant
                            Layout.preferredWidth: 86
                        }
                        Text {
                            text: NetworkManager.ethGateway !== "" ? NetworkManager.ethGateway : "—"
                            font.pixelSize: 12; font.weight: Font.Bold; font.family: "monospace"
                            color: NetworkManager.ethGateway !== "" ? Theme.m3_onSurface : Theme.m3_onSurfaceVariant
                            Layout.fillWidth: true
                        }
                    }

                    // MAC
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        Text {
                            text: "MAC"
                            font.pixelSize: 12
                            color: Theme.m3_onSurfaceVariant
                            Layout.preferredWidth: 86
                        }
                        Text {
                            text: NetworkManager.ethMac !== "" ? NetworkManager.ethMac : "—"
                            font.pixelSize: 12; font.weight: Font.Bold; font.family: "monospace"
                            color: NetworkManager.ethMac !== "" ? Theme.m3_onSurface : Theme.m3_onSurfaceVariant
                            Layout.fillWidth: true
                        }
                    }
                }
            }

            // ── إدارة عنوان IP ──
            Rectangle {
                Layout.fillWidth: true
                radius: 20
                visible: NetworkManager.ethConnected
                clip: true
                color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.45)
                border.color: Qt.alpha(Theme.m3_outlineVariant, 0.28)
                border.width: 1
                implicitHeight: ipModeCol.implicitHeight + 28
                Behavior on implicitHeight { NumberAnimation { duration: 320; easing.type: Easing.OutCubic } }

                ColumnLayout {
                    id: ipModeCol
                    anchors.left: parent.left; anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: 14
                    spacing: 12

                    RowLayout {
                        spacing: 8
                        MaterialSymbol { icon: "hub"; size: 16; filled: true; color: Theme.m3_primary }
                        Text {
                            text: Translations.t("eth_ip_settings")
                            font.pixelSize: 13; font.weight: Font.Black
                            color: Theme.m3_onSurface
                        }
                    }

                    // أزرار التبديل DHCP / Static
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        Repeater {
                            model: [
                                { labelKey: "eth_dhcp",   val: "auto",   icon: "autorenew" },
                                { labelKey: "eth_manual", val: "manual", icon: "edit_note" }
                            ]
                            delegate: Rectangle {
                                required property var modelData
                                readonly property bool sel: NetworkManager.ethMethod === modelData.val

                                Layout.fillWidth: true
                                Layout.preferredWidth: 1
                                height: 42
                                radius: modeBtn.containsPress ? 11 : 21
                                scale: modeBtn.containsPress ? 0.95 : 1.0
                                color: sel
                                    ? Theme.m3_secondaryContainer
                                    : (modeBtn.containsMouse
                                        ? Qt.alpha(Theme.m3_surfaceContainerHighest, 0.85)
                                        : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.6))
                                border.color: sel
                                    ? Theme.m3_secondary
                                    : Qt.alpha(Theme.m3_outlineVariant, 0.35)
                                border.width: sel ? 1.5 : 1

                                Behavior on color  { ColorAnimation  { duration: 160 } }
                                Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                                Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                                RowLayout {
                                    anchors.centerIn: parent
                                    spacing: 7

                                    MaterialSymbol {
                                        icon: modelData.icon
                                        size: 17
                                        filled: sel
                                        color: sel
                                            ? Theme.m3_onSecondaryContainer
                                            : Theme.m3_onSurfaceVariant
                                    }
                                    Text {
                                        text: Translations.t(modelData.labelKey)
                                        font.pixelSize: 12
                                        font.weight: sel ? Font.Black : Font.DemiBold
                                        color: sel
                                            ? Theme.m3_onSecondaryContainer
                                            : Theme.m3_onSurfaceVariant
                                    }
                                }

                                MouseArea {
                                    id: modeBtn
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        if (modelData.val === "auto") {
                                            NetworkManager.ethApplyDhcp()
                                            root.showStaticForm = false
                                        } else {
                                            root.showStaticForm = true
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // ── فورم Static IP ──
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 10
                        visible: root.showStaticForm || NetworkManager.ethMethod === "manual"

                        Repeater {
                            model: [
                                { labelKey: "ip_address", placeholder: "192.168.1.100" },
                                { labelKey: "gateway",    placeholder: "192.168.1.1"   },
                                { labelKey: "dns_title",  placeholder: "1.1.1.1"       }
                            ]
                            delegate: RowLayout {
                                required property var modelData
                                required property int index
                                Layout.fillWidth: true
                                spacing: 10

                                Text {
                                    text: Translations.t(modelData.labelKey)
                                    font.pixelSize: 12; font.weight: Font.Bold
                                    color: Theme.m3_onSurfaceVariant
                                    Layout.preferredWidth: 74
                                }

                                Rectangle {
                                    Layout.fillWidth: true
                                    height: 44; radius: 15
                                    color: fieldInput.activeFocus
                                        ? Theme.m3_surfaceContainerHigh
                                        : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.7)
                                    border.color: fieldInput.activeFocus
                                        ? Theme.m3_primary
                                        : Qt.alpha(Theme.m3_outlineVariant, 0.4)
                                    border.width: fieldInput.activeFocus ? 1.5 : 1
                                    Behavior on border.color { ColorAnimation { duration: 180 } }

                                    Text {
                                        anchors.left: parent.left; anchors.leftMargin: 14
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: modelData.placeholder
                                        font.pixelSize: 12; font.family: "monospace"
                                        color: Qt.alpha(Theme.m3_onSurfaceVariant, 0.45)
                                        visible: fieldInput.text === ""
                                    }

                                    TextInput {
                                        id: fieldInput
                                        anchors.fill: parent
                                        anchors.leftMargin: 14; anchors.rightMargin: 14
                                        verticalAlignment: TextInput.AlignVCenter
                                        font.pixelSize: 13; font.weight: Font.Bold; font.family: "monospace"
                                        color: Theme.m3_onSurface
                                        selectionColor: Qt.alpha(Theme.m3_primary, 0.35)
                                        clip: true
                                        text: index === 0 ? root.staticIp
                                            : index === 1 ? root.staticGw
                                            : root.staticDns
                                        onTextChanged: {
                                            if (index === 0)      root.staticIp  = text
                                            else if (index === 1) root.staticGw  = text
                                            else                  root.staticDns = text
                                        }
                                    }
                                }
                            }
                        }

                        // زر الحفظ
                        Rectangle {
                            Layout.fillWidth: true
                            height: 44
                            radius: applyStaticBtn.containsPress ? 12 : 22
                            Layout.topMargin: 4
                            opacity: NetworkManager.ethLoading || root.staticIp === "" || root.staticGw === "" ? 0.45 : 1.0
                            color: applyStaticBtn.containsMouse ? Theme.m3_primary : Theme.m3_primaryContainer
                            border.color: Qt.alpha(Theme.m3_primary, 0.4); border.width: 1
                            scale: applyStaticBtn.containsPress ? 0.96 : 1.0

                            Behavior on color  { ColorAnimation  { duration: 150 } }
                            Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                            Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                            RowLayout {
                                anchors.centerIn: parent
                                spacing: 7
                                MaterialSymbol {
                                    icon: "check"
                                    size: 17
                                    iconWeight: 700
                                    color: applyStaticBtn.containsMouse ? Theme.m3_onPrimary : Theme.m3_onPrimaryContainer
                                }
                                Text {
                                    text: NetworkManager.ethLoading
                                        ? Translations.t("applying")
                                        : Translations.t("save_apply")
                                    font.pixelSize: 13; font.weight: Font.Black
                                    color: applyStaticBtn.containsMouse ? Theme.m3_onPrimary : Theme.m3_onPrimaryContainer
                                }
                            }

                            MouseArea {
                                id: applyStaticBtn
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                enabled: !NetworkManager.ethLoading && root.staticIp !== "" && root.staticGw !== ""
                                onClicked: NetworkManager.ethApplyStatic(root.staticIp, root.staticGw, root.staticDns)
                            }
                        }
                    }
                }
            }

            // ── زر تحديث يدوي ──
            Rectangle {
                Layout.fillWidth: true
                height: 44
                radius: refreshEthBtn.containsPress ? 12 : 22
                color: refreshEthBtn.containsMouse
                    ? Qt.alpha(Theme.m3_onSurface, 0.1)
                    : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.7)
                border.color: Qt.alpha(Theme.m3_outlineVariant, 0.35); border.width: 1
                scale: refreshEthBtn.containsPress ? 0.96 : 1.0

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
                    }
                    Text {
                        text: Translations.t("eth_refresh")
                        font.pixelSize: 13; font.weight: Font.Bold
                        color: Theme.m3_onSurface
                    }
                }

                MouseArea {
                    id: refreshEthBtn
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: NetworkManager.ethRefresh()
                }
            }
        }
    }
}