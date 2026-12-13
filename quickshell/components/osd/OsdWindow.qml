// OsdWindow.qml
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import qs.themes
import qs.modules
import qs.services

PanelWindow {
    id: win

    // ── تثبيت النافذة على الحواف حسب الإعدادات ──
    WlrLayershell.anchors {
        top:    SettingsManager.osdPosition === "top"    || SettingsManager.osdPosition === "center"
        bottom: SettingsManager.osdPosition === "bottom" || SettingsManager.osdPosition === "center"
        left:   SettingsManager.osdPosition === "left"   || SettingsManager.osdPosition === "center"
        right:  SettingsManager.osdPosition === "right"  || SettingsManager.osdPosition === "center"
    }

    // ── تطبيق الإزاحة على مستوى LayerShell لمنع قصّ الكبسولة ──
    WlrLayershell.margins {
        top:    SettingsManager.osdPosition === "top"    ? SettingsManager.osdMargin : 0
        bottom: (SettingsManager.osdPosition === "bottom" ||
                 SettingsManager.osdPosition === "left"   ||
                 SettingsManager.osdPosition === "right")
                ? SettingsManager.osdMargin : 0
        left:   SettingsManager.osdPosition === "left"   ? SettingsManager.osdMargin : 0
        right:  SettingsManager.osdPosition === "right"  ? SettingsManager.osdMargin : 0
    }

    // ✅ الإصلاح 1: تثبيت أبعاد النافذة لاستيعاب أقصى عرض للكبسولة ومنع Wayland من إعادة التحجيم المستمر
    implicitWidth:  Math.max(SettingsManager.osdWidth + 64, 240)
    implicitHeight: osdPill.implicitHeight + 32
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    aboveWindows: true
    

    mask: Region {
        item: OsdService.visible ? osdPill : null
    }

    readonly property bool isToggleType: OsdService.type === "capslock" || OsdService.type === "numlock"
    readonly property bool isMutedState: OsdService.type === "mute" || (OsdService.muted && OsdService.type === "volume")
    readonly property bool isBrightness: OsdService.type === "brightness"

    Item {
        anchors.fill: parent

        Rectangle {
            id: osdPill

            anchors.centerIn: parent

            // ── أبعاد الكبسولة (Pill Dimensions) ──
            implicitHeight: 60
            implicitWidth: Math.max(implicitHeight, mainLayout.implicitWidth + 28)
            //radius: height / 2
            radius: SettingsManager.osdRadius

            // ── نظام ألوان Material 3 Expressive (Tonal Containers) ──
            color: {
                if (win.isMutedState) return Qt.alpha(Theme.m3_errorContainer, 0.96)
                if (win.isToggleType) {
                    return OsdService.value === 1.0
                        ? Qt.alpha(Theme.m3_primaryContainer, 0.96)
                        : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.96)
                }
                return Qt.alpha(Theme.m3_surfaceContainerHighest, 0.96)
            }
            Behavior on color { ColorAnimation { duration: 250; easing.type: Easing.OutCubic } }

            border.width: 1.5
            border.color: {
                if (win.isMutedState) return Qt.alpha(Theme.m3_error, 0.35)
                if (win.isToggleType && OsdService.value === 1.0) return Qt.alpha(Theme.m3_primary, 0.35)
                if (win.isBrightness) return Qt.alpha(Theme.m3_tertiary, 0.25)
                return Qt.alpha(Theme.m3_outlineVariant, 0.3)
            }
            Behavior on border.color { ColorAnimation { duration: 250 } }

            // ── فيزياء الحركة التعبيرية المتوازنة (بدون اهتزاز) ──
            visible: SettingsManager.osdEnabled && (opacity > 0.01)
            enabled: OsdService.visible
            opacity: (SettingsManager.osdEnabled && OsdService.visible) ? 1.0 : 0.0
            scale:   OsdService.visible ? 1.0 : 0.80

            transformOrigin: {
                if (SettingsManager.osdPosition === "top")    return Item.Top
                if (SettingsManager.osdPosition === "center") return Item.Center
                return Item.Bottom
            }

            Behavior on opacity {
                NumberAnimation { duration: 200; easing.type: Easing.OutCubic }
            }
            Behavior on scale {
                SpringAnimation {
                    spring: 4.5
                    damping: 0.45
                    mass: 0.8
                }
            }
            // ✅ الإصلاح 2: رفع معامل الإخماد (damping) لمنع ارتداد العرض ذهاباً وإياباً
            Behavior on implicitWidth {
                SpringAnimation {
                    spring: 5.0
                    damping: 0.65
                    mass: 0.8
                }
            }

            layer.enabled: true
            layer.effect: MultiEffect {
                shadowEnabled: true
                shadowColor: Qt.rgba(0, 0, 0, 0.28)
                shadowBlur: 0.85
                shadowVerticalOffset: 8
            }

            // ── المحتوى الداخلي الموحد ──
            RowLayout {
                id: mainLayout
                anchors.centerIn: parent
                spacing: 12

                // 1. حاوية الأيقونة الدائرية
                Rectangle {
                    id: iconBadge
                    visible: SettingsManager.osdShowIcon
                    Layout.preferredWidth: 42
                    Layout.preferredHeight: 42
                    radius: 21

                    color: {
                        if (win.isMutedState) return Theme.m3_error
                        if (win.isToggleType) {
                            return OsdService.value === 1.0
                                ? Theme.m3_primary
                                : Qt.alpha(Theme.m3_onSurface, 0.1)
                        }
                        if (win.isBrightness) return Qt.alpha(Theme.m3_tertiary, 0.18)
                        return Qt.alpha(Theme.m3_primary, 0.18)
                    }
                    Behavior on color { ColorAnimation { duration: 250 } }

                    Text {
                        id: iconText
                        anchors.centerIn: parent
                        font.pixelSize: 20

                        color: {
                            if (win.isMutedState) return Theme.m3_onError
                            if (win.isToggleType) {
                                return OsdService.value === 1.0
                                    ? Theme.m3_onPrimary
                                    : Theme.m3_onSurfaceVariant
                            }
                            if (win.isBrightness) return Theme.m3_tertiary
                            return Theme.m3_primary
                        }
                        Behavior on color { ColorAnimation { duration: 200 } }

                        text: {
                            switch (OsdService.type) {
                                case "capslock":   return OsdService.capsLock ? "󰘲" : "󰘳"
                                case "numlock":    return OsdService.numLock  ? "󰎠" : "󰎞"
                                case "mute":       return OsdService.muted    ? "󰝟" : "󰕾"
                                case "volume":
                                    if (OsdService.muted)        return "󰝟"
                                    if (OsdService.value > 0.66) return "󰕾"
                                    if (OsdService.value > 0.33) return "󰖀"
                                    return "󰕿"
                                case "brightness":
                                    if (OsdService.value > 0.66) return "󰃠"
                                    if (OsdService.value > 0.33) return "󰃟"
                                    return "󰃞"
                                default: return "󰕾"
                            }
                        }

                        SequentialAnimation on scale {
                            id: iconPulse
                            running: false
                            NumberAnimation { to: 1.18; duration: 100; easing.type: Easing.OutQuad }
                            SpringAnimation { to: 1.0; spring: 4.5; damping: 0.45 }
                        }

                        Connections {
                            target: OsdService
                            function onTypeChanged()  { iconPulse.restart() }
                            function onMutedChanged() { iconPulse.restart() }
                            function onValueChanged() {
                                if (!iconPulse.running) iconPulse.restart()
                            }
                        }
                    }
                }

                // 2. شريط التمرير الكبسولي
                StyleSlider {
                    visible: !win.isToggleType
                    Layout.preferredWidth: Math.max(120, SettingsManager.osdWidth - (SettingsManager.osdShowIcon ? 140 : 90))
                    Layout.preferredHeight: 32
                    trackThickness: 28
                    handleHeight: 34
                    iconText: ""
                    showToolTip: false
                    useAnim: true

                    value: (OsdService.muted && !win.isBrightness) ? 0 : (OsdService.value * 100)

                    colPrimary: {
                        if (win.isMutedState) return Theme.m3_error
                        if (win.isBrightness) return Theme.m3_tertiary
                        return Theme.m3_primary
                    }
                    Behavior on colPrimary { ColorAnimation { duration: 250 } }

                    colSecondaryContainer: Qt.alpha(Theme.m3_onSurface, 0.12)
                    handleBorderColor: "transparent"

                    onUserMoved: function(val) { OsdService.value = val / 100 }
                }

                // 3. النص أو النسبة المئوية
                Text {
                    id: statusLabel
                    visible: SettingsManager.osdShowPercent || win.isToggleType
                    font.pixelSize: 14
                    font.weight: Font.Bold
                    // ✅ الإصلاح 3: عرض ثابت يمنع اهتزاز العرض عند تبديل ON / OFF
                    Layout.preferredWidth: win.isToggleType ? 68 : 44
                    Layout.rightMargin: SettingsManager.osdShowIcon ? 4 : 0
                    horizontalAlignment: Text.AlignHCenter

                    color: {
                        if (win.isMutedState) return Theme.m3_onErrorContainer
                        if (win.isToggleType) {
                            return OsdService.value === 1.0
                                ? Theme.m3_onPrimaryContainer
                                : Theme.m3_onSurfaceVariant
                        }
                        return Theme.m3_onSurface
                    }
                    Behavior on color { ColorAnimation { duration: 200 } }

                    text: {
                        switch (OsdService.type) {
                            case "capslock": return OsdService.capsLock ? "Caps ON" : "Caps OFF"
                            case "numlock":  return OsdService.numLock  ? "Num ON"  : "Num OFF"
                            case "mute":     return "Muted"
                            default:         return Math.round(OsdService.value * 100) + "%"
                        }
                    }
                }
            }
        }
    }
}