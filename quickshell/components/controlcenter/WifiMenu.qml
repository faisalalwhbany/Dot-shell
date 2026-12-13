// WifiMenu.qml
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Networking
import qs.themes 1.0
import qs.services
import qs.modules

Rectangle {
    id: menuRoot
    radius: 28
    color: Theme.m3_surfaceContainerLow
    border.color: Qt.alpha(Theme.m3_outlineVariant, 0.45)
    border.width: 1
    clip: true

    property string searchQuery: ""

    ColumnLayout {
        id: mainLayout
        anchors.fill: parent
        anchors.margins: 16
        spacing: 14

        // ==================== الهيدر ====================
        RowLayout {
            Layout.fillWidth: true
            LayoutMirroring.enabled: false
            spacing: 10
            z: 20

            Rectangle {
                width: 38
                height: 38
                radius: 13
                color: Theme.m3_secondaryContainer

                MaterialSymbol {
                    anchors.centerIn: parent
                    icon: "wifi"
                    size: 21
                    iconWeight: 500
                    color: Theme.m3_onSecondaryContainer
                }
            }

            ColumnLayout {
                spacing: 1

                Text {
                    text: "Wi-Fi Networks"
                    font.pixelSize: 15
                    font.weight: Font.Black
                    color: Theme.m3_onSurface
                }

                Text {
                    readonly property bool isScanning: NetworkManager.adapter ? NetworkManager.adapter.scannerEnabled : false
                    text: isScanning ? "Scanning for networks..." : "Available wireless connections"
                    font.pixelSize: 11
                    font.weight: Font.Medium
                    color: isScanning ? Theme.m3_primary : Theme.m3_onSurfaceVariant
                }
            }

            Item {
                Layout.fillWidth: true
            }

            // زر المسح التفاعلي في أقصى اليمين
            Rectangle {
                readonly property bool isScanning: NetworkManager.adapter ? NetworkManager.adapter.scannerEnabled : false

                width: 38
                height: 38
                radius: scanMouse.pressed ? 12 : (isScanning ? 12 : 19)
                color: isScanning
                       ? Theme.m3_primaryContainer
                       : (scanMouse.containsMouse ? Theme.m3_surfaceContainerHighest : Theme.m3_surfaceContainerHigh)

                Behavior on radius { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                Behavior on color { ColorAnimation { duration: 180 } }

                MaterialSymbol {
                    anchors.centerIn: parent
                    icon: "refresh"
                    size: 20
                    iconWeight: 500
                    color: parent.isScanning ? Theme.m3_primary : Theme.m3_onSurfaceVariant

                    RotationAnimation on rotation {
                        running: NetworkManager.adapter ? NetworkManager.adapter.scannerEnabled : false
                        from: 0; to: 360; duration: 1100; loops: Animation.Infinite
                        onStopped: parent.rotation = 0
                    }
                }

                MouseArea {
                    id: scanMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (NetworkManager.adapter)
                            NetworkManager.adapter.scannerEnabled = !NetworkManager.adapter.scannerEnabled;
                    }
                }

                Rectangle {
                    visible: scanMouse.containsMouse
                    opacity: visible ? 1 : 0
                    anchors.right: parent.right
                    anchors.top: parent.bottom
                    anchors.topMargin: 6
                    width: scanTipText.implicitWidth + 18
                    height: scanTipText.implicitHeight + 10
                    radius: 10
                    color: Theme.m3_inverseSurface
                    z: 100

                    Behavior on opacity { NumberAnimation { duration: 140 } }

                    Text {
                        id: scanTipText
                        anchors.centerIn: parent
                        text: parent.parent.isScanning ? qsTr("إيقاف المسح") : qsTr("تحديث الشبكات")
                        font.pixelSize: 11
                        font.weight: Font.DemiBold
                        color: Theme.m3_inverseOnSurface
                    }
                }
            }
        }

        // ==================== شريط البحث ====================
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 42
            radius: 21
            color: searchInput.activeFocus ? Theme.m3_surfaceContainerLowest : Theme.m3_surfaceContainerHigh
            border.color: searchInput.activeFocus ? Theme.m3_primary : "transparent"
            border.width: 1.5
            z: 10

            Behavior on color { ColorAnimation { duration: 160 } }
            Behavior on border.color { ColorAnimation { duration: 160 } }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 14
                anchors.rightMargin: 12
                spacing: 8

                MaterialSymbol {
                    icon: "search"
                    size: 19
                    iconWeight: 500
                    color: searchInput.activeFocus ? Theme.m3_primary : Theme.m3_onSurfaceVariant
                }

                TextInput {
                    id: searchInput
                    Layout.fillWidth: true
                    color: Theme.m3_onSurface
                    font.pixelSize: 12
                    font.weight: Font.Medium
                    verticalAlignment: TextInput.AlignVCenter
                    selectByMouse: true
                    onTextChanged: menuRoot.searchQuery = text.toLowerCase()

                    Text {
                        text: qsTr("البحث عن شبكة...")
                        color: Theme.m3_onSurfaceVariant
                        visible: !parent.text && !parent.activeFocus
                        font: parent.font
                    }
                }

                Rectangle {
                    visible: searchInput.text.length > 0
                    width: 22
                    height: 22
                    radius: 11
                    color: clearMouse.containsMouse ? Theme.m3_surfaceContainerHighest : "transparent"

                    MaterialSymbol {
                        anchors.centerIn: parent
                        icon: "close"
                        size: 15
                        iconWeight: 500
                        color: Theme.m3_onSurfaceVariant
                    }

                    MouseArea {
                        id: clearMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: searchInput.text = ""
                    }
                }
            }
        }

        // ==================== قائمة الشبكات ====================
        ListView {
            id: wifiList
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 8
            clip: true
            model: NetworkManager.adapter
                   ? NetworkManager.adapter.networks.values.filter(n => n.name.toLowerCase().includes(menuRoot.searchQuery))
                   : []

            delegate: Rectangle {
                id: delegateRoot
                required property var modelData
                readonly property bool isSecured: modelData.security !== undefined && modelData.security !== null && modelData.security !== ""

                width: wifiList.width
                height: 64
                radius: modelData.connected ? 20 : 16
                color: modelData.connected
                       ? (rowHover.containsMouse ? Qt.alpha(Theme.m3_secondaryContainer, 0.85) : Qt.alpha(Theme.m3_secondaryContainer, 0.65))
                       : (rowHover.containsMouse ? Theme.m3_surfaceContainerHigh : Theme.m3_surfaceContainer)
                border.color: modelData.connected ? Qt.alpha(Theme.m3_primary, 0.4) : "transparent"
                border.width: 1
                z: (btnMouse.containsMouse || lockHover.containsMouse) ? 50 : 1

                Behavior on radius { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                Behavior on color { ColorAnimation { duration: 160 } }
                Behavior on border.color { ColorAnimation { duration: 160 } }

                MouseArea {
                    id: rowHover
                    anchors.fill: parent
                    hoverEnabled: true
                    z: -1
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 12
                    spacing: 12

                    // حاوية أيقونة الواي فاي الديناميكية حسب قوة الإشارة
                    Rectangle {
                        Layout.alignment: Qt.AlignVCenter
                        width: 40
                        height: 40
                        radius: modelData.connected ? 20 : 13
                        color: modelData.connected ? Theme.m3_primary : Theme.m3_surfaceContainerHighest

                        Behavior on radius { NumberAnimation { duration: 220; easing.type: Easing.OutBack } }
                        Behavior on color { ColorAnimation { duration: 200 } }

                        MaterialSymbol {
                            anchors.centerIn: parent
                            icon: {
                                const s = modelData.signalStrength;
                                if (s > 0.75) return "wifi";
                                if (s > 0.50) return "wifi_2_bar";
                                if (s > 0.25) return "wifi_1_bar";
                                if (s > 0)    return "signal_wifi_0_bar";
                                return "wifi_off";
                            }
                            size: 20
                            filled: modelData.connected
                            iconWeight: 500
                            color: modelData.connected ? Theme.m3_onPrimary : Theme.m3_onSurfaceVariant
                        }
                    }

                    // اسم الشبكة وتفاصيل الإشارة
                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter
                        spacing: 2

                        Text {
                            Layout.fillWidth: true
                            text: modelData.name === "" ? qsTr("شبكة مخفية") : modelData.name
                            font.pixelSize: 13
                            color: modelData.connected ? Theme.m3_onSecondaryContainer : Theme.m3_onSurface
                            font.weight: modelData.connected ? Font.Bold : Font.DemiBold
                            elide: Text.ElideRight
                        }

                        Text {
                            Layout.fillWidth: true
                            text: modelData.connected
                                  ? qsTr("متصل")
                                  : (modelData.signalStrength > 0
                                     ? (Math.round(modelData.signalStrength * 100) + "% Signal")
                                     : qsTr("خارج النطاق"))
                            font.pixelSize: 11
                            font.weight: modelData.connected ? Font.DemiBold : Font.Normal
                            color: modelData.connected ? Theme.m3_primary : Theme.m3_onSurfaceVariant
                            elide: Text.ElideRight
                        }
                    }

                    // ==================== أيقونة القفل + زر الاتصال بنفس المستوى والمحاذاة ====================
                    RowLayout {
                        Layout.alignment: Qt.AlignVCenter
                        spacing: 8

                        // شارة القفل
                        Rectangle {
                            visible: delegateRoot.isSecured
                            Layout.alignment: Qt.AlignVCenter
                            width: 30
                            height: 30
                            radius: 15
                            color: Qt.alpha(Theme.m3_surfaceContainerLowest, 0.8)

                            MaterialSymbol {
                                anchors.centerIn: parent
                                icon: "lock"
                                size: 15
                                filled: modelData.connected
                                iconWeight: 500
                                color: modelData.connected ? Theme.m3_primary : Theme.m3_onSurfaceVariant
                            }

                            MouseArea {
                                id: lockHover
                                anchors.fill: parent
                                hoverEnabled: true
                            }

                            Rectangle {
                                visible: lockHover.containsMouse
                                opacity: visible ? 1 : 0
                                anchors.right: parent.left
                                anchors.rightMargin: 8
                                anchors.verticalCenter: parent.verticalCenter
                                width: lockTipText.implicitWidth + 16
                                height: lockTipText.implicitHeight + 10
                                radius: 10
                                color: Theme.m3_inverseSurface
                                z: 100

                                Behavior on opacity { NumberAnimation { duration: 140 } }

                                Text {
                                    id: lockTipText
                                    anchors.centerIn: parent
                                    text: qsTr("شبكة محمية")
                                    font.pixelSize: 11
                                    font.weight: Font.DemiBold
                                    color: Theme.m3_inverseOnSurface
                                }
                            }
                        }

                        // زر أيقوني للاتصال / القطع مع تلميح واضح
                        Rectangle {
                            Layout.alignment: Qt.AlignVCenter
                            width: 36
                            height: 36
                            radius: btnMouse.pressed ? 11 : 18
                            color: modelData.connected
                                   ? (btnMouse.containsMouse ? Theme.m3_error : Theme.m3_errorContainer)
                                   : (btnMouse.containsMouse ? Qt.lighter(Theme.m3_primary, 1.08) : Theme.m3_primary)

                            Behavior on radius { NumberAnimation { duration: 150; easing.type: Easing.OutBack } }
                            Behavior on color { ColorAnimation { duration: 150 } }

                            MaterialSymbol {
                                anchors.centerIn: parent
                                icon: modelData.connected ? "wifi_off" : "wifi"
                                size: 19
                                filled: modelData.connected
                                iconWeight: 500
                                animateChange: true
                                color: modelData.connected
                                       ? (btnMouse.containsMouse ? Theme.m3_onError : Theme.m3_onErrorContainer)
                                       : Theme.m3_onPrimary
                            }

                            MouseArea {
                                id: btnMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (modelData.connected) {
                                        NetworkManager.adapter.disconnect();
                                    } else if (!modelData.security || modelData.security === "") {
                                        NetworkManager.connectToNetwork(modelData.name, "");
                                    } else {
                                        NetworkManager.pendingNetwork = modelData;
                                        NetworkManager.connectToNetwork(
                                            modelData.name,
                                            "",
                                            function() {
                                                if (NetworkManager.pendingNetwork) {
                                                    passwordPopup.targetNetwork = NetworkManager.pendingNetwork;
                                                    passwordPopup.visible = true;
                                                    NetworkManager.pendingNetwork = null;
                                                }
                                            }
                                        );
                                    }
                                }
                            }

                            Rectangle {
                                visible: btnMouse.containsMouse
                                opacity: visible ? 1 : 0
                                anchors.right: parent.left
                                anchors.rightMargin: 8
                                anchors.verticalCenter: parent.verticalCenter
                                width: btnTipText.implicitWidth + 16
                                height: btnTipText.implicitHeight + 10
                                radius: 10
                                color: Theme.m3_inverseSurface
                                z: 100

                                Behavior on opacity { NumberAnimation { duration: 140 } }

                                Text {
                                    id: btnTipText
                                    anchors.centerIn: parent
                                    text: modelData.connected ? qsTr("قطع الاتصال") : qsTr("اتصال")
                                    font.pixelSize: 11
                                    font.weight: Font.DemiBold
                                    color: Theme.m3_inverseOnSurface
                                }
                            }
                        }
                    }
                }
            }
        }

        // ==================== زر مستطيل سفلي لفتح مدير إعدادات الشبكة ====================
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 42
            radius: netSettingsMouse.pressed ? 12 : 16
            color: netSettingsMouse.containsMouse
                   ? Theme.m3_secondaryContainer
                   : Theme.m3_surfaceContainerHigh
            border.color: Qt.alpha(Theme.m3_outlineVariant, 0.5)
            border.width: 1

            Behavior on radius { NumberAnimation { duration: 150; easing.type: Easing.OutBack } }
            Behavior on color { ColorAnimation { duration: 160 } }

            RowLayout {
                anchors.centerIn: parent
                spacing: 8

                MaterialSymbol {
                    icon: "settings"
                    size: 18
                    filled: netSettingsMouse.containsMouse
                    iconWeight: 500
                    color: netSettingsMouse.containsMouse ? Theme.m3_onSecondaryContainer : Theme.m3_primary
                }

                Text {
                    text: qsTr("إعدادات الشبكة")
                    font.pixelSize: 12
                    font.weight: Font.Bold
                    color: netSettingsMouse.containsMouse ? Theme.m3_onSecondaryContainer : Theme.m3_onSurface
                }
            }

            MouseArea {
                id: netSettingsMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: Quickshell.execDetached(["nm-connection-editor"])
            }
        }
    }

    // ==================== نافذة كلمة السر ====================
    Rectangle {
        id: passwordPopup
        anchors.fill: parent
        color: Qt.alpha(Theme.m3_scrim || "#000000", 0.55)
        visible: false
        opacity: visible ? 1 : 0
        z: 100
        radius: 28

        property var targetNetwork: null
        property bool showPassword: false

        Behavior on opacity { NumberAnimation { duration: 180 } }

        onVisibleChanged: {
            if (visible) {
                showPassword = false;
                Qt.callLater(() => passwordInput.forceActiveFocus());
            }
        }

        MouseArea {
            anchors.fill: parent
            propagateComposedEvents: false
        }

        Rectangle {
            anchors.centerIn: parent
            width: parent.width - 32
            height: dialogColumn.implicitHeight + 36
            radius: 26
            color: Theme.m3_surfaceContainerHigh
            border.color: Qt.alpha(Theme.m3_outlineVariant, 0.6)
            border.width: 1
            scale: passwordPopup.visible ? 1.0 : 0.92

            Behavior on scale {
                NumberAnimation { duration: 240; easing.type: Easing.OutBack; easing.overshoot: 1.2 }
            }

            ColumnLayout {
                id: dialogColumn
                anchors.centerIn: parent
                width: parent.width - 36
                spacing: 16

                Rectangle {
                    Layout.alignment: Qt.AlignHCenter
                    width: 44
                    height: 44
                    radius: 16
                    color: Theme.m3_primaryContainer

                    MaterialSymbol {
                        anchors.centerIn: parent
                        icon: "lock"
                        size: 23
                        filled: true
                        iconWeight: 500
                        color: Theme.m3_onPrimaryContainer
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 4

                    Text {
                        text: qsTr("شبكة محمية بكلمة مرور")
                        color: Theme.m3_primary
                        font.weight: Font.Black
                        font.pixelSize: 11
                        horizontalAlignment: Text.AlignHCenter
                        Layout.fillWidth: true
                    }

                    Text {
                        text: passwordPopup.targetNetwork
                              ? passwordPopup.targetNetwork.name
                              : qsTr("أدخل كلمة المرور")
                        color: Theme.m3_onSurface
                        font.weight: Font.Bold
                        font.pixelSize: 15
                        horizontalAlignment: Text.AlignHCenter
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 48
                    radius: 16
                    color: Theme.m3_surfaceContainerLowest
                    border.width: passwordInput.activeFocus ? 2 : 1
                    border.color: passwordInput.activeFocus ? Theme.m3_primary : Theme.m3_outline

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 14
                        anchors.rightMargin: 10
                        spacing: 8

                        TextInput {
                            id: passwordInput
                            Layout.fillWidth: true
                            color: Theme.m3_onSurface
                            echoMode: passwordPopup.showPassword ? TextInput.Normal : TextInput.Password
                            verticalAlignment: TextInput.AlignVCenter
                            font.pixelSize: 13
                            font.weight: Font.Medium

                            Text {
                                text: qsTr("كلمة المرور...")
                                color: Theme.m3_onSurfaceVariant
                                visible: !parent.text && !parent.activeFocus
                                font: parent.font
                            }

                            Keys.onReturnPressed: {
                                if (passwordPopup.targetNetwork && text.length > 0) {
                                    NetworkManager.connectToNetwork(passwordPopup.targetNetwork.name, text);
                                    passwordPopup.visible = false;
                                    passwordInput.text = "";
                                    passwordPopup.targetNetwork = null;
                                }
                            }
                        }

                        Rectangle {
                            width: 30
                            height: 30
                            radius: 15
                            color: eyeMouse.containsMouse ? Theme.m3_surfaceContainerHigh : "transparent"

                            MaterialSymbol {
                                anchors.centerIn: parent
                                icon: passwordPopup.showPassword ? "visibility_off" : "visibility"
                                size: 18
                                iconWeight: 500
                                animateChange: true
                                color: Theme.m3_onSurfaceVariant
                            }

                            MouseArea {
                                id: eyeMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: passwordPopup.showPassword = !passwordPopup.showPassword
                            }
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 42
                        radius: cancelMouse.pressed ? 12 : 21
                        color: cancelMouse.containsMouse
                               ? Theme.m3_surfaceContainerHighest
                               : Theme.m3_surfaceContainer

                        Behavior on radius { NumberAnimation { duration: 150; easing.type: Easing.OutBack } }
                        Behavior on color { ColorAnimation { duration: 150 } }

                        Text {
                            anchors.centerIn: parent
                            text: qsTr("إلغاء")
                            color: Theme.m3_onSurfaceVariant
                            font.pixelSize: 12
                            font.weight: Font.Bold
                        }

                        MouseArea {
                            id: cancelMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                passwordPopup.visible = false;
                                passwordInput.text = "";
                                passwordPopup.targetNetwork = null;
                            }
                        }
                    }

                    Rectangle {
                        readonly property bool canConnect: passwordInput.text.length > 0

                        Layout.fillWidth: true
                        Layout.preferredHeight: 42
                        radius: connectMouse.pressed ? 12 : 21
                        color: canConnect
                               ? (connectMouse.containsMouse ? Qt.lighter(Theme.m3_primary, 1.08) : Theme.m3_primary)
                               : Qt.alpha(Theme.m3_onSurface, 0.12)

                        Behavior on radius { NumberAnimation { duration: 150; easing.type: Easing.OutBack } }
                        Behavior on color { ColorAnimation { duration: 150 } }

                        Text {
                            anchors.centerIn: parent
                            text: qsTr("اتصال")
                            color: parent.canConnect ? Theme.m3_onPrimary : Qt.alpha(Theme.m3_onSurface, 0.38)
                            font.pixelSize: 12
                            font.weight: Font.Bold
                        }

                        MouseArea {
                            id: connectMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: parent.canConnect ? Qt.PointingHandCursor : Qt.ArrowCursor
                            onClicked: {
                                if (passwordPopup.targetNetwork && passwordInput.text.length > 0) {
                                    NetworkManager.connectToNetwork(
                                        passwordPopup.targetNetwork.name,
                                        passwordInput.text
                                    );
                                    passwordPopup.visible = false;
                                    passwordInput.text = "";
                                    passwordPopup.targetNetwork = null;
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}