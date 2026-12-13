// NetCurrentCard.qml
import QtQuick
import QtQuick.Layouts
import qs.themes 1.0
import qs.components.Settings
import qs.services
import qs.modules

ContentCard {
    id: root
    cardTitle: Translations.t("net_current")
    cardIcon: root.connected ? "wifi" : "wifi_off"
    cardBadge: root.connected ? (NetworkManager.strength + Translations.t("net_signal_pct")) : ""
    elevated: root.connected
    accentColor: root.connected ? Theme.m3_secondary : Theme.m3_outline
    contentSpacing: 10

    required property bool connected
    required property var activeNet
    required property real speedRx
    required property real speedTx
    required property var formatSpeed

    // ── بطاقة الاتصال النشط (Hero Connection Banner) ──
    Rectangle {
        Layout.fillWidth: true
        Layout.leftMargin: 4; Layout.rightMargin: 4
        height: 94
        radius: 22
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop {
                position: 0.0
                color: root.connected
                       ? Qt.alpha(Theme.m3_secondaryContainer, 0.65)
                       : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.45)
            }
            GradientStop {
                position: 1.0
                color: root.connected
                       ? Qt.alpha(Theme.m3_primaryContainer, 0.35)
                       : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.35)
            }
        }
        border.color: root.connected ? Qt.alpha(Theme.m3_secondary, 0.4) : Qt.alpha(Theme.m3_outlineVariant, 0.28)
        border.width: root.connected ? 1.5 : 1

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 16; anchors.rightMargin: 16
            spacing: 14

            // حاوية Squircle لأيقونة الشبكة
            Item {
                width: 56; height: 56

                Rectangle {
                    anchors.fill: parent
                    radius: 20
                    visible: root.connected
                    color: "transparent"
                    border.color: Qt.alpha(Theme.m3_secondary, 0.35)
                    border.width: 2

                    SequentialAnimation on scale {
                        running: root.connected
                        loops: Animation.Infinite
                        NumberAnimation { from: 0.96; to: 1.07; duration: 1100; easing.type: Easing.InOutSine }
                        NumberAnimation { from: 1.07; to: 0.96; duration: 1100; easing.type: Easing.InOutSine }
                    }
                }

                Rectangle {
                    anchors.fill: parent
                    anchors.margins: 2
                    radius: 18
                    color: root.connected ? Theme.m3_secondary : Qt.alpha(Theme.m3_onSurface, 0.08)
                    Behavior on color { ColorAnimation { duration: 250 } }

                    Text {
                        anchors.centerIn: parent
                        font.pixelSize: 25
                        color: root.connected ? Theme.m3_onSecondary : Theme.m3_onSurfaceVariant
                        Behavior on color { ColorAnimation { duration: 250 } }
                        text: NetworkManager.icon
                    }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 5

                Text {
                    Layout.fillWidth: true
                    text: root.connected ? NetworkManager.ssid : Translations.t("disconnected")
                    font.pixelSize: 17
                    font.weight: Font.Black
                    color: root.connected ? Theme.m3_onSecondaryContainer : Theme.m3_onSurface
                    elide: Text.ElideRight
                }

                RowLayout {
                    spacing: 8
                    visible: root.connected

                    Rectangle {
                        height: 22
                        implicitWidth: connPillRow.implicitWidth + 14
                        radius: 11
                        color: Qt.alpha(Theme.m3_secondary, 0.16)

                        RowLayout {
                            id: connPillRow
                            anchors.centerIn: parent
                            spacing: 5

                            Rectangle {
                                width: 7; height: 7; radius: 3.5
                                color: "#4CAF50"
                                SequentialAnimation on opacity {
                                    running: root.connected; loops: Animation.Infinite
                                    NumberAnimation { to: 0.3; duration: 800; easing.type: Easing.InOutSine }
                                    NumberAnimation { to: 1.0; duration: 800; easing.type: Easing.InOutSine }
                                }
                            }

                            Text {
                                text: Translations.t("connected")
                                font.pixelSize: 11; font.weight: Font.Bold
                                color: Theme.m3_secondary
                            }
                        }
                    }

                    Rectangle {
                        height: 22
                        implicitWidth: sigPillRow.implicitWidth + 12
                        radius: 11
                        color: Qt.alpha(Theme.m3_primary, 0.14)

                        RowLayout {
                            id: sigPillRow
                            anchors.centerIn: parent
                            spacing: 4
                            MaterialSymbol { icon: "signal_cellular_alt"; size: 13; color: Theme.m3_primary }
                            Text {
                                text: NetworkManager.strength + Translations.t("net_signal_pct")
                                font.pixelSize: 11; font.weight: Font.Black
                                color: Theme.m3_primary
                            }
                        }
                    }
                }

                Text {
                    visible: !root.connected
                    Layout.fillWidth: true
                    text: Translations.t("net_no_active")
                    font.pixelSize: 12
                    color: Theme.m3_onSurfaceVariant
                    elide: Text.ElideRight
                }
            }

            // زر قطع الاتصال التعبيري
            Rectangle {
                visible: root.connected
                height: 42
                implicitWidth: disconnRow.implicitWidth + 26
                radius: disconnBtn.containsPress ? 12 : 21
                scale: disconnBtn.containsPress ? 0.94 : 1.0
                color: disconnBtn.containsMouse ? Theme.m3_error : Qt.alpha(Theme.m3_error, 0.15)
                border.color: Qt.alpha(Theme.m3_error, 0.38)
                border.width: 1

                Behavior on color  { ColorAnimation  { duration: 150 } }
                Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                RowLayout {
                    id: disconnRow
                    anchors.centerIn: parent
                    spacing: 6
                    MaterialSymbol {
                        icon: "wifi_off"
                        size: 16
                        color: disconnBtn.containsMouse ? Theme.m3_onError : Theme.m3_error
                    }
                    Text {
                        id: disconnLbl
                        text: Translations.t("disconnect")
                        font.pixelSize: 12; font.weight: Font.Black
                        color: disconnBtn.containsMouse ? Theme.m3_onError : Theme.m3_error
                    }
                }

                MouseArea {
                    id: disconnBtn
                    anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: { if (root.activeNet) root.activeNet.disconnect() }
                }
            }
        }
    }

    // ── بطاقات سرعة الشبكة ──
    RowLayout {
        Layout.fillWidth: true
        Layout.leftMargin: 4; Layout.rightMargin: 4
        visible: root.connected
        spacing: 8

        Rectangle {
            Layout.fillWidth: true; Layout.preferredWidth: 1
            height: 70; radius: 18
            color: Qt.alpha(Theme.m3_primaryContainer, 0.35)
            border.color: Qt.alpha(Theme.m3_primary, 0.25); border.width: 1

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 14; anchors.rightMargin: 14
                spacing: 12

                Rectangle {
                    width: 40; height: 40; radius: 14
                    color: Theme.m3_primary
                    MaterialSymbol { anchors.centerIn: parent; icon: "download"; size: 20; filled: true; color: Theme.m3_onPrimary }
                }

                ColumnLayout {
                    spacing: 2
                    Text { text: Translations.t("download"); font.pixelSize: 11; font.weight: Font.Medium; color: Theme.m3_onSurfaceVariant }
                    Text { text: root.formatSpeed(root.speedRx); font.pixelSize: 14; font.weight: Font.Black; color: Theme.m3_onSurface }
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true; Layout.preferredWidth: 1
            height: 70; radius: 18
            color: Qt.alpha(Theme.m3_tertiaryContainer, 0.35)
            border.color: Qt.alpha(Theme.m3_tertiary, 0.25); border.width: 1

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 14; anchors.rightMargin: 14
                spacing: 12

                Rectangle {
                    width: 40; height: 40; radius: 14
                    color: Theme.m3_tertiary
                    MaterialSymbol { anchors.centerIn: parent; icon: "upload"; size: 20; filled: true; color: Theme.m3_onTertiary }
                }

                ColumnLayout {
                    spacing: 2
                    Text { text: Translations.t("upload"); font.pixelSize: 11; font.weight: Font.Medium; color: Theme.m3_onSurfaceVariant }
                    Text { text: root.formatSpeed(root.speedTx); font.pixelSize: 14; font.weight: Font.Black; color: Theme.m3_onSurface }
                }
            }
        }
    }
}