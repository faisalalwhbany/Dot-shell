// AppStreamsCard.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import qs.themes 1.0
import qs.services
import qs.modules
import qs.components.Settings

ContentCard {
    id: cardRoot
    Layout.fillWidth: true
    cardTitle: Translations.t("app_streams_title")
    cardIcon: "tune"
    cardBadge: String(AudioManager.appStreams.length)
    accentColor: Theme.m3_tertiary
    collapsible: true
    contentSpacing: 8

    // حالة فارغة تعبيرية
    Rectangle {
        visible: AudioManager.appStreams.length === 0
        Layout.fillWidth: true
        Layout.leftMargin: 4; Layout.rightMargin: 4
        height: 92
        radius: 20
        color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.32)
        border.color: Qt.alpha(Theme.m3_outlineVariant, 0.25)
        border.width: 1

        ColumnLayout {
            anchors.centerIn: parent
            spacing: 6

            Rectangle {
                Layout.alignment: Qt.AlignHCenter
                width: 38; height: 38; radius: 14
                color: Qt.alpha(Theme.m3_tertiary, 0.14)
                MaterialSymbol {
                    anchors.centerIn: parent
                    icon: "music_off"
                    size: 20
                    color: Theme.m3_tertiary
                }
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: Translations.t("app_streams_empty")
                font.pixelSize: 12
                font.weight: Font.DemiBold
                color: Theme.m3_onSurfaceVariant
            }
        }
    }

    // قائمة تدفقات صوت التطبيقات النشطة
    Repeater {
        model: AudioManager.appStreams
        delegate: Rectangle {
            required property var modelData
            readonly property bool isMuted: !!(modelData.audio && modelData.audio.muted)
            readonly property int pct: AudioManager.volumePercent(modelData)

            Layout.fillWidth: true
            Layout.leftMargin: 4; Layout.rightMargin: 4
            height: streamCol.implicitHeight + 24
            radius: 20
            color: isMuted
                   ? Qt.alpha(Theme.m3_errorContainer, 0.24)
                   : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.48)
            border.color: isMuted
                          ? Qt.alpha(Theme.m3_error, 0.35)
                          : Qt.alpha(Theme.m3_outlineVariant, 0.28)
            border.width: 1

            Behavior on color        { ColorAnimation { duration: 160 } }
            Behavior on border.color { ColorAnimation { duration: 160 } }

            ColumnLayout {
                id: streamCol
                anchors.top: parent.top; anchors.left: parent.left; anchors.right: parent.right
                anchors.margins: 12
                spacing: 8

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    Rectangle {
                        width: 36; height: 36; radius: 12
                        color: isMuted ? Qt.alpha(Theme.m3_error, 0.16) : Theme.m3_tertiaryContainer
                        MaterialSymbol {
                            anchors.centerIn: parent
                            icon: isMuted ? "volume_off" : "music_note"
                            size: 18
                            filled: true
                            color: isMuted ? Theme.m3_error : Theme.m3_onTertiaryContainer
                        }
                    }

                    Text {
                        text: AudioManager.streamAppName(modelData)
                        font.pixelSize: 13
                        font.weight: Font.Black
                        color: Theme.m3_onSurface
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                    }

                    Rectangle {
                        height: 22; implicitWidth: stPctTxt.implicitWidth + 12; radius: 11
                        color: Qt.alpha(Theme.m3_tertiary, 0.16)
                        Text {
                            id: stPctTxt
                            anchors.centerIn: parent
                            text: pct + "%"
                            font.pixelSize: 10; font.weight: Font.Black
                            color: Theme.m3_tertiary
                        }
                    }

                    Rectangle {
                        width: 34; height: 34
                        radius: streamMuteM.containsPress ? 10 : 17
                        scale: streamMuteM.containsPress ? 0.92 : 1.0
                        color: isMuted
                            ? Theme.m3_error
                            : (streamMuteM.containsMouse
                               ? Qt.alpha(Theme.m3_error, 0.18)
                               : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.85))
                        border.color: Qt.alpha(Theme.m3_error, isMuted ? 0 : 0.3)
                        border.width: 1

                        Behavior on color  { ColorAnimation  { duration: 150 } }
                        Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                        Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                        MaterialSymbol {
                            anchors.centerIn: parent
                            icon: isMuted ? "volume_off" : "volume_up"
                            size: 17
                            filled: isMuted
                            color: isMuted ? Theme.m3_onError : Theme.m3_error
                        }

                        MouseArea {
                            id: streamMuteM
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: AudioManager.toggleStreamMute(modelData)
                        }
                    }
                }

                StyleSlider {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 32
                    size: "s"
                    from: 0; to: 100; stepSize: 1
                    value: pct
                    enabled: !isMuted
                    opacity: isMuted ? 0.45 : 1.0
                    showToolTip: true; iconText: "󰓃"; scrollEnabled: false
                    onUserReleased: function(v) { AudioManager.setStreamVolume(modelData, v / 100.0) }
                }
            }
        }
    }
}