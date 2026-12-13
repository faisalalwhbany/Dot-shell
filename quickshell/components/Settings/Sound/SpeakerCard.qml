// SpeakerCard.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import qs.themes 1.0
import qs.Config
import qs.services
import qs.modules
import qs.components.Settings

ContentCard {
    id: cardRoot
    Layout.fillWidth: true
    cardTitle: Translations.t("speaker_title")
    cardSubtitle: AudioManager.outputName
    cardIcon: AudioManager.outputMuted ? "volume_off" : "volume_up"
    cardBadge: AudioManager.outputMuted ? "MUTE" : (Math.round(AudioManager.outputVolume * 100) + "%")
    elevated: true
    accentColor: AudioManager.outputMuted ? Theme.m3_error
               : AudioManager.outputVolume > 1.0 ? Theme.m3_tertiary
               : Theme.m3_primary
    contentSpacing: 10

    // ── حاوية التحكم الرئيسية بمكبر الصوت ──
    Rectangle {
        Layout.fillWidth: true
        Layout.leftMargin: 4; Layout.rightMargin: 4
        implicitHeight: spkMainCol.implicitHeight + 24
        radius: 22
        color: AudioManager.outputMuted
               ? Qt.alpha(Theme.m3_errorContainer, 0.28)
               : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.48)
        border.color: AudioManager.outputMuted
                      ? Qt.alpha(Theme.m3_error, 0.35)
                      : Qt.alpha(Theme.m3_outlineVariant, 0.28)
        border.width: 1

        Behavior on color        { ColorAnimation { duration: 180 } }
        Behavior on border.color { ColorAnimation { duration: 180 } }

        ColumnLayout {
            id: spkMainCol
            anchors.top: parent.top; anchors.left: parent.left; anchors.right: parent.right
            anchors.margins: 12
            spacing: 10

            RowLayout {
                Layout.fillWidth: true
                spacing: 14

                // زر كتم الصوت التعبيري (Squircle Morphing Button)
                Rectangle {
                    width: 52; height: 52
                    radius: outputMuteMouse.pressed ? 14 : (outputMuteMouse.containsMouse ? 18 : 26)
                    color: AudioManager.outputMuted
                        ? Theme.m3_error
                        : (AudioManager.outputVolume > 1.0 ? Theme.m3_tertiaryContainer : Theme.m3_primaryContainer)
                    border.color: AudioManager.outputMuted
                        ? Theme.m3_error
                        : (AudioManager.outputVolume > 1.0 ? Qt.alpha(Theme.m3_tertiary, 0.4) : Qt.alpha(Theme.m3_primary, 0.4))
                    border.width: 1
                    scale: outputMuteMouse.pressed ? 0.90 : 1.0

                    Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                    Behavior on radius { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                    Behavior on color  { ColorAnimation  { duration: 180 } }

                    MaterialSymbol {
                        anchors.centerIn: parent
                        icon: AudioManager.outputMuted        ? "volume_off"
                            : AudioManager.outputVolume > 1.0 ? "volume_up"
                            : AudioManager.outputVolume > 0.4 ? "volume_up"
                            : AudioManager.outputVolume > 0   ? "volume_down" : "volume_mute"
                        size: 24
                        filled: true
                        color: AudioManager.outputMuted
                             ? Theme.m3_onError
                             : (AudioManager.outputVolume > 1.0 ? Theme.m3_onTertiaryContainer : Theme.m3_onPrimaryContainer)
                    }

                    MouseArea {
                        id: outputMuteMouse
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        hoverEnabled: true
                        onClicked: AudioManager.toggleOutputMute()
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 4

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        Text {
                            text: Translations.t("speaker_volume")
                            font.pixelSize: 13
                            font.weight: Font.Bold
                            color: Theme.m3_onSurface
                            Layout.fillWidth: true
                        }

                        // كبسولة إدخال النسبة المئوية مباشرة
                        Rectangle {
                            width: 66; height: 28; radius: 14
                            color: volInput.activeFocus
                                ? Theme.m3_primaryContainer
                                : (volInputMouse.containsMouse
                                   ? Qt.alpha(Theme.m3_primaryContainer, 0.85)
                                   : Qt.alpha(Theme.m3_primary, 0.14))
                            border.color: volInput.activeFocus ? Theme.m3_primary : Qt.alpha(Theme.m3_primary, 0.3)
                            border.width: 1
                            Behavior on color { ColorAnimation { duration: 150 } }

                            RowLayout {
                                anchors.centerIn: parent
                                spacing: 1
                                TextInput {
                                    id: volInput
                                    text: Math.round(AudioManager.outputVolume * 100)
                                    font.pixelSize: 12; font.weight: Font.Black
                                    color: AudioManager.outputVolume > 1.0 ? Theme.m3_error : Theme.m3_primary
                                    width: 34; horizontalAlignment: Text.AlignRight
                                    validator: IntValidator { bottom: 0; top: SettingsManager.audioBoostEnabled ? 200 : 100 }
                                    onEditingFinished: {
                                        AudioManager.setOutputVolumePercent(parseInt(text))
                                        focus = false
                                    }
                                }
                                Text {
                                    text: "%"
                                    font.pixelSize: 11; font.weight: Font.Black
                                    color: AudioManager.outputVolume > 1.0 ? Theme.m3_error : Theme.m3_primary
                                }
                            }

                            MouseArea {
                                id: volInputMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.IBeamCursor
                                onClicked: {
                                    volInput.forceActiveFocus()
                                    volInput.selectAll()
                                }
                            }
                        }
                    }

                    StyleSlider {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 32
                        size: "s"
                        from: 0
                        to: SettingsManager.audioBoostEnabled ? 200 : 100
                        stepSize: 1
                        value: Math.round(AudioManager.outputVolume * 100)
                        enabled: !AudioManager.outputMuted
                        opacity: AudioManager.outputMuted ? 0.4 : 1.0
                        Behavior on opacity { NumberAnimation { duration: 200 } }
                        showToolTip: true; iconText: "󰕾"; scrollEnabled: false
                        onUserMoved:    function(v) {}
                        onUserReleased: function(v) { AudioManager.setOutputVolumePercent(v) }
                    }
                }
            }

            // شريط القياس البصري مع علامة 100% عند تفعيل التضخيم
            Item {
                Layout.fillWidth: true
                height: 8

                ProgressBar {
                    anchors.fill: parent
                    barHeight: 8
                    gapSize: 4
                    value: SettingsManager.audioBoostEnabled
                        ? Math.min(AudioManager.outputVolume / 2.0, 1.0)
                        : Math.min(AudioManager.outputVolume, 1.0)
                    barColor: AudioManager.outputVolume > 1.0 ? Theme.m3_error
                            : AudioManager.outputVolume > 0.7 ? Theme.m3_primary
                            : Theme.m3_secondary
                    trackColor: Qt.alpha(Theme.m3_primary, 0.14)
                }

                Rectangle {
                    visible: SettingsManager.audioBoostEnabled
                    x: parent.width * 0.5 - width / 2
                    y: -1
                    width: 2.5; height: parent.height + 2; radius: 1.25
                    color: Theme.m3_onSurface
                    opacity: 0.75
                }
            }
        }
    }

    // ── خيار تضخيم الصوت ──
    SwitchOption {
        Layout.fillWidth: true
        title: Translations.t("speaker_boost")
        description: Translations.t("speaker_boost_desc")
        icon: "󰼢"
        checked: SettingsManager.audioBoostEnabled
        onToggled: function(v) {
            SettingsManager.audioBoostEnabled = v
            if (!v && AudioManager.outputVolume > 1.0)
                AudioManager.setOutputVolumePercent(100)
        }
    }

    // ── قائمة أجهزة الإخراج ──
    ExpandableCard {
        Layout.fillWidth: true
        Layout.leftMargin: 4; Layout.rightMargin: 4
        headerIcon: "speaker_group"
        headerTitle: Translations.t("speaker_output_devices")
        headerSubtitle: Translations.t("speaker_output_devices_desc")
        headerBadge: String(AudioManager.sinks.length)
        accentColor: Theme.m3_primary

        ColumnLayout {
            Layout.fillWidth: true
            Layout.leftMargin: 10; Layout.rightMargin: 10
            Layout.bottomMargin: 6
            spacing: 8

            Repeater {
                model: AudioManager.sinks
                delegate: Rectangle {
                    required property var modelData
                    required property int index

                    readonly property bool   isDefault: modelData === AudioManager.activeSink
                    readonly property string devLabel:  AudioManager.nodeLabel(modelData)

                    Layout.fillWidth: true
                    height: 60
                    radius: sinkMouse.pressed ? 14 : (isDefault ? 20 : 16)
                    scale: sinkMouse.pressed ? 0.98 : 1.0

                    color: isDefault
                        ? Theme.m3_primaryContainer
                        : (sinkMouse.containsMouse
                            ? Qt.alpha(Theme.m3_surfaceContainerHighest, 0.85)
                            : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.5))
                    border.color: isDefault
                        ? Theme.m3_primary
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
                            color: isDefault ? Theme.m3_primary : Qt.alpha(Theme.m3_onSurface, 0.08)
                            Text {
                                anchors.centerIn: parent
                                text: AudioManager.nodeIcon(modelData)
                                font.pixelSize: 18
                                color: isDefault ? Theme.m3_onPrimary : Theme.m3_onSurfaceVariant
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2
                            Text {
                                text: devLabel
                                font.pixelSize: 13
                                font.weight: isDefault ? Font.Black : Font.Bold
                                color: isDefault ? Theme.m3_onPrimaryContainer : Theme.m3_onSurface
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                            }
                            Text {
                                text: modelData.name ?? ""
                                font.pixelSize: 10
                                font.family: "monospace"
                                color: isDefault ? Qt.alpha(Theme.m3_onPrimaryContainer, 0.75) : Theme.m3_onSurfaceVariant
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                            }
                        }

                        Rectangle {
                            visible: !isDefault
                            width: 30; height: 30; radius: 15
                            color: setDefSinkM.containsMouse
                                ? Qt.alpha(Theme.m3_primary, 0.18)
                                : Qt.alpha(Theme.m3_onSurface, 0.06)
                            MaterialSymbol {
                                anchors.centerIn: parent
                                icon: "radio_button_unchecked"
                                size: 17
                                color: Theme.m3_primary
                            }
                            MouseArea {
                                id: setDefSinkM; anchors.fill: parent; hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: AudioManager.setDefaultSink(modelData)
                            }
                        }

                        Rectangle {
                            visible: isDefault
                            width: 30; height: 30; radius: 15
                            color: Theme.m3_primary
                            MaterialSymbol {
                                anchors.centerIn: parent
                                icon: "check"
                                size: 17
                                iconWeight: 700
                                color: Theme.m3_onPrimary
                            }
                        }
                    }

                    MouseArea {
                        id: sinkMouse
                        anchors.fill: parent
                        z: -1
                        hoverEnabled: true
                        enabled: !isDefault
                        cursorShape: Qt.PointingHandCursor
                        onClicked: AudioManager.setDefaultSink(modelData)
                    }
                }
            }
        }
    }
}