// ControlCenterWindow.qml
import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Wayland
import qs.themes 1.0
import qs.services
import qs.Config
import qs.components.Settings
import qs.components.desktop
import qs.components.controlcenter
import qs.components.DynamicIsland.Activities.QuickSettings

PanelWindow {
    id: controlCenter

    property bool isOpen: false

    color: "transparent"
    visible: isOpen

    WlrLayershell.keyboardFocus: isOpen && SettingsManager.ccAutoFocus
                                 ? WlrKeyboardFocus.OnDemand
                                 : WlrKeyboardFocus.None

    onVisibleChanged: {
        if (visible && SettingsManager.ccAutoFocus)
            mainScope.forceActiveFocus()
    }

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    // ── Scrim — شدته من الإعدادات ──
    Rectangle {
        anchors.fill: parent
        visible: SettingsManager.ccShowScrim
        color: Qt.rgba(0, 0, 0,
            controlCenter.isOpen ? SettingsManager.ccScrimOpacity : 0)
        z: 0

        Behavior on color {
            ColorAnimation {
                duration: Appearance.motion.defaultEffect.duration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.motion.defaultEffect.curve
            }
        }

        MouseArea {
            anchors.fill: parent
            onPressed: {
                if (SettingsManager.ccCloseOnOutsideClick)
                    controlCenter.isOpen = false
            }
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

    // ── اللوحة الرئيسية ──
    Item {
        id: mainPanel

        property string panelPos: SettingsManager.ccPosition
        property int panelMargin: SettingsManager.ccMargin

        // نضمن عرضاً كافياً لـ 4 أعمدة من التيلات (أو عرض الإعدادات أيهما أكبر)
        width: Math.max(SettingsManager.ccWidth || 0, 480)
        height: panelRect.height
        z: 1

        function safeX(pos) {
            const margin = panelMargin
            const centered = Math.round((parent.width - width) / 2)

            switch (pos) {
            case "top-right":
            case "bottom-right":
            case "right":
                return parent.width - width - margin

            case "top-center":
            case "bottom-center":
            case "center":
                return centered

            case "top-left":
            case "bottom-left":
            case "left":
            default:
                return margin
            }
        }

        function safeY(pos) {
            const margin = panelMargin
            const centered = Math.round((parent.height - height) / 2)

            switch (pos) {
            case "bottom-right":
            case "bottom-left":
            case "bottom-center":
                return parent.height - height - margin

            case "left":
            case "right":
            case "center":
                return centered

            case "top-right":
            case "top-left":
            case "top-center":
            default:
                return margin
            }
        }

        function safeOrigin(pos) {
            switch (pos) {
            case "top-left":      return Item.TopLeft
            case "top-center":    return Item.Top
            case "top-right":     return Item.TopRight
            case "left":          return Item.Left
            case "center":        return Item.Center
            case "right":         return Item.Right
            case "bottom-left":   return Item.BottomLeft
            case "bottom-center": return Item.Bottom
            case "bottom-right":  return Item.BottomRight
            default:              return Item.TopRight
            }
        }

        x: safeX(panelPos)
        y: safeY(panelPos)

        opacity: controlCenter.isOpen ? 1 : 0
        scale:   (controlCenter.isOpen || !SettingsManager.ccScaleEffect) ? 1 : 0.90
        transformOrigin: safeOrigin(panelPos)

        // ── الجسم الأساسي ──
        Rectangle {
            id: panelRect
            anchors {
                top: parent.top
                left: parent.left
                right: parent.right
            }

            // حساب آمن لأقصى ارتفاع يمنع إرجاع 0 عندما تكون النافذة قيد التهيئة
            readonly property real availableScreenH: controlCenter.height > 200 ? (controlCenter.height - (mainPanel.panelMargin * 2) - 40) : 900
            implicitHeight: Math.min(Math.max(qsPanel.implicitHeight, 450), availableScreenH)
            height: implicitHeight

            color: Qt.rgba(
                Theme.m3_surfaceContainer.r,
                Theme.m3_surfaceContainer.g,
                Theme.m3_surfaceContainer.b,
                SettingsManager.ccSurfaceOpacity
            )

            radius: 28
            border.color: Qt.rgba(1, 1, 1, 0.10)
            border.width: 1
            clip: true

            // ── وهج Frosted Glass ──
            Rectangle {
                anchors {
                    top: parent.top
                    left: parent.left
                    right: parent.right
                }
                height: 80
                radius: parent.radius
                z: 10
                visible: SettingsManager.ccGlassShimmer
                opacity: SettingsManager.ccBlurEnabled ? 1.0 : 0.5

                gradient: Gradient {
                    GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, 0.07) }
                    GradientStop { position: 1.0; color: Qt.rgba(1, 1, 1, 0.00) }
                }
            }

            MouseArea {
                anchors.fill: parent
                onPressed: (mouse) => mouse.accepted = true
            }

            FocusScope {
                id: mainScope
                anchors.fill: parent
                focus: true

                Keys.onEscapePressed: {
                    if (SettingsManager.ccCloseOnEscape)
                        controlCenter.isOpen = false
                }

                // ── لوحة الإعدادات السريعة تملأ الصندوق بالكامل ──
                QuickSettingsPanel {
                    id: qsPanel
                    anchors.fill: parent
                }
            }
        }

        // ── ظل M3 Elevation Level 3 ──
        layer.enabled: true
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: Qt.rgba(0, 0, 0, 0.45)
            shadowBlur: 1.0
            shadowVerticalOffset: 20
            shadowHorizontalOffset: 0
        }

        // ── Behaviors — السرعة من الإعدادات ──
        Behavior on opacity {
            NumberAnimation {
                duration: {
                    switch (SettingsManager.ccAnimationSpeed) {
                        case "slow":   return Appearance.motion.defaultEffect.duration * 1.6
                        case "fast":   return Appearance.motion.defaultEffect.duration * 0.5
                        case "off":    return 0
                        default:       return Appearance.motion.defaultEffect.duration
                    }
                }
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.motion.defaultEffect.curve
            }
        }

        Behavior on scale {
            NumberAnimation {
                duration: {
                    var base = controlCenter.isOpen
                        ? Appearance.motion.defaultSpatial.duration
                        : Appearance.motion.fastSpatial.duration
                    switch (SettingsManager.ccAnimationSpeed) {
                        case "slow": return base * 1.6
                        case "fast": return base * 0.5
                        case "off":  return 0
                        default:     return base
                    }
                }
                easing.type: Easing.BezierSpline
                easing.bezierCurve: controlCenter.isOpen
                    ? Appearance.motion.defaultSpatial.curve
                    : Appearance.motion.fastSpatial.curve
            }
        }

        Behavior on width {
            NumberAnimation {
                duration: SettingsManager.ccAnimationSpeed === "off" ? 0
                        : Appearance.motion.defaultSpatial.duration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.motion.defaultSpatial.curve
            }
        }
    }
}