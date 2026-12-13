// components/lockscreen/LockSurface.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.themes 1.0
import qs.services 1.0
import qs.modules
import qs.Config

Rectangle {
    id: root
    required property LockContext context
    readonly property var ctx: context

    color: Theme.m3_background
    clip: true
    LayoutMirroring.enabled: ctx.lang === "ar"
    LayoutMirroring.childrenInherit: true

    // ===== الحالات وثوابت الحركة التعبيرية =====
    property bool manualBouncer: false
    property bool bouncerActive: ctx.currentText.length > 0 || ctx.showFailure || manualBouncer
    property bool powerSheetOpen: false
    property bool keypadOpen: false
    property bool fullKeyboardOpen: false
    property bool dimmed: false
    property int idleSeconds: 0
    readonly property bool hasMedia: MusicService.activePlayer !== null
    readonly property bool wideLayout: root.width >= 1340
    property url wallpaper: ""
    property string detectedDesktopWallpaper: ""

    // جلب خلفية سطح المكتب النشطة تلقائياً
    Process {
        id: desktopWallpaperProc
        running: LockSettingsService.wallpaperMode === "desktop"
        command: [
            "bash", "-c",
            "WP=''; " +
            "if command -v swww >/dev/null 2>&1; then " +
            "  WP=$(swww query 2>/dev/null | grep -oP 'image:\\s*\\K.*' | head -n1); " +
            "fi; " +
            "if [ -z \"$WP\" ] && command -v hyprctl >/dev/null 2>&1; then " +
            "  WP=$(hyprctl hyprpaper listactive 2>/dev/null | awk -F' = ' '{print $2}' | head -n1); " +
            "fi; " +
            "if [ -z \"$WP\" ] && [ -f \"$HOME/.cache/swww/eDP-1\" ]; then " +
            "  WP=$(strings \"$HOME/.cache/swww/eDP-1\" 2>/dev/null | grep -E '^/' | head -n1); " +
            "fi; " +
            "if [ -z \"$WP\" ] && [ -d \"$HOME/.config/quickshell/wall\" ]; then " +
            "  WP=$(ls -t \"$HOME/.config/quickshell/wall\"/*.{jpg,jpeg,png,webp} 2>/dev/null | head -n1); " +
            "fi; " +
            "printf '%s' \"$WP\""
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                const p = this.text.trim()
                if (p !== "") root.detectedDesktopWallpaper = p
            }
        }
    }

    Connections {
        target: LockSettingsService
        function onWallpaperModeChanged() {
            if (LockSettingsService.wallpaperMode === "desktop") {
                desktopWallpaperProc.running = false
                desktopWallpaperProc.running = true
            }
        }
    }

    // تحديد مصدر الخلفية الفعلي بناءً على LockSettingsService
    readonly property url effectiveWallpaper: {
        if (LockSettingsService.wallpaperMode === "gradient") return ""
        if (LockSettingsService.wallpaperMode === "custom") {
            const p = LockSettingsService.customWallpaper.trim()
            if (p === "") return ""
            return p.indexOf("file://") === 0 ? p : "file://" + p
        }
        if (root.wallpaper.toString() !== "") return root.wallpaper
        if (root.detectedDesktopWallpaper !== "") {
            const dp = root.detectedDesktopWallpaper
            return dp.indexOf("file://") === 0 ? dp : "file://" + dp
        }
        return ""
    }

    readonly property int springFast: 240
    readonly property int springMedium: 400
    readonly property int springSlow: 540
    readonly property real springOvershoot: 1.32

    property var currentDate: new Date()
    Timer {
        running: !root.dimmed; repeat: true; interval: 1000
        onTriggered: root.currentDate = new Date()
    }

    onBouncerActiveChanged: {
        if (bouncerActive) {
            if (LockSettingsService.autoOpenKeypad && !fullKeyboardOpen) {
                keypadOpen = true
            }
            if (root.ctx.currentText.length === 0) {
                root.ctx.retryFaceManually()
            }
        } else {
            root.fullKeyboardOpen = false
            root.ctx.stopFace()
        }
    }

    function poke() { idleSeconds = 0; dimmed = false }
    Timer {
        running: true; repeat: true; interval: 1000
        onTriggered: {
            root.idleSeconds++
            if (root.idleSeconds === LockSettingsService.bouncerTimeout && root.ctx.currentText.length === 0 && !root.ctx.unlockInProgress) {
                root.manualBouncer = false
                root.keypadOpen = false
                root.fullKeyboardOpen = false
            }
            if (root.idleSeconds >= LockSettingsService.aodTimeout) root.dimmed = true
        }
    }

    Connections {
        target: root.ctx
        function onCurrentTextChanged() {
            if (root.ctx.currentText.length > 0) { root.manualBouncer = true; root.poke() }
        }
        function onShowFailureChanged() {
            if (root.ctx.showFailure) root.manualBouncer = true
        }
        function onFaceScanningChanged() {
            if (root.ctx.faceScanning) root.poke()
        }
    }

    // ===== الصلاة =====
    function prayerLabel() {
        const k = PrayerTimesService.nextPrayer
        return ctx.lang === "ar" ? (PrayerTimesService.prayerNames[k] || k) : ctx.tr(k)
    }
    function prayerTime() {
        let t = PrayerTimesService.nextPrayerTime || ""
        if (ctx.lang === "ar") t = t.replace("AM", "ص").replace("PM", "م")
        return ctx.digits(t)
    }
    function prayerRemaining() {
        const m = PrayerTimesService.minutesToNext
        const h = Math.floor(m / 60), mm = m % 60
        return ctx.tr("inMin") + " " + (h > 0 ? ctx.digits(h) + ctx.tr("hr") + " " : "") + ctx.digits(mm) + ctx.tr("min")
    }

    // =====================================================================
    // مكونات مشتركة بأسلوب M3 Expressive
    // =====================================================================
    Component {
        id: infoPillComp
        Rectangle {
            id: pill
            readonly property var host: parent
            readonly property string pIcon: host && host.icon !== undefined ? host.icon : ""
            readonly property string pLabel: host && host.label !== undefined ? host.label : ""
            readonly property color pAccent: host && host.accent !== undefined ? host.accent : Theme.m3_primary
            readonly property color pFill: host && host.fill !== undefined ? host.fill : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.72)
            readonly property bool clickable: host && host.interactive === true

            implicitHeight: 40
            height: 40
            implicitWidth: pillRow.implicitWidth + 34
            radius: pillMouse.containsPress ? 12 : (pillMouse.containsMouse && clickable ? 16 : 20)
            scale: pillMouse.containsPress ? 0.94 : 1.0
            color: pillMouse.containsMouse && clickable
                   ? Qt.tint(pFill, Qt.alpha(pAccent, 0.16))
                   : pFill
            border.color: pillMouse.containsMouse && clickable
                          ? Qt.alpha(pAccent, 0.45)
                          : Qt.alpha(Theme.m3_outlineVariant, 0.32)
            border.width: 1

            Behavior on radius { NumberAnimation { duration: root.springFast; easing.type: Easing.OutBack; easing.overshoot: root.springOvershoot } }
            Behavior on scale  { NumberAnimation { duration: root.springFast; easing.type: Easing.OutBack; easing.overshoot: root.springOvershoot } }
            Behavior on color  { ColorAnimation { duration: 160 } }

            RowLayout {
                id: pillRow
                anchors.centerIn: parent
                spacing: 8
                Text {
                    visible: pill.pIcon !== ""
                    text: pill.pIcon
                    font.pixelSize: 16
                    color: pill.pAccent
                }
                Text {
                    text: pill.pLabel
                    font.pixelSize: 13
                    font.weight: Font.Bold
                    color: Theme.m3_onSurface
                }
            }
            MouseArea {
                id: pillMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: pill.clickable ? Qt.PointingHandCursor : Qt.ArrowCursor
                onClicked: if (pill.host && pill.host.clicked) pill.host.clicked()
            }
        }
    }

    Component {
        id: roundButtonComp
        Rectangle {
            id: rb
            readonly property var host: parent
            readonly property string rIcon: host && host.icon !== undefined ? host.icon : ""
            readonly property color rIconColor: host && host.iconColor !== undefined ? host.iconColor : Theme.m3_onSurface
            readonly property color rFill: host && host.fill !== undefined ? host.fill : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.78)
            readonly property int rSize: host && host.size !== undefined ? host.size : 56
            readonly property int rIconSize: host && host.iconSize !== undefined ? host.iconSize : 21

            implicitWidth: rSize
            implicitHeight: rSize
            width: rSize
            height: rSize
            radius: rbMouse.containsPress ? rSize * 0.26 : (rbMouse.containsMouse ? rSize * 0.36 : rSize / 2)
            scale: rbMouse.containsPress ? 0.90 : (rbMouse.containsMouse ? 1.04 : 1.0)
            color: rbMouse.containsMouse ? Qt.tint(rFill, Qt.alpha(Theme.m3_primary, 0.14)) : rFill
            border.color: rbMouse.containsMouse ? Qt.alpha(Theme.m3_primary, 0.45) : Qt.alpha(Theme.m3_outlineVariant, 0.38)
            border.width: 1

            Behavior on radius { NumberAnimation { duration: root.springFast; easing.type: Easing.OutBack; easing.overshoot: root.springOvershoot } }
            Behavior on scale  { NumberAnimation { duration: root.springFast; easing.type: Easing.OutBack; easing.overshoot: root.springOvershoot } }
            Behavior on color  { ColorAnimation { duration: 150 } }

            Text { anchors.centerIn: parent; text: rb.rIcon; font.pixelSize: rb.rIconSize; color: rb.rIconColor }
            MouseArea {
                id: rbMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: if (rb.host && rb.host.clicked) rb.host.clicked()
            }
        }
    }

    // ===== التفاعل العام =====
    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        onPositionChanged: root.poke()
        onClicked: {
            root.poke()
            if (root.powerSheetOpen) root.powerSheetOpen = false
            else if (root.fullKeyboardOpen) root.fullKeyboardOpen = false
            else root.manualBouncer = !root.manualBouncer
            bouncerWidget.focusInput()
        }
        onWheel: wheel => {
            root.poke()
            if (wheel.angleDelta.y > 0) { root.manualBouncer = true; bouncerWidget.focusInput() }
            else if (wheel.angleDelta.y < 0 && root.ctx.currentText.length === 0) {
                root.manualBouncer = false
                root.fullKeyboardOpen = false
            }
        }
    }
    DragHandler {
        target: null
        yAxis.enabled: true
        xAxis.enabled: false
        onActiveChanged: {
            if (active) return
            root.poke()
            if (translation.y < -70) { root.manualBouncer = true; bouncerWidget.focusInput() }
            else if (translation.y > 70 && root.ctx.currentText.length === 0) {
                root.manualBouncer = false
                root.fullKeyboardOpen = false
            }
        }
    }

    // =====================================================================
    // 1) الخلفية التعبيرية متعددة الطبقات
    // =====================================================================
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            orientation: Gradient.Vertical
            GradientStop { position: 0.0; color: Qt.darker(Theme.m3_surfaceContainerLowest, 1.18) }
            GradientStop { position: 0.5; color: Theme.m3_background }
            GradientStop { position: 1.0; color: Qt.darker(Theme.m3_background, 1.42) }
        }
    }

    Image {
        id: wallpaperImg
        anchors.fill: parent
        source: root.effectiveWallpaper
        visible: false
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
    }
    MultiEffect {
        anchors.fill: parent
        source: wallpaperImg
        visible: wallpaperImg.status === Image.Ready && LockSettingsService.wallpaperMode !== "gradient"
        blurEnabled: true
        blur: root.bouncerActive ? LockSettingsService.blurBouncer : LockSettingsService.blurAmbient
        blurMax: 64
        saturation: LockSettingsService.wallpaperSaturation
        scale: (root.bouncerActive && LockSettingsService.wallpaperZoomOnAuth) ? 1.08 : 1.0
        Behavior on blur  { NumberAnimation { duration: root.springSlow } }
        Behavior on scale { NumberAnimation { duration: root.springSlow; easing.type: Easing.OutCubic } }
    }

    Rectangle {
        visible: LockSettingsService.ambientOrbs
        width: 860; height: 860; radius: 430
        x: root.bouncerActive ? parent.width * 0.20 : parent.width * 0.0
        y: root.bouncerActive ? -parent.height * 0.20 : -parent.height * 0.06
        color: "transparent"
        Behavior on x { NumberAnimation { duration: 750; easing.type: Easing.OutExpo } }
        Behavior on y { NumberAnimation { duration: 750; easing.type: Easing.OutExpo } }
        Rectangle {
            anchors.fill: parent; radius: parent.radius
            color: root.ctx.showFailure ? Qt.alpha(Theme.m3_error, 0.24)
                                        : Qt.alpha(Theme.m3_primary, root.bouncerActive ? 0.18 : 0.12)
            Behavior on color { ColorAnimation { duration: 450 } }
        }
        layer.enabled: true
        layer.effect: MultiEffect { blurEnabled: true; blur: 1.0; blurMax: 115 }
    }
    Rectangle {
        visible: LockSettingsService.ambientOrbs
        width: 680; height: 680; radius: 340
        x: root.bouncerActive ? parent.width * 0.44 : parent.width * 0.58
        y: root.bouncerActive ? parent.height * 0.48 : parent.height * 0.40
        color: "transparent"
        Behavior on x { NumberAnimation { duration: 850; easing.type: Easing.OutExpo } }
        Behavior on y { NumberAnimation { duration: 850; easing.type: Easing.OutExpo } }
        Rectangle {
            anchors.fill: parent; radius: parent.radius
            color: root.ctx.showFailure ? Qt.alpha(Theme.m3_errorContainer, 0.25)
                                        : Qt.alpha(Theme.m3_tertiaryContainer, 0.16)
            Behavior on color { ColorAnimation { duration: 450 } }
        }
        layer.enabled: true
        layer.effect: MultiEffect { blurEnabled: true; blur: 1.0; blurMax: 95 }
    }

    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, root.bouncerActive
                                 ? Math.min(0.75, LockSettingsService.backdropDim + 0.35)
                                 : LockSettingsService.backdropDim)
        Behavior on color { ColorAnimation { duration: root.springMedium } }
    }

    // =====================================================================
    // الواجهة الرئيسية
    // =====================================================================
    Item {
        id: stage
        anchors.fill: parent
        opacity: root.ctx.unlockSuccess ? 0.0 : 1.0
        scale: root.ctx.unlockSuccess ? 1.06 : 1.0
        Behavior on opacity { NumberAnimation { duration: 360; easing.type: Easing.InOutQuad } }
        Behavior on scale   { NumberAnimation { duration: 440; easing.type: Easing.OutBack } }

        // ---------- 1) شريط الحالة العلوي الموحد ----------
        RowLayout {
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.topMargin: 24
            anchors.leftMargin: 36
            anchors.rightMargin: 36
            spacing: 10

            Loader {
                visible: LockSettingsService.showUserPill
                sourceComponent: infoPillComp
                property string icon: "󰌾"
                property string label: root.ctx.username + "  •  " + root.ctx.networkName
                property color fill: Qt.alpha(Theme.m3_secondaryContainer, 0.60)
                property color accent: Theme.m3_onSecondaryContainer
            }

            Loader {
                visible: !root.bouncerActive && LockSettingsService.clockClickCycle
                sourceComponent: infoPillComp
                property string icon: "󰥔"
                property string label: lockClock.styleLabel()
                property color accent: Theme.m3_tertiary
                property bool interactive: true
                signal clicked()
                onClicked: { lockClock.cycleStyle(false); root.poke() }
            }

            Item { Layout.fillWidth: true }

            Rectangle {
                visible: root.ctx.capsLockOn
                height: 38; implicitWidth: capsRow.implicitWidth + 24; radius: 14
                color: Theme.m3_tertiaryContainer
                border.color: Qt.alpha(Theme.m3_tertiary, 0.5)
                border.width: 1
                RowLayout {
                    id: capsRow
                    anchors.centerIn: parent; spacing: 6
                    Text { text: "󰪛"; font.pixelSize: 15; color: Theme.m3_onTertiaryContainer }
                    Text { text: "CAPS"; font.pixelSize: 12; font.weight: Font.Black; color: Theme.m3_onTertiaryContainer }
                }
            }

            Loader {
                visible: LockSettingsService.showTopControls
                sourceComponent: infoPillComp
                property string icon: "󰌌"
                property string label: root.ctx.kbLayout
                property bool interactive: true
                signal clicked()
                onClicked: root.ctx.switchLayout()
            }

            Rectangle {
                id: volPill
                visible: LockSettingsService.showTopControls
                height: 40; implicitWidth: volRow.implicitWidth + 30
                radius: volMouse.containsPress ? 12 : 20
                scale: volMouse.containsPress ? 0.94 : 1.0
                color: Qt.alpha(Theme.m3_surfaceContainerHigh, 0.72)
                border.color: Qt.alpha(Theme.m3_outlineVariant, 0.35); border.width: 1
                Behavior on radius { NumberAnimation { duration: root.springFast; easing.type: Easing.OutBack } }
                Behavior on scale  { NumberAnimation { duration: root.springFast; easing.type: Easing.OutBack } }
                RowLayout {
                    id: volRow
                    anchors.centerIn: parent; spacing: 7
                    Text {
                        text: root.ctx.muted ? "󰖁" : (root.ctx.volume > 50 ? "󰕾" : "󰖀")
                        font.pixelSize: 16
                        color: root.ctx.muted ? Theme.m3_outline : Theme.m3_primary
                    }
                    Text {
                        text: root.ctx.digits(root.ctx.volume) + "%"
                        font.pixelSize: 12; font.weight: Font.Bold
                        color: root.ctx.muted ? Theme.m3_outline : Theme.m3_onSurface
                    }
                }
                MouseArea {
                    id: volMouse
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.ctx.toggleMute()
                    onWheel: wheel => root.ctx.changeVolume(wheel.angleDelta.y > 0 ? 5 : -5)
                }
            }

            Rectangle {
                height: 40; implicitWidth: sysRow.implicitWidth + 26; radius: 20
                color: Qt.alpha(Theme.m3_surfaceContainerHigh, 0.72)
                border.color: Qt.alpha(Theme.m3_outlineVariant, 0.35); border.width: 1
                RowLayout {
                    id: sysRow
                    anchors.centerIn: parent; spacing: 10
                    Text {
                        text: root.ctx.networkConnected ? "󰤨" : "󰤭"
                        font.pixelSize: 16
                        color: root.ctx.networkConnected ? Theme.m3_primary : Theme.m3_outline
                    }
                    Rectangle {
                        visible: root.ctx.hasBattery
                        height: 24; implicitWidth: batRow.implicitWidth + 16; radius: 12
                        color: root.ctx.batteryCharging ? Theme.m3_primaryContainer
                               : (root.ctx.batteryPercent <= 20 ? Theme.m3_errorContainer
                                                                : Theme.m3_surfaceContainerHighest)
                        RowLayout {
                            id: batRow
                            anchors.centerIn: parent; spacing: 4
                            Text {
                                text: root.ctx.batteryCharging ? "󱐋" : "󰁹"
                                font.pixelSize: 13
                                color: root.ctx.batteryCharging ? Theme.m3_onPrimaryContainer
                                       : (root.ctx.batteryPercent <= 20 ? Theme.m3_onErrorContainer : Theme.m3_onSurface)
                            }
                            Text {
                                text: root.ctx.digits(root.ctx.batteryPercent) + "%"
                                font.pixelSize: 11; font.weight: Font.Black
                                color: root.ctx.batteryCharging ? Theme.m3_onPrimaryContainer
                                       : (root.ctx.batteryPercent <= 20 ? Theme.m3_onErrorContainer : Theme.m3_onSurface)
                            }
                        }
                    }
                }
            }
        }

        // ---------- 2) ويدجت الإشعارات المنفصل ----------
        LockNotificationsWidget {
            id: notifPanel
            anchors.right: LockSettingsService.notifSide === "right" ? parent.right : undefined
            anchors.left: LockSettingsService.notifSide === "left" ? parent.left : undefined
            anchors.rightMargin: 44
            anchors.leftMargin: 44
            anchors.verticalCenter: parent.verticalCenter
            context: root.ctx
            currentDate: root.currentDate
            compact: root.bouncerActive
            wideLayout: root.wideLayout && LockSettingsService.showNotifications
            maxVisible: LockSettingsService.maxNotifs
            onInteracted: root.poke()
        }

        // ---------- 3) الهيكل المركزي العصري ----------
        Item {
            anchors.fill: parent
            anchors.topMargin: 76
            anchors.bottomMargin: root.fullKeyboardOpen ? (lockVirtualKb.height + 24) : 96

            Behavior on anchors.bottomMargin {
                NumberAnimation { duration: 280; easing.type: Easing.OutQuint }
            }

            ColumnLayout {
                anchors.centerIn: parent
                width: Math.min(parent.width - 56, root.bouncerActive ? 560 : 500)
                spacing: 0

                Behavior on width {
                    NumberAnimation { duration: root.springMedium; easing.type: Easing.OutBack; easing.overshoot: 1.05 }
                }

                // أ) ويدجت الساعة المنفصل
                ExpressiveClock {
                    id: lockClock
                    visible: !root.fullKeyboardOpen
                    Layout.alignment: Qt.AlignHCenter
                    Layout.preferredWidth: parent.width
                    Layout.preferredHeight: implicitHeight
                    context: root.ctx
                    currentDate: root.currentDate
                    clockStyle: LockSettingsService.clockStyle
                    baseClockPx: LockSettingsService.clockSize
                    compact: root.bouncerActive
                    hasMedia: root.hasMedia && LockSettingsService.showMedia
                    dimmed: root.dimmed
                    onStyleCycled: newStyle => {
                        LockSettingsService.clockStyle = newStyle
                        root.poke()
                    }
                }

                Item {
                    visible: !root.bouncerActive && !root.fullKeyboardOpen && lockClock.clockStyle === "stacked"
                    Layout.preferredHeight: 88
                }

                // ب) شريط Smartspace الموحد
                RowLayout {
                    visible: !root.fullKeyboardOpen
                    Layout.alignment: Qt.AlignHCenter
                    Layout.topMargin: root.bouncerActive ? 6 : 12
                    Layout.bottomMargin: root.bouncerActive ? 18 : 22
                    spacing: 8

                    Loader {
                        sourceComponent: infoPillComp
                        property string icon: "󰃭"
                        property string label: root.ctx.digits(Qt.locale(root.ctx.lang === "ar" ? "ar_SA" : "en_US")
                                               .toString(root.currentDate, root.ctx.lang === "ar" ? "dddd، d MMMM" : "ddd, MMM d"))
                        property color fill: Qt.alpha(Theme.m3_surfaceContainerHigh, 0.80)
                    }
                    Loader {
                        sourceComponent: infoPillComp
                        visible: LockSettingsService.showWeather && root.ctx.weatherTemp !== "" && !root.bouncerActive
                        property string icon: root.ctx.weatherIcon
                        property string label: root.ctx.digits(root.ctx.weatherTemp)
                        property color accent: Theme.m3_tertiary
                        property color fill: Qt.alpha(Theme.m3_tertiaryContainer, 0.48)
                    }
                    Loader {
                        sourceComponent: infoPillComp
                        visible: LockSettingsService.showPrayer && PrayerTimesService.nextPrayer !== "" && !root.bouncerActive
                        property string icon: PrayerTimesService.inIqamahWindow ? "󰐝" : "󰥔"
                        property string label: PrayerTimesService.inIqamahWindow
                                               ? root.ctx.digits(PrayerTimesService.iqamahRemainingText)
                                               : root.prayerLabel() + " " + root.prayerTime()
                        property color accent: PrayerTimesService.inIqamahWindow ? Theme.m3_tertiary : Theme.m3_secondary
                        property color fill: Qt.alpha(Theme.m3_secondaryContainer, 0.48)
                    }
                    Loader {
                        sourceComponent: infoPillComp
                        visible: LockSettingsService.showNotifications && !root.wideLayout && notifPanel.totalCount > 0 && !root.bouncerActive
                        property string icon: "󰂚"
                        property string label: root.ctx.digits(notifPanel.totalCount)
                        property color accent: Theme.m3_onPrimaryContainer
                        property color fill: Theme.m3_primaryContainer
                    }
                }

                // شارة الوقت المتبقي للصلاة
                Rectangle {
                    visible: LockSettingsService.showPrayer && LockSettingsService.showPrayerRem && PrayerTimesService.nextPrayer !== "" && !root.bouncerActive && !(root.hasMedia && LockSettingsService.showMedia)
                    Layout.alignment: Qt.AlignHCenter
                    Layout.bottomMargin: 16
                    implicitWidth: remTxt.implicitWidth + 26
                    height: 28; radius: 14
                    color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.50)
                    Text {
                        id: remTxt
                        anchors.centerIn: parent
                        text: root.prayerLabel() + " " + root.prayerRemaining()
                        font.pixelSize: 12; font.weight: Font.Bold
                        color: Theme.m3_onSurfaceVariant
                    }
                }

                // رسالة الترحيب أو توقيع المالك المخصص
                Rectangle {
                    visible: LockSettingsService.showGreeting && LockSettingsService.customGreeting.trim() !== "" && !root.bouncerActive
                    Layout.alignment: Qt.AlignHCenter
                    Layout.bottomMargin: 16
                    implicitWidth: Math.min(parent.width, greetRow.implicitWidth + 28)
                    height: 32
                    radius: 16
                    color: Qt.alpha(Theme.m3_surfaceContainerHigh, 0.68)
                    border.color: Qt.alpha(Theme.m3_outlineVariant, 0.30)
                    border.width: 1

                    RowLayout {
                        id: greetRow
                        anchors.centerIn: parent
                        spacing: 7
                        Text { text: "󰦨"; font.pixelSize: 14; color: Theme.m3_primary }
                        Text {
                            text: LockSettingsService.customGreeting
                            font.pixelSize: 12
                            font.weight: Font.Bold
                            color: Theme.m3_onSurface
                            elide: Text.ElideRight
                        }
                    }
                }

                // ج) ويدجت المشغل المنفصل
                LockMediaWidget {
                    id: mediaWidget
                    Layout.fillWidth: true
                    Layout.bottomMargin: 18
                    Layout.preferredHeight: implicitHeight
                    visible: LockSettingsService.showMedia && root.hasMedia && !(root.bouncerActive && (root.keypadOpen || root.fullKeyboardOpen))
                    compact: root.bouncerActive
                    dimmed: root.dimmed
                    onInteracted: root.poke()
                }

                // د) كبسولة مسح الوجه التفاعلية
                FaceScanBadge {
                    id: faceBadge
                    Layout.alignment: Qt.AlignHCenter
                    Layout.bottomMargin: 14
                    context: root.ctx
                    compact: root.bouncerActive
                }

                // هـ) ويدجت المصادقة المنفصل (كبسولة -> بطاقة إدخال)
                LockBouncerWidget {
                    id: bouncerWidget
                    Layout.alignment: Qt.AlignHCenter
                    Layout.fillWidth: root.bouncerActive
                    Layout.preferredWidth: implicitWidth
                    Layout.preferredHeight: implicitHeight
                    context: root.ctx
                    active: root.bouncerActive
                    keypadOpen: root.keypadOpen
                    fullKeyboardOpen: root.fullKeyboardOpen
                    onActivateRequested: root.manualBouncer = true
                    onDeactivateRequested: {
                        root.manualBouncer = false
                        root.keypadOpen = false
                        root.fullKeyboardOpen = false
                        root.powerSheetOpen = false
                    }
                    onKeypadToggled: {
                        root.keypadOpen = !root.keypadOpen
                        if (root.keypadOpen) root.fullKeyboardOpen = false
                    }
                    onFullKeyboardToggled: {
                        root.fullKeyboardOpen = !root.fullKeyboardOpen
                        if (root.fullKeyboardOpen) {
                            root.manualBouncer = true
                            root.keypadOpen = false
                        }
                    }
                    onInteracted: root.poke()
                }
            }
        }

        // ---------- 4) الشريط السفلي ----------
        Item {
            visible: !root.fullKeyboardOpen
            anchors.bottom: parent.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottomMargin: 28
            anchors.leftMargin: 36
            anchors.rightMargin: 36
            height: 58

            Row {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                spacing: 12

                Loader {
                    sourceComponent: roundButtonComp
                    property string icon: root.bouncerActive ? "󰁅" : "󰌾"
                    property color fill: root.bouncerActive ? Theme.m3_primaryContainer : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.78)
                    property color iconColor: root.bouncerActive ? Theme.m3_onPrimaryContainer : Theme.m3_onSurface
                    signal clicked()
                    onClicked: {
                        root.manualBouncer = !root.manualBouncer
                        if (!root.manualBouncer) root.fullKeyboardOpen = false
                        root.poke()
                        bouncerWidget.focusInput()
                    }
                }

                Loader {
                    sourceComponent: roundButtonComp
                    property string icon: "󰌌"
                    property color fill: root.fullKeyboardOpen ? Theme.m3_primaryContainer : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.78)
                    property color iconColor: root.fullKeyboardOpen ? Theme.m3_onPrimaryContainer : Theme.m3_onSurface
                    signal clicked()
                    onClicked: {
                        root.fullKeyboardOpen = !root.fullKeyboardOpen
                        if (root.fullKeyboardOpen) {
                            root.manualBouncer = true
                            root.keypadOpen = false
                        }
                        root.poke()
                        bouncerWidget.focusInput()
                    }
                }
            }

            ColumnLayout {
                anchors.centerIn: parent
                visible: !root.powerSheetOpen
                spacing: 7
                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: root.bouncerActive ? root.ctx.tr("hintBounce") : root.ctx.tr("hintLock")
                    font.pixelSize: 12; font.weight: Font.Bold
                    color: Qt.alpha(Theme.m3_onSurfaceVariant, 0.85)
                }
                Rectangle {
                    Layout.alignment: Qt.AlignHCenter
                    width: root.bouncerActive ? 58 : 40; height: 5; radius: 2
                    color: root.bouncerActive ? Theme.m3_primary : Qt.alpha(Theme.m3_onSurface, 0.45)
                    Behavior on width { NumberAnimation { duration: root.springMedium; easing.type: Easing.OutBack } }
                }
            }

            Rectangle {
                visible: LockSettingsService.showPowerMenu
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                height: 56
                width: root.powerSheetOpen ? 336 : 56
                radius: root.powerSheetOpen ? 20 : 28
                color: root.powerSheetOpen ? Theme.m3_surfaceContainerHighest
                                           : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.78)
                border.color: root.powerSheetOpen ? Qt.alpha(Theme.m3_outline, 0.4) : Qt.alpha(Theme.m3_outlineVariant, 0.4)
                border.width: 1
                clip: true
                Behavior on width  { NumberAnimation { duration: root.springMedium; easing.type: Easing.OutBack; easing.overshoot: 1.15 } }
                Behavior on radius { NumberAnimation { duration: root.springMedium; easing.type: Easing.OutBack } }
                Behavior on color  { ColorAnimation { duration: 200 } }

                Text {
                    visible: !root.powerSheetOpen
                    anchors.centerIn: parent
                    text: "󰐥"; font.pixelSize: 22; color: Theme.m3_error
                }
                MouseArea {
                    visible: !root.powerSheetOpen
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.powerSheetOpen = true
                }

                RowLayout {
                    visible: root.powerSheetOpen
                    anchors.fill: parent
                    anchors.leftMargin: 8
                    anchors.rightMargin: 8
                    spacing: 6

                    Rectangle {
                        Layout.fillWidth: true; height: 42; radius: sleepBtn.containsPress ? 10 : 15
                        scale: sleepBtn.containsPress ? 0.94 : 1.0
                        color: sleepBtn.containsMouse ? Theme.m3_secondaryContainer : "transparent"
                        Behavior on radius { NumberAnimation { duration: 150 } }
                        Behavior on scale  { NumberAnimation { duration: 150 } }
                        RowLayout {
                            anchors.centerIn: parent; spacing: 6
                            Text { text: "󰤄"; font.pixelSize: 16; color: sleepBtn.containsMouse ? Theme.m3_onSecondaryContainer : Theme.m3_onSurface }
                            Text { text: root.ctx.tr("sleep"); font.pixelSize: 12; font.weight: Font.Bold; color: sleepBtn.containsMouse ? Theme.m3_onSecondaryContainer : Theme.m3_onSurface }
                        }
                        MouseArea { id: sleepBtn; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.ctx.suspend() }
                    }
                    Rectangle {
                        Layout.fillWidth: true; height: 42; radius: rebootBtn.containsPress ? 10 : 15
                        scale: rebootBtn.containsPress ? 0.94 : 1.0
                        color: rebootBtn.containsMouse ? Theme.m3_tertiaryContainer : "transparent"
                        Behavior on radius { NumberAnimation { duration: 150 } }
                        Behavior on scale  { NumberAnimation { duration: 150 } }
                        RowLayout {
                            anchors.centerIn: parent; spacing: 6
                            Text { text: "󰜉"; font.pixelSize: 16; color: rebootBtn.containsMouse ? Theme.m3_onTertiaryContainer : Theme.m3_onSurface }
                            Text { text: root.ctx.tr("reboot"); font.pixelSize: 12; font.weight: Font.Bold; color: rebootBtn.containsMouse ? Theme.m3_onTertiaryContainer : Theme.m3_onSurface }
                        }
                        MouseArea { id: rebootBtn; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.ctx.reboot() }
                    }
                    Rectangle {
                        Layout.fillWidth: true; height: 42; radius: offBtn.containsPress ? 10 : 15
                        scale: offBtn.containsPress ? 0.94 : 1.0
                        color: offBtn.containsMouse ? Theme.m3_error : Theme.m3_errorContainer
                        Behavior on radius { NumberAnimation { duration: 150 } }
                        Behavior on scale  { NumberAnimation { duration: 150 } }
                        RowLayout {
                            anchors.centerIn: parent; spacing: 6
                            Text { text: "󰐥"; font.pixelSize: 16; color: offBtn.containsMouse ? Theme.m3_onError : Theme.m3_onErrorContainer }
                            Text {
                                text: root.ctx.tr("off")
                                font.pixelSize: 12; font.weight: Font.Black
                                color: offBtn.containsMouse ? Theme.m3_onError : Theme.m3_onErrorContainer
                            }
                        }
                        MouseArea { id: offBtn; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.ctx.powerOff() }
                    }
                }
            }
        }

        // ---------- 5) لوحة المفاتيح الكاملة المدمجة لشاشة القفل ----------
        LockVirtualKeyboard {
            id: lockVirtualKb
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 16
            z: 30
            context: root.ctx
            open: root.fullKeyboardOpen
            onInteracted: root.poke()
            onCloseRequested: root.fullKeyboardOpen = false
        }
    }

    // ===== إخفات الشاشة (AOD) =====
    Rectangle {
        anchors.fill: parent
        color: "black"
        opacity: root.dimmed ? LockSettingsService.aodDimOpacity : 0.0
        visible: opacity > 0.01
        enabled: false
        Behavior on opacity { NumberAnimation { duration: 900 } }
    }

    // ===== علامة نجاح الفتح التعبيرية =====
    Rectangle {
        anchors.centerIn: parent
        width: 132; height: 132
        radius: root.ctx.unlockSuccess ? 40 : 66
        color: Theme.m3_primary
        opacity: root.ctx.unlockSuccess ? 1.0 : 0.0
        scale: root.ctx.unlockSuccess ? 1.0 : 0.35
        rotation: root.ctx.unlockSuccess ? 0 : -25
        visible: opacity > 0.01
        Behavior on opacity  { NumberAnimation { duration: 240 } }
        Behavior on scale    { NumberAnimation { duration: 420; easing.type: Easing.OutBack; easing.overshoot: 1.4 } }
        Behavior on radius   { NumberAnimation { duration: 420; easing.type: Easing.OutBack } }
        Behavior on rotation { NumberAnimation { duration: 420; easing.type: Easing.OutBack } }
        Text { anchors.centerIn: parent; text: "󰄬"; font.pixelSize: 62; color: Theme.m3_onPrimary }
    }
}