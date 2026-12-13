// NetPasswordDialog.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Effects
import qs.themes 1.0
import qs.services
import qs.modules

Item {
    id: root

    property string targetSsid: ""
    property string targetUuid: ""
    property bool isSaved: false
    property bool isOpen: false

    function close() {
        isOpen = false
        passField.text = ""
        showPassBtn.showPass = false
        targetSsid = ""
        targetUuid = ""
    }

    visible: opacity > 0
    opacity: isOpen ? 1.0 : 0.0
    Behavior on opacity { NumberAnimation { duration: 220; easing.type: Easing.InOutQuad } }

    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, 0.55)
        MouseArea {
            anchors.fill: parent
            onClicked: root.close()
        }
    }

    Rectangle {
        anchors.centerIn: parent
        width: 370
        height: passDialogCol.implicitHeight + 48
        radius: 28
        color: Theme.m3_surfaceContainerHigh
        border.color: Qt.alpha(Theme.m3_primary, 0.35)
        border.width: 1
        scale: root.isOpen ? 1.0 : 0.88
        Behavior on scale { NumberAnimation { duration: 320; easing.type: Easing.OutBack; easing.overshoot: 1.1 } }

        layer.enabled: true
        layer.effect: MultiEffect {
            shadowEnabled: true; shadowBlur: 1.0
            shadowVerticalOffset: 10; shadowColor: Qt.rgba(0, 0, 0, 0.35)
        }

        ColumnLayout {
            id: passDialogCol
            anchors.top: parent.top; anchors.left: parent.left
            anchors.right: parent.right; anchors.margins: 24
            spacing: 14

            Rectangle {
                Layout.alignment: Qt.AlignHCenter
                width: 54; height: 54; radius: 18
                color: Theme.m3_primaryContainer
                MaterialSymbol {
                    anchors.centerIn: parent
                    icon: "wifi_lock"
                    size: 26
                    filled: true
                    color: Theme.m3_onPrimaryContainer
                }
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: Translations.t("wifi_connect_to_network")
                font.pixelSize: 18; font.weight: Font.Black
                color: Theme.m3_onSurface
            }

            Rectangle {
                Layout.alignment: Qt.AlignHCenter
                height: 26
                implicitWidth: ssidChipRow.implicitWidth + 18
                radius: 13
                color: Qt.alpha(Theme.m3_primary, 0.14)

                RowLayout {
                    id: ssidChipRow
                    anchors.centerIn: parent
                    spacing: 6
                    MaterialSymbol { icon: "wifi"; size: 14; filled: true; color: Theme.m3_primary }
                    Text {
                        text: root.targetSsid
                        font.pixelSize: 12; font.weight: Font.Black
                        color: Theme.m3_primary
                        elide: Text.ElideRight
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.topMargin: 4
                height: 50; radius: 16
                color: Theme.m3_surfaceContainerHighest
                border.color: passField.activeFocus
                    ? Theme.m3_primary
                    : Qt.alpha(Theme.m3_outlineVariant, 0.5)
                border.width: passField.activeFocus ? 1.5 : 1
                Behavior on border.color { ColorAnimation { duration: 180 } }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 14; anchors.rightMargin: 8
                    spacing: 10

                    MaterialSymbol {
                        icon: "key"
                        size: 18
                        color: passField.activeFocus ? Theme.m3_primary : Theme.m3_onSurfaceVariant
                    }

                    TextField {
                        id: passField
                        Layout.fillWidth: true; Layout.fillHeight: true
                        verticalAlignment: TextInput.AlignVCenter
                        echoMode: showPassBtn.showPass ? TextField.Normal : TextField.Password
                        font.pixelSize: 14; color: Theme.m3_onSurface
                        selectionColor: Qt.alpha(Theme.m3_primary, 0.35)
                        background: Item {}

                        Text {
                            visible: !passField.text && !passField.activeFocus
                            text: Translations.t("wifi_enter_password")
                            font.pixelSize: 13
                            color: Qt.alpha(Theme.m3_onSurfaceVariant, 0.55)
                            anchors.verticalCenter: parent.verticalCenter
                        }

                        onAccepted: {
                            if (root.targetSsid !== "" && text.length > 0) {
                                NetworkManager.connectToNetwork(root.targetSsid, text)
                                root.close()
                            }
                        }
                    }

                    Rectangle {
                        id: showPassBtn
                        property bool showPass: false
                        width: 34; height: 34; radius: 11
                        color: showMouse.containsMouse
                            ? Qt.alpha(Theme.m3_onSurface, 0.1)
                            : "transparent"

                        MaterialSymbol {
                            anchors.centerIn: parent
                            icon: showPassBtn.showPass ? "visibility_off" : "visibility"
                            size: 17
                            color: Theme.m3_onSurfaceVariant
                        }

                        MouseArea {
                            id: showMouse; anchors.fill: parent
                            hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: showPassBtn.showPass = !showPassBtn.showPass
                        }
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: 4
                spacing: 10

                // زر إلغاء
                Rectangle {
                    Layout.fillWidth: true; Layout.preferredWidth: 1
                    height: 44
                    radius: cancelBtn.containsPress ? 12 : 22
                    color: cancelBtn.containsMouse
                        ? Qt.alpha(Theme.m3_onSurface, 0.1)
                        : Qt.alpha(Theme.m3_onSurface, 0.06)
                    scale: cancelBtn.containsPress ? 0.95 : 1.0

                    Behavior on color  { ColorAnimation  { duration: 150 } }
                    Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                    Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                    Text {
                        anchors.centerIn: parent
                        text: Translations.t("cancel")
                        font.pixelSize: 13; font.weight: Font.Bold
                        color: Theme.m3_onSurface
                    }
                    MouseArea {
                        id: cancelBtn; anchors.fill: parent
                        hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: root.close()
                    }
                }

                // زر اتصال
                Rectangle {
                    Layout.fillWidth: true; Layout.preferredWidth: 1
                    height: 44
                    radius: connectPassBtn.containsPress ? 12 : 22
                    enabled: passField.text.length > 0
                    opacity: enabled ? 1.0 : 0.45
                    color: connectPassBtn.containsMouse
                        ? Theme.m3_primary
                        : Theme.m3_primaryContainer
                    scale: connectPassBtn.containsPress ? 0.95 : 1.0

                    Behavior on color  { ColorAnimation  { duration: 150 } }
                    Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                    Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                    RowLayout {
                        anchors.centerIn: parent
                        spacing: 7
                        MaterialSymbol {
                            icon: "wifi"
                            size: 17
                            filled: true
                            color: connectPassBtn.containsMouse
                                ? Theme.m3_onPrimary
                                : Theme.m3_onPrimaryContainer
                        }
                        Text {
                            text: Translations.t("connect")
                            font.pixelSize: 13; font.weight: Font.Black
                            color: connectPassBtn.containsMouse
                                ? Theme.m3_onPrimary
                                : Theme.m3_onPrimaryContainer
                        }
                    }

                    MouseArea {
                        id: connectPassBtn; anchors.fill: parent
                        hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (root.targetSsid !== "" && passField.text.length > 0) {
                                NetworkManager.connectToNetwork(root.targetSsid, passField.text)
                                root.close()
                            }
                        }
                    }
                }
            }
        }
    }
}