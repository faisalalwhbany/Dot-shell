// LauncherButton.qml
import QtQuick
import Quickshell
import qs.themes 1.0
import qs.components.Bar.modules
import qs.modules
import qs.Config

BarPill {
    id: root

    readonly property bool isOpen: launcherLoader.item ? launcherLoader.item.visible : false

    implicitWidth:   45
    pillHeight:      45
    isActive:        root.isOpen
    bgColorOverride: true
    bgColor:         "transparent"
    bgOpacity:       0.0
    borderVisible:   false
    shadowVisible:   false

    // ── Shape Morph ───────────────────────────────────────────────
    pillRadius: {
        if (root.pressed)              return Appearance.shape.iconButtonPressed
        if (root.isOpen && !root.pressed) return Appearance.shape.iconButtonActive
        if (root.hovered && !root.pressed && !root.isOpen) return Appearance.shape.iconButtonHover
        return Appearance.shape.iconButtonIdle
    }

    Behavior on pillRadius {
        enabled: Appearance.anim.enabled
        NumberAnimation {
            duration:           Appearance.anim.durations.expressiveFastSpatial
            easing.type:        Easing.BezierSpline
            easing.bezierCurve: Appearance.anim.curves.expressiveFastSpatial
        }
    }

    onClicked: {
        if (!launcherLoader.item) {
            // الوصول لأول مرة يبدأ (أو يُنهي) التحميل غير المتزامن للنافذة
            launcherLoader.loading = true
        }
        if (launcherLoader.item)
            launcherLoader.item.visible = !launcherLoader.item.visible
    }

    // ── الأيقونة ──────────────────────────────────────────────────
    MaterialIcon {
        anchors.centerIn: parent

        name:          "apps"
        px:            35
        scaleWithFont: false
        filled:        root.isOpen

        color: root.isOpen
               ? Theme.m3_onSecondaryContainer
               : root.derivedFg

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
        scale: root.pressed ? 0.82 : (root.hovered ? 1.12 : 1.0)
        Behavior on scale {
            enabled: Appearance.anim.enabled
            NumberAnimation {
                duration:           Appearance.anim.durations.expressiveFastSpatial
                easing.type:        Easing.BezierSpline
                easing.bezierCurve: Appearance.anim.curves.expressiveFastSpatial
            }
        }
    }
    anchors.verticalCenter: parent.verticalCenter

    // ── نافذة اللانشر (Lazy Loading عبر LazyLoader) ────────────────
    LazyLoader {
        id: launcherLoader
        loading: false   // لا تحميل عند إقلاع الشريط، فقط عند أول نقرة فعلية

        LauncherWindowV2 {}
    }
}