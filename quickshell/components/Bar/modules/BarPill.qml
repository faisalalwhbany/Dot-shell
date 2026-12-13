// BarPill.qml
import QtQuick
import QtQuick.Effects
import qs.themes 1.0
import qs.services

Item {
    id: pill

    // ===== حالات اللون =====
    property bool isActive:   false
    property bool isWarning:  false
    property bool isError:    false
    property bool isCharging: false

    // ===== Badge =====
    property bool   showBadge:  false
    property string badgeText:  ""
    property color  badgeColor: Theme.m3_error

    // ===== أبعاد =====
    property real pillHeight: SettingsManager.pillHeight
    property real pillRadius: SettingsManager.pillRadius

    // ===== تخصيص المظهر =====
    property color  bgColor:         "transparent"
    property bool   bgColorOverride: false
    property real   bgOpacity:       SettingsManager.pillBgOpacity
    property bool   bgBlur:          SettingsManager.pillBgBlur
    property real   bgBlurRadius:    SettingsManager.pillBgBlurRadius

    property bool   borderVisible:       SettingsManager.pillBorder
    property real   borderWidth:         SettingsManager.pillBorderWidth
    property color  borderColor:         "transparent"
    property bool   borderColorOverride: false
    property real   borderOpacity:       SettingsManager.pillBorderOpacity

    property bool   shadowVisible:  SettingsManager.pillShadow
    property real   shadowOpacity:  SettingsManager.pillShadowOpacity
    property real   shadowBlur:     SettingsManager.pillShadowBlur
    property real   shadowOffsetY:  SettingsManager.pillShadowOffsetY
    property real   shadowOffsetX:  SettingsManager.pillShadowOffsetX

    property real   hoverLighten:   SettingsManager.pillHoverLighten
    property real   hoverOverlay:   SettingsManager.pillHoverOverlay
    property real   pressOverlay:   SettingsManager.pillPressOverlay

    // ===== Signals =====
    signal clicked(var mouse)
    signal scrolled(real delta)

    // ===== Hover/Press — للاستخدام من الأبناء =====
    readonly property alias hovered: _mouse.containsMouse
    readonly property alias pressed: _mouse.containsPress

    // ===== ألوان مشتقة =====
    readonly property color derivedBg:
        isError    ? Theme.m3_errorContainer :
        isWarning  ? Qt.alpha(Theme.m3_errorContainer, 0.75) :
        isCharging ? Theme.m3_tertiaryContainer :
        isActive   ? Qt.alpha(Theme.m3_secondaryContainer, 0.90) :
                     Qt.alpha(Theme.m3_surfaceContainerHigh, 0.85)

    readonly property color derivedFg:
        isError    ? Theme.m3_onErrorContainer :
        isWarning  ? Theme.m3_onErrorContainer :
        isCharging ? Theme.m3_onTertiaryContainer :
        isActive   ? Theme.m3_onSecondaryContainer :
                     Theme.m3_onSurface

    readonly property color derivedBorder:
        isError    ? Qt.alpha(Theme.m3_error,     0.35) :
        isWarning  ? Qt.alpha(Theme.m3_error,     0.20) :
        isCharging ? Qt.alpha(Theme.m3_tertiary,  0.30) :
        isActive   ? Qt.alpha(Theme.m3_secondary, 0.28) :
                     Qt.alpha(Theme.m3_outline,   0.15)

    readonly property color _effectiveBg:
        bgColorOverride
            ? Qt.alpha(bgColor, bgOpacity)
            : _mouse.containsMouse
                ? Qt.alpha(Qt.lighter(derivedBg, hoverLighten), bgOpacity)
                : Qt.alpha(derivedBg, bgOpacity)

    readonly property color _effectiveBorder:
        borderColorOverride
            ? Qt.alpha(borderColor, borderOpacity)
            : Qt.alpha(derivedBorder, borderOpacity)

    readonly property bool _hovered: _mouse.containsMouse
    readonly property bool _pressed: _mouse.containsPress

    implicitWidth:  _rect.implicitWidth
    implicitHeight: pillHeight

    // ===== Scale =====
    scale: _pressed
        ? (SettingsManager.pillPressEffect ? 0.94 : 1.0)
        : _hovered
            ? (SettingsManager.pillHoverEffect ? 1.03 : 1.0)
            : 1.0

    Behavior on scale {
        NumberAnimation {
            duration:         pill._pressed ? 100 : 350
            easing.type:      pill._pressed ? Easing.OutCubic : Easing.OutBack
            easing.overshoot: 0.5
        }
    }

    // ===== Blur (اختياري) =====
    Rectangle {
        id: _blurBg
        anchors.fill: parent
        radius:       pill.pillRadius
        color:        "transparent"
        visible:      pill.bgBlur
        clip:         true

        layer.enabled: pill.bgBlur
        layer.effect: MultiEffect {
            autoPaddingEnabled: false
            blurEnabled:        pill.bgBlur
            blur:               1.0
            blurMax:            pill.bgBlurRadius
        }
    }

    // ===== الحاوية المرئية =====
    Rectangle {
        id: _rect

        anchors.fill: parent
        radius:       pill.pillRadius

        color:        pill._effectiveBg
        border.color: pill.borderVisible ? pill._effectiveBorder : "transparent"
        border.width: pill.borderVisible ? pill.borderWidth : 0

        Behavior on color        { ColorAnimation { duration: 220; easing.type: Easing.OutCubic } }
        Behavior on border.color { ColorAnimation { duration: 220 } }
        Behavior on radius       { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }

        // ===== ظل =====
        layer.enabled: pill.shadowVisible
        layer.effect: MultiEffect {
            shadowEnabled:          true
            shadowColor:            Qt.rgba(0, 0, 0, pill.shadowOpacity)
            shadowBlur:             pill.shadowBlur
            shadowVerticalOffset:   pill.shadowOffsetY
            shadowHorizontalOffset: pill.shadowOffsetX
        }

        // ===== Hover overlay =====
        Rectangle {
            anchors.fill: parent
            radius:       parent.radius
            color:        Qt.alpha(pill.derivedFg, pill._hovered && !pill.bgColorOverride ? pill.hoverOverlay : 0.0)
            Behavior on color { ColorAnimation { duration: 150 } }
        }

        // ===== Press overlay =====
        Rectangle {
            anchors.fill: parent
            radius:       parent.radius
            color:        Qt.alpha(pill.derivedFg, pill._pressed ? pill.pressOverlay : 0.0)
            Behavior on color { ColorAnimation { duration: 100 } }
        }

        // ===== Badge =====
        Rectangle {
            visible:             pill.showBadge
            anchors.top:         parent.top
            anchors.right:       parent.right
            anchors.topMargin:  -3
            anchors.rightMargin: -3
            width:  pill.badgeText !== "" ? Math.max(18, _badgeTxt.implicitWidth + 8) : 10
            height: pill.badgeText !== "" ? 18 : 10
            radius: height / 2
            color:  pill.badgeColor
            border.color: Theme.m3_surface
            border.width: 1.5
            z: 10

            Behavior on width { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
            opacity: visible ? 1.0 : 0.0
            Behavior on opacity { NumberAnimation { duration: 180 } }
            scale: visible ? 1.0 : 0.3
            Behavior on scale {
                NumberAnimation { duration: 260; easing.type: Easing.OutBack; easing.overshoot: 0.8 }
            }

            Text {
                id: _badgeTxt
                anchors.centerIn: parent
                text:           pill.badgeText
                color:          "white"
                font.pixelSize: 9
                font.weight:    Font.Bold
                visible:        pill.badgeText !== ""
            }
        }
    }

    // ===== MouseArea — آخر عنصر =====
    // المحتوى الخارجي يُوضع داخل pill (Item) مباشرة وليس داخل _rect
    // لذلك _mouse لا يحجبه لأن المحتوى يُعلَن بعده في ملفات الأبناء
    MouseArea {
        id: _mouse
        anchors.fill:    parent
        hoverEnabled:    true
        cursorShape:     Qt.PointingHandCursor
        propagateComposedEvents: true   // ← يمرر الأحداث للأبناء
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton

        onClicked:  (mouse) => pill.clicked(mouse)
        onWheel:    (wheel) => pill.scrolled(wheel.angleDelta.y)
    }
}