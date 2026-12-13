// NetHotspotCard.qml
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.themes 1.0
import qs.components.Settings
import qs.services
import qs.modules

ContentCard {
    id: root
    cardTitle: Translations.t("hotspot_title")
    cardSubtitle: root.hotspotActive
                  ? (root.hotspotSsid + (root.hotspotIp !== "" ? " • " + root.hotspotIp : ""))
                  : Translations.t("hotspot_tap_to_enable")
    cardIcon: "wifi_tethering"
    cardBadge: root.hotspotActive
               ? (root.connectedCount + " " + Translations.t("hotspot_device_unit"))
               : (root.hotspotBand === "a" ? "5 GHz" : "2.4 GHz")
    elevated: root.hotspotActive
    accentColor: root.hotspotActive ? Theme.m3_tertiary : Theme.m3_primary
    collapsible: true
    contentSpacing: 10

    readonly property bool isAr: Qt.locale().name.indexOf("ar") === 0
    function tr(arText, enText) { return isAr ? arText : enText }

    // ===== State =====
    property bool   hotspotActive:   false
    property bool   _loading:        false
    property bool   _isBusy:         false
    property string hotspotSsid:     "MyHotspot"
    property string hotspotPassword: "12345678"
    property string hotspotBand:     "bg"
    property int    connectedCount:  0
    property string hotspotIp:       ""
    property string _qrPath:         "/tmp/qs_hotspot_qr.png"
    property string _errorMessage:   ""
    property bool   _showError:      false

    property bool   _showDisconnectWarning: true
    property bool   _warningAcknowledged:   false

    // ===== وضع التحرير الآمن (Credentials Edit Mode) =====
    property bool   _editingCreds: false
    property string _draftSsid:    "MyHotspot"
    property string _draftPass:    "12345678"

    function startEditingCreds() {
        _draftSsid = hotspotSsid
        _draftPass = hotspotPassword
        _ssidInput.text = hotspotSsid
        _passInput.text = hotspotPassword
        _editingCreds = true
        _ssidInput.forceActiveFocus()
        _ssidInput.selectAll()
    }

    function cancelEditingCreds() {
        _draftSsid = hotspotSsid
        _draftPass = hotspotPassword
        _ssidInput.text = hotspotSsid
        _passInput.text = hotspotPassword
        _editingCreds = false
        _ssidInput.focus = false
        _passInput.focus = false
    }

    function saveEditingCreds() {
        if (!_draftValid) return
        hotspotSsid = _draftSsid.trim()
        hotspotPassword = _draftPass
        _ssidInput.text = hotspotSsid
        _passInput.text = hotspotPassword
        _editingCreds = false
        _ssidInput.focus = false
        _passInput.focus = false
        if (_qrCard.expanded) _qrProc.running = true
    }

    // ===== Validation =====
    readonly property bool _ssidValid:  hotspotSsid.trim().length >= 1 && hotspotSsid.trim().length <= 32
    readonly property bool _passValid:  hotspotPassword.length >= 8
    readonly property bool _canToggle: !_loading && !_editingCreds && _ssidValid && _passValid

    readonly property bool _draftSsidValid: _draftSsid.trim().length >= 1 && _draftSsid.trim().length <= 32
    readonly property bool _draftPassValid: _draftPass.length >= 8
    readonly property bool _draftValid:     _draftSsidValid && _draftPassValid

    // ===== Error Auto-dismiss =====
    Timer {
        id: _errorDismissTimer
        interval: 5000
        repeat: false
        onTriggered: root._showError = false
    }

    function showError(msg) {
        root._errorMessage = msg
        root._showError = true
        _errorDismissTimer.restart()
    }

    // ===== Processes =====
    Process {
        id: _startProc
        command: [
            "bash", "-c",
            `nmcli dev wifi hotspot ifname ${NetworkManager.adapter ? NetworkManager.adapter.name : "wlan0"} ` +
            `ssid "${root.hotspotSsid}" password "${root.hotspotPassword}" band ${root.hotspotBand} 2>&1`
        ]
        running: false

        stdout: SplitParser {
            onRead: function(line) {
                if (line.toLowerCase().includes("error") || line.toLowerCase().includes("failed"))
                    root.showError(line.trim())
            }
        }

        stderr: SplitParser {
            onRead: function(line) {
                if (line.trim() !== "") root.showError(line.trim())
            }
        }

        onExited: (code) => {
            root._isBusy = false
            root._loading = false
            if (code === 0) {
                root.hotspotActive = true
                root._showError = false
                _ipProc.running = true
            } else {
                root.hotspotActive = false
                if (!root._showError)
                    root.showError(Translations.t("hotspot_start_failed") + " (" + Translations.t("hotspot_code") + ": " + code + ")")
            }
        }
    }

    Process {
        id: _stopProc
        command: ["bash", "-c", `
            nmcli con down Hotspot 2>/dev/null;
            nmcli con down Hotspot-1 2>/dev/null;
            sleep 0.3;
            nmcli -t -f NAME,UUID,TYPE con show |
            grep ':wifi:' |
            grep -iE '^[Hh]otspot' |
            cut -d: -f2 |
            xargs -r -I{} nmcli con delete uuid {} 2>/dev/null
        `]
        running: false

        stderr: SplitParser {
            onRead: function(line) {
                if (line.trim() !== "") root.showError(line.trim())
            }
        }

        onExited: (code) => {
            root._isBusy = false
            root._loading = false
            root.hotspotActive = false
            root.connectedCount = 0
            root.hotspotIp = ""
            _qrCard.expanded = false
        }
    }

    Process {
        id: _statusProc
        command: ["bash", "-c",
            "nmcli -t -f NAME,TYPE,STATE con show --active | grep -i hotspot | head -1"
        ]
        running: true
        stdout: SplitParser {
            onRead: function(line) {
                if (root._isBusy) return
                root.hotspotActive = line.trim() !== ""
                if (root.hotspotActive && root.hotspotIp === "")
                    _ipProc.running = true
            }
        }
    }

    Process {
        id: _clientsProc
        command: ["bash", "-c",
            "iw dev " + (NetworkManager.adapter ? NetworkManager.adapter.name : "wlan0") +
            " station dump 2>/dev/null | grep -c Station"
        ]
        running: false
        stdout: SplitParser {
            onRead: function(line) {
                var n = parseInt(line.trim())
                root.connectedCount = isNaN(n) ? 0 : n
            }
        }
    }

    Process {
        id: _ipProc
        command: ["bash", "-c",
            "ip -4 addr show " + (NetworkManager.adapter ? NetworkManager.adapter.name : "wlan0") +
            " 2>/dev/null | grep -oP '(?<=inet )\\d+\\.\\d+\\.\\d+\\.\\d+' | head -1"
        ]
        running: false
        stdout: SplitParser {
            onRead: function(line) { root.hotspotIp = line.trim() }
        }
    }

    Process {
        id: _clipProc
        command: ["bash", "-c",
            `echo -n "${root.hotspotPassword}" | wl-copy 2>/dev/null || echo -n "${root.hotspotPassword}" | xclip -selection clipboard 2>/dev/null`
        ]
        running: false
    }

    Process {
        id: _qrProc
        command: ["bash", "-c",
            `qrencode -s 8 -m 2 -o "${root._qrPath}" ` +
            `"WIFI:S:${root.hotspotSsid};T:WPA;P:${root.hotspotPassword};;"`
        ]
        running: false
        onExited: (code) => {
            if (code === 0) {
                _qrImage.source = ""
                _qrImage.source = "file://" + root._qrPath + "?" + Date.now()
            } else {
                root.showError(Translations.t("hotspot_qr_error"))
            }
        }
    }

    Timer {
        id: _statusTimer
        interval: 8000; repeat: true; running: true
        onTriggered: { if (!root._isBusy) _statusProc.running = true }
    }

    Timer {
        interval: 5000; repeat: true; running: root.hotspotActive
        onTriggered: _clientsProc.running = true
    }

    // ===== تحذير: سيتم قطع اتصال الواي فاي الحالي =====
    Rectangle {
        visible: !root.hotspotActive && root._showDisconnectWarning && !root._warningAcknowledged
        Layout.fillWidth: true
        Layout.leftMargin: 4; Layout.rightMargin: 4
        implicitHeight: visible ? _warnCol.implicitHeight + 22 : 0
        radius: 18
        color: Qt.alpha(Theme.m3_tertiaryContainer, 0.55)
        border.color: Qt.alpha(Theme.m3_tertiary, 0.35); border.width: 1

        ColumnLayout {
            id: _warnCol
            anchors { fill: parent; margins: 12 }
            spacing: 6

            RowLayout {
                Layout.fillWidth: true
                spacing: 10

                MaterialSymbol {
                    icon: "warning"
                    size: 18
                    filled: true
                    color: Theme.m3_onTertiaryContainer
                }

                Text {
                    Layout.fillWidth: true
                    text: Translations.t("hotspot_disconnect_warning_title")
                    font.pixelSize: 12; font.weight: Font.Black
                    color: Theme.m3_onTertiaryContainer
                    wrapMode: Text.WordWrap
                }

                Rectangle {
                    width: 26; height: 26; radius: 13
                    color: _dismissWarnBtn.containsMouse
                        ? Qt.alpha(Theme.m3_onTertiaryContainer, 0.14)
                        : "transparent"
                    MaterialSymbol {
                        anchors.centerIn: parent
                        icon: "close"
                        size: 14
                        color: Theme.m3_onTertiaryContainer
                    }
                    MouseArea {
                        id: _dismissWarnBtn; anchors.fill: parent
                        hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: root._warningAcknowledged = true
                    }
                }
            }

            Text {
                Layout.fillWidth: true
                text: Translations.t("hotspot_disconnect_warning_body")
                font.pixelSize: 11
                color: Qt.alpha(Theme.m3_onTertiaryContainer, 0.88)
                wrapMode: Text.WordWrap
                lineHeight: 1.3
            }
        }
    }

    // ===== رسالة الخطأ =====
    Rectangle {
        visible: root._showError
        Layout.fillWidth: true
        Layout.leftMargin: 4; Layout.rightMargin: 4
        implicitHeight: visible ? _errorRow.implicitHeight + 18 : 0
        radius: 16
        color: Qt.alpha(Theme.m3_errorContainer, 0.85)
        border.color: Qt.alpha(Theme.m3_error, 0.4); border.width: 1

        RowLayout {
            id: _errorRow
            anchors { fill: parent; margins: 12 }
            spacing: 10

            MaterialSymbol { icon: "error"; size: 18; filled: true; color: Theme.m3_onErrorContainer }

            Text {
                Layout.fillWidth: true
                text: root._errorMessage
                font.pixelSize: 12; font.weight: Font.Bold
                color: Theme.m3_onErrorContainer
                wrapMode: Text.WordWrap
            }

            Rectangle {
                width: 26; height: 26; radius: 13
                color: _closeErrBtn.containsMouse
                    ? Qt.alpha(Theme.m3_onErrorContainer, 0.15)
                    : "transparent"
                MaterialSymbol {
                    anchors.centerIn: parent
                    icon: "close"
                    size: 14
                    color: Theme.m3_onErrorContainer
                }
                MouseArea {
                    id: _closeErrBtn; anchors.fill: parent
                    hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: root._showError = false
                }
            }
        }
    }

    // ===== مفتاح التشغيل الرئيسي =====
    SwitchOption {
        icon: root._loading
            ? "󰔟"
            : (root.hotspotActive ? "󱛁" : "󰑐")
        title: root.hotspotActive
            ? root.hotspotSsid
            : Translations.t("hotspot_title")
        description: root._loading
            ? (root.hotspotActive
                ? Translations.t("hotspot_stopping")
                : Translations.t("hotspot_starting"))
            : (root.hotspotActive
                ? root.connectedCount + " " + Translations.t("hotspot_devices_connected")
                    + (root.hotspotIp !== "" ? "  ·  " + root.hotspotIp : "")
                : Translations.t("hotspot_tap_to_enable"))
        checked: root.hotspotActive
        enabled: root._canToggle

        onToggled: (value) => {
            root._loading = true
            root._isBusy = true
            root._showError = false
            if (value) {
                _startProc.running = true
            } else {
                _stopProc.running = true
            }
        }
    }

    // ===== حاوية بيانات نقطة الاتصال (اسم الشبكة + كلمة المرور + تحرير/حفظ/إلغاء) =====
    Rectangle {
        Layout.fillWidth: true
        Layout.leftMargin: 4; Layout.rightMargin: 4
        implicitHeight: credsContainerCol.implicitHeight + 24
        radius: 22
        color: root._editingCreds
               ? Qt.alpha(Theme.m3_primaryContainer, 0.22)
               : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.45)
        border.color: root._editingCreds
                      ? Qt.alpha(Theme.m3_primary, 0.45)
                      : Qt.alpha(Theme.m3_outlineVariant, 0.28)
        border.width: root._editingCreds ? 1.5 : 1

        Behavior on color        { ColorAnimation { duration: 180 } }
        Behavior on border.color { ColorAnimation { duration: 180 } }

        ColumnLayout {
            id: credsContainerCol
            anchors.top: parent.top; anchors.left: parent.left; anchors.right: parent.right
            anchors.margins: 12
            spacing: 10

            // رأس حاوية البيانات مع أزرار (تحرير / حفظ / إلغاء)
            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Rectangle {
                    width: 30; height: 30; radius: 10
                    color: Qt.alpha(Theme.m3_primary, 0.15)
                    MaterialSymbol {
                        anchors.centerIn: parent
                        icon: root._editingCreds ? "edit_note" : "shield_lock"
                        size: 17
                        filled: true
                        color: Theme.m3_primary
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 1
                    Text {
                        text: root.tr("بيانات نقطة الاتصال", "Hotspot Credentials")
                        font.pixelSize: 13; font.weight: Font.Black
                        color: Theme.m3_onSurface
                    }
                    Text {
                        text: root._editingCreds
                              ? root.tr("عدّل الاسم أو كلمة المرور ثم اضغط حفظ", "Modify SSID or password, then save")
                              : (root.hotspotActive
                                 ? root.tr("أوقف نقطة الاتصال لتعديل البيانات", "Turn off hotspot to edit credentials")
                                 : root.tr("اضغط تحرير لتعديل الاسم أو كلمة السر", "Click Edit to modify SSID or password"))
                        font.pixelSize: 10
                        color: Theme.m3_onSurfaceVariant
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }
                }

                // 1) زر "تحرير" (يظهر في وضع القراءة فقط)
                Rectangle {
                    visible: !root._editingCreds
                    enabled: !root.hotspotActive && !root._loading
                    opacity: enabled ? 1.0 : 0.42
                    height: 36
                    implicitWidth: editCredsRow.implicitWidth + 20
                    radius: editCredsMouse.containsPress ? 10 : 18
                    scale: editCredsMouse.containsPress ? 0.94 : 1.0
                    color: editCredsMouse.containsMouse
                           ? Theme.m3_secondaryContainer
                           : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.85)
                    border.color: Qt.alpha(Theme.m3_outlineVariant, 0.45)
                    border.width: 1

                    Behavior on color  { ColorAnimation  { duration: 150 } }
                    Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                    Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                    RowLayout {
                        id: editCredsRow
                        anchors.centerIn: parent
                        spacing: 5
                        MaterialSymbol {
                            icon: "edit"
                            size: 15
                            filled: true
                            color: editCredsMouse.containsMouse ? Theme.m3_onSecondaryContainer : Theme.m3_primary
                        }
                        Text {
                            text: root.tr("تحرير", "Edit")
                            font.pixelSize: 12; font.weight: Font.Black
                            color: editCredsMouse.containsMouse ? Theme.m3_onSecondaryContainer : Theme.m3_onSurface
                        }
                    }

                    MouseArea {
                        id: editCredsMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.startEditingCreds()
                    }
                }

                // 2) زر "حفظ" (يظهر في وضع التحرير)
                Rectangle {
                    visible: root._editingCreds
                    enabled: root._draftValid
                    opacity: enabled ? 1.0 : 0.42
                    height: 36
                    implicitWidth: saveCredsRow.implicitWidth + 20
                    radius: saveCredsMouse.containsPress ? 10 : 18
                    scale: saveCredsMouse.containsPress ? 0.94 : 1.0
                    color: saveCredsMouse.containsMouse ? Theme.m3_primary : Theme.m3_primaryContainer
                    border.color: Qt.alpha(Theme.m3_primary, 0.45)
                    border.width: 1

                    Behavior on color  { ColorAnimation  { duration: 150 } }
                    Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                    Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                    RowLayout {
                        id: saveCredsRow
                        anchors.centerIn: parent
                        spacing: 5
                        MaterialSymbol {
                            icon: "check"
                            size: 16
                            iconWeight: 700
                            color: saveCredsMouse.containsMouse ? Theme.m3_onPrimary : Theme.m3_onPrimaryContainer
                        }
                        Text {
                            text: root.tr("حفظ", "Save")
                            font.pixelSize: 12; font.weight: Font.Black
                            color: saveCredsMouse.containsMouse ? Theme.m3_onPrimary : Theme.m3_onPrimaryContainer
                        }
                    }

                    MouseArea {
                        id: saveCredsMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.saveEditingCreds()
                    }
                }

                // 3) زر "إلغاء" (يظهر في وضع التحرير)
                Rectangle {
                    visible: root._editingCreds
                    width: 36; height: 36
                    radius: cancelCredsMouse.containsPress ? 10 : 18
                    scale: cancelCredsMouse.containsPress ? 0.92 : 1.0
                    color: cancelCredsMouse.containsMouse
                           ? Qt.alpha(Theme.m3_error, 0.18)
                           : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.85)
                    border.color: Qt.alpha(Theme.m3_error, cancelCredsMouse.containsMouse ? 0.45 : 0.25)
                    border.width: 1

                    Behavior on color  { ColorAnimation  { duration: 150 } }
                    Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                    Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                    MaterialSymbol {
                        anchors.centerIn: parent
                        icon: "close"
                        size: 16
                        iconWeight: 600
                        color: Theme.m3_error
                    }

                    MouseArea {
                        id: cancelCredsMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.cancelEditingCreds()
                    }
                }
            }

            // ===== تحذير التحقق من المدخلات أثناء التحرير =====
            Rectangle {
                visible: root._editingCreds && !root._draftValid
                Layout.fillWidth: true
                height: 36
                radius: 13
                color: Qt.alpha(Theme.m3_errorContainer, 0.65)
                border.color: Qt.alpha(Theme.m3_error, 0.35); border.width: 1

                RowLayout {
                    anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
                    spacing: 8
                    MaterialSymbol { icon: "info"; size: 15; filled: true; color: Theme.m3_error }
                    Text {
                        text: !root._draftSsidValid
                            ? Translations.t("hotspot_ssid_invalid")
                            : Translations.t("hotspot_pass_invalid")
                        font.pixelSize: 11; font.weight: Font.Bold
                        color: Theme.m3_onErrorContainer
                    }
                }
            }

            // ===== حقل اسم الشبكة (SSID) =====
            Rectangle {
                Layout.fillWidth: true
                height: 50; radius: 16
                color: root._editingCreds
                       ? Theme.m3_surfaceContainerHigh
                       : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.45)
                border.color: _ssidInput.activeFocus
                    ? Theme.m3_primary
                    : (root._editingCreds && !root._draftSsidValid ? Theme.m3_error : Qt.alpha(Theme.m3_outlineVariant, 0.32))
                border.width: _ssidInput.activeFocus ? 1.5 : 1
                Behavior on color        { ColorAnimation { duration: 160 } }
                Behavior on border.color { ColorAnimation { duration: 150 } }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 12; anchors.rightMargin: 12
                    spacing: 10

                    MaterialSymbol {
                        icon: "wifi"
                        size: 17
                        filled: root._editingCreds
                        color: root._editingCreds ? Theme.m3_primary : Theme.m3_onSurfaceVariant
                    }

                    Text {
                        Layout.preferredWidth: 74
                        text: Translations.t("hotspot_ssid_label")
                        font.pixelSize: 12; font.weight: Font.Bold
                        color: Theme.m3_onSurfaceVariant
                    }

                    TextInput {
                        id: _ssidInput
                        Layout.fillWidth: true
                        text: root.hotspotSsid
                        font.pixelSize: 13; font.weight: Font.Bold
                        color: root._editingCreds ? Theme.m3_onSurface : Qt.alpha(Theme.m3_onSurface, 0.78)
                        enabled: root._editingCreds
                        readOnly: !root._editingCreds
                        selectByMouse: true
                        maximumLength: 32
                        onTextEdited: root._draftSsid = text
                        Keys.onReturnPressed: _passInput.forceActiveFocus()
                        Keys.onEnterPressed:  _passInput.forceActiveFocus()
                        Keys.onEscapePressed: root.cancelEditingCreds()
                    }

                    Rectangle {
                        visible: root._editingCreds
                        height: 22; implicitWidth: ssidLenTxt.implicitWidth + 10; radius: 11
                        color: Qt.alpha(Theme.m3_onSurface, 0.06)
                        Text {
                            id: ssidLenTxt
                            anchors.centerIn: parent
                            text: _ssidInput.text.length + "/32"
                            font.pixelSize: 10; font.weight: Font.Bold
                            color: _ssidInput.text.length > 28
                                ? Theme.m3_error
                                : Theme.m3_onSurfaceVariant
                        }
                    }
                }
            }

            // ===== حقل كلمة المرور =====
            Rectangle {
                Layout.fillWidth: true
                height: 50; radius: 16
                color: root._editingCreds
                       ? Theme.m3_surfaceContainerHigh
                       : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.45)
                border.color: _passInput.activeFocus
                    ? Theme.m3_primary
                    : (root._editingCreds && !root._draftPassValid ? Theme.m3_error : Qt.alpha(Theme.m3_outlineVariant, 0.32))
                border.width: _passInput.activeFocus ? 1.5 : 1
                Behavior on color        { ColorAnimation { duration: 160 } }
                Behavior on border.color { ColorAnimation { duration: 150 } }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 12; anchors.rightMargin: 8
                    spacing: 10

                    MaterialSymbol {
                        icon: "key"
                        size: 17
                        filled: root._editingCreds
                        color: root._editingCreds ? Theme.m3_primary : Theme.m3_onSurfaceVariant
                    }

                    Text {
                        Layout.preferredWidth: 74
                        text: Translations.t("hotspot_pass_label")
                        font.pixelSize: 12; font.weight: Font.Bold
                        color: Theme.m3_onSurfaceVariant
                    }

                    TextInput {
                        id: _passInput
                        Layout.fillWidth: true
                        text: root.hotspotPassword
                        font.pixelSize: 13; font.weight: Font.Bold
                        color: root._editingCreds ? Theme.m3_onSurface : Qt.alpha(Theme.m3_onSurface, 0.78)
                        enabled: root._editingCreds
                        readOnly: !root._editingCreds
                        echoMode: _showPass.checked ? TextInput.Normal : TextInput.Password
                        selectByMouse: true
                        onTextEdited: root._draftPass = text
                        Keys.onReturnPressed: root.saveEditingCreds()
                        Keys.onEnterPressed:  root.saveEditingCreds()
                        Keys.onEscapePressed: root.cancelEditingCreds()
                    }

                    // مقياس قوة كلمة المرور (يظهر أثناء التحرير)
                    RowLayout {
                        spacing: 3
                        visible: root._editingCreds

                        property int strength: {
                            var p = root._draftPass
                            if (p.length < 8) return 0
                            var s = 0
                            if (p.length >= 12) s++
                            if (/[A-Z]/.test(p)) s++
                            if (/[0-9]/.test(p)) s++
                            if (/[^A-Za-z0-9]/.test(p)) s++
                            return Math.min(s + 1, 4)
                        }

                        Repeater {
                            model: 4
                            delegate: Rectangle {
                                width: 12; height: 4; radius: 2
                                color: index < parent.parent.strength
                                    ? (parent.parent.strength <= 1 ? Theme.m3_error :
                                       parent.parent.strength <= 2 ? Theme.m3_tertiary :
                                       parent.parent.strength <= 3 ? Theme.m3_secondary : Theme.m3_primary)
                                    : Qt.alpha(Theme.m3_outline, 0.25)
                                Behavior on color { ColorAnimation { duration: 200 } }
                            }
                        }
                    }

                    // زر إظهار/إخفاء كلمة المرور (متاح دائماً للقراءة والتحرير)
                    Rectangle {
                        width: 32; height: 32; radius: 11
                        color: _showPassBtn.containsMouse
                            ? Qt.alpha(Theme.m3_onSurface, 0.1)
                            : "transparent"

                        MaterialSymbol {
                            id: _showPass
                            property bool checked: false
                            anchors.centerIn: parent
                            icon: checked ? "visibility_off" : "visibility"
                            size: 17
                            color: Theme.m3_onSurfaceVariant
                        }
                        MouseArea {
                            id: _showPassBtn; anchors.fill: parent
                            hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: _showPass.checked = !_showPass.checked
                        }
                    }
                }
            }
        }
    }

    // ===== النطاق الترددي =====
    Rectangle {
        Layout.fillWidth: true
        Layout.leftMargin: 4; Layout.rightMargin: 4
        height: 54; radius: 18
        color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.5)
        border.color: Qt.alpha(Theme.m3_outlineVariant, 0.32); border.width: 1

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 14; anchors.rightMargin: 10
            spacing: 10

            Rectangle {
                width: 32; height: 32; radius: 10
                color: Qt.alpha(Theme.m3_tertiary, 0.14)
                MaterialSymbol { anchors.centerIn: parent; icon: "sensors"; size: 17; filled: true; color: Theme.m3_tertiary }
            }

            Text {
                Layout.fillWidth: true
                text: Translations.t("hotspot_band_label")
                font.pixelSize: 12; font.weight: Font.Bold
                color: Theme.m3_onSurfaceVariant
            }

            Repeater {
                model: [
                    { label: "2.4 GHz", value: "bg" },
                    { label: "5 GHz",   value: "a"  }
                ]
                delegate: Rectangle {
                    required property var modelData
                    readonly property bool sel: root.hotspotBand === modelData.value

                    height: 34
                    implicitWidth: _bandLbl.implicitWidth + 24
                    radius: _bandBtn.containsPress ? 10 : 17
                    scale: _bandBtn.containsPress ? 0.94 : 1.0
                    color: sel
                        ? Theme.m3_tertiaryContainer
                        : (_bandBtn.containsMouse ? Qt.alpha(Theme.m3_onSurface, 0.08) : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.7))
                    border.color: sel ? Theme.m3_tertiary : Qt.alpha(Theme.m3_outlineVariant, 0.3)
                    border.width: sel ? 1.5 : 1

                    Behavior on color  { ColorAnimation  { duration: 150 } }
                    Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                    Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                    Text {
                        id: _bandLbl
                        anchors.centerIn: parent
                        text: modelData.label
                        font.pixelSize: 12; font.weight: sel ? Font.Black : Font.DemiBold
                        color: sel ? Theme.m3_onTertiaryContainer : Theme.m3_onSurfaceVariant
                    }
                    MouseArea {
                        id: _bandBtn; anchors.fill: parent
                        hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: root.hotspotBand = modelData.value
                    }
                }
            }
        }
    }

    // ===== تفاصيل إضافية (عند التشغيل) =====
    Rectangle {
        Layout.fillWidth: true
        Layout.leftMargin: 4; Layout.rightMargin: 4
        Layout.preferredHeight: root.hotspotActive ? _detailsCol.implicitHeight + 24 : 0
        visible: Layout.preferredHeight > 0
        clip: true
        radius: 20
        color: Qt.alpha(Theme.m3_tertiaryContainer, 0.25)
        border.color: Qt.alpha(Theme.m3_tertiary, 0.28); border.width: 1

        Behavior on Layout.preferredHeight {
            NumberAnimation { duration: 250; easing.type: Easing.OutCubic }
        }

        ColumnLayout {
            id: _detailsCol
            anchors { fill: parent; margins: 12 }
            spacing: 8

            InfoRow { icon: "wifi";    label: "SSID";                                 value: root.hotspotSsid; accentColor: Theme.m3_tertiary }
            InfoRow { icon: "sensors"; label: Translations.t("hotspot_band_label");    value: root.hotspotBand === "a" ? "5 GHz" : "2.4 GHz"; accentColor: Theme.m3_tertiary }
            InfoRow { icon: "devices"; label: Translations.t("hotspot_devices_label"); value: root.connectedCount + " " + Translations.t("hotspot_device_unit"); accentColor: Theme.m3_secondary }
            InfoRow {
                visible: root.hotspotIp !== ""
                icon: "public"
                label: Translations.t("ip_address")
                value: root.hotspotIp
                copyable: true
                monospaceValue: true
                accentColor: Theme.m3_primary
            }

            // ── باركود الاتصال ──
            ExpandableCard {
                id: _qrCard
                Layout.fillWidth: true
                headerIcon: "qr_code_2"
                headerTitle: Translations.t("hotspot_qr_title")
                headerSubtitle: Translations.t("hotspot_qr_subtitle") + " " + root.hotspotSsid
                accentColor: Theme.m3_tertiary

                onToggled: (expanded) => {
                    if (expanded) _qrProc.running = true
                }

                ColumnLayout {
                    spacing: 10
                    Layout.alignment: Qt.AlignHCenter

                    Rectangle {
                        Layout.alignment: Qt.AlignHCenter
                        width: _qrImage.width + 18
                        height: _qrImage.height + 18
                        radius: 16
                        color: "white"

                        Image {
                            id: _qrImage
                            anchors.centerIn: parent
                            width: 180; height: 180
                            fillMode: Image.PreserveAspectFit
                            smooth: false
                            cache: false
                            asynchronous: false

                            Rectangle {
                                anchors.fill: parent
                                color: "white"
                                visible: _qrImage.status === Image.Loading || _qrImage.source === ""
                                MaterialSymbol {
                                    anchors.centerIn: parent
                                    icon: "progress_activity"
                                    size: 28
                                    color: Qt.alpha("#000000", 0.35)
                                    RotationAnimator on rotation {
                                        running: parent.visible
                                        from: 0; to: 360; duration: 1000
                                        loops: Animation.Infinite
                                    }
                                }
                            }
                        }
                    }

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: Translations.t("hotspot_qr_hint") + " " + root.hotspotSsid
                        font.pixelSize: 11
                        font.weight: Font.Medium
                        color: Theme.m3_onSurfaceVariant
                    }
                }
            }

            // ── زر نسخ كلمة المرور ──
            Rectangle {
                Layout.fillWidth: true
                height: 42
                radius: _copyBtn.containsPress ? 12 : 21
                scale: _copyBtn.containsPress ? 0.96 : 1.0
                color: _copyBtn.copied
                    ? Theme.m3_tertiary
                    : (_copyBtn.containsMouse ? Theme.m3_tertiaryContainer : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.75))
                border.color: Qt.alpha(Theme.m3_tertiary, 0.35); border.width: 1

                Behavior on color  { ColorAnimation  { duration: 150 } }
                Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                RowLayout {
                    anchors.centerIn: parent
                    spacing: 7
                    MaterialSymbol {
                        icon: _copyBtn.copied ? "check" : "content_copy"
                        size: 16
                        color: _copyBtn.copied ? Theme.m3_onTertiary : Theme.m3_tertiary
                    }
                    Text {
                        text: _copyBtn.copied
                            ? Translations.t("hotspot_copied")
                            : Translations.t("hotspot_copy_pass")
                        font.pixelSize: 12; font.weight: Font.Black
                        color: _copyBtn.copied ? Theme.m3_onTertiary : Theme.m3_onSurface
                    }
                }

                MouseArea {
                    id: _copyBtn
                    property bool copied: false
                    anchors.fill: parent
                    hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        _clipProc.running = true
                        copied = true
                        _copyResetTimer.restart()
                    }
                }
                Timer {
                    id: _copyResetTimer
                    interval: 2000
                    onTriggered: _copyBtn.copied = false
                }
            }
        }
    }
}