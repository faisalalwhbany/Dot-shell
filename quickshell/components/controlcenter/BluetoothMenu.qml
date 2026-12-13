// BluetoothMenu.qml
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Bluetooth
import qs.services 1.0
import qs.themes 1.0
import qs.modules

Rectangle {
    id: menuRoot

    property string searchQuery: ""

    radius: 28
    color: Theme.m3_surfaceContainerLow
    border.color: Qt.alpha(Theme.m3_outlineVariant, 0.45)
    border.width: 1
    clip: true

    onVisibleChanged: {
        if (!visible)
            BluetoothManager.stopDiscovery();
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 16
        spacing: 14

        // ===== بطاقة تأكيد الاقتران الفورية =====
        Rectangle {
            id: pairingBanner
            readonly property var req: BluetoothManager.pairingRequest
            readonly property bool needsInput: req && (req.type === "pin" || req.type === "passkey")
            readonly property bool isDisplayOnly: req && req.type === "display"

            visible: BluetoothManager.hasPairingRequest
            Layout.fillWidth: true
            implicitHeight: visible ? (pairingCol.implicitHeight + 28) : 0
            radius: 22
            color: Theme.m3_primaryContainer
            border.color: Qt.alpha(Theme.m3_primary, 0.35)
            border.width: 1
            clip: true

            Behavior on implicitHeight {
                NumberAnimation { duration: 320; easing.type: Easing.OutBack; easing.overshoot: 1.15 }
            }

            ColumnLayout {
                id: pairingCol
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 14
                spacing: 12

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 12

                    Rectangle {
                        width: 42
                        height: 42
                        radius: 15
                        color: Theme.m3_primary

                        MaterialSymbol {
                            anchors.centerIn: parent
                            icon: "bluetooth_connected"
                            size: 22
                            filled: true
                            iconWeight: 500
                            color: Theme.m3_onPrimary
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2

                        Text {
                            text: "طلب اقتران بلوتوث"
                            font.pixelSize: 11
                            font.weight: Font.Black
                            font.letterSpacing: 0.4
                            color: Theme.m3_primary
                        }

                        Text {
                            Layout.fillWidth: true
                            text: pairingBanner.req ? (pairingBanner.req.name || "Unknown Device") : ""
                            font.pixelSize: 14
                            font.weight: Font.Bold
                            color: Theme.m3_onPrimaryContainer
                            elide: Text.ElideRight
                        }
                    }
                }

                // عرض رمز المطابقة
                Rectangle {
                    visible: pairingBanner.req && (pairingBanner.req.passkey || "") !== ""
                    Layout.fillWidth: true
                    height: 48
                    radius: 16
                    color: Theme.m3_surfaceContainerLowest
                    border.color: Qt.alpha(Theme.m3_primary, 0.25)
                    border.width: 1

                    Text {
                        anchors.centerIn: parent
                        text: pairingBanner.req ? pairingBanner.req.passkey : ""
                        font.pixelSize: 22
                        font.weight: Font.Black
                        font.letterSpacing: 8
                        color: Theme.m3_primary
                    }
                }

                // حقل إدخال رمز PIN عند الحاجة
                Rectangle {
                    visible: pairingBanner.needsInput
                    Layout.fillWidth: true
                    height: 44
                    radius: 14
                    color: Theme.m3_surfaceContainerLowest
                    border.color: pinInput.activeFocus ? Theme.m3_primary : Qt.alpha(Theme.m3_outline, 0.4)
                    border.width: pinInput.activeFocus ? 2 : 1

                    TextInput {
                        id: pinInput
                        anchors.fill: parent
                        anchors.leftMargin: 14
                        anchors.rightMargin: 14
                        verticalAlignment: TextInput.AlignVCenter
                        color: Theme.m3_onSurface
                        font.pixelSize: 14
                        font.weight: Font.Bold
                        onAccepted: BluetoothManager.acceptPairing(text)

                        Text {
                            text: "أدخل رمز PIN..."
                            color: Theme.m3_onSurfaceVariant
                            visible: !parent.text && !parent.activeFocus
                            font.pixelSize: 12
                            font.weight: Font.Normal
                        }
                    }
                }

                // أزرار التأكيد والرفض
                RowLayout {
                    visible: !pairingBanner.isDisplayOnly
                    Layout.fillWidth: true
                    spacing: 10

                    Rectangle {
                        Layout.fillWidth: true
                        height: 38
                        radius: rejectMouse.pressed ? 10 : 19
                        color: rejectMouse.containsMouse ? Qt.alpha(Theme.m3_error, 0.2) : Qt.alpha(Theme.m3_error, 0.12)

                        Behavior on radius { NumberAnimation { duration: 150; easing.type: Easing.OutBack } }
                        Behavior on color { ColorAnimation { duration: 150 } }

                        Text {
                            anchors.centerIn: parent
                            text: "رفض"
                            font.pixelSize: 12
                            font.weight: Font.Bold
                            color: Theme.m3_error
                        }

                        MouseArea {
                            id: rejectMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                pinInput.text = "";
                                BluetoothManager.rejectPairing();
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        height: 38
                        radius: acceptMouse.pressed ? 10 : 19
                        color: acceptMouse.containsMouse ? Qt.lighter(Theme.m3_primary, 1.08) : Theme.m3_primary

                        Behavior on radius { NumberAnimation { duration: 150; easing.type: Easing.OutBack } }
                        Behavior on color { ColorAnimation { duration: 150 } }

                        Text {
                            anchors.centerIn: parent
                            text: "تأكيد الاقتران"
                            font.pixelSize: 12
                            font.weight: Font.Bold
                            color: Theme.m3_onPrimary
                        }

                        MouseArea {
                            id: acceptMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                const code = pinInput.text;
                                pinInput.text = "";
                                BluetoothManager.acceptPairing(code);
                            }
                        }
                    }
                }
            }
        }

        // ===== الهيدر الرئيسي =====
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
                    icon: "bluetooth"
                    size: 21
                    iconWeight: 500
                    color: Theme.m3_onSecondaryContainer
                }
            }

            ColumnLayout {
                spacing: 1

                Text {
                    text: "Bluetooth"
                    font.weight: Font.Black
                    font.pixelSize: 15
                    color: Theme.m3_onSurface
                }

                Text {
                    text: BluetoothManager.discovering ? "Scanning for nearby devices..." : "Nearby & paired devices"
                    font.weight: Font.Medium
                    font.pixelSize: 11
                    color: BluetoothManager.discovering ? Theme.m3_primary : Theme.m3_onSurfaceVariant
                }
            }

            Item {
                Layout.fillWidth: true
            }

            // زر البحث التفاعلي في أقصى اليمين
            Rectangle {
                id: scanBtn
                width: 38
                height: 38
                radius: scanMouse.pressed ? 12 : (BluetoothManager.discovering ? 12 : 19)
                color: BluetoothManager.discovering
                       ? Theme.m3_errorContainer
                       : (scanMouse.containsMouse ? Theme.m3_primaryContainer : Theme.m3_surfaceContainerHigh)

                Behavior on radius { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                Behavior on color { ColorAnimation { duration: 180 } }

                MaterialSymbol {
                    anchors.centerIn: parent
                    icon: BluetoothManager.discovering ? "stop" : "refresh"
                    size: 20
                    filled: BluetoothManager.discovering
                    iconWeight: 500
                    animateChange: true
                    color: BluetoothManager.discovering ? Theme.m3_onErrorContainer : Theme.m3_primary

                    RotationAnimation on rotation {
                        running: BluetoothManager.discovering
                        from: 0
                        to: 360
                        duration: 1100
                        loops: Animation.Infinite
                        onStopped: parent.rotation = 0
                    }
                }

                MouseArea {
                    id: scanMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: BluetoothManager.discovering ? BluetoothManager.stopDiscovery() : BluetoothManager.startDiscovery()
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
                        text: BluetoothManager.discovering ? qsTr("إيقاف البحث") : qsTr("بحث عن أجهزة")
                        font.pixelSize: 11
                        font.weight: Font.DemiBold
                        color: Theme.m3_inverseOnSurface
                    }
                }
            }
        }

        // ===== شريط البحث =====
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
                        text: "Search devices..."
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

        // ===== قائمة الأجهزة =====
        ListView {
            id: deviceList

            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 8
            clip: true
            model: BluetoothManager.sortDevices(BluetoothManager.allDevices)

            delegate: Item {
                id: delegateItem

                readonly property bool isMatch: (modelData.name || "").toLowerCase().includes(menuRoot.searchQuery) || (modelData.address || "").includes(menuRoot.searchQuery)

                width: deviceList.width
                visible: isMatch && (modelData.name || "") !== ""
                height: visible ? 64 : 0
                z: actionMouse.containsMouse ? 50 : 1

                Behavior on height {
                    NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
                }

                Rectangle {
                    anchors.fill: parent
                    radius: modelData.connected ? 20 : 16
                    color: modelData.connected
                           ? (itemHover.containsMouse ? Qt.alpha(Theme.m3_secondaryContainer, 0.85) : Qt.alpha(Theme.m3_secondaryContainer, 0.65))
                           : (itemHover.containsMouse ? Theme.m3_surfaceContainerHigh : Theme.m3_surfaceContainer)
                    border.color: modelData.connected ? Qt.alpha(Theme.m3_primary, 0.4) : "transparent"
                    border.width: 1

                    Behavior on radius { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                    Behavior on color { ColorAnimation { duration: 160 } }
                    Behavior on border.color { ColorAnimation { duration: 160 } }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 12
                        spacing: 12

                        // حاوية أيقونة الجهاز
                        Rectangle {
                            Layout.alignment: Qt.AlignVCenter
                            width: 40
                            height: 40
                            radius: modelData.connected ? 20 : 13
                            color: modelData.connected ? Theme.m3_primary : Theme.m3_surfaceContainerHighest

                            Behavior on radius { NumberAnimation { duration: 220; easing.type: Easing.OutBack } }
                            Behavior on color { ColorAnimation { duration: 200 } }

                            Text {
                                anchors.centerIn: parent
                                text: BluetoothManager.getDeviceIcon(modelData)
                                font.pixelSize: 19
                                color: modelData.connected ? Theme.m3_onPrimary : Theme.m3_onSurfaceVariant
                            }
                        }

                        // الاسم والحالة
                        ColumnLayout {
                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignVCenter
                            spacing: 2

                            Text {
                                Layout.fillWidth: true
                                text: modelData.name || "Unknown"
                                font.pixelSize: 13
                                font.weight: modelData.connected ? Font.Bold : Font.DemiBold
                                color: modelData.connected ? Theme.m3_onSecondaryContainer : Theme.m3_onSurface
                                elide: Text.ElideRight
                            }

                            Text {
                                Layout.fillWidth: true
                                text: BluetoothManager.getDeviceStatus(modelData)
                                font.pixelSize: 11
                                font.weight: modelData.connected ? Font.DemiBold : Font.Normal
                                color: modelData.connected ? Theme.m3_primary : Theme.m3_onSurfaceVariant
                                elide: Text.ElideRight
                            }
                        }

                        // مجموعة المؤشرات والإجراءات
                        RowLayout {
                            Layout.alignment: Qt.AlignVCenter
                            spacing: 8

                            // شارة البطارية
                            Rectangle {
                                visible: modelData.batteryAvailable ?? false
                                Layout.alignment: Qt.AlignVCenter
                                height: 28
                                implicitWidth: batRow.implicitWidth + 12
                                radius: 14
                                color: Qt.alpha(Theme.m3_surfaceContainerLowest, 0.85)

                                RowLayout {
                                    id: batRow
                                    anchors.centerIn: parent
                                    spacing: 4

                                    Text {
                                        text: BluetoothManager.getDeviceBatteryIcon(modelData)
                                        font.pixelSize: 11
                                        color: BluetoothManager.getDeviceBatteryColor(modelData)
                                    }

                                    Text {
                                        text: BluetoothManager.getDeviceBatteryPercent(modelData) + "%"
                                        font.pixelSize: 10
                                        font.weight: Font.Bold
                                        color: Theme.m3_onSurface
                                    }
                                }
                            }

                            // مؤشر الانشغال
                            Rectangle {
                                visible: BluetoothManager.isDeviceBusy(modelData)
                                Layout.alignment: Qt.AlignVCenter
                                width: 36
                                height: 36
                                radius: 18
                                color: Theme.m3_surfaceContainerHighest

                                MaterialSymbol {
                                    anchors.centerIn: parent
                                    icon: "progress_activity"
                                    size: 19
                                    iconWeight: 500
                                    color: Theme.m3_primary

                                    RotationAnimation on rotation {
                                        running: BluetoothManager.isDeviceBusy(modelData)
                                        loops: Animation.Infinite
                                        from: 0
                                        to: 360
                                        duration: 900
                                    }
                                }
                            }

                            // زر أيقوني للاتصال / القطع مع تلميح واضح
                            Rectangle {
                                visible: !BluetoothManager.isDeviceBusy(modelData)
                                Layout.alignment: Qt.AlignVCenter
                                width: 36
                                height: 36
                                radius: actionMouse.pressed ? 11 : 18
                                color: modelData.connected
                                       ? (actionMouse.containsMouse ? Theme.m3_error : Theme.m3_errorContainer)
                                       : (actionMouse.containsMouse ? Qt.lighter(Theme.m3_primary, 1.08) : Theme.m3_primary)

                                Behavior on radius { NumberAnimation { duration: 150; easing.type: Easing.OutBack } }
                                Behavior on color { ColorAnimation { duration: 150 } }

                                MaterialSymbol {
                                    anchors.centerIn: parent
                                    icon: modelData.connected ? "bluetooth_disabled" : "bluetooth_connected"
                                    size: 19
                                    filled: modelData.connected
                                    iconWeight: 500
                                    animateChange: true
                                    color: modelData.connected
                                           ? (actionMouse.containsMouse ? Theme.m3_onError : Theme.m3_onErrorContainer)
                                           : Theme.m3_onPrimary
                                }

                                MouseArea {
                                    id: actionMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: BluetoothManager.toggleDevice(modelData)
                                }

                                Rectangle {
                                    visible: actionMouse.containsMouse
                                    opacity: visible ? 1 : 0
                                    anchors.right: parent.left
                                    anchors.rightMargin: 8
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: actionTipText.implicitWidth + 16
                                    height: actionTipText.implicitHeight + 10
                                    radius: 10
                                    color: Theme.m3_inverseSurface
                                    z: 100

                                    Behavior on opacity { NumberAnimation { duration: 140 } }

                                    Text {
                                        id: actionTipText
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

                    MouseArea {
                        id: itemHover
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        z: -1
                        propagateComposedEvents: true
                        onClicked: (mouse) => {
                            mouse.accepted = false;
                        }
                    }
                }
            }
        }

        // ===== زر مستطيل سفلي لفتح مدير إعدادات البلوتوث =====
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 42
            radius: settingsMouse.pressed ? 12 : 16
            color: settingsMouse.containsMouse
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
                    filled: settingsMouse.containsMouse
                    iconWeight: 500
                    color: settingsMouse.containsMouse ? Theme.m3_onSecondaryContainer : Theme.m3_primary
                }

                Text {
                    text: qsTr("إعدادات البلوتوث")
                    font.pixelSize: 12
                    font.weight: Font.Bold
                    color: settingsMouse.containsMouse ? Theme.m3_onSecondaryContainer : Theme.m3_onSurface
                }
            }

            MouseArea {
                id: settingsMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: Quickshell.execDetached(["blueman-manager"])
            }
        }
    }
}