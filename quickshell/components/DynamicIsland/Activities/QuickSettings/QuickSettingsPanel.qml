// QuickSettingsPanel.qml
import QtQuick
import QtQuick.Layouts
import Quickshell.Networking
import Quickshell.Services.UPower
import qs.themes 1.0
import qs.services
import qs.modules
import qs.components.controlcenter
import qs.components.DynamicIsland.Activities.QuickSettings

Item {
    id: root

    // ── أبعاد صريحة ومضمونة تمنع انهيار الارتفاع إلى 0 ──
    implicitWidth: 500
    implicitHeight: Math.max(420, root.stackHeight + 130)

    // ── الاتصال المباشر بخدمة الإعدادات (Singleton) ──
    readonly property var controls: QuickSettingsService
    readonly property bool editMode: QuickSettingsService.editMode
    readonly property var order: QuickSettingsService.tileOrder
    readonly property var sizes: QuickSettingsService.tileSizes
    readonly property var allTileDefs: QuickSettingsService.tileDefs
    readonly property var availableTiles: root.allTileDefs.filter(k => root.order.indexOf(k) < 0)

    // ── خاصية توافقية للمكونات الفرعية التي تقرأ من root.activity.meta ──
    readonly property var activity: ({
        meta: {
            controls: QuickSettingsService,
            editMode: QuickSettingsService.editMode,
            tileOrder: QuickSettingsService.tileOrder,
            tileSizes: QuickSettingsService.tileSizes,
            tileDefs: QuickSettingsService.tileDefs,
            containerOrder: QuickSettingsService.containerOrder,
            containerSizes: QuickSettingsService.containerSizes,
            colorCopiedTick: QuickSettingsService.colorCopiedTick,
            lastColor: QuickSettingsService.lastColor,
            isPickingColor: QuickSettingsService.isPickingColor,
            isTakingScreenshot: QuickSettingsService.isTakingScreenshot,
            recordingActive: QuickSettingsService.recordingActive,
            kbdBacklightLevel: QuickSettingsService.kbdBacklightLevel,
            kbdBacklightMaxLevel: QuickSettingsService.kbdBacklightMaxLevel,
            kbdBacklightAuto: QuickSettingsService.kbdBacklightAuto,
            airplaneModeEnabled: QuickSettingsService.airplaneModeEnabled,
            hotspotActive: QuickSettingsService.hotspotActive,
            hotspotBusy: QuickSettingsService.hotspotBusy,
            hotspotClients: QuickSettingsService.hotspotClients,
            hotspotError: QuickSettingsService.hotspotError,
            hotspotSsid: QuickSettingsService.hotspotSettings.ssid,
            hotspotPassword: QuickSettingsService.hotspotSettings.password,
            hotspotBand: QuickSettingsService.hotspotSettings.band
        }
    })

    // ── دالة تحديد أيقونة الواي فاي ──
    function getWifiMaterialIcon() {
        if (NetworkManager.ethConnected) return "lan"
        if (!Networking.wifiEnabled) return "wifi_off"
        if (!NetworkManager.connected) return "wifi_find"
        const s = NetworkManager.strength ?? 0
        if (s > 75) return "wifi"
        if (s > 50) return "network_wifi_3_bar"
        if (s > 25) return "network_wifi_2_bar"
        if (s > 0) return "network_wifi_1_bar"
        return "wifi_off"
    }

    // ── حساب تخطيط الـ 4 أعمدة ──
    function computeLayout(orderArray, sizesMap) {
        let layout = []
        let col = 0, row = 0
        if (!orderArray) return layout
        for (const key of orderArray) {
            let span = Math.min(4, Math.max(1, (sizesMap && sizesMap[key]) ? sizesMap[key] : 1))
            if (col + span > 4) { col = 0; row++ }
            layout.push({ key: key, col: col, row: row, span: span })
            col += span
            if (col >= 4) { col = 0; row++ }
        }
        return layout
    }

    // ── متوافقة مع استدعاء tileRenderer.tileDefFor(modelData, qsRoot) ──
    function tileDefFor(key, qsRootRef) {
        const targetRoot = qsRootRef || root
        switch (key) {
        case "network": {
            const connectedWifi = NetworkManager.adapter?.networks?.values?.find(n => n.connected)
            const netLabel = NetworkManager.ethConnected
                ? "شبكة سلكية"
                : (connectedWifi?.name ? connectedWifi.name : (NetworkManager.connected ? "متصلة" : "الشبكة"))
            return {
                icon: root.getWifiMaterialIcon(),
                label: netLabel,
                active: NetworkManager.connected || NetworkManager.ethConnected,
                connected: NetworkManager.connected || NetworkManager.ethConnected,
                onTap: () => QuickSettingsService.toggleWifi(),
                hasSettings: true,
                onOpenSettings: () => targetRoot.openMenu("network")
            }
        }
        case "bluetooth": {
            const btIcon = !BluetoothManager.enabled
                ? "bluetooth_disabled"
                : (BluetoothManager.connected ? "bluetooth_connected" : "bluetooth")
            return {
                icon: btIcon,
                label: BluetoothManager.connected ? (BluetoothManager.connectedDevice?.name ?? "بلوتوث") : (BluetoothManager.enabled ? "بلوتوث" : "مُعطَّل"),
                active: BluetoothManager.enabled,
                connected: BluetoothManager.connected,
                onTap: () => QuickSettingsService.toggleBluetooth(),
                hasSettings: true,
                onOpenSettings: () => targetRoot.openMenu("bluetooth")
            }
        }
        case "dnd":
            return {
                icon: NotificationService.isSilent ? "do_not_disturb_on" : "do_not_disturb_off",
                label: "عدم الإزعاج",
                active: NotificationService.isSilent,
                connected: false,
                onTap: () => { NotificationService.isSilent = !NotificationService.isSilent },
                hasSettings: false
            }
        case "nightlight":
            return {
                icon: ScreenService.nightModeEnabled ? "bedtime" : "bedtime_off",
                label: "إضاءة ليلية",
                active: ScreenService.nightModeEnabled,
                connected: false,
                onTap: () => { ScreenService.nightModeEnabled = !ScreenService.nightModeEnabled },
                hasSettings: false
            }
        case "darkmode":
            return {
                icon: MaterialColors.isDark ? "dark_mode" : "light_mode",
                label: "المظهر",
                active: MaterialColors.isDark,
                connected: false,
                onTap: () => QuickSettingsService.toggleDarkMode(),
                hasSettings: false
            }
        case "recording": {
            const isRec = QuickSettingsService.recordingActive
            return {
                icon: isRec ? "screen_record" : "radio_button_checked",
                label: isRec ? "يسجّل..." : "تسجيل",
                active: isRec,
                connected: false,
                onTap: () => QuickSettingsService.toggleRecording(),
                hasSettings: true,
                onOpenSettings: () => targetRoot.openMenu("recording")
            }
        }
        case "screenshot":
            return {
                icon: "screenshot_region",
                label: "لقطة شاشة",
                active: QuickSettingsService.isTakingScreenshot,
                connected: false,
                onTap: () => QuickSettingsService.takeScreenshot(),
                hasSettings: false
            }
        case "colorpicker": {
            const picking = QuickSettingsService.isPickingColor
            return {
                icon: picking ? "colorize" : "palette",
                label: picking ? "انقر على لون..." : QuickSettingsService.lastColor,
                active: picking,
                connected: false,
                onTap: () => QuickSettingsService.pickColor(),
                hasSettings: false
            }
        }
        case "keyboard": {
            const kbdLevel = QuickSettingsService.kbdBacklightLevel
            const kbdMax = QuickSettingsService.kbdBacklightMaxLevel
            const kbdAuto = QuickSettingsService.kbdBacklightAuto
            const isActive = kbdAuto || kbdLevel > 0

            return {
                icon: isActive ? "keyboard" : "keyboard_off",
                badgeIcon: kbdAuto ? "brightness_auto" : "",
                label: kbdMax > 0
                    ? (kbdAuto ? "تلقائي" : (kbdLevel > 0 ? "لوحة المفاتيح " + kbdLevel + "/" + kbdMax : "لوحة المفاتيح"))
                    : "غير مدعومة",
                active: isActive,
                connected: false,
                onTap: () => QuickSettingsService.toggleKbdBacklight(),
                hasSettings: kbdMax > 0,
                onOpenSettings: () => targetRoot.openMenu("keyboard")
            }
        }
        case "airplane": {
            const airplaneOn = QuickSettingsService.airplaneModeEnabled
            return {
                icon: "flight",
                label: "وضع الطيران",
                active: airplaneOn,
                connected: false,
                onTap: () => QuickSettingsService.toggleAirplaneMode(),
                hasSettings: false
            }
        }
        case "hotspot": {
            const on = QuickSettingsService.hotspotActive
            const busy = QuickSettingsService.hotspotBusy
            return {
                icon: on ? "wifi_tethering" : "wifi_tethering_off",
                label: on ? (QuickSettingsService.hotspotSettings.ssid ?? "Hotspot") : "نقطة الاتصال",
                subLabel: busy ? "…"
                        : on ? ((QuickSettingsService.hotspotClients ?? 0) + " جهاز")
                        : (QuickSettingsService.hotspotError ?? ""),
                active: on,
                connected: on,
                onTap: () => QuickSettingsService.toggleHotspot(),
                hasSettings: true,
                onOpenSettings: () => targetRoot.openMenu("hotspot")
            }
        }
        case "battery": {
            const pct = Math.round(BatteryManager.percentage)
            const charging = BatteryManager.isCharging
            const isFull = BatteryManager.isFullyCharged

            const stateText = charging ? "قيد الشحن"
                            : isFull ? "ممتلئة"
                            : "على البطارية"

            let batIcon = "battery_full"
            if (isFull) batIcon = "battery_full"
            else if (charging) {
                if (pct >= 90) batIcon = "battery_charging_full"
                else if (pct >= 80) batIcon = "battery_charging_90"
                else if (pct >= 60) batIcon = "battery_charging_80"
                else if (pct >= 50) batIcon = "battery_charging_60"
                else if (pct >= 30) batIcon = "battery_charging_50"
                else if (pct >= 20) batIcon = "battery_charging_30"
                else batIcon = "battery_charging_20"
            } else if (BatteryManager.isCritical || pct <= 10) batIcon = "battery_alert"
            else if (pct >= 95) batIcon = "battery_full"
            else if (pct >= 80) batIcon = "battery_6_bar"
            else if (pct >= 65) batIcon = "battery_5_bar"
            else if (pct >= 50) batIcon = "battery_4_bar"
            else if (pct >= 35) batIcon = "battery_3_bar"
            else if (pct >= 20) batIcon = "battery_2_bar"
            else batIcon = "battery_1_bar"

            return {
                icon: batIcon,
                label: "البطارية",
                subLabel: `${pct}% · ${stateText}`,
                active: charging || BatteryManager.isLow,
                connected: charging,
                onTap: () => targetRoot.openMenu("battery"),
                hasSettings: true,
                onOpenSettings: () => targetRoot.openMenu("battery")
            }
        }
        }
        return { icon: "help", label: key, active: false, connected: false, onTap: () => {}, hasSettings: false }
    }

    // ── متغيرات السحب والتخطيط ──
    property bool dragging: false
    property var visualOrder: []

    readonly property var layout: root.computeLayout(root.dragging ? root.visualOrder : root.order, root.sizes)
    readonly property var containerOrder: QuickSettingsService.containerOrder
    readonly property var savedContainerSizes: QuickSettingsService.containerSizes

    property string activeMenu: ""
    function openMenu(name) { root.activeMenu = name }
    function closeMenu() { root.activeMenu = "" }

    function layoutFor(key) {
        return root.layout.find(l => l.key === key) ?? { col: 0, row: 0, span: 1 }
    }

    function moveVisualOrder(key, targetKey) {
        const arr = [...root.visualOrder]
        const fromIndex = arr.indexOf(key)
        const toIndex = arr.indexOf(targetKey)
        if (fromIndex === -1 || toIndex === -1 || fromIndex === toIndex) return

        arr.splice(fromIndex, 1)
        arr.splice(toIndex, 0, key)
        root.visualOrder = arr
    }

    readonly property real tileSpacing: 10
    readonly property real tileCellH: 66
    readonly property real minSlidersHeight: 76
    readonly property real minMediaHeight: 56
    readonly property real minTilesHeight: 100

    readonly property real tilesNaturalHeight: {
        const maxRow = root.layout.reduce((m, l) => Math.max(m, l.row), 0)
        return (maxRow + 1) * (tileCellH + tileSpacing) - tileSpacing + 22
    }

    function savedHeight(key, fallback, minimum) {
        const h = root.savedContainerSizes[key]?.height
        return Math.max(minimum, h !== undefined ? h : fallback)
    }

    readonly property var containerHeights: ({
        sliders: root.savedHeight("sliders", 118, root.minSlidersHeight),
        tiles: root.savedHeight("tiles", root.tilesNaturalHeight, Math.max(root.minTilesHeight, root.tilesNaturalHeight)),
        media: root.savedHeight("media", 64, root.minMediaHeight)
    })

    readonly property real containerGap: 10
    readonly property var containerLayout: {
        let y = 0
        let out = []
        for (const key of root.containerOrder) {
            out.push({ key: key, y: y })
            y += (root.containerHeights[key] ?? 60) + root.containerGap
        }
        return out
    }
    
    function containerY(key) { 
        return root.containerLayout.find(e => e.key === key)?.y ?? 0 
    }
    
    readonly property real stackHeight: {
        if (root.containerOrder.length === 0) return 0
        const lastKey = root.containerOrder[root.containerOrder.length - 1]
        return root.containerY(lastKey) + (root.containerHeights[lastKey] ?? 60)
    }

    // ── التخطيط العمودي الرئيسي ──
    ColumnLayout {
        id: mainLayout
        anchors.fill: parent
        anchors.margins: 14
        spacing: 12

        // ── 1. شريط الأزرار العلوية ──
        RowLayout {
            Layout.fillWidth: true
            spacing: 12
            enabled: root.activeMenu === ""

            RowLayout {
                visible: root.editMode
                spacing: 6
                Layout.maximumWidth: 250

                MaterialSymbol {
                    icon: "drag_indicator"
                    size: 16
                    color: Theme.m3_primary
                }

                Text {
                    text: "اسحب لنقل الحاوية • الحافة لتغيير الحجم"
                    color: Theme.m3_primary
                    font.pixelSize: 11
                    wrapMode: Text.WordWrap
                    Layout.fillWidth: true
                }
            }

            Item { Layout.fillWidth: true }

            // زر إضافة زر جديد
            M3Button {
                id: addTileBtn
                visible: root.editMode
                Layout.preferredWidth: 36
                Layout.preferredHeight: 36
                shape: "round"
                variant: "subtle"
                icon: "add"
                iconSize: 20
                onClicked: root.openMenu("addtile")
            }

            M3Button {
                id: editBtn
                Layout.preferredWidth: 36
                Layout.preferredHeight: 36
                shape: "round"
                variant: "subtle"
                active: root.editMode
                activeBgOverride: Theme.m3_primary
                activeFgOverride: Theme.m3_onPrimary
                icon: root.editMode ? "check" : "edit"
                iconSize: 18
                filledIcon: !root.editMode
                onClicked: QuickSettingsService.toggleEditMode()
            }

            M3Button {
                id: settingsBtn
                Layout.preferredWidth: 36
                Layout.preferredHeight: 36
                shape: "round"
                variant: "subtle"
                icon: "settings"
                iconSize: 18
                onClicked: QuickSettingsService.openFullSettings()
            }

            M3Button {
                id: powerBtn
                Layout.preferredWidth: 36
                Layout.preferredHeight: 36
                shape: "round"
                variant: "subtleDanger"
                icon: "power_settings_new"
                iconSize: 18
                onClicked: QuickSettingsService.openPowerMenu()
            }
        }

        // ── 2. منطقة البطاقات القابلة للتمرير ──
        Flickable {
            id: scroller
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredHeight: root.stackHeight
            enabled: root.activeMenu === ""
            clip: true
            contentWidth: width
            contentHeight: root.stackHeight
            boundsBehavior: Flickable.StopAtBounds

            Item {
                id: stackRoot
                width: scroller.width
                height: root.stackHeight

                Repeater {
                    model: root.containerOrder
                    delegate: Rectangle {
                        id: card
                        required property string modelData
                        required property int index

                        readonly property real restingY: root.containerY(modelData)
                        readonly property real minHeight: modelData === "sliders" ? root.minSlidersHeight : (modelData === "tiles" ? Math.max(root.minTilesHeight, root.tilesNaturalHeight) : root.minMediaHeight)

                        property bool moving: false
                        property real movingY: 0
                        property real previewHeight: -1

                        width: stackRoot.width
                        height: previewHeight >= 0 ? previewHeight : (root.containerHeights[modelData] ?? 60)
                        y: moving ? movingY : restingY
                        radius: 32
                        color: root.editMode ? Theme.m3_surfaceContainerHigh : "transparent"
                        border.width: root.editMode ? 1.5 : 0
                        border.color: Theme.m3_outline
                        z: (moving || cardResizeDrag.active) ? 100 : 1

                        Behavior on y { enabled: !card.moving; SpringAnimation { spring: 5; damping: 0.5 } }
                        Behavior on height { enabled: card.previewHeight < 0; NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                        Behavior on color { ColorAnimation { duration: 200 } }

                        Drag.active: card.moving
                        Drag.source: card
                        Drag.keys: ["qs-container-reorder"]
                        Drag.hotSpot.x: width / 2
                        Drag.hotSpot.y: height / 2

                        DropArea {
                            anchors.fill: parent
                            keys: ["qs-container-reorder"]
                            onEntered: drag => {
                                if (!root.editMode || !drag.source || drag.source === card) return
                                QuickSettingsService.reorderContainer(drag.source.modelData, card.index)
                            }
                        }

                        // ═══════════ ▸ إصلاح اللمس: مقبض سحب الحاوية ═══════════
                        // منطقة لمس موسّعة (44×44) للشاشات اللمسية مع إبقاء المؤشر البصري (32×32)
                        // في نفس موضعه الأصلي. grabPermissions يسمح لـ DragHandler بالاستيلاء
                        // على نقطة اللمس من العنصر — ضروري للّمس حيث TakeOverForbidden يمنعه.
                        Item {
                            visible: root.editMode
                            anchors.left: parent.left
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.leftMargin: 6
                            width: 44; height: 44; z: 200

                            Rectangle {
                                // المؤشر البصري في نفس موضعه الأصلي تمامًا
                                anchors.left: parent.left
                                anchors.verticalCenter: parent.verticalCenter
                                width: 32; height: 32; radius: 16
                                color: cardMoveDrag.active ? Theme.m3_primaryContainer : Qt.alpha(Theme.m3_onSurface, 0.08)
                                MaterialSymbol { anchors.centerIn: parent; icon: "drag_indicator"; size: 18; color: cardMoveDrag.active ? Theme.m3_onPrimaryContainer : Theme.m3_onSurfaceVariant }
                            }

                            DragHandler {
                                id: cardMoveDrag
                                target: null
                                xAxis.enabled: false
                                yAxis.enabled: true
                                // ▸ تغيير رئيسي: CanTakeOverFromAnything بدل TakeOverForbidden
                                grabPermissions: PointerHandler.CanTakeOverFromAnything
                                property real startY: 0
                                onActiveChanged: { if (active) { startY = card.restingY; card.movingY = startY; card.moving = true } else card.moving = false }
                                onTranslationChanged: if (active) card.movingY = startY + translation.y
                            }
                        }

                        Item {
                            id: contentArea
                            anchors.fill: parent
                            anchors.leftMargin: root.editMode ? 40 : 16
                            anchors.rightMargin: root.editMode ? 40 : 16
                            anchors.topMargin: 10
                            anchors.bottomMargin: root.editMode ? 12 : 10
                            clip: true

                            QuickSettingsSlidersCard { anchors.fill: parent; visible: card.modelData === "sliders"; qsRoot: root }
                            QuickSettingsTilesGrid { anchors.fill: parent; visible: card.modelData === "tiles"; clip: true; qsRoot: root; tileRenderer: root }
                            QuickSettingsMediaCard { anchors.fill: parent; visible: card.modelData === "media" && MusicService.activePlayer !== null; qsRoot: root }
                        }

                        // ═══════════ ▸ إصلاح اللمس: مقبض تغيير حجم الحاوية ═══════════
                        // منطقة لمس موسّعة (48×44) للشاشات اللمسية مع إبقاء المؤشر البصري (38×24)
                        // في نفس موضعه الأصلي تمامًا. grabPermissions يسمح لـ DragHandler
                        // بالاستيلاء على نقطة اللمس — ضروري للّمس.
                        Item {
                            id: cardResizeTouchArea
                            visible: root.editMode
                            anchors.bottom: parent.bottom
                            anchors.horizontalCenter: parent.horizontalCenter
                            anchors.bottomMargin: -11
                            width: 48; height: 44; z: 250

                            Rectangle {
                                id: cardResizeHandle
                                // المؤشر البصري في نفس موضعه الأصلي تمامًا (أسفل ومتوسط أفقيًا)
                                anchors.bottom: parent.bottom
                                anchors.horizontalCenter: parent.horizontalCenter
                                width: 38; height: 24; radius: 12
                                color: cardResizeDrag.active ? Theme.m3_primary : Theme.m3_surfaceContainerHighest
                                border.width: 1.5; border.color: cardResizeDrag.active ? Theme.m3_onPrimary : Theme.m3_outline
                                MaterialSymbol { anchors.centerIn: parent; icon: "drag_handle"; size: 18; color: cardResizeDrag.active ? Theme.m3_onPrimary : Theme.m3_onSurfaceVariant }
                            }

                            DragHandler {
                                id: cardResizeDrag
                                target: null
                                xAxis.enabled: true
                                yAxis.enabled: true
                                // ▸ تغيير رئيسي: CanTakeOverFromAnything بدل TakeOverForbidden
                                grabPermissions: PointerHandler.CanTakeOverFromAnything
                                property real startHeight: 0
                                property real previewHeight: 0
                                onActiveChanged: {
                                    if (active) { startHeight = card.height; previewHeight = startHeight; card.previewHeight = startHeight }
                                    else { QuickSettingsService.setContainerSize(card.modelData, stackRoot.width, Math.max(card.minHeight, previewHeight)); card.previewHeight = -1 }
                                }
                                onTranslationChanged: { if (active) { previewHeight = Math.max(card.minHeight, startHeight + translation.y); card.previewHeight = previewHeight } }
                            }
                        }
                    }
                }
            }
        }

        // ── 3. شريط التطبيقات النشطة ──
        QuickSettingsActiveAppsFooter {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignBottom
            qsRoot: root
        }
    }

    // ── القائمة المنبثقة Overlay ──
    Item {
        id: menuOverlay
        anchors.fill: parent
        anchors.margins: 14
        visible: opacity > 0.01
        opacity: root.activeMenu !== "" ? 1 : 0
        z: 500
        Behavior on opacity { NumberAnimation { duration: 200 } }

        Rectangle {
            anchors.fill: parent
            radius: 24
            color: Qt.rgba(0, 0, 0, 0.55)
            MouseArea { anchors.fill: parent; hoverEnabled: true; preventStealing: true; onClicked: root.closeMenu(); onWheel: (wheel) => { wheel.accepted = true } }
        }

        Rectangle {
            id: menuCard
            anchors.centerIn: parent
            width: Math.min(450, parent.width - 24); height: Math.min(600, parent.height - 24)
            radius: 32; clip: true
            color: Theme.m3_surfaceContainerHighest
            scale: root.activeMenu !== "" ? 1 : 0.75 
            Behavior on scale { SpringAnimation { spring: 7; damping: 0.35 } }

            ColumnLayout {
                anchors.fill: parent; anchors.margins: 16; spacing: 12
                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        text: root.activeMenu === "bluetooth" ? "البلوتوث" : (root.activeMenu === "keyboard" ? "إضاءة لوحة المفاتيح" : (root.activeMenu === "addtile" ? "إضافة زر" : (root.activeMenu === "hotspot" ? "نقطة الاتصال" : (root.activeMenu === "recording" ? "إعدادات التسجيل" : (root.activeMenu === "battery" ? "البطارية" : (root.activeMenu === "activeApps" ? "النوافذ النشطة" : "الشبكة"))))))
                        color: Theme.m3_onSurface; font.bold: true; font.pixelSize: 18; Layout.fillWidth: true
                    }
                    M3Button {
                        Layout.preferredWidth: 32
                        Layout.preferredHeight: 32
                        shape: "round"
                        variant: "subtle"
                        icon: "close"
                        iconSize: 18
                        onClicked: root.closeMenu()
                    }
                }
                Item {
                    Layout.fillWidth: true; Layout.fillHeight: true
                    MouseArea { anchors.fill: parent
                    hoverEnabled: true
                    preventStealing: true
                    onClicked: {}
                    onWheel: (wheel) => { wheel.accepted = true } }
                    Loader {
                        anchors.fill: parent; active: root.activeMenu !== ""
                        sourceComponent: root.activeMenu === "bluetooth" ? bluetoothMenuComp : (root.activeMenu === "network" ? wifiMenuComp : (root.activeMenu === "keyboard" ? keyboardMenuComp : (root.activeMenu === "addtile" ? addTileMenuComp : (root.activeMenu === "hotspot" ? hotspotMenuComp : (root.activeMenu === "recording" ? recordingMenuComp : (root.activeMenu === "battery" ? batteryMenuComp : (root.activeMenu === "activeApps" ? activeAppsMenuComp : null)))))))
                    }
                }
            }
        }
    }

    // ── مكونات القوائم المنبثقة ──
    Component { id: bluetoothMenuComp; BluetoothMenu {} }
    Component { id: wifiMenuComp; WifiMenu {} }
    Component { id: keyboardMenuComp; KeyboardBacklightMenu { qsRoot: root } }
    Component { id: hotspotMenuComp; HotspotMenu { qsRoot: root } }
    Component { id: recordingMenuComp; RecordingMenu { qsRoot: root } }
    Component { id: batteryMenuComp; BatteryMenu { qsRoot: root } }
    Component { id: activeAppsMenuComp; ActiveAppsMenu { qsRoot: root } }
    Component { id: addTileMenuComp; AddTileMenu { qsRoot: root; tileRenderer: root } }
}