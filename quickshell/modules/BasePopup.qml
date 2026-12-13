// BasePopup.qml
import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Hyprland
import qs.themes 1.0
import qs.services
import qs.Config

PopupWindow {
    id: basePopup

    
    // ===== Properties مشتركة =====
    property Item callerItem: null
    property bool isOpen: false
    property real animProgress: 0.0

    // ===== تخصيص الحجم والموضع =====
    property real popupWidth: 320
    property real popupHeight: 400
    property real marginTop: 40

    // ===== تخصيص الحاوية =====
    property color bgColor: Qt.alpha(Theme.m3_surfaceContainerHigh, 0.98)
    property color borderColor: Qt.alpha(Theme.m3_outlineVariant, 0.3)
    property int borderWidth: 1
    property bool clipContent: false

    // ===== Shadow =====
    property bool shadowEnabled: true
    property real shadowBlur: 1.2
    property real shadowOffsetY: 6
    property color shadowColor: Qt.rgba(0, 0, 0, 0.25)

    // ===== dialog داخلي =====
    property bool dialogOpen: false

    // ===== المحتوى =====
    default property alias content: contentSlot.data

    // ===== padding الظل =====
    readonly property real _shadowPad: shadowEnabled ? (shadowOffsetY + 8) : 0

    // ===== shortcut =====
    readonly property bool _animOn: Appearance.motion.enabled

    // ===== إعدادات النافذة =====
    implicitWidth:  popupWidth  + _shadowPad * 2
    implicitHeight: popupHeight + _shadowPad * 2
    color: "transparent"
    visible: isOpen || closeAnim.running

    anchor {
        item: callerItem
        edges: Edges.Bottom
        gravity: Edges.Bottom
        margins.top: marginTop - _shadowPad
    }

    function toggle() {
        isOpen = !isOpen
    }

    onIsOpenChanged: {
        if (isOpen) {
            anchor.updateAnchor()
            closeAnim.stop()
            openAnim.start()
        } else {
            openAnim.stop()
            closeAnim.start()
        }
    }

    HyprlandFocusGrab {
        windows: [ basePopup ]
        active: basePopup.isOpen && !basePopup.dialogOpen
        onCleared: basePopup.isOpen = false
        // ✅ FIX: أعطِ الـ focus لـ card عند التفعيل
        onActiveChanged: if (active) card.forceActiveFocus()
    }

    // ══════════════════════════════════════════════
    // Animations — من Appearance
    // ══════════════════════════════════════════════

    SpringAnimation {
        id: openAnim
        target: basePopup
        property: "animProgress"
        from: 0.0
        to: 1.0
        spring:  5.5
        damping: 0.72
        epsilon: 0.001
    }

    NumberAnimation {
        id: closeAnim
        target: basePopup
        property: "animProgress"
        from: 1.0
        to: 0.0
        duration:           Appearance.anim.durations.expressiveEffects
        easing.type:        Easing.BezierSpline
        easing.bezierCurve: Appearance.motion.fastEffect.curve
    }

    // ══════════════════════════════════════════════
    // طبقة الظل
    // ══════════════════════════════════════════════
    Item {
        id: shadowLayer
        visible: basePopup.shadowEnabled && basePopup._animOn && basePopup.animProgress > 0

        x: basePopup._shadowPad
        y: basePopup._shadowPad
        width:  basePopup.popupWidth
        height: basePopup.popupHeight

        transformOrigin: Item.Top
        scale:   basePopup._animOn ? (0.72 + basePopup.animProgress * 0.28) : 1.0
        opacity: basePopup.animProgress * 0.9

        transform: Translate {
            y: basePopup._animOn ? (1.0 - basePopup.animProgress) * -24 : 0
        }

        Rectangle {
            anchors.fill: parent
            color:  "transparent"
            radius: Appearance.rounding.extraLarge

            Behavior on radius {
                enabled: basePopup._animOn
                Appearance.NumberSpatialDefault {}
            }

            layer.enabled: true
            layer.effect: MultiEffect {
                shadowEnabled:          true
                shadowBlur:             basePopup.shadowBlur
                shadowVerticalOffset:   basePopup.shadowOffsetY
                shadowHorizontalOffset: 0
                shadowColor:            basePopup.shadowColor
                paddingRect: Qt.rect(
                    -basePopup._shadowPad,
                    -basePopup._shadowPad,
                     basePopup._shadowPad * 2,
                     basePopup._shadowPad * 2
                )
            }
        }
    }

    // ══════════════════════════════════════════════
    // الحاوية الرئيسية
    // ══════════════════════════════════════════════
    Rectangle {
        id: card

        x: basePopup._shadowPad
        y: basePopup._shadowPad
        width:  basePopup.popupWidth
        height: basePopup.popupHeight

        radius: SettingsManager.cornerRadius

        Behavior on radius {
            enabled: basePopup._animOn
            Appearance.NumberSpatialDefault {}
        }

        border.color: basePopup.borderColor
        border.width: basePopup.borderWidth
        clip: basePopup.clipContent

        color: SettingsManager.blur
            ? Qt.alpha(basePopup.bgColor, Math.max(0.3, 1.0 - (SettingsManager.blurStrength * 0.6)))
            : basePopup.bgColor

        Behavior on color {
            enabled: basePopup._animOn
            Appearance.ColorFast {}
        }

        // Inner highlight
        Rectangle {
            anchors {
                top:    parent.top
                left:   parent.left
                right:  parent.right
                margins: basePopup.borderWidth
            }
            height:  1
            radius:  parent.radius
            color:   Qt.alpha(Theme.m3_onSurface, 0.06)
            visible: basePopup.borderWidth > 0
        }

        // ── أنيميشن البطاقة ──
        transformOrigin: Item.Top

        scale: basePopup._animOn
            ? (0.72 + basePopup.animProgress * 0.28)
            : 1.0

        opacity: basePopup._animOn
            ? basePopup.animProgress
            : (basePopup.animProgress > 0 ? 1.0 : 0.0)

        transform: Translate {
            y: basePopup._animOn
                ? (1.0 - basePopup.animProgress) * -24
                : 0
        }

        // ✅ FIX: Keys هنا على Item — يستقبل Escape بشكل صحيح
        focus: true
        Keys.onEscapePressed: basePopup.isOpen = false

        // ── المحتوى ──
        Item {
            id: contentSlot
            anchors.fill: parent
            opacity: basePopup._animOn
                ? Math.max(0.0, (basePopup.animProgress - 0.35) / 0.65)
                : (basePopup.animProgress > 0 ? 1.0 : 0.0)
        }
    }
}