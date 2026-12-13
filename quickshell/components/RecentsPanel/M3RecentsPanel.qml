// M3RecentsPanel.qml — Material 3 Expressive Edition
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.themes 1.0

PanelWindow {
    id: recentAppsWindow

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    color: "transparent"
    visible: false
    focusable: true

    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell:recentAapps"

    readonly property bool isRtl: Qt.application.layoutDirection === Qt.RightToLeft

    signal closeRequested(var toplevel)
    signal focusRequested(var toplevel)

    // ------------------------------------------------------------------
    // نظام ألوان Material 3 Expressive (مع قيم احتياطية آمنة)
    // ------------------------------------------------------------------
    readonly property color colPrimary: Theme.m3_primary ?? "#D0BCFF"
    readonly property color colOnPrimary: Theme.m3_onPrimary ?? "#381E72"
    readonly property color colPrimaryContainer: Theme.m3_primaryContainer ?? "#4F378B"
    readonly property color colOnPrimaryContainer: Theme.m3_onPrimaryContainer ?? "#EADDFF"
    readonly property color colSecondaryContainer: Theme.m3_secondaryContainer ?? "#4A4458"
    readonly property color colOnSecondaryContainer: Theme.m3_onSecondaryContainer ?? "#E8DEF8"
    readonly property color colSurface: Theme.m3_surface ?? "#141218"
    readonly property color colSurfaceContainer: Theme.m3_surfaceContainer ?? "#211F26"
    readonly property color colSurfaceContainerHigh: Theme.m3_surfaceContainerHigh ?? "#2B2930"
    readonly property color colSurfaceContainerHighest: Theme.m3_surfaceContainerHighest ?? "#36343B"
    readonly property color colOnSurface: Theme.m3_onSurface ?? "#E6E0E9"
    readonly property color colOnSurfaceVariant: Theme.m3_onSurfaceVariant ?? "#CAC4D0"
    readonly property color colOutlineVariant: Theme.m3_outlineVariant ?? "#49454F"
    readonly property color colError: Theme.m3_error ?? "#F2B8B5"
    readonly property color colErrorContainer: Theme.m3_errorContainer ?? "#8C1D18"
    readonly property color colOnErrorContainer: Theme.m3_onErrorContainer ?? "#F9DEDC"

    // مقاييس الانحناء (M3 Expressive Shape Scale)
    readonly property int cardRadiusFocused: 28
    readonly property int cardRadiusIdle: 36

    // ------------------------------------------------------------------
    // الحالة العامة والخصائص
    // ------------------------------------------------------------------
    property string typeAheadBuffer: ""
    property string lastPressedKeyLabel: ""
    property var pendingCloseAddresses: ({})

    function _fmtAddr(raw) {
        return (!raw || raw.startsWith("0x")) ? raw : ("0x" + raw)
    }

    function focusToplevelByAddress(address) {
        if (!address) return
        Hyprland.dispatch(`hl.dsp.focus({ window = "address:${_fmtAddr(address)}" })`)
    }

    function closeToplevelByAddress(address) {
        if (!address) return
        const formatted = _fmtAddr(address)

        let pending = Object.assign({}, pendingCloseAddresses)
        pending[formatted] = true
        pendingCloseAddresses = pending

        Hyprland.dispatch(`hl.dsp.window.close({ window = "address:${formatted}" })`)
        closeVerifyTimer.startVerification(formatted, 0)
    }

    function killToplevelByAddress(address) {
        if (!address) return
        Hyprland.dispatch(`hl.dsp.window.kill({ window = "address:${_fmtAddr(address)}" })`)
    }

    onCloseRequested: (toplevel) => {
        if (toplevel) closeToplevelByAddress(toplevel.address)
    }

    onFocusRequested: (toplevel) => {
        if (toplevel) {
            focusToplevelByAddress(toplevel.address)
            recentAppsWindow.visible = false
        }
    }

    HyprlandFocusGrab {
        id: focusGrab
        windows: [recentAppsWindow]
        active: recentAppsWindow.visible
        onCleared: if (recentAppsWindow.visible) recentAppsWindow.visible = false
    }

    Timer {
        id: typeAheadResetTimer
        interval: 900
        onTriggered: recentAppsWindow.typeAheadBuffer = ""
    }

    Timer {
        id: keyFeedbackResetTimer
        interval: 650
        onTriggered: recentAppsWindow.lastPressedKeyLabel = ""
    }

    Timer {
        id: wheelNavThrottle
        interval: 320
        repeat: false
    }

    function flashKey(label) {
        lastPressedKeyLabel = label
        keyFeedbackResetTimer.restart()
    }

    onVisibleChanged: {
        if (visible) {
            syncToActiveWindow()
            focusRetryTimer.start()
        } else {
            typeAheadBuffer = ""
            lastPressedKeyLabel = ""
            pendingCloseAddresses = ({})
        }
    }

    Timer {
        id: focusRetryTimer
        interval: 10
        onTriggered: {
            carouselList.forceActiveFocus()
            if (!carouselList.activeFocus) focusRetryTimer2.start()
        }
    }

    Timer {
        id: focusRetryTimer2
        interval: 60
        onTriggered: carouselList.forceActiveFocus()
    }

    function syncToActiveWindow() {
        if (!Hyprland.activeToplevel) return
        for (let i = 0; i < Hyprland.toplevels.values.length; i++) {
            if (Hyprland.toplevels.values[i] === Hyprland.activeToplevel) {
                carouselList.currentIndex = i
                break
            }
        }
    }

    function resolveIconName(toplevel) {
        if (!toplevel) return "application-x-executable"
        return toplevel.wayland ? toplevel.wayland.appId : toplevel.class
    }

    function resolveAppName(toplevel) {
        if (!toplevel) return ""
        let raw = toplevel.class && toplevel.class.length > 0 ? toplevel.class : toplevel.title
        return raw ? raw.charAt(0).toUpperCase() + raw.slice(1) : ""
    }

    function resolveWindowTitle(toplevel) {
        if (!toplevel || !toplevel.title) return ""
        const appName = resolveAppName(toplevel).toLowerCase()
        return toplevel.title.toLowerCase() === appName ? "" : toplevel.title
    }

    Timer {
        id: closeVerifyTimer
        property string addressToVerify: ""
        property int attempt: 0
        interval: 400
        onTriggered: {
            Hyprland.refreshToplevels()
            let stillOpen = Hyprland.toplevels.values.some(t => t && _fmtAddr(t.address) === addressToVerify)
            let pending = Object.assign({}, recentAppsWindow.pendingCloseAddresses)

            if (!stillOpen) {
                delete pending[addressToVerify]
                recentAppsWindow.pendingCloseAddresses = pending
                return
            }

            if (attempt >= 2) {
                recentAppsWindow.killToplevelByAddress(addressToVerify)
                delete pending[addressToVerify]
                recentAppsWindow.pendingCloseAddresses = pending
                return
            }

            Hyprland.dispatch(`hl.dsp.window.close({ window = "address:${addressToVerify}" })`)
            startVerification(addressToVerify, attempt + 1)
        }

        function startVerification(addr, att) {
            addressToVerify = addr
            attempt = att
            restart()
        }
    }

    function jumpToTypedName(letter) {
        typeAheadBuffer += letter.toLowerCase()
        typeAheadResetTimer.restart()
        for (let i = 0; i < carouselList.count; i++) {
            if (resolveAppName(Hyprland.toplevels.values[i]).toLowerCase().startsWith(typeAheadBuffer)) {
                carouselList.currentIndex = i
                return
            }
        }
    }

    function requestCloseAll() {
        for (let i = 0; i < carouselList.count; i++) {
            const t = Hyprland.toplevels.values[i]
            if (t) closeToplevelByAddress(t.address)
        }
        flashKey("مسح الكل")
    }

    // ------------------------------------------------------------------
    // خلفية Scrim متدرجة (التمويه يُدار عبر Hyprland layerrule للأداء)
    // ------------------------------------------------------------------
    Rectangle {
        id: backgroundScrim
        anchors.fill: parent
        z: 0
        opacity: recentAppsWindow.visible ? 1.0 : 0.0

        Behavior on opacity {
            NumberAnimation { duration: 280; easing.type: Easing.OutCubic }
        }

        gradient: Gradient {
            orientation: Gradient.Vertical
            GradientStop { position: 0.0; color: Qt.rgba(0.05, 0.04, 0.08, 0.72) }
            GradientStop { position: 0.5; color: Qt.rgba(0.05, 0.04, 0.08, 0.56) }
            GradientStop { position: 1.0; color: Qt.rgba(0.05, 0.04, 0.08, 0.78) }
        }
    }

    // اعتراض النقر خارج البطاقات
    MouseArea {
        id: outsideClickCatcher
        anchors.fill: parent
        z: 1
        onClicked: recentAppsWindow.visible = false
    }

    // ------------------------------------------------------------------
    // شريط الأدوات العلوي العائم (M3 Expressive Floating Toolbar)
    // ------------------------------------------------------------------
    Rectangle {
        id: topFloatingToolbar
        LayoutMirroring.enabled: recentAppsWindow.isRtl
        LayoutMirroring.childrenInherit: true
        anchors.top: parent.top
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.topMargin: recentAppsWindow.visible ? 24 : 8
        width: topToolbarRow.implicitWidth + 20
        height: 48
        radius: 24
        color: Qt.alpha(recentAppsWindow.colSurfaceContainerHigh, 0.92)
        border.width: 1
        border.color: Qt.alpha(recentAppsWindow.colOutlineVariant, 0.45)
        opacity: recentAppsWindow.visible ? 1.0 : 0.0
        z: 10

        Behavior on anchors.topMargin {
            NumberAnimation { duration: 360; easing.type: Easing.OutBack; easing.overshoot: 1.1 }
        }
        Behavior on opacity {
            NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
        }

        layer.enabled: recentAppsWindow.visible
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: Qt.rgba(0, 0, 0, 0.35)
            shadowBlur: 18
            shadowVerticalOffset: 6
        }

        RowLayout {
            id: topToolbarRow
            anchors.centerIn: parent
            spacing: 8

            // شارة عدد النوافذ
            Rectangle {
                Layout.preferredWidth: countRow.implicitWidth + 22
                Layout.preferredHeight: 34
                radius: 17
                color: recentAppsWindow.colSecondaryContainer

                RowLayout {
                    id: countRow
                    anchors.centerIn: parent
                    spacing: 8

                    Rectangle {
                        width: 8; height: 8; radius: 4
                        color: carouselList.activeFocus ? recentAppsWindow.colPrimary : recentAppsWindow.colError
                        ToolTip.visible: focusIndicatorMouse.containsMouse
                        ToolTip.delay: 200
                        ToolTip.text: carouselList.activeFocus ? "تركيز لوحة المفاتيح نشط" : "لا يوجد تركيز كيبورد"

                        Behavior on color { ColorAnimation { duration: 200 } }
                        MouseArea { id: focusIndicatorMouse; anchors.fill: parent; hoverEnabled: true }
                    }

                    Text {
                        color: recentAppsWindow.colOnSecondaryContainer
                        font.pixelSize: 13
                        font.weight: Font.DemiBold
                        text: carouselList.count > 0 ? `${carouselList.count} نوافذ مفتوحة` : "لا توجد نوافذ"
                    }
                }
            }

            // شارة الإغلاق الجاري
            Rectangle {
                visible: Object.keys(recentAppsWindow.pendingCloseAddresses).length > 0
                Layout.preferredWidth: pendingLabel.implicitWidth + 22
                Layout.preferredHeight: 34
                radius: 17
                color: recentAppsWindow.colPrimaryContainer

                Text {
                    id: pendingLabel
                    anchors.centerIn: parent
                    text: `جارٍ إغلاق ${Object.keys(recentAppsWindow.pendingCloseAddresses).length}...`
                    color: recentAppsWindow.colOnPrimaryContainer
                    font.pixelSize: 12
                    font.weight: Font.Medium
                }
            }

            // زر "مسح الكل" مع Shape Morphing عند التمرير والضغط
            Rectangle {
                id: clearAllBtn
                visible: carouselList.count > 1
                Layout.preferredWidth: clearAllLabel.implicitWidth + 26
                Layout.preferredHeight: 34
                radius: clearAllMouse.pressed ? 10 : (clearAllMouse.containsMouse ? 13 : 17)
                color: clearAllMouse.containsMouse
                       ? recentAppsWindow.colErrorContainer
                       : Qt.alpha(recentAppsWindow.colSurfaceContainerHighest, 0.9)
                scale: clearAllMouse.pressed ? 0.94 : 1.0

                Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                Behavior on color { ColorAnimation { duration: 160 } }
                Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutBack } }

                Text {
                    id: clearAllLabel
                    anchors.centerIn: parent
                    color: clearAllMouse.containsMouse ? recentAppsWindow.colOnErrorContainer : recentAppsWindow.colOnSurface
                    font.pixelSize: 13
                    font.weight: Font.DemiBold
                    text: "مسح الكل"
                    Behavior on color { ColorAnimation { duration: 160 } }
                }

                MouseArea {
                    id: clearAllMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: recentAppsWindow.requestCloseAll()
                }
            }
        }
    }

    // شارة التغذية البصرية للمفاتيح المضغوطة
    Rectangle {
        anchors.top: topFloatingToolbar.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.topMargin: 12
        width: keyFeedbackLabel.implicitWidth + 28
        height: 30
        radius: 15
        color: recentAppsWindow.colPrimary
        opacity: recentAppsWindow.lastPressedKeyLabel.length > 0 ? 1.0 : 0.0
        scale: recentAppsWindow.lastPressedKeyLabel.length > 0 ? 1.0 : 0.78
        z: 10

        Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.OutBack; easing.overshoot: 1.4 } }

        Text {
            id: keyFeedbackLabel
            anchors.centerIn: parent
            text: recentAppsWindow.lastPressedKeyLabel
            color: recentAppsWindow.colOnPrimary
            font.pixelSize: 12
            font.weight: Font.Bold
        }
    }

    // ------------------------------------------------------------------
    // الكاروسيل الرئيسي (ListView)
    // ------------------------------------------------------------------
    ListView {
        id: carouselList
        LayoutMirroring.enabled: recentAppsWindow.isRtl
        LayoutMirroring.childrenInherit: true
        anchors.fill: parent
        anchors.topMargin: 96
        anchors.bottomMargin: 100
        z: 5

        property int cardWidth: Math.min(860, recentAppsWindow.width * 0.62)

        model: Hyprland.toplevels
        orientation: ListView.Horizontal
        spacing: -carouselList.cardWidth * 0.26
        snapMode: ListView.SnapToItem

        preferredHighlightBegin: width / 2 - carouselList.cardWidth / 2
        preferredHighlightEnd: width / 2 + carouselList.cardWidth / 2
        highlightRangeMode: ListView.StrictlyEnforceRange
        highlightMoveDuration: 340
        highlightMoveVelocity: -1
        clip: false
        interactive: false
        focus: true
        activeFocusOnTab: true

        scale: recentAppsWindow.visible ? 1.0 : 0.94
        opacity: recentAppsWindow.visible ? 1.0 : 0.0

        Behavior on scale { NumberAnimation { duration: 360; easing.type: Easing.OutBack; easing.overshoot: 1.05 } }
        Behavior on opacity { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }

        onModelChanged: if (count === 0) recentAppsWindow.visible = false

        onActiveFocusChanged: {
            if (!activeFocus && recentAppsWindow.visible) focusRetryTimer2.restart()
        }

        // حالة الفراغ بأسلوب M3 Expressive
        Rectangle {
            anchors.centerIn: parent
            visible: carouselList.count === 0
            width: 280; height: 150; radius: 32
            color: Qt.alpha(recentAppsWindow.colSurfaceContainerHigh, 0.9)
            border.width: 1
            border.color: Qt.alpha(recentAppsWindow.colOutlineVariant, 0.4)

            ColumnLayout {
                anchors.centerIn: parent
                spacing: 10
                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: "🗋"
                    font.pixelSize: 42
                    color: recentAppsWindow.colPrimary
                }
                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: "لا توجد نوافذ مفتوحة حالياً"
                    color: recentAppsWindow.colOnSurface
                    font.pixelSize: 15
                    font.weight: Font.Medium
                }
            }
        }

        // التنقل بعجلة الماوس ولوحة اللمس
        WheelHandler {
            id: mouseWheelNav
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            grabPermissions: PointerHandler.CanTakeOverFromAnything

            onWheel: (event) => {
                if (wheelNavThrottle.running) {
                    event.accepted = true
                    return
                }

                const deltaY = event.angleDelta.y
                const deltaX = event.angleDelta.x

                if (deltaY < 0 || deltaX < 0) {
                    if (carouselList.currentIndex < carouselList.count - 1) {
                        carouselList.incrementCurrentIndex()
                        recentAppsWindow.flashKey("▶")
                        wheelNavThrottle.restart()
                    }
                } else if (deltaY > 0 || deltaX > 0) {
                    if (carouselList.currentIndex > 0) {
                        carouselList.decrementCurrentIndex()
                        recentAppsWindow.flashKey("◀")
                        wheelNavThrottle.restart()
                    }
                }
                event.accepted = true
            }
        }

        Keys.onPressed: (event) => {
            const mods = event.modifiers
            const key = event.key

            const actions = {
                [Qt.Key_Left]: () => { if (currentIndex > 0) { decrementCurrentIndex(); flashKey("◀") } },
                [Qt.Key_Right]: () => { if (currentIndex < count - 1) { incrementCurrentIndex(); flashKey("▶") } },
                [Qt.Key_Tab]: () => { if (count > 0) { currentIndex = (currentIndex + 1) % count; flashKey("Tab ⇥") } },
                [Qt.Key_Backtab]: () => { if (count > 0) { currentIndex = (currentIndex - 1 + count) % count; flashKey("Shift+Tab") } },
                [Qt.Key_Home]: () => { currentIndex = 0; flashKey("Home") },
                [Qt.Key_End]: () => { if (count > 0) { currentIndex = count - 1; flashKey("End") } },
                [Qt.Key_PageUp]: () => { if (currentIndex > 0) { decrementCurrentIndex(); flashKey("PgUp") } },
                [Qt.Key_PageDown]: () => { if (currentIndex < count - 1) { incrementCurrentIndex(); flashKey("PgDn") } },
                [Qt.Key_Return]: () => { if (currentItem) { flashKey("Enter ↵"); currentItem.switchToApp() } },
                [Qt.Key_Enter]: () => { if (currentItem) { flashKey("Enter ↵"); currentItem.switchToApp() } },
                [Qt.Key_Space]: () => { if (currentItem) { flashKey("Space ␣"); currentItem.switchToApp() } },
                [Qt.Key_Escape]: () => recentAppsWindow.visible = false
            }

            if (actions[key]) {
                actions[key]()
                event.accepted = true
                return
            }

            if (key === Qt.Key_H && !(mods & Qt.ControlModifier)) {
                if (currentIndex > 0) { decrementCurrentIndex(); flashKey("H") }
                event.accepted = true; return
            }
            if (key === Qt.Key_L && !(mods & Qt.ControlModifier)) {
                if (currentIndex < count - 1) { incrementCurrentIndex(); flashKey("L") }
                event.accepted = true; return
            }

            if (key >= Qt.Key_1 && key <= Qt.Key_9) {
                let targetIdx = key - Qt.Key_1
                if (targetIdx < count) { currentIndex = targetIdx; flashKey((targetIdx + 1).toString()) }
                event.accepted = true; return
            }

            if (key === Qt.Key_Delete || key === Qt.Key_Backspace || (key === Qt.Key_W && (mods & Qt.ControlModifier))) {
                if (currentItem) { flashKey("✕ إغلاق"); currentItem.requestClose() }
                event.accepted = true; return
            }

            if (key === Qt.Key_A && (mods & Qt.ShiftModifier)) {
                recentAppsWindow.requestCloseAll()
                event.accepted = true; return
            }

            if (event.text && event.text.trim().length > 0 && /[a-zA-Z0-9]/.test(event.text)) {
                jumpToTypedName(event.text)
                flashKey(event.text.toUpperCase())
                event.accepted = true
            }
        }

        delegate: Item {
            id: cardWrapper
            width: carouselList.cardWidth
            height: ListView.view.height

            required property HyprlandToplevel modelData
            required property int index
            readonly property var waylandHandle: modelData?.wayland ?? null
            readonly property string stableAddress: modelData ? modelData.address : ""

            property real dragOffsetY: 0
            property bool isClosing: false
            property bool isHorizontalSwipe: false
            property real horizontalDragAccum: 0
            property real horizontalDragStartContentX: 0

            readonly property bool readyToCloseByDrag: dragOffsetY < -120

            function switchToApp() {
                if (modelData) recentAppsWindow.focusRequested(modelData)
            }

            function requestClose() {
                if (isClosing || !modelData) return
                isClosing = true
                recentAppsWindow.closeRequested(modelData)
                closeVisualAnim.start()
            }

            // حركة إغلاق تعبيرية (Spatial Expressive Exit)
            ParallelAnimation {
                id: closeVisualAnim
                NumberAnimation {
                    target: cardWrapper; property: "dragOffsetY"
                    to: -cardWrapper.height * 0.88; duration: 280
                    easing.type: Easing.InOutCubic
                }
                NumberAnimation {
                    target: cardWrapper; property: "scale"
                    to: 0.72; duration: 280
                    easing.type: Easing.OutCubic
                }
            }

            readonly property real itemCenter: x + width / 2
            readonly property real viewCenter: ListView.view.contentX + ListView.view.width / 2
            readonly property real distanceFromCenter: viewCenter - itemCenter
            readonly property real absDist: Math.abs(distanceFromCenter)

            readonly property real normalizedDist: absDist / Math.max(1, ListView.view.width)
            readonly property real targetScale: Math.max(0.84, 1.0 - normalizedDist * 0.58)
            readonly property real targetOpacity: Math.max(0.38, 1.0 - normalizedDist * 1.45)
            readonly property real targetRotation: Math.max(-36, Math.min(36, distanceFromCenter * 0.075))

            readonly property bool isNearCenter: absDist < carouselList.cardWidth * 0.65
            readonly property bool isCentered: absDist < 55
            property real activeCornerRadius: isCentered ? recentAppsWindow.cardRadiusFocused : recentAppsWindow.cardRadiusIdle

            scale: targetScale
            opacity: Math.max(0, targetOpacity - Math.abs(dragOffsetY) / 320)
            z: 1000 - absDist
            y: dragOffsetY

            Behavior on scale {
                NumberAnimation { duration: 280; easing.type: Easing.OutBack; easing.overshoot: 1.15 }
            }
            Behavior on opacity { NumberAnimation { duration: 200; easing.type: Easing.OutQuad } }
            Behavior on activeCornerRadius { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }

            transform: Rotation {
                origin.x: width / 2
                origin.y: height / 2
                axis { x: 0; y: 1; z: 0 }
                angle: targetRotation
                Behavior on angle { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }
            }

            // معالج السحب الموحد (أفقي للتنقل، عمودي للأعلى للإغلاق)
            DragHandler {
                id: masterSwipeHandler
                target: null
                acceptedButtons: Qt.LeftButton

                onActiveChanged: {
                    if (active) {
                        cardWrapper.dragOffsetY = 0
                        cardWrapper.horizontalDragAccum = 0
                        cardWrapper.horizontalDragStartContentX = carouselList.contentX
                        cardWrapper.isHorizontalSwipe = false
                    } else {
                        if (cardWrapper.isHorizontalSwipe) {
                            const threshold = carouselList.cardWidth * 0.18
                            if (cardWrapper.horizontalDragAccum > threshold && carouselList.currentIndex > 0) {
                                carouselList.decrementCurrentIndex()
                            } else if (cardWrapper.horizontalDragAccum < -threshold && carouselList.currentIndex < carouselList.count - 1) {
                                carouselList.incrementCurrentIndex()
                            } else {
                                carouselList.positionViewAtIndex(carouselList.currentIndex, ListView.Center)
                            }
                        } else {
                            if (cardWrapper.readyToCloseByDrag) {
                                cardWrapper.requestClose()
                            } else {
                                releaseAnim.start()
                            }
                        }
                    }
                }

                onTranslationChanged: {
                    if (!active) return

                    if (!cardWrapper.isHorizontalSwipe && (Math.abs(translation.x) > 8 || Math.abs(translation.y) > 8)) {
                        cardWrapper.isHorizontalSwipe = Math.abs(translation.x) > Math.abs(translation.y)
                    }

                    if (cardWrapper.isHorizontalSwipe) {
                        cardWrapper.horizontalDragAccum = translation.x
                        const dragFactor = Qt.application.layoutDirection === Qt.RightToLeft ? 1 : -1
                        carouselList.contentX = cardWrapper.horizontalDragStartContentX + (translation.x * dragFactor)
                    } else if (translation.y < 0) {
                        cardWrapper.dragOffsetY = translation.y
                    }
                }
            }

            NumberAnimation {
                id: releaseAnim
                target: cardWrapper
                property: "dragOffsetY"
                to: 0
                duration: 280
                easing.type: Easing.OutBack
                easing.overshoot: 1.3
            }

            // ----------------------------------------------------------
            // ترويسة التطبيق التعبيرية (M3 Expressive App Header Pill)
            // ----------------------------------------------------------
            Rectangle {
                id: appHeader
                anchors.bottom: cardContainer.top
                anchors.bottomMargin: 16
                anchors.horizontalCenter: cardContainer.horizontalCenter
                height: 52
                width: Math.min(cardWrapper.width * 0.88, headerRow.implicitWidth + 28)
                radius: 26
                color: Qt.alpha(recentAppsWindow.colSurfaceContainerHigh, 0.94)
                border.width: 1
                border.color: cardWrapper.readyToCloseByDrag
                              ? recentAppsWindow.colError
                              : Qt.alpha(recentAppsWindow.colOutlineVariant, 0.5)
                opacity: absDist < 160 ? 1.0 : 0.0
                scale: absDist < 160 ? 1.0 : 0.92

                Behavior on opacity { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
                Behavior on scale { NumberAnimation { duration: 240; easing.type: Easing.OutBack } }
                Behavior on border.color { ColorAnimation { duration: 180 } }

                RowLayout {
                    id: headerRow
                    anchors.centerIn: parent
                    width: Math.min(implicitWidth, parent.width - 24)
                    spacing: 12

                    // حاوية الأيقونة بأسلوب Squircle
                    Rectangle {
                        Layout.preferredWidth: 36
                        Layout.preferredHeight: 36
                        radius: 12
                        color: cardWrapper.modelData && cardWrapper.modelData.activated
                               ? recentAppsWindow.colPrimaryContainer
                               : recentAppsWindow.colSurfaceContainerHighest

                        Image {
                            anchors.centerIn: parent
                            width: 24; height: 24
                            source: Quickshell.iconPath(resolveIconName(cardWrapper.modelData), "application-x-executable")
                            fillMode: Image.PreserveAspectFit
                            smooth: true
                            mipmap: true
                        }
                    }

                    // اسم التطبيق + عنوان النافذة
                    ColumnLayout {
                        spacing: 1
                        Layout.fillWidth: true

                        Text {
                            text: resolveAppName(cardWrapper.modelData)
                            font.pixelSize: 14
                            font.weight: Font.Bold
                            color: recentAppsWindow.colOnSurface
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                        }

                        Text {
                            visible: text.length > 0
                            text: resolveWindowTitle(cardWrapper.modelData)
                            font.pixelSize: 11
                            font.weight: Font.Normal
                            color: recentAppsWindow.colOnSurfaceVariant
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                        }
                    }

                    // شارة "نشط" للنافذة الحالية
                    Rectangle {
                        visible: cardWrapper.modelData && cardWrapper.modelData.activated
                        Layout.preferredWidth: activeBadgeText.implicitWidth + 16
                        Layout.preferredHeight: 24
                        radius: 12
                        color: recentAppsWindow.colPrimaryContainer

                        Text {
                            id: activeBadgeText
                            anchors.centerIn: parent
                            text: "نشط"
                            font.pixelSize: 11
                            font.weight: Font.Bold
                            color: recentAppsWindow.colOnPrimaryContainer
                        }
                    }
                }
            }

            // شارة تفاعل السحب للأعلى للإغلاق
            Rectangle {
                anchors.bottom: appHeader.top
                anchors.bottomMargin: 8
                anchors.horizontalCenter: cardContainer.horizontalCenter
                width: swipeHintText.implicitWidth + 24
                height: 26
                radius: 13
                color: cardWrapper.readyToCloseByDrag
                       ? recentAppsWindow.colErrorContainer
                       : Qt.alpha(recentAppsWindow.colSurfaceContainer, 0.78)
                opacity: cardWrapper.isCentered ? 1.0 : 0.0
                scale: cardWrapper.readyToCloseByDrag ? 1.06 : 1.0

                Behavior on opacity { NumberAnimation { duration: 180 } }
                Behavior on color { ColorAnimation { duration: 160 } }
                Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutBack } }

                Text {
                    id: swipeHintText
                    anchors.centerIn: parent
                    text: cardWrapper.readyToCloseByDrag ? "أفلت للإغلاق" : "اسحب للأعلى أو اضغط Del للإغلاق"
                    color: cardWrapper.readyToCloseByDrag ? recentAppsWindow.colOnErrorContainer : recentAppsWindow.colOnSurfaceVariant
                    font.pixelSize: 11
                    font.weight: cardWrapper.readyToCloseByDrag ? Font.Bold : Font.Medium
                }
            }

            // ----------------------------------------------------------
            // حاوية بطاقة المعاينة (Card Container)
            // ----------------------------------------------------------
            Item {
                id: cardContainer
                anchors.centerIn: parent
                width: parent.width
                height: width * (9 / 16)

                layer.enabled: cardWrapper.isNearCenter
                layer.effect: MultiEffect {
                    shadowEnabled: true
                    shadowColor: Qt.rgba(0, 0, 0, cardWrapper.isCentered ? 0.65 : 0.35)
                    shadowBlur: cardWrapper.isCentered ? 28.0 : 14.0
                    shadowVerticalOffset: cardWrapper.isCentered ? 16 : 8
                }

                // خلفية وإطار البطاقة
                Rectangle {
                    id: cardBackground
                    anchors.fill: parent
                    radius: cardWrapper.activeCornerRadius
                    color: recentAppsWindow.colSurfaceContainerHigh
                    border.width: cardWrapper.readyToCloseByDrag ? 3 : (cardWrapper.isCentered ? 2.5 : 1)
                    border.color: cardWrapper.readyToCloseByDrag
                                  ? recentAppsWindow.colError
                                  : (cardWrapper.isCentered
                                     ? recentAppsWindow.colPrimary
                                     : Qt.alpha(recentAppsWindow.colOutlineVariant, 0.6))

                    Behavior on border.color { ColorAnimation { duration: 180 } }
                    Behavior on border.width { NumberAnimation { duration: 180 } }
                }

                // حاوية المعاينة المقصوصة بانحناء M3
                Item {
                    id: previewContainer
                    anchors.fill: parent
                    anchors.margins: 2

                    layer.enabled: true
                    layer.smooth: true
                    layer.effect: MultiEffect {
                        maskEnabled: true
                        maskThresholdMin: 0.5
                        maskSpreadAtMin: 0.05
                        maskSource: ShaderEffectSource {
                            sourceItem: Rectangle {
                                width: previewContainer.width
                                height: previewContainer.height
                                radius: Math.max(0, cardWrapper.activeCornerRadius - 2)
                            }
                        }
                    }

                    Rectangle {
                        anchors.fill: parent
                        color: recentAppsWindow.colSurface
                        visible: !previewView.hasContent
                    }

                    Item {
                        id: previewClipRegion
                        anchors.fill: parent
                        clip: true

                        ScreencopyView {
                            id: previewView
                            captureSource: recentAppsWindow.visible ? cardWrapper.waylandHandle : null
                            live: cardWrapper.isCentered && recentAppsWindow.visible && cardWrapper.waylandHandle !== null
                            paintCursor: false
                            anchors.centerIn: parent

                            readonly property real sourceAspect: (hasContent && sourceSize.width > 0 && sourceSize.height > 0)
                                                                 ? (sourceSize.width / sourceSize.height) : (16 / 9)
                            readonly property real containerAspect: previewContainer.width / Math.max(1, previewContainer.height)

                            width: Math.min(previewContainer.width,
                                            sourceAspect > containerAspect ? previewContainer.width : previewContainer.height * sourceAspect)
                            height: Math.min(previewContainer.height,
                                             sourceAspect > containerAspect ? previewContainer.width / sourceAspect : previewContainer.height)

                            Behavior on opacity { NumberAnimation { duration: 200 } }
                            opacity: hasContent ? 1.0 : 0.0

                            function safeCapture() {
                                if (!recentAppsWindow.visible || live || !captureSource) return
                                Qt.callLater(function() {
                                    if (recentAppsWindow.visible && !previewView.live && previewView.captureSource) {
                                        previewView.captureFrame()
                                    }
                                })
                            }

                            Component.onCompleted: safeCapture()

                            Connections {
                                target: recentAppsWindow
                                function onVisibleChanged() {
                                    if (recentAppsWindow.visible) previewView.safeCapture()
                                }
                            }

                            Connections {
                                target: cardWrapper
                                function onIsNearCenterChanged() {
                                    if (cardWrapper.isNearCenter) previewView.safeCapture()
                                }
                            }
                        }
                    }

                    // تدرج سفلي خفيف لتعزيز التباين
                    Rectangle {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        height: parent.height * 0.2
                        visible: previewView.hasContent
                        gradient: Gradient {
                            orientation: Gradient.Vertical
                            GradientStop { position: 0.0; color: "transparent" }
                            GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, 0.26) }
                        }
                    }

                    Image {
                        anchors.centerIn: parent
                        width: 52; height: 52
                        visible: !previewView.hasContent
                        source: Quickshell.iconPath(resolveIconName(cardWrapper.modelData), "application-x-executable")
                        mipmap: true; asynchronous: true; opacity: 0.75
                    }

                    BusyIndicator {
                        anchors.centerIn: parent
                        running: !previewView.hasContent && cardWrapper.waylandHandle !== null
                        visible: running
                    }
                }

                // رقم الاختصار السريع (1-9)
                Rectangle {
                    visible: cardWrapper.index < 9 && cardWrapper.isNearCenter
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.margins: 16
                    width: 28; height: 28; radius: 10
                    color: cardWrapper.isCentered
                           ? recentAppsWindow.colPrimaryContainer
                           : Qt.alpha(recentAppsWindow.colSurfaceContainerHigh, 0.85)
                    opacity: cardWrapper.isCentered ? 0.96 : 0.55
                    z: 20

                    Behavior on opacity { NumberAnimation { duration: 200 } }
                    Behavior on color { ColorAnimation { duration: 180 } }

                    Text {
                        anchors.centerIn: parent
                        text: (cardWrapper.index + 1).toString()
                        color: cardWrapper.isCentered
                               ? recentAppsWindow.colOnPrimaryContainer
                               : recentAppsWindow.colOnSurface
                        font.pixelSize: 12
                        font.weight: Font.Bold
                    }
                }

                // زر الإغلاق بتأثير M3 Expressive Shape Morphing
                Rectangle {
                    id: closeButton
                    anchors.top: parent.top
                    anchors.right: parent.right
                    anchors.margins: 16
                    width: 34; height: 34
                    radius: closeMouseArea.pressed ? 10 : (closeMouseArea.containsMouse ? 12 : 17)
                    color: closeMouseArea.containsMouse
                           ? recentAppsWindow.colErrorContainer
                           : Qt.alpha(recentAppsWindow.colSurfaceContainerHigh, 0.88)
                    border.width: 1
                    border.color: closeMouseArea.containsMouse
                                  ? recentAppsWindow.colError
                                  : Qt.alpha(recentAppsWindow.colOutlineVariant, 0.5)
                    opacity: cardWrapper.isCentered ? 1.0 : 0.0
                    scale: closeMouseArea.pressed ? 0.9 : (closeMouseArea.containsMouse ? 1.08 : 1.0)
                    z: 20

                    Behavior on opacity { NumberAnimation { duration: 200 } }
                    Behavior on radius { NumberAnimation { duration: 160; easing.type: Easing.OutBack } }
                    Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutBack } }
                    Behavior on color { ColorAnimation { duration: 150 } }

                    Text {
                        anchors.centerIn: parent
                        text: "\u2715"
                        color: closeMouseArea.containsMouse
                               ? recentAppsWindow.colOnErrorContainer
                               : recentAppsWindow.colOnSurface
                        font.pixelSize: 14
                        font.weight: Font.Bold
                    }

                    MouseArea {
                        id: closeMouseArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: (mouse) => { mouse.accepted = true; cardWrapper.requestClose() }
                    }
                }

                // تفاعل النقر على البطاقة
                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: cardWrapper.isCentered ? Qt.PointingHandCursor : Qt.ArrowCursor
                    acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                    onClicked: (mouse) => {
                        mouse.accepted = true
                        if (mouse.button === Qt.MiddleButton) { cardWrapper.requestClose(); return }
                        if (cardWrapper.isCentered) cardWrapper.switchToApp()
                        else carouselList.positionViewAtIndex(index, ListView.Center)
                        carouselList.forceActiveFocus()
                    }
                }
            }
        }
    }

    // ------------------------------------------------------------------
    // المنطقة السفلية: مؤشرات الصفحات التفاعلية + شريط الاختصارات
    // ------------------------------------------------------------------
    ColumnLayout {
        id: bottomDock
        LayoutMirroring.enabled: recentAppsWindow.isRtl
        LayoutMirroring.childrenInherit: true
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: recentAppsWindow.visible ? 22 : 4
        spacing: 14
        opacity: recentAppsWindow.visible ? 1.0 : 0.0
        z: 10

        Behavior on anchors.bottomMargin {
            NumberAnimation { duration: 360; easing.type: Easing.OutBack; easing.overshoot: 1.1 }
        }
        Behavior on opacity {
            NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
        }

        // مؤشرات الصفحات القابلة للنقر (Expressive Pill Dots)
        Row {
            Layout.alignment: Qt.AlignHCenter
            spacing: 8
            visible: carouselList.count > 1

            Repeater {
                model: carouselList.count
                Rectangle {
                    readonly property bool isCurrent: index === carouselList.currentIndex
                    width: isCurrent ? 28 : (dotMouse.containsMouse ? 14 : 8)
                    height: 8
                    radius: 4
                    color: isCurrent
                           ? recentAppsWindow.colPrimary
                           : (dotMouse.containsMouse ? recentAppsWindow.colOnSurfaceVariant : Qt.alpha(recentAppsWindow.colOutlineVariant, 0.85))

                    Behavior on width { NumberAnimation { duration: 240; easing.type: Easing.OutBack; easing.overshoot: 1.2 } }
                    Behavior on color { ColorAnimation { duration: 180 } }

                    MouseArea {
                        id: dotMouse
                        anchors.fill: parent
                        anchors.margins: -4
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            carouselList.currentIndex = index
                            carouselList.forceActiveFocus()
                        }
                    }
                }
            }
        }

        // شريط اختصارات لوحة المفاتيح بأسلوب M3 Expressive
        Rectangle {
            id: hintBar
            Layout.alignment: Qt.AlignHCenter
            Layout.preferredWidth: Math.min(recentAppsWindow.width - 48, hintRow.implicitWidth + 32)
            Layout.preferredHeight: 38
            radius: 19
            color: Qt.alpha(recentAppsWindow.colSurfaceContainerHigh, 0.88)
            border.width: 1
            border.color: Qt.alpha(recentAppsWindow.colOutlineVariant, 0.4)

            RowLayout {
                id: hintRow
                anchors.centerIn: parent
                spacing: 14

                Repeater {
                    model: [
                        { key: "1-9", label: "انتقال" },
                        { key: "Tab", label: "التالي" },
                        { key: "◀ ▶", label: "تنقل" },
                        { key: "Enter", label: "تبديل" },
                        { key: "Del", label: "إغلاق" },
                        { key: "Shift+A", label: "مسح الكل" },
                        { key: "Esc", label: "خروج" }
                    ]

                    RowLayout {
                        spacing: 6
                        Rectangle {
                            color: recentAppsWindow.colSurfaceContainerHighest
                            radius: 7
                            border.width: 1
                            border.color: Qt.alpha(recentAppsWindow.colOutlineVariant, 0.45)
                            Layout.preferredWidth: keyText.implicitWidth + 12
                            Layout.preferredHeight: 22

                            Text {
                                id: keyText
                                anchors.centerIn: parent
                                text: modelData.key
                                color: recentAppsWindow.colOnSurface
                                font.pixelSize: 11
                                font.weight: Font.Bold
                            }
                        }
                        Text {
                            text: modelData.label
                            color: recentAppsWindow.colOnSurfaceVariant
                            font.pixelSize: 12
                            font.weight: Font.Medium
                        }
                    }
                }
            }
        }
    }

    IpcHandler {
        target: "recentAapps"
        function toggle() { recentAppsWindow.visible = !recentAppsWindow.visible }
    }
}