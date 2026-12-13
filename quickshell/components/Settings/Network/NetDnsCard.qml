// NetDnsCard.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import qs.themes 1.0
import qs.components.Settings
import qs.services
import qs.modules

ContentCard {
    id: root
    cardTitle: Translations.t("dns_title")
    cardIcon: "dns"
    cardBadge: (root.currentDns !== "" && root.currentDns !== "auto") ? root.currentDns : Translations.t("dns_auto")
    accentColor: Theme.m3_tertiary
    collapsible: true
    contentSpacing: 10

    required property string currentDns
    required property var    dnsPresets

    signal dnsChanged(string value)

    readonly property bool customIsValid: _isValidIp(customDnsField.text)
    readonly property bool isCustomActive: {
        if (currentDns === "" || currentDns === "auto") return false
        return !dnsPresets.some(p => p.value === currentDns)
    }

    function _isValidIp(str) {
        var re = /^(\d{1,3}\.){3}\d{1,3}$/
        if (!re.test(str)) return false
        return str.split(".").every(n => parseInt(n) <= 255)
    }

    function _applyDns(val) {
        root.dnsChanged(val)
        NetworkManager.applyDns(val)
    }

    MouseArea {
        anchors.fill: parent
        z: -1
        onClicked: {
            customDnsField.focus = false
            root.forceActiveFocus()
        }
    }

    // ══════════════════════════════════════════
    // ── أزرار الـ DNS المسبقة ──
    // ══════════════════════════════════════════
    RowLayout {
        Layout.fillWidth: true
        Layout.leftMargin: 4; Layout.rightMargin: 4
        spacing: 8

        Repeater {
            model: root.dnsPresets
            delegate: Rectangle {
                id: dnsChip
                required property var modelData
                readonly property bool isActive: root.currentDns === modelData.value

                Layout.fillWidth: true
                Layout.preferredWidth: 1
                height: 64
                radius: chipMouse.containsPress ? 12 : (isActive ? 22 : 16)
                scale: chipMouse.containsPress ? 0.94 : 1.0

                color: isActive
                    ? Theme.m3_tertiaryContainer
                    : (chipMouse.containsMouse
                        ? Qt.alpha(Theme.m3_surfaceContainerHighest, 0.88)
                        : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.55))
                border.color: isActive
                    ? Theme.m3_tertiary
                    : Qt.alpha(Theme.m3_outlineVariant, 0.32)
                border.width: isActive ? 1.5 : 1

                Behavior on color        { ColorAnimation  { duration: 180 } }
                Behavior on border.color { ColorAnimation  { duration: 180 } }
                Behavior on radius       { NumberAnimation { duration: 220; easing.type: Easing.OutBack } }
                Behavior on scale        { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                // شارة اختيار دائرية
                Rectangle {
                    anchors.top: parent.top
                    anchors.right: parent.right
                    anchors.margins: 6
                    width: 18; height: 18; radius: 9
                    color: Theme.m3_tertiary
                    opacity: dnsChip.isActive ? 1.0 : 0.0
                    scale:   dnsChip.isActive ? 1.0 : 0.0
                    Behavior on opacity { NumberAnimation { duration: 180 } }
                    Behavior on scale   { SpringAnimation { spring: 7.0; damping: 0.55; epsilon: 0.001 } }

                    MaterialSymbol {
                        anchors.centerIn: parent
                        icon: "check"
                        size: 12
                        iconWeight: 700
                        color: Theme.m3_onTertiary
                    }
                }

                ColumnLayout {
                    anchors.centerIn: parent
                    spacing: 3

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: modelData.label
                        font.pixelSize: 12
                        font.weight: dnsChip.isActive ? Font.Black : Font.Bold
                        color: dnsChip.isActive
                            ? Theme.m3_onTertiaryContainer
                            : Theme.m3_onSurface
                        Behavior on color { ColorAnimation { duration: 180 } }
                    }
                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: modelData.value
                        font.pixelSize: 10
                        font.family: "monospace"
                        font.weight: Font.Medium
                        color: dnsChip.isActive
                            ? Qt.alpha(Theme.m3_onTertiaryContainer, 0.8)
                            : Theme.m3_onSurfaceVariant
                        Behavior on color { ColorAnimation { duration: 180 } }
                    }
                }

                MouseArea {
                    id: chipMouse
                    anchors.fill: parent
                    hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        customDnsField.text = ""
                        customDnsField.focus = false
                        root._applyDns(modelData.value)
                    }
                }
            }
        }
    }

    // ══════════════════════════════════════════
    // ── شريط الـ DNS النشط الآن ──
    // ══════════════════════════════════════════
    Rectangle {
        Layout.fillWidth: true
        Layout.leftMargin: 4; Layout.rightMargin: 4
        height: 44; radius: 16
        visible: root.currentDns !== "" && root.currentDns !== "auto"
        color: Qt.alpha(Theme.m3_secondaryContainer, 0.55)
        border.color: Qt.alpha(Theme.m3_secondary, 0.3); border.width: 1

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 14; anchors.rightMargin: 10
            spacing: 8

            Rectangle {
                width: 8; height: 8; radius: 4
                color: Theme.m3_secondary
                SequentialAnimation on opacity {
                    running: true; loops: Animation.Infinite
                    NumberAnimation { to: 0.3; duration: 900 }
                    NumberAnimation { to: 1.0; duration: 900 }
                }
            }

            Text {
                text: Translations.t("dns_active_now")
                font.pixelSize: 12; font.weight: Font.Bold
                color: Theme.m3_onSecondaryContainer
            }

            Text {
                Layout.fillWidth: true
                text: root.currentDns
                font.pixelSize: 12; font.weight: Font.Black; font.family: "monospace"
                color: Theme.m3_secondary
                elide: Text.ElideRight
            }

            Rectangle {
                width: 28; height: 28; radius: 14
                color: resetQuickMouse.containsMouse
                    ? Qt.alpha(Theme.m3_onSecondaryContainer, 0.14)
                    : "transparent"
                Behavior on color { ColorAnimation { duration: 150 } }
                scale: resetQuickMouse.containsPress ? 0.9 : 1.0
                Behavior on scale { NumberAnimation { duration: 160 } }

                MaterialSymbol {
                    anchors.centerIn: parent
                    icon: "close"
                    size: 15
                    color: Theme.m3_onSecondaryContainer
                }

                MouseArea {
                    id: resetQuickMouse
                    anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        customDnsField.text = ""
                        root.dnsChanged("auto")
                        NetworkManager.resetDns()
                    }
                }
            }
        }
    }

    // ══════════════════════════════════════════
    // ── حقل DNS مخصص ──
    // ══════════════════════════════════════════
    Rectangle {
        Layout.fillWidth: true
        Layout.leftMargin: 4; Layout.rightMargin: 4
        height: 50; radius: 18

        color: root.isCustomActive
            ? Qt.alpha(Theme.m3_tertiaryContainer, 0.38)
            : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.55)

        border.color: customDnsField.activeFocus
            ? Theme.m3_tertiary
            : customIsValid && customDnsField.text.length > 0
                ? Qt.alpha(Theme.m3_tertiary, 0.45)
                : Qt.alpha(Theme.m3_outlineVariant, 0.35)
        border.width: customDnsField.activeFocus ? 1.5 : 1

        Behavior on color        { ColorAnimation { duration: 180 } }
        Behavior on border.color { ColorAnimation { duration: 180 } }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 14; anchors.rightMargin: 8
            spacing: 10

            MaterialSymbol {
                icon: customDnsField.text.length === 0 ? "dns"
                    : root.customIsValid             ? "check_circle"
                    :                                  "error"
                size: 18
                filled: customDnsField.text.length > 0
                color: customDnsField.text.length === 0
                    ? Theme.m3_onSurfaceVariant
                    : root.customIsValid ? Theme.m3_tertiary : Theme.m3_error
                Behavior on color { ColorAnimation { duration: 180 } }
            }

            TextField {
                id: customDnsField
                Layout.fillWidth: true; Layout.fillHeight: true
                verticalAlignment: TextInput.AlignVCenter
                font.pixelSize: 13; font.family: "monospace"; font.weight: Font.Bold
                color: Theme.m3_onSurface
                selectionColor: Qt.alpha(Theme.m3_tertiary, 0.35)
                background: Item {}
                maximumLength: 15

                Text {
                    visible: !customDnsField.text && !customDnsField.activeFocus
                    text: Translations.t("dns_custom_placeholder")
                    font.pixelSize: 12
                    color: Qt.alpha(Theme.m3_onSurfaceVariant, 0.55)
                    anchors.verticalCenter: parent.verticalCenter
                }

                onAccepted: {
                    if (root.customIsValid) {
                        root._applyDns(text)
                        focus = false
                    }
                }
            }

            // ── زر التطبيق ──
            Rectangle {
                visible: customDnsField.text.length > 0
                height: 34
                implicitWidth: root.customIsValid ? applyLbl.implicitWidth + 24 : 34
                radius: applyMouse.containsPress ? 10 : 17

                color: !root.customIsValid
                    ? Qt.alpha(Theme.m3_error, 0.14)
                    : applyMouse.containsMouse
                        ? Theme.m3_tertiary
                        : Theme.m3_tertiaryContainer

                Behavior on implicitWidth { NumberAnimation { duration: 220; easing.type: Easing.OutBack } }
                Behavior on color         { ColorAnimation  { duration: 150 } }
                scale: applyMouse.containsPress ? 0.93 : 1.0
                Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                Text {
                    id: applyLbl
                    anchors.centerIn: parent
                    visible: root.customIsValid
                    text: Translations.t("apply")
                    font.pixelSize: 12; font.weight: Font.Black
                    color: applyMouse.containsMouse ? Theme.m3_onTertiary : Theme.m3_onTertiaryContainer
                }
                MaterialSymbol {
                    anchors.centerIn: parent
                    visible: !root.customIsValid
                    icon: "close"
                    size: 16
                    color: Theme.m3_error
                }

                MouseArea {
                    id: applyMouse
                    anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    enabled: root.customIsValid
                    onClicked: {
                        root._applyDns(customDnsField.text)
                        customDnsField.focus = false
                    }
                }
            }

            // ── زر تلقائي ──
            Rectangle {
                visible: root.currentDns !== "auto" && root.currentDns !== "" && customDnsField.text.length === 0
                height: 34
                implicitWidth: autoLbl.implicitWidth + 22
                radius: autoMouse.containsPress ? 10 : 17
                color: autoMouse.containsMouse
                    ? Qt.alpha(Theme.m3_onSurface, 0.12)
                    : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.85)
                border.color: Qt.alpha(Theme.m3_outlineVariant, 0.35); border.width: 1
                Behavior on color { ColorAnimation { duration: 150 } }
                scale: autoMouse.containsPress ? 0.93 : 1.0
                Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                Text {
                    id: autoLbl
                    anchors.centerIn: parent
                    text: Translations.t("dns_auto")
                    font.pixelSize: 11; font.weight: Font.Bold
                    color: Theme.m3_onSurfaceVariant
                }

                MouseArea {
                    id: autoMouse
                    anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        customDnsField.text = ""
                        customDnsField.focus = false
                        root.dnsChanged("auto")
                        NetworkManager.resetDns()
                    }
                }
            }
        }
    }

    // ══════════════════════════════════════════
    // ── شريط حالة التطبيق ──
    // ══════════════════════════════════════════
    Rectangle {
        Layout.fillWidth: true
        Layout.leftMargin: 4; Layout.rightMargin: 4

        height:  NetworkManager._dnsProcess.applying ? 40 : 0
        opacity: NetworkManager._dnsProcess.applying ? 1.0 : 0.0
        radius: 14
        clip: true

        color: Qt.alpha(Theme.m3_tertiaryContainer, 0.65)
        border.color: Qt.alpha(Theme.m3_tertiary, 0.3); border.width: 1

        Behavior on height  { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }
        Behavior on opacity { NumberAnimation { duration: 220 } }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 14; anchors.rightMargin: 14
            spacing: 10

            MaterialSymbol {
                icon: "progress_activity"
                size: 18
                color: Theme.m3_tertiary
                RotationAnimator on rotation {
                    running: NetworkManager._dnsProcess.applying
                    from: 0; to: 360; duration: 900
                    loops: Animation.Infinite
                    easing.type: Easing.Linear
                }
            }

            Text {
                Layout.fillWidth: true
                text: Translations.t("dns_applying")
                font.pixelSize: 12; font.weight: Font.Bold
                color: Theme.m3_onTertiaryContainer
            }

            Text {
                text: root.currentDns
                font.pixelSize: 11; font.family: "monospace"; font.weight: Font.Black
                color: Theme.m3_tertiary
                elide: Text.ElideRight
            }
        }
    }
}