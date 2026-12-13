// components/Settings/AnimationsCard.qml
import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import qs.themes 1.0
import qs.services
import qs.modules
import qs.components.Settings

ContentCard {
    cardTitle: Translations.t("anim_title")
    cardIcon: "animation"
    cardBadge: SettingsManager.animations ? "ON" : "OFF"
    accentColor: Theme.m3_primary
    contentSpacing: 8

    Process {
        id: updateHyprlandBlur
        property int  blurSize:    5
        property bool blurEnabled: true
        running: false
        command: [
            "bash", "-c",
            blurEnabled
                ? "hyprctl keyword decoration:blur:enabled true && hyprctl keyword decoration:blur:size " + blurSize
                : "hyprctl keyword decoration:blur:enabled false"
        ]
    }

    SwitchOption {
        title:       Translations.t("anim_transitions")
        description: Translations.t("anim_transitions_desc")
        icon: "󰚰"
        checked: SettingsManager.animations
        onToggled: function(v) { SettingsManager.animations = v }
    }

    SwitchOption {
        title:       Translations.t("anim_blur")
        description: Translations.t("anim_blur_desc")
        icon: "󰏘"
        checked: SettingsManager.blur
        onToggled: function(v) {
            SettingsManager.blur = v
            updateHyprlandBlur.blurEnabled = v
            updateHyprlandBlur.running = true
        }
    }

    // حاوية منزلق قوة التمويه
    Rectangle {
        Layout.fillWidth: true
        Layout.leftMargin: 4; Layout.rightMargin: 4
        height: 74
        radius: 20
        opacity: SettingsManager.blur ? 1.0 : 0.4
        color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.48)
        border.color: Qt.alpha(Theme.m3_outlineVariant, 0.28)
        border.width: 1

        Behavior on opacity { NumberAnimation { duration: 200 } }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 14; anchors.rightMargin: 14
            spacing: 12

            Rectangle {
                width: 38; height: 38; radius: 13
                color: Qt.alpha(Theme.m3_primary, 0.15)
                MaterialSymbol {
                    anchors.centerIn: parent
                    icon: "blur_on"
                    size: 19
                    filled: true
                    color: Theme.m3_primary
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 4

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Text {
                        text: Translations.t("anim_blur_strength")
                        font.pixelSize: 13
                        font.weight: Font.Bold
                        color: Theme.m3_onSurface
                        Layout.fillWidth: true
                    }

                    Rectangle {
                        height: 22
                        implicitWidth: blurPctTxt.implicitWidth + 12
                        radius: 11
                        color: Theme.m3_primaryContainer

                        Text {
                            id: blurPctTxt
                            anchors.centerIn: parent
                            text: Math.round(SettingsManager.blurStrength * 100) + "%"
                            font.pixelSize: 11
                            font.weight: Font.Black
                            color: Theme.m3_onPrimaryContainer
                        }
                    }
                }

                StyleSlider {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 32
                    size: "s"
                    from: 0; to: 100; stepSize: 1
                    value: SettingsManager.blurStrength * 100
                    enabled: SettingsManager.blur
                    showToolTip: false; iconText: ""; scrollEnabled: false
                    onUserMoved: function(v) {
                        SettingsManager.blurStrength   = v / 100
                        updateHyprlandBlur.blurSize    = Math.max(1, Math.round((v / 100) * 15))
                        updateHyprlandBlur.blurEnabled = true
                        updateHyprlandBlur.running     = true
                    }
                    onUserReleased: function(v) {
                        SettingsManager.blurStrength   = v / 100
                        updateHyprlandBlur.blurSize    = Math.max(1, Math.round((v / 100) * 15))
                        updateHyprlandBlur.blurEnabled = true
                        updateHyprlandBlur.running     = true
                    }
                }
            }
        }
    }

    SwitchOption {
        title:       Translations.t("anim_reduce_motion")
        description: Translations.t("anim_reduce_motion_desc")
        icon: "󰔟"
        checked: SettingsManager.reduceMotion
        onToggled: function(v) { SettingsManager.reduceMotion = v }
    }
}