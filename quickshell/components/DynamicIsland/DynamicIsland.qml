// DynamicIsland.qml
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.themes 1.0
import qs.services
import qs.components.Settings

PanelWindow {
    id: islandWindow

    // ── كل القيم التالية مربوطة بإعدادات الجزيرة (SettingsManager) ──
    property int  autoCollapseDelay:  SettingsManager.islandAutoCollapse
    property int  alertHoldDelay:     SettingsManager.islandAlertHold
    property int  queueCycleInterval: SettingsManager.islandCycleInterval
    property real edgeGap:            SettingsManager.islandEdgeGap
    property real splitGap:           SettingsManager.islandSplitGap

    property bool autoCycleEnabled:        SettingsManager.islandAutoCycle
    property bool pagingDotsEnabled:       SettingsManager.islandDotsEnabled
    property bool pagingDotsAutoHide:      SettingsManager.islandDotsAutoHide
    property int  pagingDotsFadeDuration:  SettingsManager.islandDotsFade

    // ── مفتاح وضع عرض الأنشطة الثانوية — طابور أو صفّ ──
    property bool secondaryActivitiesSideBySide: SettingsManager.islandSideBySide

    // ── عدد الأنشطة الأساسية على جانبي الجزيرة ──
    // 0 = معطّلة (كل الأنشطة في الطابور الوسطي)، 1 = نشاط واحد، 2 = نشاطان
    property int maxPrimaryActivities: SettingsManager.islandSideBySide
                                       ? 0 : SettingsManager.islandMaxPrimary

    // ════════════════════════════════════════════════════════
    // الإخفاء التلقائي — بنفس آلية MainBar
    // ════════════════════════════════════════════════════════
    property bool _islandVisible: !SettingsManager.islandAutoHide
    readonly property bool _hovered: _hitHover.hovered || _edgeHover.hovered
    readonly property bool _busy: islandRow.anyExpanded
                                  || secondaryPill.alerting
                                  || secondaryPill.isDragging
                                  || osdCapsule.shown

    // قراءة مباشرة من المعالجات (لا من خاصية مشتقة قد تتأخر)
    function _hoverNow() {
        return _hitHover.hovered || _edgeHover.hovered
    }

    function _onHoverChanged() {
        if (_hoverNow()) {
            _islandVisible = true
            hideTimer.stop()
        } else if (SettingsManager.islandAutoHide) {
            hideTimer.restart()
        }
    }

    // إظهار مؤقت عند وصول نشاط جديد أثناء الإخفاء
    function peek() {
        if (!SettingsManager.islandAutoHide) return
        _islandVisible = true
        hideTimer.stop()
        peekTimer.restart()
    }

    // طيّ كل الحبات (عند النقر خارج الجزيرة)
    function collapseAll() {
        primaryPill.pinnedExpanded = false
        primaryPill2.pinnedExpanded = false
        secondaryPill.pinnedExpanded = false
        secondaryPill.alerting = false
    }

    on_BusyChanged: {
        if (_busy) {
            _islandVisible = true
            hideTimer.stop()
        } else if (SettingsManager.islandAutoHide && !_hoverNow() && !peekTimer.running) {
            hideTimer.restart()
        }
    }

    Timer {
        id: hideTimer
        interval: SettingsManager.islandAutoHideDelay
        repeat: false
        onTriggered: {
            if (islandWindow._hoverNow()) return

            // نشاط موسَّع أو إظهار مؤقت: أعد المحاولة بدل الاستسلام
            if (islandWindow._busy || peekTimer.running) {
                // سطر تشخيص مؤقت — احذفه بعد التأكد:
                console.log("[island] hide blocked: expanded=" + islandRow.anyExpanded
                            + " alerting=" + secondaryPill.alerting
                            + " dragging=" + secondaryPill.isDragging
                            + " peek=" + peekTimer.running)
                hideTimer.restart()
                return
            }
            islandWindow._islandVisible = false
        }
    }

    Timer {
        id: peekTimer
        interval: islandWindow.autoCollapseDelay
        repeat: false
        onTriggered: {
            if (SettingsManager.islandAutoHide && !islandWindow._hoverNow())
                hideTimer.restart()
        }
    }

    Connections {
        target: SettingsManager
        function onIslandAutoHideChanged() {
            islandWindow._islandVisible = !SettingsManager.islandAutoHide
        }
    }

    Connections {
        target: queueController
        function onCurrentIndexChanged() {
            if (SettingsManager.islandAutoHide && !islandWindow._islandVisible)
                islandWindow.peek()
        }
    }

    //screen: ScreenService.primaryMonitorInfo
    color: "transparent"

    /*WlrLayershell.layer: ScreenRecordService.selecting
    ? WlrLayershell.Top
    : WlrLayershell.Top*/

    // نفس منطق الشريط: مخفية = 0، وطافية = 0، وإلا تحجز المساحة (55 عند edgeGap = 6)
    WlrLayershell.exclusiveZone: {
        const zone = 49 + Math.round(islandWindow.edgeGap)
        const overlay = SettingsManager.islandExclusionMode === "overlay"
        if (!SettingsManager.islandAutoHide) return overlay ? 0 : zone
        if (!islandWindow._islandVisible) return 0
        return overlay ? 0 : zone
    }

    // لوحة المفاتيح تُطلب فقط عند توسيع نشاط فيه حقول إدخال (بحث/إعدادات)
    WlrLayershell.keyboardFocus:
        (["apps", "clipboard", "quicksettings", "notification"].indexOf(queueController.currentItem?.kind ?? "") !== -1
         && secondaryPill.currentState === "expanded")
        ? WlrLayershell.OnDemand : WlrLayershell.None

    anchors { top: true; left: true; right: true }
    implicitHeight: 1220
    margins.top: 0

    // القناع = منطقة الجزيرة + شريط الاستشعار + (عند التوسّع) كامل النافذة لالتقاط النقر الخارجي
    mask: Region {
        item: _hitArea
        Region { item: _edgeStrip }
        Region { item: _outsideCatcher }
    }

    // منطقة الجزيرة: تتبع حجمها الفعلي، وتنعدم عند الإخفاء
    Item {
        id: _hitArea
        x: islandColumn.x
        width: islandColumn.width
        y: SettingsManager.islandAutoHide ? 0 : islandColumn.y
        height: !SettingsManager.islandAutoHide
                ? islandColumn.height
                : (islandWindow._islandVisible ? islandColumn.y + islandColumn.height : 0)
    }

    // شريط الاستشعار: 4px بعرض الشاشة كاملاً (كالشريط)، يوجد فقط مع تفعيل الإخفاء
    Item {
        id: _edgeStrip
        x: 0; y: 0
        width: parent.width
        height: SettingsManager.islandAutoHide ? 4 : 0
    }

    // تلتقط النقر خارج الجزيرة فقط أثناء وجود نشاط موسّع
    // (تقع تحت islandColumn في ترتيب الرسم لأنها تُعرَّف قبله)
    Item {
        id: _outsideCatcher
        x: 0; y: 0
        width: islandRow.anyExpanded ? parent.width : 0
        height: islandRow.anyExpanded ? parent.height : 0

        TapHandler {
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            gesturePolicy: TapHandler.ReleaseWithinBounds
            onTapped: (eventPoint, button) => {
                // تجاهل أي نقرة تقع داخل منطقة الجزيرة
                const p = _hitArea.mapFromItem(null,
                              eventPoint.scenePosition.x, eventPoint.scenePosition.y)
                const inside = p.x >= 0 && p.x <= _hitArea.width
                            && p.y >= 0 && p.y <= _hitArea.height
                if (!inside) islandWindow.collapseAll()
            }
        }
    }

    HoverHandler {
        id: _hitHover
        target: _hitArea
        onHoveredChanged: islandWindow._onHoverChanged()
    }
    HoverHandler {
        id: _edgeHover
        target: _edgeStrip
        onHoveredChanged: islandWindow._onHoverChanged()
    }

    // ════════════════════════════════════════════════════════
    // البنية التحتية: السجل + محرّك العرض + متحكّم الطابور
    // ════════════════════════════════════════════════════════
    ActivityRegistry {
        id: registry
        maxPrimary: islandWindow.maxPrimaryActivities
    }
    ActivityRenderers { id: renderers }

    QueueController {
        id: queueController
        registry: registry
    }

    // ════════════════════════════════════════════════════════
    // مصادر الأنشطة
    // ════════════════════════════════════════════════════════
    MediaActivitySource {
        id: mediaSource
        registry: registry
        isOpen: queueController.currentItem?.id === "media.primary"
                && secondaryPill.currentState === "expanded"
    }

    // الإشعارات: عند الوصول تتركّز الجزيرة على نشاط الإشعارات
    // وتنفصل كبسولة الإشعار الجديد (NotificationCapsules أدناه)
    NotificationActivitySource {
        id: notifSource
        registry: registry
        onReceived: (entry) => {
            //islandRow.pulseAlert()
            queueController.focus("notifications.stack")
            islandWindow.peek()
        }
    }

    DownloadActivitySource { id: downloadSource; registry: registry }
    UpdatesAvailableActivitySource { id: updatesAvailableSource; registry: registry }

    BatteryActivitySource {
        id: batterySource
        registry: registry
        alwaysVisible: false
        alertOnStartup: true
        lowAlertEnabled: SettingsManager.batteryLowAlert
        criticalAlertEnabled: SettingsManager.batteryCriticalAlert
        fullAlertEnabled: SettingsManager.batteryFullAlert
        lowThreshold: SettingsManager.batteryLowThreshold
        criticalThreshold: SettingsManager.batteryCriticalThreshold
        fullThreshold: SettingsManager.batteryFullThreshold
        soundEnabled: SettingsManager.batteryAlertSound
        //systemNotify: SettingsManager.batteryAlertNotify
        plugAlertEnabled: SettingsManager.batteryPlugAlert
        unplugAlertEnabled: SettingsManager.batteryUnplugAlert
        soundLowFile: SettingsManager.batteryLowSoundFile
        soundCriticalFile: SettingsManager.batteryCriticalSoundFile
        soundFullFile: SettingsManager.batteryFullSoundFile
        soundPlugFile: SettingsManager.batteryPlugSoundFile
        soundUnplugFile: SettingsManager.batteryUnplugSoundFile
        onStateChanged: (id) => {
            queueController.focus(id)
            islandWindow.peek()
        }
        onAlertFired: (kind, percentage) => {
            if (kind === "plugged" || kind === "unplugged") return
            if (!SettingsManager.batteryAlertNotify) return
            notifSource.postLocal({
                key: "battery." + kind,
                appName: "البطارية",
                appIcon: BatteryManager.batteryIcon,
                summary: batterySource.titleFor(),
                body: batterySource.subtitleFor(),
                urgency: kind === "critical" ? 2 : 1,
                hasProgress: true,
                progress: percentage
            })
        }
    }

    PrayerActivitySource {
        id: prayerSource
        registry: registry
        onStateChanged: (id) => {
            queueController.focus(id)
            islandWindow.peek()
        }
    }

    WeatherActivitySource {
        id: weatherSource
        registry: registry
        alwaysVisible: true
    }

    TimerActivitySource { id: timerSource; registry: registry }
    ScreenRecordActivitySource { id: recordingSource; registry: registry }
    BluetoothActivitySource {
        id: bluetoothSource
        registry: registry
        onStateChanged: (id) => {
            queueController.focus(id)
            islandWindow.peek()
        }
    }

    /*DuoStatusActivitySource {
        id: duoStatusSource
        registry: registry
        alwaysVisible: true
    }*/

    DateTimeActivitySource {
        id: dateTimeSource
        registry: registry
        alwaysVisible: true
    }

    QuickSettingsActivitySource {
        id: quickSettingsSource
        registry: registry
        alwaysVisible: true
        recordingSource: recordingSource
        // مفتوحة = موسّعة فعلياً وهي العنصر المركَّز حالياً في الطابور
        isOpen: queueController.currentItem?.id === "quicksettings.panel"
                && secondaryPill.currentState === "expanded"
    }

    OsdActivitySource {
        id: osdSource
        registry: registry
        useRegistry: false
        suppressed: quickSettingsSource.suppressOsd || mediaSource.suppressOsd
        onActivityUpdated: (id) => islandWindow.peek()
    }

    // ── مشغّل التطبيقات ──
    AppsActivitySource {
        id: appsSource
        registry: registry
        alwaysVisible: true
        collapse: () => { secondaryPill.pinnedExpanded = false }
    }

    // ── مساحات العمل ──
    WorkspacesActivitySource {
        id: workspacesSource
        registry: registry
        alwaysVisible: true
        onStateChanged: (id) => queueController.focus(id)
    }

    // ── شريط المهام (يقمع انتقال مساحات العمل عند التبديل منه) ──
    TaskbarActivitySource {
        id: taskbarSource
        registry: registry
        workspacesSource: workspacesSource
    }

    SystemTrayActivitySource {
        id: systemTraySource
        registry: registry
        alwaysVisible: true
        onAttentionRaised: (id) => {
            queueController.focus(id)
            islandWindow.peek()
        }
    }

    // ── مدير الحافظة ──
    ClipboardActivitySource { id: clipboardSource; registry: registry }

    Connections {
        target: ScreenRecordService
        function onRegionPickStarting() {
            secondaryPill.pinnedExpanded = false
        }
    }

    Connections {
        target: SettingsController
        function onOpenRequested(section) {
            settingsLoader.active = true          // ينشئ النافذة إن لم تكن موجودة
            const w = settingsLoader.item
            if (!w) return
            if (section >= 0) w.open(section)
            else w.open()
        }
    }

    // ════════════════════════════════════════════════════════
    // التنقّل التلقائي — يخضع لـ autoCycleEnabled (معطّل افتراضياً)
    // ولا معنى له في وضع الصفّ (كل العناصر ظاهرة معاً بالفعل)
    // ولا يعمل أثناء إخفاء الجزيرة
    // ════════════════════════════════════════════════════════
    Timer {
        id: autoCycleTimer
        interval: islandWindow.queueCycleInterval
        repeat: true
        running: islandWindow.autoCycleEnabled
                 && islandWindow._islandVisible
                 && !islandWindow.secondaryActivitiesSideBySide
                 && queueController.count > 1
                 && !secondaryPill.hovered
                 && !secondaryPill.pinnedExpanded
                 && !secondaryPill.isDragging
        onTriggered: queueController.next()
    }

    // ── تأخير تصفية رجفة التحويم الوهمية أثناء انتقالات الحجم ──
    // مؤقت واحد لكل الحبات الثلاث: التحويم على حبّة يطوي المثبَّت من غيرها
    Timer {
        id: hoverCollapseTimer
        interval: 150
        property var who: null
        onTriggered: {
            if (!who || !who.hovered) return
            for (const p of [primaryPill, secondaryPill, primaryPill2])
                if (p !== who && p.pinnedExpanded) p.pinnedExpanded = false
        }
    }

    Column {
        id: islandColumn
        anchors.horizontalCenter: parent.horizontalCenter
        y: islandWindow.edgeGap
        spacing: 6

        // الانزلاق بصري فقط — هندسة القناع والاستشعار تبقى ثابتة (كما في MainBar)
        transform: Translate {
            y: islandWindow._islandVisible
               ? 0
               : -(islandColumn.height + islandWindow.edgeGap + 8)
            Behavior on y {
                NumberAnimation {
                    duration: islandWindow._islandVisible ? 420 : 260
                    easing.type: islandWindow._islandVisible ? Easing.OutBack : Easing.InCubic
                    easing.overshoot: 1.4
                }
            }
        }

        readonly property bool dotsShouldExist: queueController.count > 1
            && secondaryPill.width > 1
            && islandWindow.pagingDotsEnabled
            && !islandWindow.secondaryActivitiesSideBySide

        readonly property bool dotsShouldShow: dotsShouldExist
            && (!islandWindow.pagingDotsAutoHide || dotsHover.hovered)

        HoverHandler { id: dotsHover }

        // ── [ أساسي ١ ] [ الثانوية بالوسط ] [ أساسي ٢ ] ──
        Row {
            id: islandRow
            anchors.horizontalCenter: parent.horizontalCenter

            readonly property int visibleCount:
                registry.primaryActivities.length + (queueController.count > 0 ? 1 : 0)

            readonly property bool anyExpanded: primaryPill.currentState === "expanded"
                                              || primaryPill2.currentState === "expanded"
                                              || secondaryPill.currentState === "expanded"

            spacing: (visibleCount > 1 && !anyExpanded) ? islandWindow.splitGap : 0
            Behavior on spacing { SpringAnimation { spring: 3.2; damping: 0.34; mass: 0.4 } }

            function pulseAlert() {
                secondaryPill.alerting = true
                alertPulseTimer.restart()
            }

            Timer {
                id: alertPulseTimer
                interval: islandWindow.alertHoldDelay
                onTriggered: secondaryPill.alerting = false
            }

            // ── تبديل وضع الأنشطة الثانوية (طابور ⇄ صف) بالفأرة ──
            // النقر بالزر الأيمن فقط. اللمس المطوّل يُعالَج داخل PillBase
            // ويكتب في الإعداد المحفوظ فيبقى الربط سليمًا ومتزامنًا مع نافذة الإعدادات
            TapHandler {
                acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                acceptedButtons: Qt.RightButton
                enabled: !islandRow.anyExpanded
                onTapped: SettingsManager.islandSideBySide = !SettingsManager.islandSideBySide
            }

            PrimaryActivityPill {
                id: primaryPill
                slot: 0
                visible: registry.primaryActivities.length > 0
                registry: registry
                renderers: renderers
                collapseDelay: islandWindow.autoCollapseDelay
                onHoveredChanged: {
                    if (hovered) {
                        hoverCollapseTimer.who = primaryPill
                        hoverCollapseTimer.restart()
                    } else hoverCollapseTimer.stop()
                }
            }

            SecondaryActivityPill {
                id: secondaryPill
                registry: registry
                renderers: renderers
                queueController: queueController
                collapseDelay: islandWindow.autoCollapseDelay
                sideBySide: islandWindow.secondaryActivitiesSideBySide
                onHoveredChanged: {
                    if (hovered) {
                        hoverCollapseTimer.who = secondaryPill
                        hoverCollapseTimer.restart()
                    } else hoverCollapseTimer.stop()
                }

                transform: Scale {
                    id: pillSquish
                    origin.x: secondaryPill.width / 2
                    origin.y: secondaryPill.height / 2
                    xScale: 1
                    yScale: 1
                }
            }

            PrimaryActivityPill {
                id: primaryPill2
                slot: 1
                visible: registry.primaryActivities.length > 1
                registry: registry
                renderers: renderers
                collapseDelay: islandWindow.autoCollapseDelay
                onHoveredChanged: {
                    if (hovered) {
                        hoverCollapseTimer.who = primaryPill2
                        hoverCollapseTimer.restart()
                    } else hoverCollapseTimer.stop()
                }
            }
        }

        // ── كبسولات الإشعارات: تنفصل من الجزيرة وتعود إليها ──
        NotificationCapsules {
            anchors.horizontalCenter: parent.horizontalCenter
            source: notifSource
            originWidth:  secondaryPill.width
            originHeight: secondaryPill.height
            originOffsetX: islandRow.x + secondaryPill.x + secondaryPill.width / 2
                        - islandColumn.width / 2
            onEmerged:  islandWindow.playPillEmerge()
            onAbsorbed: islandWindow.playPillAbsorb()
        }

        OsdCapsule {
            id: osdCapsule
            anchors.horizontalCenter: parent.horizontalCenter
            source: osdSource
            originWidth:  secondaryPill.width
            originHeight: secondaryPill.height
            originOffsetX: islandRow.x + secondaryPill.x + secondaryPill.width / 2
                        - islandColumn.width / 2
            onEmerged:  islandWindow.playPillEmerge()
            onAbsorbed: islandWindow.playPillAbsorb()
        }

        Row {
            id: pagingDots
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 6
            visible: islandColumn.dotsShouldExist
            opacity: islandColumn.dotsShouldShow ? 1 : 0
            Behavior on spacing { SpringAnimation { spring: 3.4; damping: 0.36; mass: 0.5 } }

            Repeater {
                model: Math.min(queueController.count, 6)
                Rectangle {
                    required property int index
                    readonly property bool active: index === queueController.currentIndex
                    width: active ? 20 : 8
                    height: 8
                    radius: 4
                    color: active ? Theme.m3_primary : Qt.alpha(Theme.m3_onSurfaceVariant ?? Theme.m3_onSurface, 0.35)

                    Behavior on width { SpringAnimation { spring: 5; damping: 0.4; mass: 0.4; epsilon: 0.25 } }
                    Behavior on color { ColorAnimation { duration: 180; easing.type: Easing.OutCubic } }

                    TapHandler { onTapped: queueController.goTo(index) }
                    HoverHandler { cursorShape: Qt.PointingHandCursor }
                }
            }

            Text {
                visible: queueController.count > 6
                text: "+" + (queueController.count - 6)
                color: Qt.alpha(Theme.m3_onSurface, 0.5)
                font.pixelSize: 10
                anchors.verticalCenter: parent.verticalCenter
            }
        }
    }

    // ════════════ تأثير الحبّة الثانوية: انبثاق/التحام الإشعار ════════════
    Rectangle {
        id: pillRing
        z: 100
        opacity: 0
        visible: opacity > 0
        color: "transparent"
        border.width: islandRow.anyExpanded ? 0 : 2
        border.color: Theme.m3_primary
        transformOrigin: Item.Center
    }

    // الحبّة تنضغط أفقيًا وتتمدد رأسيًا عند "الولادة"
    SequentialAnimation {
        id: pillBirthAnim
        ParallelAnimation {
            NumberAnimation { target: pillSquish; property: "xScale"; to: 0.93; duration: 90; easing.type: Easing.OutQuad }
            NumberAnimation { target: pillSquish; property: "yScale"; to: 1.10; duration: 90; easing.type: Easing.OutQuad }
        }
        ParallelAnimation {
            NumberAnimation { target: pillSquish; property: "xScale"; to: 1; duration: 420; easing.type: Easing.OutBack; easing.overshoot: 2.2 }
            NumberAnimation { target: pillSquish; property: "yScale"; to: 1; duration: 420; easing.type: Easing.OutBack; easing.overshoot: 2.2 }
        }
    }

    // الحبّة تنتفخ أفقيًا عند "البلع"
    SequentialAnimation {
        id: pillSwallowAnim
        ParallelAnimation {
            NumberAnimation { target: pillSquish; property: "xScale"; to: 1.09; duration: 80; easing.type: Easing.OutQuad }
            NumberAnimation { target: pillSquish; property: "yScale"; to: 0.91; duration: 80; easing.type: Easing.OutQuad }
        }
        ParallelAnimation {
            NumberAnimation { target: pillSquish; property: "xScale"; to: 1; duration: 460; easing.type: Easing.OutBack; easing.overshoot: 2.4 }
            NumberAnimation { target: pillSquish; property: "yScale"; to: 1; duration: 460; easing.type: Easing.OutBack; easing.overshoot: 2.4 }
        }
    }

    // حلقة تنطلق للخارج عند الانبثاق
    ParallelAnimation {
        id: ringOutAnim
        NumberAnimation { target: pillRing; property: "scale"; from: 1.0; to: 1.22; duration: 480; easing.type: Easing.OutCubic }
        NumberAnimation { target: pillRing; property: "opacity"; from: 0.7; to: 0; duration: 480; easing.type: Easing.OutQuad }
    }

    // حلقة تنكمش للداخل عند الالتحام
    ParallelAnimation {
        id: ringInAnim
        NumberAnimation { target: pillRing; property: "scale"; from: 1.35; to: 1.0; duration: 300; easing.type: Easing.OutCubic }
        SequentialAnimation {
            NumberAnimation { target: pillRing; property: "opacity"; from: 0; to: 0.85; duration: 120 }
            NumberAnimation { target: pillRing; property: "opacity"; to: 0; duration: 200; easing.type: Easing.OutQuad }
        }
    }

    function placeRing() {
        const p = secondaryPill.mapToItem(null, 0, 0)
        pillRing.x = p.x
        pillRing.y = p.y
        pillRing.width = secondaryPill.width
        pillRing.height = secondaryPill.height
        pillRing.radius = secondaryPill.height / 2
    }

    function playPillEmerge() {
        ringInAnim.stop(); pillSwallowAnim.stop()
        placeRing()
        ringOutAnim.restart()
        pillBirthAnim.restart()
    }

    function playPillAbsorb() {
        ringOutAnim.stop(); pillBirthAnim.stop()
        placeRing()
        ringInAnim.restart()
        pillSwallowAnim.restart()
    }
}