// QuickSettingsCompactMetrics.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell.Hyprland
import Quickshell.Networking
import qs.themes 1.0
import qs.services
import qs.modules
import qs.components.DynamicIsland

RowLayout {
    id: m

    property var activity: null
    // تُخفى النصوص الرقمية عندما تضيق الحبّة أو عند إيقافها من الإعدادات
    property bool showMetrics: true
    readonly property bool effectiveShowMetrics: m.showMetrics && (SettingsManager.statusBarShowMetrics ?? true)

    // النمط وشكل وحجم الأيقونات من SettingsManager
    property string iconStyleId: SettingsManager.statusBarIconStyle ?? StatusBarIconStyles.defaultStyleId
    property string iconPackId:  SettingsManager.statusBarIconPack  ?? StatusBarIconStyles.defaultIconPack
    readonly property var style: StatusBarIconStyles.getPreset(m.iconStyleId)
    readonly property int effectiveIconSize: SettingsManager.statusBarIconSize ?? m.style.iconSize
    readonly property bool isDuoMode: m.iconPackId === "duo_ring"

    // خيارات الظهور من SettingsManager
    readonly property bool showNet: SettingsManager.statusBarShowNetwork    ?? true
    readonly property bool showBt:  SettingsManager.statusBarShowBluetooth  ?? true
    readonly property bool showBat: SettingsManager.statusBarShowBattery    ?? true
    readonly property bool showVol: SettingsManager.statusBarShowVolume     ?? true
    readonly property bool showBri: SettingsManager.statusBarShowBrightness ?? true

    readonly property bool hasVisibleMetric: m.showBat
                                          || (m.isDuoMode && m.showNet)
                                          || (m.showMetrics && m.showVol)
                                          || (m.showMetrics && m.briAvailable && m.showBri)
                                          || (m.powerProfileIcon() !== "")

    spacing: m.style.rowSpacing

    // ══════════ حالات ══════════
    readonly property bool netOn:       NetworkManager.connected || NetworkManager.ethConnected
    readonly property bool btOn:        BluetoothManager.enabled
    readonly property bool dndOn:       NotificationService.isSilent
    readonly property bool hotspotOn:   activity?.meta?.hotspotActive ?? QuickSettingsService.hotspotActive ?? false
    readonly property bool airplaneOn:  QuickSettingsService.airplaneModeEnabled ?? false
    readonly property bool recordingOn: QuickSettingsService.recordingActive ?? false
    readonly property bool nightOn:     ScreenService.nightModeEnabled ?? false

    // ── البطارية (BatteryManager) ──
    readonly property int  batPct:      Math.round(BatteryManager.percentage ?? 0)
    readonly property bool isFull:      BatteryManager.isFullyCharged ?? false
    readonly property bool charging:    BatteryManager.isCharging || m.isFull
    readonly property bool batCritical: BatteryManager.isCritical ?? false
    readonly property bool batLow:      (BatteryManager.isLow ?? false) && !m.batCritical

    readonly property color chargingColor: "#5FD068"
    readonly property color fullColor:     Theme.m3_primary
    readonly property color lowColor:      "#FFB74D"

    readonly property color batTint: m.isFull      ? m.fullColor
                                   : m.charging    ? m.chargingColor
                                   : m.batCritical ? Theme.m3_error
                                   : m.batLow      ? m.lowColor
                                   : Theme.m3_primary

    // ── الصوت (AudioManager) ──
    readonly property int  volPct: Math.round(AudioManager.outputVolume * 100)
    readonly property bool muted:  AudioManager.outputMuted

    // ── الإضاءة (Brightness) ──
    readonly property var briMonitor: {
        const n = Hyprland.focusedMonitor?.name
        return Brightness.monitors.find(mon => mon.screen.name === n)
               ?? Brightness.monitors[0] ?? null
    }
    readonly property bool briAvailable: (briMonitor?.controllable ?? false) && (briMonitor?.ready ?? false)
    readonly property int  briPct:       Math.round((briMonitor?.multipliedBrightness ?? 0) * 100)

    // ══════════ دوال الأيقونات ══════════
    function netIcon() {
        if (NetworkManager.ethConnected) return "lan"
        if (!Networking.wifiEnabled) return "wifi_off"
        if (!NetworkManager.connected) return "wifi_find"
        const s = NetworkManager.strength ?? 0
        if (s > 75) return "wifi"
        if (s > 50) return "network_wifi_3_bar"
        if (s > 25) return "network_wifi_2_bar"
        if (s > 0)  return "network_wifi_1_bar"
        return "wifi_off"
    }

    function netSignal4() {
        if (NetworkManager.ethConnected) return 4
        if (!m.netOn) return 0
        const s = NetworkManager.strength ?? 0
        if (s > 75) return 4
        if (s > 50) return 3
        if (s > 25) return 2
        if (s > 0)  return 1
        return 0
    }

    function btMaterialIcon() {
        if (!BluetoothManager.enabled) return "bluetooth_disabled"
        if (BluetoothManager.connected) return "bluetooth_connected"
        return "bluetooth"
    }

    function batIcon() {
        if (BatteryManager.isFullyCharged) return "battery_full"
        if (BatteryManager.isCharging) {
            if (batPct >= 90) return "battery_charging_full"
            if (batPct >= 80) return "battery_charging_90"
            if (batPct >= 60) return "battery_charging_80"
            if (batPct >= 50) return "battery_charging_60"
            if (batPct >= 30) return "battery_charging_50"
            if (batPct >= 20) return "battery_charging_30"
            return "battery_charging_20"
        }
        if (BatteryManager.isCritical || batPct <= 10) return "battery_alert"
        if (batPct >= 95) return "battery_full"
        if (batPct >= 80) return "battery_6_bar"
        if (batPct >= 65) return "battery_5_bar"
        if (batPct >= 50) return "battery_4_bar"
        if (batPct >= 35) return "battery_3_bar"
        if (batPct >= 20) return "battery_2_bar"
        return "battery_1_bar"
    }

    function powerProfileIcon() {
        if (!BatteryManager.profilesAvailable) return ""
        if (BatteryManager.currentProfile === "power-saver") return "eco"
        if (BatteryManager.currentProfile === "performance") return "bolt"
        return ""
    }

    function powerProfileColor() {
        return BatteryManager.currentProfile === "power-saver" ? "#5FD068" : Theme.m3_error
    }

    function volIcon() {
        if (muted) return "volume_off"
        if (volPct === 0) return "volume_mute"
        if (volPct < 50) return "volume_down"
        return "volume_up"
    }

    function briIcon() {
        if (briPct < 35) return "brightness_low"
        if (briPct < 75) return "brightness_medium"
        return "brightness_high"
    }

    TextMetrics {
        id: pctMetrics
        font.pixelSize: m.style.fontSize
        font.weight: m.style.fontWeight
        text: "150%"
    }

    // ══════════ مكوّنات مساعدة (مرتبطة بـ StatusBarIconStyles) ══════════
    component Chip: Rectangle {
        id: chip
        property string glyph: ""
        property string kind: "generic"
        property int    level: 100
        property bool   on: true
        property color  onColor: Theme.m3_primary
        property bool   interactive: false
        property bool   pulsing: false
        property bool   isAlert: false
        property string tip: ""
        signal clicked()

        Layout.preferredWidth:  Math.max(m.style.chipWidth,  m.effectiveIconSize + 6)
        Layout.preferredHeight: Math.max(m.style.chipHeight, m.effectiveIconSize + 6)
        radius: m.style.chipRadius
        border.width: m.style.chipBorderWidth
        border.color: StatusBarIconStyles.resolveChipBorder(
            m.style, chip.on, chip.onColor, Theme.m3_outlineVariant ?? Theme.m3_onSurface
        )
        scale: chipMouse.pressed && chip.interactive ? m.style.chipScalePress
             : chipMouse.containsMouse && chip.interactive ? m.style.chipScaleHover : 1.0
        color: StatusBarIconStyles.resolveChipBg(
            m.style, chip.on, chip.onColor,
            chipMouse.containsMouse && chip.interactive,
            Theme.m3_onSurfaceVariant
        )

        Behavior on color        { ColorAnimation  { duration: 150; easing.type: Easing.OutCubic } }
        Behavior on border.color { ColorAnimation  { duration: 150; easing.type: Easing.OutCubic } }
        Behavior on radius       { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
        Behavior on scale        { SpringAnimation { spring: 5.2; damping: 0.45 } }

        StatusBarDynamicIcon {
            id: chipIcon
            anchors.centerIn: parent
            anchors.verticalCenterOffset: m.style.showAccentBar && chip.on ? -1 : 0
            glyph: chip.glyph
            kind: chip.kind
            level: chip.level
            iconSize: m.effectiveIconSize
            iconWeight: m.style.iconWeight
            iconPackId: m.iconPackId
            filled: StatusBarIconStyles.resolveFilled(m.style, chip.on)
            tint: StatusBarIconStyles.resolveChipIconColor(
                m.style, chip.on, chip.onColor,
                Theme.m3_onSurface, Theme.m3_onSurfaceVariant,
                Theme.m3_onPrimary, chip.isAlert
            )

            SequentialAnimation on opacity {
                running: chip.pulsing
                loops: Animation.Infinite
                NumberAnimation { to: 0.35; duration: 650; easing.type: Easing.InOutSine }
                NumberAnimation { to: 1.0;  duration: 650; easing.type: Easing.InOutSine }
            }
        }

        Rectangle {
            visible: m.style.showAccentBar && chip.on
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 1
            width: 10
            height: 2
            radius: 1
            color: chip.onColor
        }

        MouseArea {
            id: chipMouse
            anchors.fill: parent
            enabled: chip.interactive
            hoverEnabled: chip.interactive || chip.tip !== ""
            cursorShape: chip.interactive ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: chip.clicked()
        }

        ToolTip {
            visible: chipMouse.containsMouse && chip.tip !== ""
            delay: 400
            y: parent.height + 8
            x: (parent.width - width) / 2
            padding: 6
            leftPadding: 10
            rightPadding: 10
            contentItem: Text {
                text: chip.tip
                font.pixelSize: 10
                font.weight: Font.DemiBold
                color: Theme.m3_inverseOnSurface ?? Theme.m3_surface
            }
            background: Rectangle {
                radius: 8
                color: Theme.m3_inverseSurface ?? Theme.m3_onSurface
            }
        }
    }

    component Metric: Rectangle {
        id: metric
        property string icon: ""
        property string kind: "generic"
        property int    level: 100
        property bool   charging: false
        property string value: ""
        property bool   showValue: true
        property bool   iconFilled: true
        property color  tint: Theme.m3_primary
        property color  textColor: Theme.m3_onSurface
        property bool   blinking: false
        property bool   interactive: false
        property bool   isAlert: false
        signal clicked()
        signal wheeled(int delta)

        readonly property color effectiveTint: StatusBarIconStyles.resolveMetricTint(
            m.style, metric.tint, Theme.m3_onSurface, metric.isAlert
        )
        readonly property bool hasContainer: metric.interactive
                                          || m.style.metricBgOpacity > 0
                                          || m.style.metricBorderWidth > 0

        Layout.preferredWidth: metricRow.implicitWidth + (metric.hasContainer ? m.style.metricPaddingH : 2)
        Layout.preferredHeight: Math.max(m.style.metricHeight, m.effectiveIconSize + 6)
        radius: m.style.metricRadius
        border.width: m.style.metricBorderWidth
        border.color: StatusBarIconStyles.resolveMetricBorder(m.style, metric.effectiveTint)
        color: StatusBarIconStyles.resolveMetricBg(
            m.style, metric.effectiveTint,
            metricMouse.containsMouse && metric.interactive
        )
        scale: (metricMouse.pressed && metric.interactive) ? 0.92 : 1.0

        Behavior on color        { ColorAnimation  { duration: 150; easing.type: Easing.OutCubic } }
        Behavior on border.color { ColorAnimation  { duration: 150; easing.type: Easing.OutCubic } }
        Behavior on radius       { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
        Behavior on scale        { SpringAnimation { spring: 5.0; damping: 0.45 } }

        RowLayout {
            id: metricRow
            anchors.centerIn: parent
            spacing: m.style.metricSpacing

            StatusBarDynamicIcon {
                id: metricIcon
                glyph: metric.icon
                kind: metric.kind
                level: metric.level
                charging: metric.charging
                muted: m.muted
                iconSize: m.effectiveIconSize
                iconWeight: m.style.iconWeight
                iconPackId: m.iconPackId
                filled: StatusBarIconStyles.resolveFilled(m.style, metric.iconFilled)
                tint: metric.effectiveTint
            }

            Text {
                id: metricText
                visible: metric.showValue
                Layout.preferredWidth: pctMetrics.advanceWidth
                text: metric.value
                font.pixelSize: m.style.fontSize
                font.weight: m.style.fontWeight
                color: metric.textColor
                Behavior on color { ColorAnimation { duration: 220 } }
            }
        }

        SequentialAnimation {
            id: blinkAnim
            running: metric.blinking
            loops: Animation.Infinite
            ParallelAnimation {
                NumberAnimation { target: metricIcon; property: "opacity"; to: 0.2; duration: 450; easing.type: Easing.InOutSine }
                NumberAnimation { target: metricText; property: "opacity"; to: 0.2; duration: 450; easing.type: Easing.InOutSine }
            }
            ParallelAnimation {
                NumberAnimation { target: metricIcon; property: "opacity"; to: 1.0; duration: 450; easing.type: Easing.InOutSine }
                NumberAnimation { target: metricText; property: "opacity"; to: 1.0; duration: 450; easing.type: Easing.InOutSine }
            }
            onRunningChanged: if (!running) {
                metricIcon.opacity = 1.0
                metricText.opacity = 1.0
            }
        }

        MouseArea {
            id: metricMouse
            anchors.fill: parent
            enabled: metric.interactive
            hoverEnabled: metric.interactive
            cursorShape: metric.interactive ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: metric.clicked()
        }

        WheelHandler {
            enabled: metric.interactive
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            onWheel: (event) => {
                event.accepted = true
                const delta = event.angleDelta.y !== 0 ? event.angleDelta.y : event.angleDelta.x
                if (delta !== 0) metric.wheeled(delta)
            }
        }
    }

    // ══════════ شرائح الحالة ══════════

    Chip {
        visible: m.recordingOn
        glyph: "screen_record"
        on: true
        isAlert: true
        onColor: Theme.m3_error
        pulsing: true
        interactive: true
        tip: qsTr("جاري تسجيل الشاشة")
        onClicked: QuickSettingsService.toggleRecording()
    }

    Chip {
        visible: m.airplaneOn
        glyph: "flight"
        on: true
        onColor: Theme.m3_tertiary
        interactive: true
        tip: qsTr("وضع الطيران")
        onClicked: QuickSettingsService.toggleAirplaneMode()
    }

    Chip {
        visible: m.showNet && !m.isDuoMode
        glyph: m.netIcon()
        kind: NetworkManager.ethConnected ? "generic" : "wifi"
        level: m.netOn ? (NetworkManager.strength ?? 100) : 0
        on: m.netOn
        interactive: true
        tip: NetworkManager.ethConnected ? qsTr("إيثرنت متصل")
           : (m.netOn ? qsTr("واي فاي متصل") : qsTr("غير متصل"))
        onClicked: QuickSettingsService.toggleWifi()
    }

    Chip {
        id: btChip
        visible: m.showBt
        glyph: m.btMaterialIcon()
        on: m.btOn
        interactive: true
        tip: BluetoothManager.connected
             ? (BluetoothManager.connectedDevice?.name ?? qsTr("بلوتوث متصل"))
             : (m.btOn ? qsTr("البلوتوث مفعّل") : qsTr("البلوتوث معطّل"))
        onClicked: QuickSettingsService.toggleBluetooth()

        Connections {
            target: BluetoothManager
            function onEnabledChanged()   { btShake.start() }
            function onConnectedChanged() { btShake.start() }
        }
        SequentialAnimation on rotation {
            id: btShake
            running: false
            NumberAnimation { to: 10;  duration: 80; easing.type: Easing.OutQuad }
            NumberAnimation { to: -10; duration: 80; easing.type: Easing.OutQuad }
            NumberAnimation { to: 0;   duration: 80; easing.type: Easing.OutBack }
        }
    }

    Chip {
        visible: m.nightOn
        glyph: "bedtime"
        on: true
        onColor: Theme.m3_secondary
        interactive: true
        tip: qsTr("الإضاءة الليلية")
        onClicked: ScreenService.nightModeEnabled = !ScreenService.nightModeEnabled
    }

    Chip {
        visible: m.dndOn
        glyph: "do_not_disturb_on"
        on: true
        interactive: true
        tip: qsTr("عدم الإزعاج")
        onClicked: NotificationService.isSilent = !NotificationService.isSilent
    }

    Chip {
        visible: m.hotspotOn
        glyph: "wifi_tethering"
        on: true
        tip: qsTr("نقطة الاتصال نشطة")
        scale: m.hotspotOn ? 1 : 0.6
        Behavior on scale { SpringAnimation { spring: 5; damping: 0.3 } }
    }

    Chip {
        visible: !m.showMetrics && m.muted && m.showVol
        glyph: "volume_off"
        on: true
        isAlert: true
        onColor: Theme.m3_error
        interactive: true
        onClicked: {
            if (typeof AudioManager.toggleOutputMute === "function")
                AudioManager.toggleOutputMute()
            else
                AudioManager.outputMuted = false
        }
    }

    // ══════════ فاصل بين الحالة والمؤشرات ══════════
    Rectangle {
        visible: m.hasVisibleMetric && m.style.dividerStyle !== "none"
        Layout.preferredWidth: m.style.dividerStyle === "dot" ? m.style.dividerHeight : 1
        Layout.preferredHeight: m.style.dividerHeight
        Layout.leftMargin: 2
        Layout.rightMargin: 2
        radius: m.style.dividerStyle === "dot" ? m.style.dividerHeight / 2 : 0
        color: Qt.alpha(Theme.m3_outlineVariant ?? Theme.m3_onSurface, m.style.dividerOpacity)
    }

    // ══════════ المؤشرات ══════════

    StatusBarDynamicIcon {
        visible: m.powerProfileIcon() !== ""
        glyph: m.powerProfileIcon()
        iconSize: m.effectiveIconSize
        iconWeight: m.style.iconWeight
        iconPackId: m.iconPackId
        filled: StatusBarIconStyles.resolveFilled(m.style, true)
        tint: m.powerProfileColor()
    }

    // البطارية + الشبكة (حلقة Duo المدمجة)
    Rectangle {
        visible: m.isDuoMode && (m.showBat || m.showNet)
        Layout.preferredWidth: duoRow.implicitWidth + (m.style.metricBgOpacity > 0 || m.style.metricBorderWidth > 0 ? m.style.metricPaddingH : 4)
        Layout.preferredHeight: Math.max(m.style.metricHeight, m.effectiveIconSize + 8)
        radius: m.style.metricRadius
        border.width: m.style.metricBorderWidth
        border.color: StatusBarIconStyles.resolveMetricBorder(m.style, m.batTint)
        color: StatusBarIconStyles.resolveMetricBg(m.style, m.batTint, false)

        RowLayout {
            id: duoRow
            anchors.centerIn: parent
            spacing: m.style.metricSpacing + 1

            DuoStatusRing {
                Layout.alignment: Qt.AlignVCenter
                size: Math.max(20, m.effectiveIconSize + 4)
                batteryProgress: m.batPct / 100.0
                charging: m.charging
                batteryLow: m.batLow || m.batCritical
                networkType: NetworkManager.ethConnected ? "ethernet"
                           : (m.netOn ? "wifi" : "none")
                signalStrength: m.netSignal4()
                networkIcon: m.netIcon()
            }

            Text {
                visible: m.effectiveShowMetrics && m.showBat
                text: m.batPct + "%"
                font.pixelSize: m.style.fontSize
                font.weight: m.style.fontWeight
                color: (m.batCritical && !m.charging) ? Theme.m3_error : Theme.m3_onSurface
            }
        }
    }

    // البطارية المنفصلة
    Metric {
        visible: m.showBat && !m.isDuoMode
        icon: m.batIcon()
        kind: "battery"
        level: m.batPct
        charging: m.charging
        value: m.batPct + "%"
        showValue: m.effectiveShowMetrics
        iconFilled: true
        isAlert: m.batCritical && !m.charging
        tint: m.batTint
        textColor: (m.batCritical && !m.charging) ? Theme.m3_error : Theme.m3_onSurface
        blinking: m.batCritical && !m.charging
    }

    // الصوت
    Metric {
        visible: m.showMetrics && m.showVol
        icon: m.volIcon()
        kind: "volume"
        level: m.muted ? 0 : Math.min(100, m.volPct)
        value: m.muted ? "—" : m.volPct + "%"
        showValue: m.effectiveShowMetrics
        iconFilled: !m.muted && m.volPct > 0
        isAlert: m.muted
        tint: m.muted ? Theme.m3_error : Theme.m3_primary
        textColor: m.muted ? Theme.m3_error : Theme.m3_onSurface
        interactive: true
        onClicked: {
            if (typeof AudioManager.toggleOutputMute === "function")
                AudioManager.toggleOutputMute()
            else
                AudioManager.outputMuted = !AudioManager.outputMuted
        }
        onWheeled: (delta) => {
            const step = delta > 0 ? 0.05 : -0.05
            const next = Math.max(0, Math.min(1.5, AudioManager.outputVolume + step))
            if (typeof AudioManager.setOutputVolume === "function")
                AudioManager.setOutputVolume(next)
            else
                AudioManager.outputVolume = next
        }
    }

    // السطوع
    Metric {
        visible: m.showMetrics && m.briAvailable && m.showBri
        icon: m.briIcon()
        kind: "brightness"
        level: m.briPct
        value: m.briPct + "%"
        showValue: m.effectiveShowMetrics
        iconFilled: m.briPct >= 50
        tint: Theme.m3_primary
        interactive: true
        onWheeled: (delta) => {
            if (!m.briMonitor || !m.briMonitor.setBrightness) return
            const step = delta > 0 ? 0.05 : -0.05
            const next = Math.max(0.05, Math.min(1.0, (m.briMonitor.multipliedBrightness ?? 0.5) + step))
            m.briMonitor.setBrightness(next)
        }
    }
}