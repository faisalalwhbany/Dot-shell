// OsdCapsule.qml — كبسولة OSD تنبثق من SecondaryActivityPill وتلتحم بها (Material 3 Expressive)
// التخطيط: [ أيقونة (نقر = كتم) ]  [ ─── StyleSlider ─── ]  [ نسبة ]   (اتجاه فيزيائي ثابت)
// Caps/Num Lock: [ أيقونة ]  [ الاسم ]  [ شريحة مفعّل/معطّل ]
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.Pipewire
import qs.themes 1.0
import qs.services
import qs.modules

Item {
    id: root

    required property var source        // OsdActivitySource

    // نقطة الانبثاق (تُمرَّر من DynamicIsland)
    property real originWidth: 190
    property real originHeight: 36
    property real originOffsetX: 0

    property real capsuleWidth: 300
    property real capsuleHeight: 56
    property int  hideDelay: 250

    signal emerged()
    signal absorbed()

    property var d: null
    readonly property var snap: root.source.snapshot

    property bool shown: false
    property real reveal: 0
    property real pulse: 0

    readonly property string kind: d?.kind ?? "volume"
    readonly property bool isKeylock: kind === "keylock"

    // حالة الكتم الحية من PipeWire (تتحدث حتى لو انتهت مهلة OsdService)
    readonly property var sinkAudio: Pipewire.defaultAudioSink?.audio ?? null
    readonly property bool isMuted: kind === "volume"
        ? (sinkAudio ? sinkAudio.muted : (d?.meta?.muted ?? false))
        : (d?.meta?.muted ?? false)

    readonly property bool isOn: d?.meta?.on ?? false
    readonly property real prog: isMuted ? 0 : Math.max(0, Math.min(1, d?.progress ?? 0))

    // النسبة: تتبع السلايدر لحظياً أثناء السحب
    readonly property int percent: (osdSlider.pressed || userActive)
        ? Math.round(osdSlider.value)
        : Math.round(prog * 100)

    // true أثناء السحب أو العجلة أو النقر، ويبقى 600ms بعد آخر تفاعل
    property bool userActive: false

    readonly property bool interacting:
        cardHover.hovered || osdSlider.pressed || userActive

    Timer {
        id: userActiveTimer
        interval: 600
        onTriggered: root.userActive = false
    }

    readonly property color accent:
        kind === "volume" ? (isMuted ? Theme.m3_error : Theme.m3_tertiary)
        : kind === "keylock" ? (isOn ? Theme.m3_primary : Qt.alpha(Theme.m3_onSurface, 0.5))
        : Theme.m3_primary

    // لون المحتوى فوق الـ accent الممتلئ
    readonly property color onAccent: Theme.m3_surfaceContainerLowest

    // حاوية الأيقونة ممتلئة دائماً ما عدا حالة "غير مفعّل" في المفاتيح
    readonly property bool iconFilled: isKeylock ? isOn : true

    readonly property string iconName: {
        if (kind === "brightness")
            return prog < 0.35 ? "brightness_low" : prog < 0.75 ? "brightness_medium" : "brightness_high"
        if (kind === "keylock")
            return (d?.meta?.label ?? "").indexOf("Caps") !== -1 ? "keyboard_capslock" : "keyboard"
        if (isMuted) return "volume_off"
        if (prog <= 0.01) return "volume_mute"
        return prog < 0.5 ? "volume_down" : "volume_up"
    }

    function applyLevel(v01) {
        const v = Math.max(0, Math.min(1, v01))
        if (root.kind === "volume") {
            AudioManager.setOutputVolume(v)
        } else if (root.kind === "brightness") {
            const name = Hyprland.focusedMonitor?.name
            const mon = Brightness.monitors.find(m => m.screen.name === name)
                        ?? Brightness.monitors[0]
            if (mon) mon.setBrightness(v)
        }
    }

    function toggleMute() {
        if (root.kind !== "volume" || !root.sinkAudio) return
        root.userActive = true
        userActiveTimer.restart()
        root.sinkAudio.muted = !root.sinkAudio.muted
    }

    width: capsuleWidth
    height: (shown || reveal > 0) ? card.height : 0
    visible: shown || reveal > 0

    onSnapChanged: {
        if (snap) {
            hideTimer.stop()
            const first = !root.shown
            root.d = snap
            if (first) {
                root.shown = true
                hideAnim.stop()
                root.emerged()
                enterAnim.restart()
            } else {
                if (hideAnim.running) { hideAnim.stop(); enterAnim.restart() }
                pulseAnim.restart()
            }
        } else if (root.shown) {
            hideTimer.restart()
        }
    }

    onInteractingChanged: {
        if (!interacting && root.shown && !root.snap) hideTimer.restart()
    }

    Timer {
        id: hideTimer
        interval: root.hideDelay
        onTriggered: {
            if (root.interacting) { hideTimer.restart(); return }
            if (root.snap) return
            hideAnim.restart()
        }
    }

    // دخول نابض (Expressive spatial spring)
    NumberAnimation {
        id: enterAnim
        target: root; property: "reveal"; to: 1
        duration: 560; easing.type: Easing.OutBack; easing.overshoot: 1.0
    }

    // خروج أسرع وأنعم
    SequentialAnimation {
        id: hideAnim
        NumberAnimation {
            target: root; property: "reveal"; to: 0
            duration: 320; easing.type: Easing.InCubic
        }
        ScriptAction {
            script: {
                root.shown = false
                root.d = null
                root.absorbed()
            }
        }
    }

    SequentialAnimation {
        id: pulseAnim
        NumberAnimation { target: root; property: "pulse"; to: 1; duration: 80; easing.type: Easing.OutQuad }
        NumberAnimation { target: root; property: "pulse"; to: 0; duration: 320; easing.type: Easing.OutBack; easing.overshoot: 2.0 }
    }

    // ── الكبسولة ──
    Rectangle {
        id: card
        anchors.horizontalCenter: parent.horizontalCenter

        // اتجاه فيزيائي ثابت: أيقونة يساراً، نسبة يميناً
        LayoutMirroring.enabled: false
        LayoutMirroring.childrenInherit: true

        readonly property real baseW: Math.max(60, root.originWidth)
        readonly property real baseH: Math.max(24, root.originHeight)

        width: baseW + (root.capsuleWidth - baseW) * root.reveal
        height: baseH + (root.capsuleHeight - baseH) * root.reveal
        radius: height / 2
        clip: true
        opacity: Math.min(1, root.reveal * 4)
        scale: 1 + root.pulse * 0.02

        color: Qt.alpha(Theme.m3_surfaceContainerLowest, 0.98)
        border.width: 1
        border.color: root.interacting
            ? Qt.alpha(root.accent, 0.55)
            : Qt.alpha(Theme.m3_outlineVariant, 0.35)
        Behavior on border.color { ColorAnimation { duration: 200 } }

        transform: Translate {
            x: (1 - root.reveal) * root.originOffsetX
            y: -(1 - root.reveal) * (card.baseH + 6)
        }

        layer.enabled: true
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowBlur: 0.9
            shadowVerticalOffset: 5
            shadowColor: Qt.rgba(0, 0, 0, 0.30)
        }

        HoverHandler { id: cardHover }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 8
            anchors.rightMargin: 10
            spacing: 12
            opacity: Math.max(0, Math.min(1, (root.reveal - 0.3) / 0.5))

            // ── الأيقونة (يسار) — حاوية tonal ممتلئة، النقر = كتم/إلغاء كتم ──
            Rectangle {
                id: iconBox
                Layout.preferredWidth: 40
                Layout.preferredHeight: 40
                Layout.alignment: Qt.AlignVCenter

                readonly property bool squircle: root.isMuted || (root.isKeylock && !root.isOn)
                radius: squircle ? 14 : 20
                color: root.iconFilled ? root.accent : Qt.alpha(root.accent, 0.16)
                scale: (iconTap.pressed ? 0.88 : 1.0) + root.pulse * 0.10

                Behavior on radius { NumberAnimation { duration: 380; easing.type: Easing.OutBack; easing.overshoot: 1.6 } }
                Behavior on color  { ColorAnimation { duration: 200 } }
                Behavior on scale  { NumberAnimation { duration: 140; easing.type: Easing.OutBack; easing.overshoot: 2.0 } }

                MaterialSymbol {
                    anchors.centerIn: parent
                    icon: root.iconName
                    size: 22
                    filled: root.isKeylock ? root.isOn : (!root.isMuted && root.prog > 0)
                    iconWeight: 500
                    animateChange: true
                    color: root.iconFilled ? root.onAccent : root.accent
                    Behavior on color { ColorAnimation { duration: 200 } }
                }

                // طبقة الحالة (State layer)
                Rectangle {
                    anchors.fill: parent
                    radius: parent.radius
                    color: root.onAccent
                    opacity: root.kind !== "volume" ? 0
                           : iconTap.pressed ? 0.16
                           : iconHover.hovered ? 0.08 : 0
                    Behavior on opacity { NumberAnimation { duration: 120 } }
                }

                HoverHandler {
                    id: iconHover
                    enabled: root.kind === "volume"
                    cursorShape: Qt.PointingHandCursor
                }

                TapHandler {
                    id: iconTap
                    enabled: root.kind === "volume"
                    gesturePolicy: TapHandler.ReleaseWithinBounds
                    onTapped: root.toggleMute()
                }
            }

            // ── الوسط: الشريط (صوت/سطوع) أو اسم المفتاح (Caps/Num) ──
            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: 24
                Layout.alignment: Qt.AlignVCenter

                StyleSlider {
                    id: osdSlider
                    anchors.fill: parent
                    visible: !root.isKeylock

                    size: "xs"
                    handleHeight: 24
                    from: root.kind === "brightness" ? 1 : 0
                    to: 100
                    showToolTip: false
                    useAnim: true
                    scrollEnabled: true

                    colPrimary: root.accent
                    enabled: !root.isMuted
                    opacity: enabled ? 1.0 : 0.5
                    Behavior on opacity { NumberAnimation { duration: 150 } }

                    onUserMoved: (v) => {
                        root.userActive = true
                        userActiveTimer.restart()
                        root.applyLevel(v / 100)
                    }
                    onUserReleased: (v) => {
                        userActiveTimer.restart()
                        root.applyLevel(v / 100)
                    }

                    Binding {
                        target: osdSlider
                        property: "value"
                        value: root.prog * 100
                        when: !osdSlider.pressed && !root.userActive
                    }
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: parent.left
                    visible: root.isKeylock
                    text: root.d?.title ?? ""
                    color: Theme.m3_onSurface
                    font.pixelSize: 14
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                    width: parent.width
                }
            }

            // ── شريحة النسبة / حالة المفتاح ──
            Rectangle {
                id: chip
                Layout.alignment: Qt.AlignVCenter
                Layout.preferredHeight: 28
                Layout.preferredWidth: root.isKeylock ? chipRow.implicitWidth + 20 : 52
                radius: height / 2
                color: Qt.alpha(root.accent, root.isKeylock && !root.isOn ? 0.10 : 0.16)
                scale: 1 + root.pulse * 0.06

                Behavior on color { ColorAnimation { duration: 200 } }
                Behavior on Layout.preferredWidth {
                    NumberAnimation { duration: 300; easing.type: Easing.OutBack; easing.overshoot: 1.2 }
                }

                Row {
                    id: chipRow
                    anchors.centerIn: parent
                    spacing: 6

                    Rectangle {
                        visible: root.isKeylock
                        width: 6; height: 6; radius: 3
                        anchors.verticalCenter: parent.verticalCenter
                        color: root.accent
                        Behavior on color { ColorAnimation { duration: 180 } }
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.isKeylock ? (root.d?.subtitle ?? "") : (root.percent + "%")
                        color: root.accent
                        font.pixelSize: 13
                        font.weight: Font.Bold
                        font.features: { "tnum": 1 }
                        Behavior on color { ColorAnimation { duration: 180 } }
                    }
                }
            }
        }
    }
}