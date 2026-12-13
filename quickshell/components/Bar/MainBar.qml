// MainBar.qml

import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.themes 1.0
import qs.services

Variants {
    id: mainBarVariants

    model: {
        const all = Quickshell.screens

        if (SettingsManager.barDisplayMode === "all")
            return all

        // الوضع الافتراضي: الشاشة الرئيسية فقط
        const primaryName = ScreenService.primaryMonitorInfo?.name ?? ""
        const found = all.find(s => s.name === primaryName)
        if (found) return [found]

        // fallback: أول شاشة متاحة إن لم تُحدَّد شاشة أساسية بعد
        return all.length > 0 ? [all[0]] : []
    }

    delegate: PanelWindow {
        id: mainBarWindow

        required property var modelData
        screen: modelData

        // ✅ الموضع مرتبط بـ SettingsManager.barPosition
        anchors {
            top:    SettingsManager.barPosition === "top"
            bottom: SettingsManager.barPosition === "bottom"
            left:   true
            right:  true
        }

        color: "transparent"

        WlrLayershell.layer:         WlrLayershell.Top
        WlrLayershell.keyboardFocus: WlrLayershell.None

        implicitHeight: SettingsManager.barHeight + SettingsManager.barMargin

        WlrLayershell.exclusiveZone: {
            if (!SettingsManager.barAutoHide) {
                return SettingsManager.barExclusionMode === "overlay"
                       ? 0
                       : (SettingsManager.barHeight + SettingsManager.barMargin)
            }
            if (!mainBarWindow._barVisible) return 0
            return SettingsManager.barExclusionMode === "overlay"
                   ? 0
                   : (SettingsManager.barHeight + SettingsManager.barMargin)
        }

        margins {
            bottom: 0
            top: 0
        }


        // ═══════════════════════════════════════════════
        mask: Region {
            item: _hitArea
        }

        Item {
            id: _hitArea
            anchors.top:    SettingsManager.barPosition === "top"    ? parent.top    : undefined
            anchors.bottom: SettingsManager.barPosition === "bottom" ? parent.bottom : undefined
            anchors.left:  parent.left
            anchors.right: parent.right
            height: mainBarWindow._barVisible ? parent.height : 4
        }

        // ═══════════════════════════════════════════════
        // ===== الإخفاء التلقائي (Auto-Hide) =====
        // ═══════════════════════════════════════════════
        property bool _barVisible: !SettingsManager.barAutoHide

        Timer {
            id: _hideTimer
            interval: 500
            repeat: false
            onTriggered: {
                if (!_hoverHandler.hovered)
                    mainBarWindow._barVisible = false
            }
        }

        Connections {
            target: SettingsManager
            function onBarAutoHideChanged() {
                mainBarWindow._barVisible = !SettingsManager.barAutoHide
            }
        }

        // ✅ منطقة استشعار واحدة فقط، مرتبطة بنفس _hitArea الثابت هندسياً
        // (لا بـ barContent المتحرك) — فتبقى حالة "hovered" ثابتة ودقيقة
        // طالما الماوس داخل حدود القناع الفعلي، بلا أي تأخر تزامن مع الأنيميشن.
        HoverHandler {
            id: _hoverHandler
            target: _hitArea
            onHoveredChanged: {
                if (hovered) {
                    mainBarWindow._barVisible = true
                    _hideTimer.stop()
                } else if (SettingsManager.barAutoHide) {
                    _hideTimer.restart()
                }
            }
        }

        // ═══════════════════════════════════════════════
        // المحتوى البصري فقط — منفصل تماماً عن منطقة القناع/الاستشعار،
        // حر بالانزلاق دون أي قيد يؤثر على دقة كشف الماوس.
        // ═══════════════════════════════════════════════
        Item {
            id: _slideContainer
            anchors.fill: parent

            transform: Translate {
                y: mainBarWindow._barVisible
                   ? 0
                   : (SettingsManager.barPosition === "top"
                      ? -(barContent.height + SettingsManager.barMargin + 8)
                      :  (barContent.height + SettingsManager.barMargin + 8))
                Behavior on y {
                    NumberAnimation { duration: 320; easing.type: Easing.OutCubic }
                }
            }

            Rectangle {
                id: barContent
                anchors.fill: parent
                anchors.margins: SettingsManager.barMargin
                radius: SettingsManager.barRadius

                color: SettingsManager.barTransparent
                       ? "transparent"
                       : Qt.alpha(Theme.m3_surfaceContainerLow, SettingsManager.barOpacity)
                Behavior on color { ColorAnimation { duration: 250 } }

                border.color: SettingsManager.barBorder
                              ? Qt.alpha(Theme.m3_outline, 0.15)
                              : "transparent"
                border.width: 1
                Behavior on border.color { ColorAnimation { duration: 200 } }

                layer.enabled: SettingsManager.barShadow
                layer.effect: MultiEffect {
                    shadowEnabled:        SettingsManager.barShadow
                    shadowColor:          Qt.alpha("black", 0.4)
                    shadowBlur:           0.6
                    shadowVerticalOffset: 3
                    shadowHorizontalOffset: 0
                }

                Item {
                    anchors.fill:        parent
                    anchors.leftMargin:  SettingsManager.barPadding
                    anchors.rightMargin: SettingsManager.barPadding

                    LeftSection {
                        anchors.left:           parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        height: parent.height
                    }

                    CenterSection {
                        anchors.centerIn: parent
                        height: parent.height
                    }

                    RightSection {
                        anchors.right:          parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        height: parent.height
                    }
                }
            }
        }
    }
}