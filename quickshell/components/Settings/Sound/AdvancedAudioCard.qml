// AdvancedAudioCard.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import qs.themes 1.0
import qs.services
import qs.modules
import qs.components.Settings

ContentCard {
    id: cardRoot
    Layout.fillWidth: true
    cardTitle: Translations.t("adv_audio_title")
    cardSubtitle: "PipeWire • WirePlumber"
    cardIcon: "graphic_eq"
    cardBadge: AudioManager.ready ? "PipeWire" : "OFF"
    accentColor: Theme.m3_primary
    collapsible: true
    contentSpacing: 10

    Process {
        id: restartAudioProc
        running: false
        command: ["bash", "-c",
            "systemctl --user stop wireplumber pipewire-pulse pipewire 2>/dev/null; " +
            "sleep 0.8; " +
            "systemctl --user start pipewire 2>/dev/null; " +
            "sleep 0.4; " +
            "systemctl --user start pipewire-pulse wireplumber 2>/dev/null; " +
            "sleep 0.6; " +
            "notify-send -i audio-speakers 'Quickshell' \"$MSG\" 2>/dev/null"
        ]
        environment: ({ "MSG": Translations.t("adv_audio_restart_notify") })
    }

    // ── بطاقة معلومات خادم الصوت (PipeWire Telemetry) ──
    Rectangle {
        Layout.fillWidth: true
        Layout.leftMargin: 4; Layout.rightMargin: 4
        implicitHeight: infoCol.implicitHeight + 24
        radius: 20
        color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.48)
        border.color: Qt.alpha(Theme.m3_outlineVariant, 0.28)
        border.width: 1

        ColumnLayout {
            id: infoCol
            anchors.top: parent.top; anchors.left: parent.left; anchors.right: parent.right
            anchors.margins: 12
            spacing: 10

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Rectangle {
                    width: 30; height: 30; radius: 10
                    color: Qt.alpha(Theme.m3_primary, 0.15)
                    MaterialSymbol {
                        anchors.centerIn: parent
                        icon: "dns"
                        size: 16
                        filled: true
                        color: Theme.m3_primary
                    }
                }

                Text {
                    text: Translations.t("adv_audio_server_info")
                    font.pixelSize: 13
                    font.weight: Font.Black
                    color: Theme.m3_onSurface
                    Layout.fillWidth: true
                }

                Rectangle {
                    height: 22
                    implicitWidth: connBadgeRow.implicitWidth + 12
                    radius: 11
                    color: AudioManager.ready ? Qt.alpha("#4CAF50", 0.16) : Qt.alpha(Theme.m3_error, 0.16)

                    RowLayout {
                        id: connBadgeRow
                        anchors.centerIn: parent
                        spacing: 5
                        Rectangle {
                            width: 7; height: 7; radius: 3.5
                            color: AudioManager.ready ? "#4CAF50" : Theme.m3_error
                        }
                        Text {
                            text: AudioManager.ready ? Translations.t("connected") : Translations.t("disconnected")
                            font.pixelSize: 10
                            font.weight: Font.Black
                            color: AudioManager.ready ? "#4CAF50" : Theme.m3_error
                        }
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                height: 1
                color: Qt.alpha(Theme.m3_outlineVariant, 0.25)
            }

            GridLayout {
                Layout.fillWidth: true
                columns: 2
                columnSpacing: 8
                rowSpacing: 8

                // الخادم النشط
                Rectangle {
                    Layout.fillWidth: true; Layout.preferredWidth: 1
                    height: 54; radius: 14
                    color: Qt.alpha(Theme.m3_surfaceContainerHigh, 0.65)
                    RowLayout {
                        anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12; spacing: 10
                        MaterialSymbol { icon: "hub"; size: 17; color: Theme.m3_primary }
                        ColumnLayout {
                            Layout.fillWidth: true; spacing: 1
                            Text { text: Translations.t("adv_audio_server"); font.pixelSize: 10; color: Theme.m3_onSurfaceVariant }
                            Text { text: "PipeWire"; font.pixelSize: 12; font.weight: Font.Black; color: Theme.m3_primary }
                        }
                    }
                }

                // حالة الاتصال
                Rectangle {
                    Layout.fillWidth: true; Layout.preferredWidth: 1
                    height: 54; radius: 14
                    color: Qt.alpha(Theme.m3_surfaceContainerHigh, 0.65)
                    RowLayout {
                        anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12; spacing: 10
                        MaterialSymbol { icon: "check_circle"; size: 17; filled: AudioManager.ready; color: AudioManager.ready ? Theme.m3_secondary : Theme.m3_error }
                        ColumnLayout {
                            Layout.fillWidth: true; spacing: 1
                            Text { text: Translations.t("adv_audio_connection"); font.pixelSize: 10; color: Theme.m3_onSurfaceVariant }
                            Text {
                                text: AudioManager.ready ? Translations.t("connected") : Translations.t("disconnected")
                                font.pixelSize: 12; font.weight: Font.Black
                                color: AudioManager.ready ? Theme.m3_secondary : Theme.m3_error
                            }
                        }
                    }
                }

                // جهاز الإخراج النشط
                Rectangle {
                    Layout.fillWidth: true; Layout.preferredWidth: 1
                    height: 54; radius: 14
                    color: Qt.alpha(Theme.m3_surfaceContainerHigh, 0.65)
                    RowLayout {
                        anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12; spacing: 10
                        MaterialSymbol { icon: "volume_up"; size: 17; color: Theme.m3_primary }
                        ColumnLayout {
                            Layout.fillWidth: true; spacing: 1
                            Text { text: Translations.t("adv_audio_active_output"); font.pixelSize: 10; color: Theme.m3_onSurfaceVariant }
                            Text { text: AudioManager.outputName; font.pixelSize: 12; font.weight: Font.Black; color: Theme.m3_onSurface; elide: Text.ElideRight; Layout.fillWidth: true }
                        }
                    }
                }

                // جهاز الإدخال النشط
                Rectangle {
                    Layout.fillWidth: true; Layout.preferredWidth: 1
                    height: 54; radius: 14
                    color: Qt.alpha(Theme.m3_surfaceContainerHigh, 0.65)
                    RowLayout {
                        anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12; spacing: 10
                        MaterialSymbol { icon: "mic"; size: 17; color: Theme.m3_secondary }
                        ColumnLayout {
                            Layout.fillWidth: true; spacing: 1
                            Text { text: Translations.t("adv_audio_active_input"); font.pixelSize: 10; color: Theme.m3_onSurfaceVariant }
                            Text { text: AudioManager.inputName; font.pixelSize: 12; font.weight: Font.Black; color: Theme.m3_onSurface; elide: Text.ElideRight; Layout.fillWidth: true }
                        }
                    }
                }
            }
        }
    }

    // ── خيارات التبديل المتقدمة ──
    SwitchOption {
        Layout.fillWidth: true
        title: Translations.t("adv_audio_auto_switch")
        description: Translations.t("adv_audio_auto_switch_desc")
        icon: "󰓃"
        checked: SettingsManager.audioAutoSwitch
        onToggled: function(v) { SettingsManager.audioAutoSwitch = v }
    }

    SwitchOption {
        Layout.fillWidth: true
        title: Translations.t("adv_audio_restore")
        description: Translations.t("adv_audio_restore_desc")
        icon: "󰑐"
        checked: SettingsManager.audioRestoreOnStartup
        onToggled: function(v) { SettingsManager.audioRestoreOnStartup = v }
    }

    // ── صف أزرار الإجراءات المتقدمة (إعادة تشغيل الصوت + فتح مازج الصوت) ──
    RowLayout {
        Layout.fillWidth: true
        Layout.leftMargin: 4; Layout.rightMargin: 4
        spacing: 8

        // زر إعادة تشغيل خادم الصوت
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            height: 46
            radius: restartBtnM.containsPress ? 12 : 23
            scale: restartBtnM.containsPress ? 0.95 : 1.0
            opacity: restartAudioProc.running ? 0.72 : 1.0
            color: restartBtnM.containsMouse
                ? Theme.m3_secondary
                : Theme.m3_secondaryContainer
            border.color: Qt.alpha(Theme.m3_secondary, 0.4)
            border.width: 1

            Behavior on color  { ColorAnimation  { duration: 150 } }
            Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
            Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

            RowLayout {
                anchors.centerIn: parent
                spacing: 8

                MaterialSymbol {
                    icon: "refresh"
                    size: 18
                    iconWeight: 600
                    color: restartBtnM.containsMouse ? Theme.m3_onSecondary : Theme.m3_onSecondaryContainer
                    RotationAnimator on rotation {
                        running: restartAudioProc.running
                        from: 0; to: 360; duration: 1000; loops: Animation.Infinite
                    }
                }

                Text {
                    text: restartAudioProc.running
                        ? Translations.t("adv_audio_restarting")
                        : Translations.t("adv_audio_restart_btn")
                    font.pixelSize: 12
                    font.weight: Font.Black
                    color: restartBtnM.containsMouse ? Theme.m3_onSecondary : Theme.m3_onSecondaryContainer
                    elide: Text.ElideRight
                }
            }

            MouseArea {
                id: restartBtnM
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: restartAudioProc.running ? Qt.WaitCursor : Qt.PointingHandCursor
                enabled: !restartAudioProc.running
                onClicked: { restartAudioProc.running = false; restartAudioProc.running = true }
            }
        }

        // زر فتح مازج الصوت الخارجي (pwvucontrol / pavucontrol)
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            height: 46
            radius: mixerBtnM.containsPress ? 12 : 23
            scale: mixerBtnM.containsPress ? 0.95 : 1.0
            color: mixerBtnM.containsMouse
                ? Theme.m3_primary
                : Theme.m3_primaryContainer
            border.color: Qt.alpha(Theme.m3_primary, 0.4)
            border.width: 1

            Behavior on color  { ColorAnimation  { duration: 150 } }
            Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
            Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

            RowLayout {
                anchors.centerIn: parent
                spacing: 8

                MaterialSymbol {
                    icon: "tune"
                    size: 18
                    filled: true
                    color: mixerBtnM.containsMouse ? Theme.m3_onPrimary : Theme.m3_onPrimaryContainer
                }

                Text {
                    text: Translations.t("adv_audio_open_mixer")
                    font.pixelSize: 12
                    font.weight: Font.Black
                    color: mixerBtnM.containsMouse ? Theme.m3_onPrimary : Theme.m3_onPrimaryContainer
                    elide: Text.ElideRight
                }
            }

            MouseArea {
                id: mixerBtnM
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: Quickshell.execDetached(["bash", "-c", "pwvucontrol 2>/dev/null || pavucontrol &"])
            }
        }
    }
}