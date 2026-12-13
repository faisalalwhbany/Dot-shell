// MixerPopup.qml — نسخة محسّنة للأداء
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell.Services.Pipewire
import qs.themes 1.0
import qs.modules


BasePopup {
    id: mixerWindow

    popupWidth:   340
    popupHeight:  500
    bgColor:      Theme.m3_surfaceContainerHigh
    borderColor:  Qt.alpha(Theme.m3_outline, 0.10)
    borderWidth:  1
    clipContent:  true

    // ── الظل: قيم ثابتة — لا تتغير أثناء الأنيميشن ──
    shadowBlur:    1.0
    shadowOffsetY: 8
    shadowColor:   Qt.rgba(0, 0, 0, 0.28)


    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        // ==================== الرأس ====================
        Rectangle {
            Layout.fillWidth: true
            implicitHeight:   62
            radius: 32
            color:  Qt.alpha(Theme.m3_primaryContainer, 0.45)
            opacity: Math.max(0, (mixerWindow.animProgress - 0.1) / 0.9)

            Rectangle {
                anchors.left:   parent.left
                anchors.right:  parent.right
                anchors.bottom: parent.bottom
                height: parent.height / 2
                color:  parent.color
            }

            RowLayout {
                anchors.fill:        parent
                anchors.leftMargin:  18
                anchors.rightMargin: 14
                spacing: 10

                Rectangle {
                    width: 36; height: 36; radius: 13
                    color: Qt.alpha(Theme.m3_primary, 0.15)

                    Text {
                        anchors.centerIn: parent
                        text:           "󰓃"
                        font.pixelSize: 18
                        color:          Theme.m3_primary
                    }
                }

                ColumnLayout {
                    spacing: 1
                    Layout.fillWidth: true

                    Text {
                        text:           "خلاط الصوت"
                        color:          Theme.m3_onSurface
                        font.pixelSize: 15; font.weight: Font.Bold
                    }

                    Text {
                        text:           Pipewire.defaultAudioSink?.description ?? "..."
                        color:          Theme.m3_onSurfaceVariant
                        font.pixelSize: 11
                        opacity:        0.7
                        elide:          Text.ElideRight
                        Layout.fillWidth: true
                    }
                }

                Rectangle {
                    width: 30; height: 30; radius: 10
                    color: closeBtn.containsMouse
                           ? Qt.alpha(Theme.m3_error, 0.18)
                           : Qt.alpha(Theme.m3_onSurface, 0.07)
                    scale: closeBtn.pressed ? 0.85 : 1.0
                    Behavior on color { ColorAnimation  { duration: 150 } }
                    Behavior on scale { NumberAnimation { duration: 130; easing.type: Easing.OutBack } }

                    Text {
                        anchors.centerIn: parent
                        text:           "󰅖"
                        font.pixelSize: 13
                        color: closeBtn.containsMouse
                               ? Theme.m3_error
                               : Qt.alpha(Theme.m3_onSurface, 0.45)
                        Behavior on color { ColorAnimation { duration: 150 } }
                    }

                    MouseArea {
                        id:           closeBtn
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape:  Qt.PointingHandCursor
                        onClicked:    mixerWindow.isOpen = false
                    }
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            height:  1
            color:   Qt.alpha(Theme.m3_onSurface, 0.07)
            opacity: mixerWindow.animProgress
        }

        // ==================== المحتوى ====================
        ScrollView {
            Layout.fillWidth:  true
            Layout.fillHeight: true
            contentWidth: availableWidth
            clip: true

            opacity: Math.max(0, (mixerWindow.animProgress - 0.20) / 0.80)
            transform: Translate {
                y: (1.0 - Math.max(0, (mixerWindow.animProgress - 0.15) / 0.85)) * 12
            }

            ScrollBar.vertical: ScrollBar {
                id:     scrollBar
                policy: ScrollBar.AsNeeded
                contentItem: Rectangle {
                    implicitWidth: 3; radius: 2
                    color: scrollBar.pressed
                           ? Theme.m3_primary
                           : Qt.alpha(Theme.m3_onSurface, 0.18)
                    Behavior on color { ColorAnimation { duration: 150 } }
                }
                background: Item {}
            }

            ColumnLayout {
                width:   parent.width
                spacing: 0

                PwNodeLinkTracker {
                    id:   linkTracker
                    node: Pipewire.defaultAudioSink
                }

                Item { Layout.preferredHeight: 12 }

                // ==================== الخرج الرئيسي ====================
                Rectangle {
                    Layout.fillWidth:   true
                    Layout.leftMargin:  14
                    Layout.rightMargin: 14
                    implicitHeight: mainAudioItem.implicitHeight + 28
                    radius: 20
                    color:        Qt.alpha(Theme.m3_primaryContainer, 0.35)
                    border.color: Qt.alpha(Theme.m3_primary, 0.18)
                    border.width: 1

                    Rectangle {
                        anchors.top:         parent.top
                        anchors.right:       parent.right
                        anchors.topMargin:   10
                        anchors.rightMargin: 10
                        height: 18
                        width:  badgeText.implicitWidth + 12
                        radius: 9
                        color:  Qt.alpha(Theme.m3_primary, 0.15)

                        Text {
                            id:               badgeText
                            anchors.centerIn: parent
                            text:             "رئيسي"
                            font.pixelSize:   9; font.weight: Font.DemiBold
                            color:            Theme.m3_primary
                            font.letterSpacing: 0.3
                        }
                    }

                    ColumnLayout {
                        id: mainAudioItem
                        anchors {
                            left: parent.left; right: parent.right
                            top:  parent.top;  margins: 14
                        }
                        spacing: 6

                        RowLayout {
                            spacing: 7
                            Rectangle {
                                width: 7; height: 7; radius: 3.5
                                color: Theme.m3_primary
                            }
                            Text {
                                text:           "الخرج الافتراضي"
                                font.pixelSize: 11; font.weight: Font.DemiBold
                                color:          Theme.m3_primary
                                opacity:        0.85
                                font.letterSpacing: 0.3
                            }
                        }

                        MixerAudio {
                            Layout.fillWidth: true
                            node: Pipewire.defaultAudioSink
                        }
                    }
                }

                // ==================== فاصل التطبيقات ====================
                RowLayout {
                    Layout.fillWidth:    true
                    Layout.leftMargin:   18
                    Layout.rightMargin:  18
                    Layout.topMargin:    14
                    Layout.bottomMargin: 8
                    spacing: 10

                    Rectangle { Layout.fillWidth: true; height: 1; color: Qt.alpha(Theme.m3_onSurface, 0.08) }

                    RowLayout {
                        spacing: 5
                        Text {
                            text:           "󰕾"
                            font.pixelSize: 11
                            color:          Qt.alpha(Theme.m3_onSurface, 0.35)
                        }
                        Text {
                            text:               "التطبيقات"
                            font.pixelSize:     10; font.weight: Font.DemiBold
                            color:              Qt.alpha(Theme.m3_onSurface, 0.38)
                            font.letterSpacing: 0.8
                        }
                        Rectangle {
                            width:   appCount.implicitWidth + 8
                            height:  16; radius: 8
                            color:   Qt.alpha(Theme.m3_secondaryContainer, 0.7)
                            visible: linkTracker.linkGroups.length > 0

                            Text {
                                id:               appCount
                                anchors.centerIn: parent
                                text:           linkTracker.linkGroups.length
                                font.pixelSize: 9; font.weight: Font.Bold
                                color:          Theme.m3_onSecondaryContainer
                            }
                        }
                    }

                    Rectangle { Layout.fillWidth: true; height: 1; color: Qt.alpha(Theme.m3_onSurface, 0.08) }
                }

                // ==================== التطبيقات ====================
                Repeater {
                    model: linkTracker.linkGroups

                    delegate: Rectangle {
                        id: appCard
                        Layout.fillWidth:    true
                        Layout.leftMargin:   14
                        Layout.rightMargin:  14
                        Layout.bottomMargin: 8
                        implicitHeight: appAudioItem.implicitHeight + 24
                        radius: 18
                        color: appHover.hovered
                               ? Qt.alpha(Theme.m3_secondaryContainer, 0.35)
                               : Qt.alpha(Theme.m3_onSurface, 0.04)
                        border.color: appHover.hovered
                                      ? Qt.alpha(Theme.m3_secondary, 0.2)
                                      : Qt.alpha(Theme.m3_outline, 0.07)
                        border.width: 1

                        required property PwLinkGroup modelData
                        required property int         index

                        Behavior on color        { ColorAnimation { duration: 180 } }
                        Behavior on border.color { ColorAnimation { duration: 180 } }

                        // ── الحالة الابتدائية: مخفي ومنزلق للأسفل ──
                        opacity: 0.0
                        transform: Translate { id: cardSlide; y: 16 }

                        // ── يبدأ فقط بعد اكتمال فتح النافذة (animProgress ≥ 0.85) ──
                        Connections {
                            target: mixerWindow
                            function onAnimProgressChanged() {
                                if (mixerWindow.animProgress >= 0.85
                                        && !cardEntryAnim.running
                                        && appCard.opacity < 0.05) {
                                    cardEntryAnim.start()
                                }
                            }
                        }

                        SequentialAnimation {
                            id:      cardEntryAnim
                            running: false
                            PauseAnimation { duration: appCard.index * 45 }
                            ParallelAnimation {
                                NumberAnimation {
                                    target: appCard; property: "opacity"
                                    from: 0.0; to: 1.0; duration: 220
                                    easing.type: Easing.OutCubic
                                }
                                NumberAnimation {
                                    target: cardSlide; property: "y"
                                    from: 16; to: 0; duration: 260
                                    easing.type: Easing.OutBack; easing.overshoot: 0.3
                                }
                            }
                        }

                        Rectangle {
                            anchors.left:         parent.left
                            anchors.top:          parent.top
                            anchors.bottom:       parent.bottom
                            anchors.topMargin:    10
                            anchors.bottomMargin: 10
                            width: 3; radius: 2
                            color: Qt.alpha(Theme.m3_secondary, appHover.hovered ? 0.7 : 0.3)
                            Behavior on color { ColorAnimation { duration: 200 } }
                        }

                        MixerAudio {
                            id: appAudioItem
                            anchors {
                                left: parent.left; right: parent.right
                                top:  parent.top;  margins: 12; leftMargin: 18
                            }
                            node: modelData.source
                        }

                        HoverHandler { id: appHover }
                    }
                }

                // ==================== Placeholder ====================
                Rectangle {
                    Layout.fillWidth:   true
                    Layout.leftMargin:  14
                    Layout.rightMargin: 14
                    height:  52; radius: 18
                    visible: linkTracker.linkGroups.length === 0
                    color:        Qt.alpha(Theme.m3_onSurface, 0.03)
                    border.color: Qt.alpha(Theme.m3_outline, 0.07)
                    border.width: 1

                    RowLayout {
                        anchors.centerIn: parent
                        spacing: 8
                        Text {
                            text:           "󰝛"
                            font.pixelSize: 18
                            color:          Qt.alpha(Theme.m3_onSurfaceVariant, 0.4)
                        }
                        Text {
                            text:           "لا توجد تطبيقات نشطة"
                            font.pixelSize: 12
                            color:          Qt.alpha(Theme.m3_onSurfaceVariant, 0.45)
                        }
                    }
                }

                Item { Layout.preferredHeight: 14 }
            }
        }
    }
}