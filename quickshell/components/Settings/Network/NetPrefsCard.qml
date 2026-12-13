// NetPrefsCard.qml
import QtQuick
import QtQuick.Layouts
import qs.themes 1.0
import qs.components.Settings
import qs.services
import qs.modules

ContentCard {
    id: root
    cardTitle: Translations.t("wifi_prefs_title")
    cardIcon: "tune"
    accentColor: Theme.m3_secondary
    collapsible: true
    contentSpacing: 8

    required property bool autoConnectState
    required property bool autoRetryState
    required property bool weakFilter

    signal autoConnectToggled(bool value)
    signal autoRetryToggled(bool value)
    signal weakFilterToggled(bool value)

    SwitchOption {
        title: Translations.t("wifi_auto_connect")
        description: Translations.t("wifi_auto_connect_desc")
        icon: "󰤨"
        checked: root.autoConnectState
        onToggled: (v) => {
            root.autoConnectToggled(v)
            NetworkManager._shellProcess.command = [
                "bash", "-c",
                `nmcli con mod "${NetworkManager.ssid}" connection.autoconnect ${v ? "yes" : "no"}`
            ]
            NetworkManager._shellProcess.running = true
        }
    }

    SwitchOption {
        title: Translations.t("wifi_auto_retry")
        description: Translations.t("wifi_auto_retry_desc")
        icon: "󰑐"
        checked: root.autoRetryState
        onToggled: (v) => {
            root.autoRetryToggled(v)
            NetworkManager._shellProcess.command = [
                "bash", "-c",
                `nmcli con mod "${NetworkManager.ssid}" connection.autoconnect-retries ${v ? "-1" : "0"}`
            ]
            NetworkManager._shellProcess.running = true
        }
    }

    SwitchOption {
        title: Translations.t("wifi_hide_weak")
        description: Translations.t("wifi_hide_weak_desc")
        icon: "󰤟"
        checked: root.weakFilter
        onToggled: (v) => { root.weakFilterToggled(v) }
    }

    Rectangle {
        Layout.fillWidth: true
        Layout.leftMargin: 4; Layout.rightMargin: 4
        Layout.topMargin: 2
        height: 48
        radius: nmEditorBtn.containsPress ? 13 : 24
        color: nmEditorBtn.containsMouse
            ? Theme.m3_secondaryContainer
            : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.65)
        border.color: nmEditorBtn.containsMouse
            ? Theme.m3_secondary
            : Qt.alpha(Theme.m3_outlineVariant, 0.35)
        border.width: 1
        scale: nmEditorBtn.containsPress ? 0.96 : 1.0

        Behavior on color  { ColorAnimation  { duration: 150 } }
        Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
        Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 14; anchors.rightMargin: 14
            spacing: 12

            Rectangle {
                width: 30; height: 30; radius: 10
                color: Qt.alpha(Theme.m3_secondary, 0.16)
                MaterialSymbol {
                    anchors.centerIn: parent
                    icon: "settings"
                    size: 16
                    filled: true
                    color: Theme.m3_secondary
                }
            }

            Text {
                Layout.fillWidth: true
                text: Translations.t("wifi_open_nm")
                font.pixelSize: 13
                font.weight: Font.Bold
                color: nmEditorBtn.containsMouse ? Theme.m3_onSecondaryContainer : Theme.m3_onSurface
            }

            MaterialSymbol {
                icon: LayoutMirroring.enabled ? "chevron_left" : "chevron_right"
                size: 18
                color: nmEditorBtn.containsMouse ? Theme.m3_onSecondaryContainer : Theme.m3_onSurfaceVariant
            }
        }

        MouseArea {
            id: nmEditorBtn
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: NetworkManager.openSettings()
        }
    }
}