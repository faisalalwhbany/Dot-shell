// MicrophoneCard.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import qs.themes 1.0
import qs.Config
import qs.services
import qs.modules
import qs.components.Settings

ContentCard {
    id: cardRoot
    Layout.fillWidth: true
    cardTitle: Translations.t("mic_title")
    cardSubtitle: AudioManager.inputName
    cardIcon: AudioManager.inputMuted ? "mic_off" : "mic"
    cardBadge: AudioManager.inputMuted ? "MUTE" : (Math.round(AudioManager.inputVolume * 100) + "%")
    accentColor: AudioManager.inputMuted ? Theme.m3_error : Theme.m3_secondary
    contentSpacing: 10

    // ── حاوية التحكم الرئيسية بالميكروفون ──
    Rectangle {
        Layout.fillWidth: true
        Layout.leftMargin: 4; Layout.rightMargin: 4
        implicitHeight: micMainCol.implicitHeight + 24
        radius: 22
        color: AudioManager.inputMuted
               ? Qt.alpha(Theme.m3_errorContainer, 0.28)
               : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.48)
        border.color: AudioManager.inputMuted
                      ? Qt.alpha(Theme.m3_error, 0.35)
                      : Qt.alpha(Theme.m3_outlineVariant, 0.28)
        border.width: 1

        Behavior on color        { ColorAnimation { duration: 180 } }
        Behavior on border.color { ColorAnimation { duration: 180 } }

        ColumnLayout {
            id: micMainCol
            anchors.top: parent.top; anchors.left: parent.left; anchors.right: parent.right
            anchors.margins: 12
            spacing: 10

            RowLayout {
                Layout.fillWidth: true
                spacing: 14

                // زر كتم الميكروفون التعبيري
                Rectangle {
                    width: 52; height: 52
                    radius: inputMuteMouse.pressed ? 14 : (inputMuteMouse.containsMouse ? 18 : 26)
                    color: AudioManager.inputMuted
                        ? Theme.m3_error
                        : Theme.m3_secondaryContainer
                    border.color: AudioManager.inputMuted
                        ? Theme.m3_error
                        : Qt.alpha(Theme.m3_secondary, 0.4)
                    border.width: 1
                    scale: inputMuteMouse.pressed ? 0.90 : 1.0

                    Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                    Behavior on radius { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                    Behavior on color  { ColorAnimation  { duration: 180 } }

                    MaterialSymbol {
                        anchors.centerIn: parent
                        icon: AudioManager.inputMuted ? "mic_off" : "mic"
                        size: 24
                        filled: true
                        color: AudioManager.inputMuted ? Theme.m3_onError : Theme.m3_onSecondaryContainer
                    }

                    MouseArea {
                        id: inputMuteMouse
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        hoverEnabled: true
                        onClicked: AudioManager.toggleInputMute()
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 4

                    RowLayout {
                        Layout.fillWidth: true
                        Text {
                            text: Translations.t("mic_level")
                            font.pixelSize: 13
                            font.weight: Font.Bold
                            color: Theme.m3_onSurface
                            Layout.fillWidth: true
                        }
                        Rectangle {
                            height: 24; implicitWidth: micPctTxt.implicitWidth + 14; radius: 12
                            color: Qt.alpha(Theme.m3_secondary, 0.16)
                            Text {
                                id: micPctTxt
                                anchors.centerIn: parent
                                text: Math.round(AudioManager.inputVolume * 100) + "%"
                                font.pixelSize: 11; font.weight: Font.Black
                                color: Theme.m3_secondary
                            }
                        }
                    }

                    StyleSlider {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 32
                        size: "s"
                        from: 0; to: 150; stepSize: 1
                        value: Math.round(AudioManager.inputVolume * 100)
                        enabled: !AudioManager.inputMuted
                        opacity: AudioManager.inputMuted ? 0.4 : 1.0
                        Behavior on opacity { NumberAnimation { duration: 200 } }
                        showToolTip: true; iconText: "󰍬"; scrollEnabled: false
                        onUserMoved:    function(v) {}
                        onUserReleased: function(v) { AudioManager.setInputVolumePercent(v) }
                    }
                }
            }

            // شريط القياس البصري لمستوى الميكروفون
            ProgressBar {
                Layout.fillWidth: true
                barHeight: 8
                gapSize: 4
                value: Math.min(AudioManager.inputVolume / 1.5, 1.0)
                barColor: AudioManager.inputMuted ? Theme.m3_error
                        : AudioManager.inputVolume > 1.0 ? Theme.m3_tertiary
                        : Theme.m3_secondary
                trackColor: Qt.alpha(Theme.m3_secondary, 0.14)
            }
        }
    }

    // ── قائمة أجهزة الإدخال ──
    ExpandableCard {
        Layout.fillWidth: true
        Layout.leftMargin: 4; Layout.rightMargin: 4
        headerIcon: "settings_voice"
        headerTitle: Translations.t("mic_input_devices")
        headerSubtitle: Translations.t("mic_input_devices_desc")
        headerBadge: String(AudioManager.sources.length)
        accentColor: Theme.m3_secondary

        ColumnLayout {
            Layout.fillWidth: true
            Layout.leftMargin: 10; Layout.rightMargin: 10
            Layout.bottomMargin: 6
            spacing: 8

            Repeater {
                model: AudioManager.sources
                delegate: Rectangle {
                    required property var modelData

                    readonly property bool   isDefault: modelData === AudioManager.activeSource
                    readonly property string devLabel:  AudioManager.nodeLabel(modelData)

                    Layout.fillWidth: true
                    height: 60
                    radius: srcMouse.pressed ? 14 : (isDefault ? 20 : 16)
                    scale: srcMouse.pressed ? 0.98 : 1.0

                    color: isDefault
                        ? Theme.m3_secondaryContainer
                        : (srcMouse.containsMouse
                            ? Qt.alpha(Theme.m3_surfaceContainerHighest, 0.85)
                            : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.5))
                    border.color: isDefault
                        ? Theme.m3_secondary
                        : Qt.alpha(Theme.m3_outlineVariant, 0.28)
                    border.width: isDefault ? 1.5 : 1

                    Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                    Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                    Behavior on color  { ColorAnimation  { duration: 160 } }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 14; anchors.rightMargin: 12
                        spacing: 12

                        Rectangle {
                            width: 38; height: 38; radius: 13
                            color: isDefault ? Theme.m3_secondary : Qt.alpha(Theme.m3_onSurface, 0.08)
                            Text {
                                anchors.centerIn: parent
                                text: AudioManager.micIcon(modelData)
                                font.pixelSize: 18
                                color: isDefault ? Theme.m3_onSecondary : Theme.m3_onSurfaceVariant
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2
                            Text {
                                text: devLabel
                                font.pixelSize: 13
                                font.weight: isDefault ? Font.Black : Font.Bold
                                color: isDefault ? Theme.m3_onSecondaryContainer : Theme.m3_onSurface
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                            }
                            Text {
                                text: modelData.name ?? ""
                                font.pixelSize: 10
                                font.family: "monospace"
                                color: isDefault ? Qt.alpha(Theme.m3_onSecondaryContainer, 0.75) : Theme.m3_onSurfaceVariant
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                            }
                        }

                        Rectangle {
                            visible: !isDefault
                            width: 30; height: 30; radius: 15
                            color: setDefSrcM.containsMouse
                                ? Qt.alpha(Theme.m3_secondary, 0.18)
                                : Qt.alpha(Theme.m3_onSurface, 0.06)
                            MaterialSymbol {
                                anchors.centerIn: parent
                                icon: "radio_button_unchecked"
                                size: 17
                                color: Theme.m3_secondary
                            }
                            MouseArea {
                                id: setDefSrcM; anchors.fill: parent; hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: AudioManager.setDefaultSource(modelData)
                            }
                        }

                        Rectangle {
                            visible: isDefault
                            width: 30; height: 30; radius: 15
                            color: Theme.m3_secondary
                            MaterialSymbol {
                                anchors.centerIn: parent
                                icon: "check"
                                size: 17
                                iconWeight: 700
                                color: Theme.m3_onSecondary
                            }
                        }
                    }

                    MouseArea {
                        id: srcMouse
                        anchors.fill: parent
                        z: -1
                        hoverEnabled: true
                        enabled: !isDefault
                        cursorShape: Qt.PointingHandCursor
                        onClicked: AudioManager.setDefaultSource(modelData)
                    }
                }
            }
        }
    }

    // ── خيار إلغاء الضوضاء ──
    SwitchOption {
        Layout.fillWidth: true
        title: Translations.t("mic_noise_cancel")
        description: Translations.t("mic_noise_cancel_desc")
        icon: "󱡛"
        checked: SettingsManager.noiseCancellation
        onToggled: function(v) {
            SettingsManager.noiseCancellation = v
            if (v) {
                Quickshell.execDetached(["pactl", "load-module", "module-echo-cancel"])
            } else {
                Quickshell.execDetached(["pactl", "unload-module", "module-echo-cancel"])
            }
        }
    }
}