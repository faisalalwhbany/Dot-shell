// SettingsButton.qml
import QtQuick
import Quickshell
import qs.themes 1.0
import qs.modules
import qs.Config
import qs.components.Bar.modules

BarPill {
    id: root

    implicitWidth: 50
    pillHeight:    32

    // ── تحكم يدوي كامل في الألوان ────────────────────────────────
    isActive:        false
    bgColorOverride: root.isOpen
    bgColor:         Theme.m3_primaryContainer
    bgOpacity:       1.0

    readonly property bool isOpen: settingsLoader.item ? settingsLoader.item.isOpened : false

    // ══════════════════════════════════════════════════════════════
    // Shape Morph
    // ══════════════════════════════════════════════════════════════
    pillRadius: {
        if (root.pressed)              return Appearance.shape.pillPressed
        if (root.isOpen && !root.pressed) return Appearance.shape.pillActiv
        if (root.hovered && !root.pressed && !root.isOpen) return Appearance.shape.pillHover
        return Appearance.shape.pillIdle
    }

    Behavior on pillRadius {
        enabled: Appearance.anim.enabled
        NumberAnimation {
            duration:           Appearance.anim.durations.expressiveFastSpatial
            easing.type:        Easing.BezierSpline
            easing.bezierCurve: Appearance.anim.curves.expressiveFastSpatial
        }
    }

    // ══════════════════════════════════════════════════════════════
    // الأيقونة
    // ══════════════════════════════════════════════════════════════
    MaterialIcon {
        anchors.centerIn: parent

        name:          "settings"
        px:            20
        scaleWithFont: false
        filled:        root.isOpen

        color: root.isOpen
               ? Theme.m3_onPrimaryContainer
               : Qt.alpha(Theme.m3_onSurface, 0.65)

        Behavior on color {
            enabled: Appearance.anim.enabled
            ColorAnimation {
                duration:    Appearance.anim.durations.expressiveEffects
                easing.type: Easing.BezierSpline
            }
        }

        // ── دوران ─────────────────────────────────────────────────
        rotation: root.isOpen ? 45 : 0
        Behavior on rotation {
            enabled: Appearance.anim.enabled
            NumberAnimation {
                duration:           Appearance.anim.durations.expressiveDefaultSpatial
                easing.type:        Easing.BezierSpline
                easing.bezierCurve: Appearance.anim.curves.expressiveDefaultSpatial
            }
        }

        // ── نبض ───────────────────────────────────────────────────
        scale: root.pressed ? 0.78 : (root.hovered ? 1.14 : 1.0)
        Behavior on scale {
            enabled: Appearance.anim.enabled
            NumberAnimation {
                duration:           Appearance.anim.durations.expressiveFastSpatial
                easing.type:        Easing.BezierSpline
                easing.bezierCurve: Appearance.anim.curves.expressiveFastSpatial
            }
        }
    }

    // ══════════════════════════════════════════════════════════════
    // نافذة الإعدادات (Lazy Loading عبر LazyLoader)
    // ══════════════════════════════════════════════════════════════
    LazyLoader {
        id: settingsLoader
        loading: false   // النافذة لن تُبنى في الذاكرة عند بدء التشغيل

        SettingsPopup {}
    }

    // ══════════════════════════════════════════════════════════════
    // onClicked
    // ══════════════════════════════════════════════════════════════
    onClicked: {
        if (!settingsLoader.item) {
            // الضغطة الأولى: تبدأ بناء النافذة عبر LazyLoader
            settingsLoader.loading = true
            // بعد اكتمال البناء نفتح النافذة مباشرة
            if (settingsLoader.item)
                settingsLoader.item.open()
        } else {
            // الضغطات اللاحقة: التعامل المباشر مع دالتي الفتح والإغلاق
            if (root.isOpen)
                settingsLoader.item.close()
            else
                settingsLoader.item.open()
        }
    }
}