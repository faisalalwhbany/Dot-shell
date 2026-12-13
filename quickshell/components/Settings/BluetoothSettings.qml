// BluetoothSettings.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Bluetooth
import qs.themes 1.0
import qs.services
import qs.modules

Item {
    id: root
    Layout.fillWidth: true
    Layout.fillHeight: true

    readonly property bool isAr: Qt.locale().name.indexOf("ar") === 0
    function tr(arText, enText) { return isAr ? arText : enText }

    // ─── حالة التصفية والبحث ───
    property int filterMode: 0
    property string searchQuery: ""
    property string copiedMac: ""

    readonly property var allDevices: BluetoothManager.sortDevices(BluetoothManager.allDevices)
    readonly property var devices: {
        const q = searchQuery.trim().toLowerCase()
        return allDevices.filter(d => {
            if (filterMode === 1 && !d.paired) return false
            if (filterMode === 2 && !d.connected) return false
            if (q !== "") {
                const name = (d.name || "").toLowerCase()
                const addr = (d.address || "").toLowerCase()
                if (name.indexOf(q) === -1 && addr.indexOf(q) === -1) return false
            }
            return true
        })
    }

    readonly property int pairedCount: allDevices.filter(d => d.paired).length
    readonly property int connectedCount: allDevices.filter(d => d.connected).length

    // ─── عداد تنازلي للاكتشاف ───
    property int discoverableCountdown: 0
    property int discoverableTotal: 180

    Timer {
        id: discoverableTimer
        interval: 1000
        repeat: true
        running: discoverableCountdown > 0
        onTriggered: {
            discoverableCountdown = Math.max(0, discoverableCountdown - 1)
            if (discoverableCountdown === 0) stop()
        }
    }

    Timer {
        id: macCopyTimer
        interval: 1600
        onTriggered: root.copiedMac = ""
    }

    Flickable {
        id: scrollArea
        anchors.fill: parent
        contentWidth: width
        contentHeight: mainCol.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        flickableDirection: Flickable.VerticalFlick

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
            width: parent.width
            spacing: 12

            Item { height: 6 }

            // =================================================================
            // 1) بطاقة تفعيل البلوتوث الرئيسية (Primary Hero Toggle)
            // =================================================================
            ContentCard {
                cardTitle: Translations.t("bt_title")
                cardSubtitle: BluetoothManager.adapter
                              ? (BluetoothManager.adapter.name || "Bluetooth Adapter")
                              : ""
                cardIcon: BluetoothManager.enabled ? "bluetooth" : "bluetooth_disabled"
                cardBadge: BluetoothManager.enabled
                           ? (root.connectedCount > 0 ? root.connectedCount + " " + Translations.t("connected") : "ON")
                           : "OFF"
                elevated: true
                accentColor: BluetoothManager.enabled ? Theme.m3_primary : Theme.m3_outline

                SwitchOption {
                    title: Translations.t("bt_enable")
                    description: Translations.t("bt_enable_desc")
                    icon: BluetoothManager.enabled ? "󰂯" : "󰂲"
                    checked: BluetoothManager.enabled
                    onToggled: BluetoothManager.toggleBluetooth()
                }
            }

            // =================================================================
            // 2) بطاقة الجهاز المتصل حالياً (Active Connection Spotlight)
            // =================================================================
            ContentCard {
                cardTitle: Translations.t("bt_connected_device")
                cardIcon: BluetoothManager.connected ? "bluetooth_connected" : "devices"
                cardBadge: BluetoothManager.connected ? Translations.t("connected") : ""
                accentColor: Theme.m3_secondary
                elevated: BluetoothManager.connected
                visible: BluetoothManager.enabled

                Rectangle {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4
                    Layout.rightMargin: 4
                    height: 92
                    radius: 22
                    color: BluetoothManager.connected
                        ? Qt.alpha(Theme.m3_secondaryContainer, 0.55)
                        : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.42)
                    border.color: BluetoothManager.connected
                        ? Qt.alpha(Theme.m3_secondary, 0.42)
                        : Qt.alpha(Theme.m3_outlineVariant, 0.28)
                    border.width: BluetoothManager.connected ? 1.5 : 1

                    Behavior on color        { ColorAnimation { duration: 250 } }
                    Behavior on border.color { ColorAnimation { duration: 250 } }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 16
                        anchors.rightMargin: 16
                        spacing: 14

                        // حاوية أيقونة الجهاز المتصل مع حلقة نبضية
                        Item {
                            width: 56
                            height: 56

                            Rectangle {
                                anchors.fill: parent
                                radius: 20
                                visible: BluetoothManager.connected
                                color: "transparent"
                                border.color: Qt.alpha(Theme.m3_secondary, 0.35)
                                border.width: 2

                                SequentialAnimation on scale {
                                    running: BluetoothManager.connected
                                    loops: Animation.Infinite
                                    NumberAnimation { from: 0.96; to: 1.08; duration: 1100; easing.type: Easing.InOutSine }
                                    NumberAnimation { from: 1.08; to: 0.96; duration: 1100; easing.type: Easing.InOutSine }
                                }
                            }

                            Rectangle {
                                anchors.fill: parent
                                anchors.margins: 2
                                radius: 18
                                color: BluetoothManager.connected
                                    ? Theme.m3_secondary
                                    : Qt.alpha(Theme.m3_onSurface, 0.08)
                                Behavior on color { ColorAnimation { duration: 250 } }

                                MaterialSymbol {
                                    anchors.centerIn: parent
                                    icon: BluetoothManager.connected ? "bluetooth_connected" : "bluetooth_searching"
                                    size: 26
                                    filled: BluetoothManager.connected
                                    iconWeight: 600
                                    color: BluetoothManager.connected
                                        ? Theme.m3_onSecondary
                                        : Qt.alpha(Theme.m3_onSurface, 0.45)
                                }
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 5

                            Text {
                                Layout.fillWidth: true
                                text: BluetoothManager.connected
                                      ? BluetoothManager.deviceName
                                      : Translations.t("bt_no_device")
                                font.pixelSize: 16
                                font.weight: Font.Black
                                color: BluetoothManager.connected
                                       ? Theme.m3_onSecondaryContainer
                                       : Theme.m3_onSurface
                                elide: Text.ElideRight
                            }

                            // شريط الحالة والبطارية للجهاز المتصل
                            RowLayout {
                                spacing: 8
                                visible: BluetoothManager.connected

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
                                                running: BluetoothManager.connected
                                                loops: Animation.Infinite
                                                NumberAnimation { to: 0.3; duration: 750 }
                                                NumberAnimation { to: 1.0; duration: 750 }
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
                                    visible: BluetoothManager.batteryAvailable
                                    height: 22
                                    implicitWidth: battPillRow.implicitWidth + 14
                                    radius: 11
                                    color: Qt.alpha(BluetoothManager.batteryColor, 0.15)
                                    border.color: Qt.alpha(BluetoothManager.batteryColor, 0.3)
                                    border.width: 1

                                    RowLayout {
                                        id: battPillRow
                                        anchors.centerIn: parent
                                        spacing: 4

                                        Text {
                                            text: BluetoothManager.batteryIcon
                                            font.pixelSize: 13
                                            color: BluetoothManager.batteryColor
                                        }

                                        Text {
                                            text: BluetoothManager.batteryPercent + "%"
                                            font.pixelSize: 11
                                            font.weight: Font.Black
                                            color: BluetoothManager.batteryColor
                                        }
                                    }
                                }
                            }

                            Text {
                                visible: !BluetoothManager.connected
                                Layout.fillWidth: true
                                text: Translations.t("bt_no_device_hint")
                                font.pixelSize: 12
                                color: Qt.alpha(Theme.m3_onSurfaceVariant, 0.8)
                                elide: Text.ElideRight
                            }
                        }
                    }
                }
            }

            // =================================================================
            // 3) إعدادات الرؤية والإقران (Visibility & Pairing)
            // =================================================================
            ContentCard {
                cardTitle: Translations.t("bt_visibility_section")
                cardIcon: "visibility"
                cardBadge: (BluetoothManager.adapter && BluetoothManager.adapter.discoverable)
                           ? (discoverableCountdown > 0 ? discoverableCountdown + "s" : "ON")
                           : ""
                accentColor: Theme.m3_tertiary
                collapsible: true
                visible: BluetoothManager.enabled

                // ─── قابلية الاكتشاف ───
                SwitchOption {
                    title: Translations.t("bt_discoverable")
                    description: discoverableCountdown > 0
                        ? Translations.t("bt_visible_for") + " " + discoverableCountdown + " " + Translations.t("bt_seconds")
                        : (BluetoothManager.adapter && BluetoothManager.adapter.discoverable
                            ? Translations.t("bt_visible_to_nearby")
                            : Translations.t("bt_not_visible"))
                    icon: BluetoothManager.adapter && BluetoothManager.adapter.discoverable ? "󰤫" : "󰤬"
                    checked: BluetoothManager.adapter ? BluetoothManager.adapter.discoverable : false
                    onToggled: (v) => {
                        if (!BluetoothManager.adapter) return
                        BluetoothManager.adapter.discoverable = v
                        if (v) {
                            BluetoothManager.adapter.discoverableTimeout = 180
                            discoverableTotal = 180
                            discoverableCountdown = 180
                        } else {
                            discoverableCountdown = 0
                        }
                    }
                }

                // ─── شريط تقدم عداد الاكتشاف ───
                Rectangle {
                    Layout.fillWidth: true
                    Layout.leftMargin: 12
                    Layout.rightMargin: 12
                    height: 6
                    radius: 3
                    color: Qt.alpha(Theme.m3_tertiary, 0.14)
                    visible: discoverableCountdown > 0

                    Rectangle {
                        width: parent.width * Math.min(1.0, discoverableCountdown / Math.max(1, discoverableTotal))
                        height: parent.height
                        radius: 3
                        color: Theme.m3_tertiary
                        Behavior on width { NumberAnimation { duration: 1000; easing.type: Easing.Linear } }
                    }
                }

                // ─── خيار مهلة الاكتشاف ───
                Rectangle {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4
                    Layout.rightMargin: 4
                    height: 54
                    radius: 18
                    color: Qt.alpha(Theme.m3_tertiaryContainer, 0.25)
                    border.color: Qt.alpha(Theme.m3_tertiary, 0.2)
                    border.width: 1
                    visible: BluetoothManager.adapter && BluetoothManager.adapter.discoverable

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 14
                        anchors.rightMargin: 10
                        spacing: 8

                        MaterialSymbol {
                            icon: "timer"
                            size: 18
                            filled: true
                            color: Theme.m3_tertiary
                        }

                        Text {
                            Layout.fillWidth: true
                            text: Translations.t("bt_visibility_duration")
                            font.pixelSize: 13
                            font.weight: Font.DemiBold
                            color: Theme.m3_onSurface
                            elide: Text.ElideRight
                        }

                        Repeater {
                            model: [
                                { labelKey: "bt_duration_2m", secs: 120 },
                                { labelKey: "bt_duration_5m", secs: 300 },
                                { labelKey: "bt_duration_always", secs: 0 }
                            ]
                            delegate: Rectangle {
                                id: durChip
                                required property var modelData
                                readonly property bool selected: BluetoothManager.adapter && BluetoothManager.adapter.discoverableTimeout === modelData.secs

                                height: 34
                                Layout.preferredWidth: 74
                                radius: durMouse.containsPress ? 10 : 17
                                scale: durMouse.containsPress ? 0.94 : 1.0
                                color: selected
                                    ? Theme.m3_tertiary
                                    : (durMouse.containsMouse ? Qt.alpha(Theme.m3_tertiary, 0.18) : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.7))

                                Behavior on color  { ColorAnimation { duration: 150 } }
                                Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                                Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                                Text {
                                    id: timeLabel
                                    anchors.centerIn: parent
                                    text: Translations.t(durChip.modelData.labelKey)
                                    font.pixelSize: 11
                                    font.weight: durChip.selected ? Font.Black : Font.DemiBold
                                    color: durChip.selected ? Theme.m3_onTertiary : Theme.m3_onSurfaceVariant
                                }

                                MouseArea {
                                    id: durMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        if (BluetoothManager.adapter) {
                                            BluetoothManager.adapter.discoverableTimeout = durChip.modelData.secs
                                            discoverableTotal = durChip.modelData.secs > 0 ? durChip.modelData.secs : 180
                                            discoverableCountdown = durChip.modelData.secs === 0 ? 0 : durChip.modelData.secs
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // ─── قابلية الإقران ───
                SwitchOption {
                    title: Translations.t("bt_pairable")
                    description: Translations.t("bt_pairable_desc")
                    icon: "󰾲"
                    checked: BluetoothManager.adapter ? BluetoothManager.adapter.pairable : false
                    onToggled: (v) => { if (BluetoothManager.adapter) BluetoothManager.adapter.pairable = v }
                }
            }

            // =================================================================
            // 4) قائمة الأجهزة والمسح (Devices & Discovery)
            // =================================================================
            ContentCard {
                cardTitle: Translations.t("bt_available")
                cardIcon: "radar"
                cardBadge: String(root.devices.length)
                accentColor: Theme.m3_primary
                contentSpacing: 10
                visible: BluetoothManager.enabled

                // ─── صف المسح والبحث السريع (متساوي التوازن) ───
                RowLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4
                    Layout.rightMargin: 4
                    spacing: 10

                    // زر المسح التعبيري بعرض متناسق
                    Rectangle {
                        id: scanPill
                        height: 46
                        Layout.preferredWidth: Math.max(176, scanRow.implicitWidth + 32)
                        radius: scanMouse.containsPress ? 14 : 23
                        scale: scanMouse.containsPress ? 0.96 : 1.0
                        color: BluetoothManager.discovering
                            ? Theme.m3_primary
                            : (scanMouse.containsMouse ? Theme.m3_primaryContainer : Qt.alpha(Theme.m3_primaryContainer, 0.78))
                        border.color: Qt.alpha(Theme.m3_primary, 0.45)
                        border.width: 1

                        Behavior on color  { ColorAnimation { duration: 180 } }
                        Behavior on radius { NumberAnimation { duration: 220; easing.type: Easing.OutBack } }
                        Behavior on scale  { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }

                        RowLayout {
                            id: scanRow
                            anchors.centerIn: parent
                            spacing: 8

                            MaterialSymbol {
                                icon: BluetoothManager.discovering ? "stop_circle" : "refresh"
                                size: 19
                                filled: BluetoothManager.discovering
                                iconWeight: 600
                                color: BluetoothManager.discovering ? Theme.m3_onPrimary : Theme.m3_onPrimaryContainer

                                RotationAnimator on rotation {
                                    running: BluetoothManager.discovering
                                    from: 0; to: 360; duration: 1300
                                    loops: Animation.Infinite
                                }
                            }

                            Text {
                                text: BluetoothManager.discovering
                                      ? Translations.t("bt_scanning")
                                      : Translations.t("bt_scan_new")
                                font.pixelSize: 13
                                font.weight: Font.Black
                                color: BluetoothManager.discovering ? Theme.m3_onPrimary : Theme.m3_onPrimaryContainer
                            }
                        }

                        MouseArea {
                            id: scanMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: BluetoothManager.discovering
                                       ? BluetoothManager.stopDiscovery()
                                       : BluetoothManager.startDiscovery()
                        }
                    }

                    // حقل البحث عن الأجهزة
                    Rectangle {
                        Layout.fillWidth: true
                        height: 46
                        radius: 23
                        color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.55)
                        border.color: devSearchInput.activeFocus ? Theme.m3_primary : Qt.alpha(Theme.m3_outlineVariant, 0.35)
                        border.width: devSearchInput.activeFocus ? 1.5 : 1

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 14
                            anchors.rightMargin: 10
                            spacing: 8

                            MaterialSymbol {
                                icon: "search"
                                size: 18
                                color: devSearchInput.activeFocus ? Theme.m3_primary : Theme.m3_onSurfaceVariant
                            }

                            TextInput {
                                id: devSearchInput
                                Layout.fillWidth: true
                                verticalAlignment: TextInput.AlignVCenter
                                color: Theme.m3_onSurface
                                font.pixelSize: 12
                                text: root.searchQuery
                                clip: true
                                onTextChanged: root.searchQuery = text

                                Text {
                                    visible: devSearchInput.text.length === 0
                                    text: root.tr("ابحث بالاسم أو عنوان MAC...", "Filter by name or MAC...")
                                    color: Qt.alpha(Theme.m3_onSurfaceVariant, 0.55)
                                    font.pixelSize: 12
                                    anchors.verticalCenter: parent.verticalCenter
                                    anchors.left: root.isAr ? undefined : parent.left
                                    anchors.right: root.isAr ? parent.right : undefined
                                }
                            }

                            Rectangle {
                                visible: root.searchQuery !== ""
                                width: 26; height: 26; radius: 13
                                color: Qt.alpha(Theme.m3_onSurface, 0.1)
                                MaterialSymbol {
                                    anchors.centerIn: parent
                                    icon: "close"
                                    size: 14
                                    color: Theme.m3_onSurface
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: { devSearchInput.text = ""; root.searchQuery = "" }
                                }
                            }
                        }
                    }
                }

                // ─── تبويبات الفلتر (Segmented Pill Bar متساوية الأعمدة) ───
                Rectangle {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4
                    Layout.rightMargin: 4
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
                                { labelKey: "bt_filter_all",       icon: "bluetooth",           mode: 0, count: root.allDevices.length },
                                { labelKey: "bt_filter_paired",    icon: "link",                mode: 1, count: root.pairedCount },
                                { labelKey: "bt_filter_connected", icon: "bluetooth_connected", mode: 2, count: root.connectedCount }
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

                                Behavior on color  { ColorAnimation { duration: 160 } }
                                Behavior on radius { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                                Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                                RowLayout {
                                    anchors.centerIn: parent
                                    spacing: 6

                                    MaterialSymbol {
                                        icon: filterTab.modelData.icon
                                        size: 16
                                        filled: filterTab.active
                                        iconWeight: filterTab.active ? 600 : 400
                                        color: filterTab.active
                                            ? Theme.m3_onSecondaryContainer
                                            : Theme.m3_onSurfaceVariant
                                    }

                                    Text {
                                        text: Translations.t(filterTab.modelData.labelKey)
                                        font.pixelSize: 12
                                        font.weight: filterTab.active ? Font.Black : Font.DemiBold
                                        color: filterTab.active
                                            ? Theme.m3_onSecondaryContainer
                                            : Theme.m3_onSurfaceVariant
                                    }

                                    Rectangle {
                                        height: 18
                                        implicitWidth: Math.max(20, tabCntTxt.implicitWidth + 10)
                                        radius: 9
                                        color: filterTab.active
                                            ? Qt.alpha(Theme.m3_secondary, 0.2)
                                            : Qt.alpha(Theme.m3_onSurface, 0.08)

                                        Text {
                                            id: tabCntTxt
                                            anchors.centerIn: parent
                                            text: filterTab.modelData.count
                                            font.pixelSize: 10
                                            font.weight: Font.Black
                                            color: filterTab.active
                                                ? Theme.m3_onSecondaryContainer
                                                : Theme.m3_onSurfaceVariant
                                        }
                                    }
                                }

                                MouseArea {
                                    id: tabMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.filterMode = filterTab.modelData.mode
                                }
                            }
                        }
                    }
                }

                // ─── حالة فراغ تعبيرية ───
                Rectangle {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4
                    Layout.rightMargin: 4
                    height: 112
                    radius: 20
                    color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.32)
                    border.color: Qt.alpha(Theme.m3_outlineVariant, 0.25)
                    border.width: 1
                    visible: root.devices.length === 0

                    ColumnLayout {
                        anchors.centerIn: parent
                        spacing: 8

                        Rectangle {
                            Layout.alignment: Qt.AlignHCenter
                            width: 44; height: 44; radius: 16
                            color: Qt.alpha(Theme.m3_primary, 0.1)

                            MaterialSymbol {
                                anchors.centerIn: parent
                                icon: BluetoothManager.discovering ? "bluetooth_searching" : "bluetooth_disabled"
                                size: 22
                                color: Theme.m3_primary
                            }
                        }

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: root.filterMode === 0
                                ? Translations.t("bt_empty_all")
                                : (root.filterMode === 1
                                    ? Translations.t("bt_empty_paired")
                                    : Translations.t("bt_empty_connected"))
                            font.pixelSize: 13
                            font.weight: Font.DemiBold
                            color: Theme.m3_onSurfaceVariant
                        }
                    }
                }

                // ─── قائمة الأجهزة (ExpandableCard) ───
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4
                    Layout.rightMargin: 4
                    spacing: 8
                    visible: root.devices.length > 0

                    Repeater {
                        model: root.devices

                        delegate: ExpandableCard {
                            id: btCard
                            required property var modelData
                            width: parent.width
                            useCustomHeader: true
                            radius: 20

                            color: modelData.connected
                                ? Qt.alpha(Theme.m3_secondaryContainer, 0.42)
                                : (btCard.expanded
                                   ? Qt.alpha(Theme.m3_primaryContainer, 0.34)
                                   : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.48))
                            border.color: modelData.connected
                                ? Qt.alpha(Theme.m3_secondary, 0.42)
                                : (btCard.expanded
                                   ? Qt.alpha(Theme.m3_primary, 0.38)
                                   : Qt.alpha(Theme.m3_outlineVariant, 0.28))

                            // ── الرأس المخصص بمحاذاة عمودية منتظمة ──
                            customHeaderComponent: Component {
                                Rectangle {
                                    width: btCard.width
                                    height: 68
                                    color: "transparent"
                                    radius: 20

                                    Rectangle {
                                        anchors.fill: parent
                                        radius: 20
                                        color: rowMouse.containsMouse ? Qt.alpha(Theme.m3_onSurface, 0.05) : "transparent"
                                        Behavior on color { ColorAnimation { duration: 150 } }
                                    }

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: 14
                                        anchors.rightMargin: 14
                                        spacing: 14

                                        // 1) حاوية أيقونة الجهاز (عرض ثابت)
                                        Rectangle {
                                            Layout.preferredWidth: 44
                                            Layout.preferredHeight: 44
                                            radius: 15
                                            color: btCard.modelData.connected
                                                ? Theme.m3_secondary
                                                : (btCard.modelData.paired
                                                   ? Qt.alpha(Theme.m3_primary, 0.14)
                                                   : Qt.alpha(Theme.m3_onSurface, 0.08))
                                            Behavior on color { ColorAnimation { duration: 180 } }

                                            Text {
                                                anchors.centerIn: parent
                                                text: BluetoothManager.getDeviceIcon(btCard.modelData)
                                                font.pixelSize: 20
                                                color: btCard.modelData.connected
                                                    ? Theme.m3_onSecondary
                                                    : (btCard.modelData.paired
                                                       ? Theme.m3_primary
                                                       : Theme.m3_onSurfaceVariant)
                                                Behavior on color { ColorAnimation { duration: 180 } }
                                            }
                                        }

                                        // 2) عمود معلومات الجهاز (يملأ المساحة المتبقية لدفع الأزرار لخط عمودي واحد)
                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            spacing: 3

                                            RowLayout {
                                                Layout.fillWidth: true
                                                spacing: 6

                                                Text {
                                                    Layout.maximumWidth: 280
                                                    text: btCard.modelData.name || Translations.t("unknown")
                                                    font.pixelSize: 14
                                                    font.weight: btCard.modelData.connected ? Font.Black : Font.Bold
                                                    color: Theme.m3_onSurface
                                                    elide: Text.ElideRight
                                                }

                                                // ── شارة موثوق ──
                                                Rectangle {
                                                    visible: btCard.modelData.trusted
                                                    implicitWidth: trustLbl.implicitWidth + 12
                                                    height: 18
                                                    radius: 9
                                                    color: Qt.alpha(Theme.m3_tertiary, 0.16)
                                                    border.color: Qt.alpha(Theme.m3_tertiary, 0.3)
                                                    border.width: 1

                                                    Text {
                                                        id: trustLbl
                                                        anchors.centerIn: parent
                                                        text: Translations.t("bt_trusted")
                                                        font.pixelSize: 9
                                                        font.weight: Font.Black
                                                        color: Theme.m3_tertiary
                                                    }
                                                }

                                                // ── شارة محظور ──
                                                Rectangle {
                                                    visible: btCard.modelData.blocked
                                                    implicitWidth: blockLbl.implicitWidth + 12
                                                    height: 18
                                                    radius: 9
                                                    color: Qt.alpha(Theme.m3_error, 0.16)
                                                    border.color: Qt.alpha(Theme.m3_error, 0.3)
                                                    border.width: 1

                                                    Text {
                                                        id: blockLbl
                                                        anchors.centerIn: parent
                                                        text: Translations.t("bt_blocked")
                                                        font.pixelSize: 9
                                                        font.weight: Font.Black
                                                        color: Theme.m3_error
                                                    }
                                                }

                                                Item { Layout.fillWidth: true }
                                            }

                                            RowLayout {
                                                spacing: 6

                                                Text {
                                                    text: BluetoothManager.getDeviceStatus(btCard.modelData)
                                                    font.pixelSize: 11
                                                    font.weight: btCard.modelData.connected ? Font.Bold : Font.Medium
                                                    color: btCard.modelData.connected
                                                        ? Theme.m3_secondary
                                                        : Theme.m3_onSurfaceVariant
                                                }

                                                Rectangle {
                                                    visible: btCard.modelData.connected && (btCard.modelData.batteryAvailable ?? false)
                                                    width: 1; height: 11
                                                    color: Qt.alpha(Theme.m3_outline, 0.35)
                                                }

                                                Text {
                                                    visible: btCard.modelData.connected && (btCard.modelData.batteryAvailable ?? false)
                                                    text: BluetoothManager.getDeviceBatteryIcon(btCard.modelData)
                                                    font.pixelSize: 13
                                                    color: BluetoothManager.getDeviceBatteryColor(btCard.modelData)
                                                }

                                                Text {
                                                    visible: btCard.modelData.connected && (btCard.modelData.batteryAvailable ?? false)
                                                    text: BluetoothManager.getDeviceBatteryPercent(btCard.modelData) + "%"
                                                    font.pixelSize: 11
                                                    font.weight: Font.Black
                                                    color: BluetoothManager.getDeviceBatteryColor(btCard.modelData)
                                                }
                                            }
                                        }

                                        // 3) حاوية زر الإجراء الموحدة العرض (108px) لضمان المحاذاة العمودية
                                        Item {
                                            Layout.preferredWidth: 108
                                            Layout.preferredHeight: 36

                                            // مؤشر التحميل
                                            Rectangle {
                                                anchors.fill: parent
                                                radius: 18
                                                visible: BluetoothManager.isDeviceBusy(btCard.modelData)
                                                color: Qt.alpha(Theme.m3_primary, 0.12)

                                                MaterialSymbol {
                                                    anchors.centerIn: parent
                                                    icon: "progress_activity"
                                                    size: 20
                                                    color: Theme.m3_primary
                                                    RotationAnimator on rotation {
                                                        running: BluetoothManager.isDeviceBusy(btCard.modelData)
                                                        from: 0; to: 360; duration: 950
                                                        loops: Animation.Infinite
                                                    }
                                                }
                                            }

                                            // زر الاتصال / الفصل / الإقران
                                            Rectangle {
                                                anchors.fill: parent
                                                visible: !BluetoothManager.isDeviceBusy(btCard.modelData)
                                                radius: actBtn.containsPress ? 11 : 18
                                                scale: actBtn.containsPress ? 0.94 : 1.0
                                                color: btCard.modelData.connected
                                                    ? (actBtn.containsMouse ? Theme.m3_error : Qt.alpha(Theme.m3_error, 0.14))
                                                    : (actBtn.containsMouse ? Theme.m3_primary : Theme.m3_primaryContainer)
                                                border.color: btCard.modelData.connected
                                                    ? Qt.alpha(Theme.m3_error, 0.35)
                                                    : Qt.alpha(Theme.m3_primary, 0.35)
                                                border.width: 1

                                                Behavior on color  { ColorAnimation { duration: 150 } }
                                                Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                                                Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                                                RowLayout {
                                                    anchors.centerIn: parent
                                                    spacing: 5

                                                    MaterialSymbol {
                                                        icon: btCard.modelData.connected
                                                            ? "link_off"
                                                            : (btCard.modelData.paired ? "link" : "add_link")
                                                        size: 15
                                                        iconWeight: 600
                                                        color: btCard.modelData.connected
                                                            ? (actBtn.containsMouse ? Theme.m3_onError : Theme.m3_error)
                                                            : (actBtn.containsMouse ? Theme.m3_onPrimary : Theme.m3_onPrimaryContainer)
                                                    }

                                                    Text {
                                                        id: actLbl
                                                        text: btCard.modelData.connected
                                                            ? Translations.t("disconnect")
                                                            : (btCard.modelData.paired
                                                                ? Translations.t("bt_connect")
                                                                : Translations.t("bt_pair"))
                                                        font.pixelSize: 12
                                                        font.weight: Font.Black
                                                        color: btCard.modelData.connected
                                                            ? (actBtn.containsMouse ? Theme.m3_onError : Theme.m3_error)
                                                            : (actBtn.containsMouse ? Theme.m3_onPrimary : Theme.m3_onPrimaryContainer)
                                                    }
                                                }

                                                MouseArea {
                                                    id: actBtn
                                                    anchors.fill: parent
                                                    hoverEnabled: true
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: BluetoothManager.toggleDevice(btCard.modelData)
                                                }
                                            }
                                        }

                                        // 4) حاوية سهم التوسيع الثابتة (32px) للحفاظ على توازن الصفوف حتى لو لم يكن الجهاز مقترناً
                                        Rectangle {
                                            Layout.preferredWidth: 32
                                            Layout.preferredHeight: 32
                                            radius: 16
                                            opacity: btCard.modelData.paired ? 1.0 : 0.0
                                            color: btCard.expanded
                                                ? Qt.alpha(Theme.m3_primary, 0.16)
                                                : (rowMouse.containsMouse && btCard.modelData.paired ? Qt.alpha(Theme.m3_onSurface, 0.06) : "transparent")

                                            MaterialSymbol {
                                                anchors.centerIn: parent
                                                icon: "expand_more"
                                                size: 18
                                                iconWeight: 600
                                                color: btCard.expanded ? Theme.m3_primary : Theme.m3_onSurfaceVariant
                                                rotation: btCard.expanded ? 180 : 0
                                                Behavior on color    { ColorAnimation { duration: 200 } }
                                                Behavior on rotation { NumberAnimation { duration: 320; easing.type: Easing.OutBack } }
                                            }
                                        }
                                    }

                                    MouseArea {
                                        id: rowMouse
                                        anchors.fill: parent
                                        z: -1
                                        hoverEnabled: true
                                        cursorShape: btCard.modelData.paired ? Qt.PointingHandCursor : Qt.ArrowCursor
                                        onClicked: {
                                            if (btCard.modelData.paired) {
                                                btCard.expanded = !btCard.expanded
                                                btCard.toggled(btCard.expanded)
                                            }
                                        }
                                    }
                                }
                            }

                            // ── المحتوى الموسع (شبكة أزرار متساوية ومنتظمة) ──
                            ColumnLayout {
                                Layout.fillWidth: true
                                Layout.leftMargin: 14
                                Layout.rightMargin: 14
                                Layout.bottomMargin: 8
                                spacing: 10

                                Rectangle {
                                    Layout.fillWidth: true
                                    height: 1
                                    color: Qt.alpha(Theme.m3_outlineVariant, 0.25)
                                }

                                GridLayout {
                                    Layout.fillWidth: true
                                    columns: 4
                                    columnSpacing: 8
                                    rowSpacing: 8

                                    // 1) زر نسخ عنوان MAC
                                    Rectangle {
                                        Layout.fillWidth: true
                                        Layout.preferredWidth: 1
                                        height: 38
                                        radius: macBtn.containsPress ? 11 : 19
                                        scale: macBtn.containsPress ? 0.95 : 1.0
                                        color: root.copiedMac === (btCard.modelData.address ?? "")
                                            ? Qt.alpha(Theme.m3_primary, 0.22)
                                            : (macBtn.containsMouse ? Qt.alpha(Theme.m3_onSurface, 0.1) : Qt.alpha(Theme.m3_onSurface, 0.06))
                                        border.color: root.copiedMac === (btCard.modelData.address ?? "")
                                            ? Qt.alpha(Theme.m3_primary, 0.4)
                                            : "transparent"
                                        border.width: 1

                                        Behavior on color  { ColorAnimation { duration: 150 } }
                                        Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                                        Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                                        RowLayout {
                                            anchors.centerIn: parent
                                            spacing: 5

                                            MaterialSymbol {
                                                icon: root.copiedMac === (btCard.modelData.address ?? "") ? "check" : "content_copy"
                                                size: 14
                                                color: root.copiedMac === (btCard.modelData.address ?? "")
                                                    ? Theme.m3_primary
                                                    : Theme.m3_onSurfaceVariant
                                            }

                                            Text {
                                                text: root.copiedMac === (btCard.modelData.address ?? "")
                                                    ? root.tr("تم النسخ", "Copied")
                                                    : (btCard.modelData.address ?? "")
                                                font.pixelSize: 11
                                                font.weight: Font.DemiBold
                                                color: root.copiedMac === (btCard.modelData.address ?? "")
                                                    ? Theme.m3_primary
                                                    : Theme.m3_onSurfaceVariant
                                                font.family: root.copiedMac === (btCard.modelData.address ?? "") ? Appearance.fontchang : "monospace"
                                                elide: Text.ElideMiddle
                                            }
                                        }

                                        MouseArea {
                                            id: macBtn
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: {
                                                const addr = btCard.modelData.address ?? ""
                                                if (addr !== "") {
                                                    Quickshell.execDetached(["wl-copy", addr])
                                                    root.copiedMac = addr
                                                    macCopyTimer.restart()
                                                }
                                            }
                                        }
                                    }

                                    // 2) زر ثقة / إلغاء ثقة
                                    Rectangle {
                                        Layout.fillWidth: true
                                        Layout.preferredWidth: 1
                                        height: 38
                                        radius: trustActBtn.containsPress ? 11 : 19
                                        scale: trustActBtn.containsPress ? 0.95 : 1.0
                                        color: btCard.modelData.trusted
                                            ? Theme.m3_tertiaryContainer
                                            : (trustActBtn.containsMouse ? Qt.alpha(Theme.m3_tertiary, 0.2) : Qt.alpha(Theme.m3_tertiary, 0.1))
                                        border.color: Qt.alpha(Theme.m3_tertiary, btCard.modelData.trusted ? 0.45 : 0.22)
                                        border.width: 1

                                        Behavior on color  { ColorAnimation { duration: 150 } }
                                        Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                                        Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                                        RowLayout {
                                            anchors.centerIn: parent
                                            spacing: 5

                                            MaterialSymbol {
                                                icon: btCard.modelData.trusted ? "verified_user" : "shield"
                                                size: 15
                                                filled: btCard.modelData.trusted
                                                color: btCard.modelData.trusted ? Theme.m3_onTertiaryContainer : Theme.m3_tertiary
                                            }

                                            Text {
                                                text: btCard.modelData.trusted
                                                    ? Translations.t("bt_untrust")
                                                    : Translations.t("bt_trust")
                                                font.pixelSize: 12
                                                font.weight: Font.Bold
                                                color: btCard.modelData.trusted ? Theme.m3_onTertiaryContainer : Theme.m3_tertiary
                                            }
                                        }

                                        MouseArea {
                                            id: trustActBtn
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: btCard.modelData.trusted = !btCard.modelData.trusted
                                        }
                                    }

                                    // 3) زر حظر / رفع الحظر
                                    Rectangle {
                                        Layout.fillWidth: true
                                        Layout.preferredWidth: 1
                                        height: 38
                                        radius: blockActBtn.containsPress ? 11 : 19
                                        scale: blockActBtn.containsPress ? 0.95 : 1.0
                                        color: btCard.modelData.blocked
                                            ? Qt.alpha(Theme.m3_error, 0.24)
                                            : (blockActBtn.containsMouse ? Qt.alpha(Theme.m3_error, 0.18) : Qt.alpha(Theme.m3_error, 0.09))
                                        border.color: Qt.alpha(Theme.m3_error, 0.25)
                                        border.width: 1

                                        Behavior on color  { ColorAnimation { duration: 150 } }
                                        Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                                        Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                                        RowLayout {
                                            anchors.centerIn: parent
                                            spacing: 5

                                            MaterialSymbol {
                                                icon: btCard.modelData.blocked ? "check_circle" : "block"
                                                size: 15
                                                color: Theme.m3_error
                                            }

                                            Text {
                                                text: btCard.modelData.blocked
                                                    ? Translations.t("bt_unblock")
                                                    : Translations.t("bt_block")
                                                font.pixelSize: 12
                                                font.weight: Font.Bold
                                                color: Theme.m3_error
                                            }
                                        }

                                        MouseArea {
                                            id: blockActBtn
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: btCard.modelData.blocked = !btCard.modelData.blocked
                                        }
                                    }

                                    // 4) زر نسيان الجهاز
                                    Rectangle {
                                        Layout.fillWidth: true
                                        Layout.preferredWidth: 1
                                        height: 38
                                        radius: forgetBtn.containsPress ? 11 : 19
                                        scale: forgetBtn.containsPress ? 0.95 : 1.0
                                        color: forgetBtn.containsMouse
                                            ? Theme.m3_error
                                            : Qt.alpha(Theme.m3_error, 0.12)
                                        border.color: Qt.alpha(Theme.m3_error, 0.35)
                                        border.width: 1

                                        Behavior on color  { ColorAnimation { duration: 150 } }
                                        Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                                        Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                                        RowLayout {
                                            anchors.centerIn: parent
                                            spacing: 5

                                            MaterialSymbol {
                                                icon: "delete_forever"
                                                size: 16
                                                color: forgetBtn.containsMouse ? Theme.m3_onError : Theme.m3_error
                                            }

                                            Text {
                                                text: Translations.t("bt_forget")
                                                font.pixelSize: 12
                                                font.weight: Font.Black
                                                color: forgetBtn.containsMouse ? Theme.m3_onError : Theme.m3_error
                                            }
                                        }

                                        MouseArea {
                                            id: forgetBtn
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: {
                                                btCard.modelData.forget()
                                                btCard.expanded = false
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }

            Item { height: 24 }
        }
    }
}