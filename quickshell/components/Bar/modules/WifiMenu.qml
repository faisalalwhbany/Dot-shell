// WifiMenu.qml
import QtQuick
import QtQuick.Controls as QQC
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell.Io
import Quickshell.Networking
import qs.services
import qs.themes 1.0
import qs.modules

BasePopup {
    id: popup

    popupWidth:   340
    popupHeight:  contentCol.implicitHeight + 32
    bgColor:      Theme.m3_surfaceContainerHigh
    borderColor:  Qt.alpha(Theme.m3_outline, 0.12)
    shadowBlur:   0.8
    shadowOffsetY: 8
    shadowColor:  Qt.rgba(0, 0, 0, 0.22)

    // نمنع إغلاق النافذة الرئيسية عند فتح dialog كلمة السر
    dialogOpen: passwordDialog.isOpen

    // ❌ تم حذف السطر المكسور (visible: ...) لأن BasePopup يتكفل بذلك بذكاء

    Keys.onEscapePressed: {
        if (passwordDialog.isOpen) passwordDialog.close()
        else isOpen = false
    }

    //NetworkManager { id: nm }

    ColumnLayout {
        id:              contentCol
        anchors.fill:    parent
        anchors.margins: 16
        spacing:         10

        // ==================== الهيدر ====================
        Rectangle {
            Layout.fillWidth: true
            height: 52; radius: 14
            color:        Qt.alpha(Theme.m3_secondaryContainer, 0.4)
            border.color: Qt.alpha(Theme.m3_outline, 0.08)
            border.width: 1

            RowLayout {
                anchors.fill:        parent
                anchors.leftMargin:  12
                anchors.rightMargin: 12
                spacing: 10

                Rectangle {
                    width: 36; height: 36; radius: 12
                    color: Theme.m3_secondaryContainer

                    Text {
                        anchors.centerIn: parent
                        text:           NetworkManager.icon
                        font.pixelSize: 18
                        color:          Theme.m3_onSecondaryContainer
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2

                    Text {
                        text:           "Wi-Fi Networks"
                        font.pixelSize: 13; font.weight: Font.Bold
                        color:          Theme.m3_onSurface
                    }

                    Text {
                        text:           NetworkManager.ssid
                        font.pixelSize: 10
                        color:          Qt.alpha(Theme.m3_onSurface, 0.5)
                    }
                }

                Rectangle {
                    width: 44; height: 24; radius: 12
                    color: Networking.wifiEnabled
                           ? Theme.m3_primary
                           : Qt.alpha(Theme.m3_onSurface, 0.15)
                    Behavior on color { ColorAnimation { duration: 200 } }

                    Rectangle {
                        width: 18; height: 18; radius: 9
                        anchors.verticalCenter: parent.verticalCenter
                        x:     Networking.wifiEnabled ? 23 : 3
                        color: Networking.wifiEnabled ? Theme.m3_onPrimary : Theme.m3_outline
                        layer.enabled: true
                        layer.effect: MultiEffect {
                            shadowEnabled:        true
                            shadowBlur:           0.4
                            shadowVerticalOffset: 1
                            shadowColor:          Qt.rgba(0, 0, 0, 0.2)
                        }
                        Behavior on x     { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                        Behavior on color { ColorAnimation  { duration: 200 } }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape:  Qt.PointingHandCursor
                        onClicked:    Networking.wifiEnabled = !Networking.wifiEnabled
                    }
                }
            }
        }

        // ==================== زر البحث ====================
        Rectangle {
            Layout.fillWidth: true
            height:  38; radius: 12
            visible: Networking.wifiEnabled
            color: scanArea.containsMouse
                   ? Qt.alpha(Theme.m3_primary, 0.12)
                   : Qt.alpha(Theme.m3_onSurface, 0.05)
            border.color: scanArea.containsMouse
                          ? Qt.alpha(Theme.m3_primary, 0.25)
                          : "transparent"
            border.width: 1
            Behavior on color { ColorAnimation { duration: 150 } }

            RowLayout {
                anchors.centerIn: parent
                spacing: 8

                Text {
                    text:           (NetworkManager.adapter && NetworkManager.adapter.scannerEnabled) ? "󰓛" : "󰑐"
                    font.pixelSize: 14
                    color: (NetworkManager.adapter && NetworkManager.adapter.scannerEnabled)
                           ? Theme.m3_primary
                           : Qt.alpha(Theme.m3_onSurface, 0.7)
                    Behavior on color { ColorAnimation { duration: 150 } }

                    RotationAnimation on rotation {
                        running:  NetworkManager.adapter ? NetworkManager.adapter.scannerEnabled : false
                        from: 0; to: 360; duration: 1000
                        loops: Animation.Infinite
                        onStopped: parent.rotation = 0
                    }
                }

                Text {
                    text: (NetworkManager.adapter && NetworkManager.adapter.scannerEnabled)
                          ? qsTr("جاري البحث...")
                          : qsTr("بحث عن شبكات")
                    font.pixelSize: 12; font.weight: Font.Medium
                    color: (NetworkManager.adapter && NetworkManager.adapter.scannerEnabled)
                           ? Theme.m3_primary
                           : Qt.alpha(Theme.m3_onSurface, 0.8)
                    Behavior on color { ColorAnimation { duration: 150 } }
                }
            }

            MouseArea {
                id:           scanArea
                anchors.fill: parent
                hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                onClicked: {
                    if (NetworkManager.adapter)
                        NetworkManager.adapter.scannerEnabled = !NetworkManager.adapter.scannerEnabled
                }
            }
        }

        // ==================== قائمة الشبكات ====================
        Rectangle {
            Layout.fillWidth:       true
            Layout.preferredHeight: Math.min(networkList.contentHeight + 8, 260)
            radius:       12; clip: true
            color:        Qt.alpha(Theme.m3_surface, 0.5)
            border.color: Qt.alpha(Theme.m3_outline, 0.08)
            border.width: 1
            visible:      Networking.wifiEnabled

            ListView {
                id: networkList
                anchors.fill:    parent
                anchors.margins: 4
                spacing: 2; clip: true
                model:   NetworkManager.adapter ? NetworkManager.adapter.networks.values : []

                QQC.ScrollBar {
                    id: netScrollBar
                    anchors.right:       parent.right
                    anchors.top:         parent.top
                    anchors.bottom:      parent.bottom
                    anchors.rightMargin: -6
                    policy:      QQC.ScrollBar.AsNeeded
                    orientation: Qt.Vertical

                    contentItem: Rectangle {
                        implicitWidth: 3; radius: 2
                        color:   netScrollBar.pressed
                                 ? Theme.m3_primary
                                 : Qt.alpha(Theme.m3_onSurface, 0.25)
                        opacity: netScrollBar.active ? 1 : 0
                        Behavior on opacity { NumberAnimation { duration: 250 } }
                        Behavior on color   { ColorAnimation  { duration: 150 } }
                    }
                    background: Item {}
                }

                delegate: Rectangle {
                    width:  networkList.width
                    height: 48; radius: 8
                    color: itemArea.containsMouse
                           ? Theme.m3_surfaceContainerHighest
                           : "transparent"
                    Behavior on color { ColorAnimation { duration: 130 } }

                    RowLayout {
                        anchors.fill:    parent
                        anchors.margins: 10
                        spacing: 10

                        Text {
                            text: {
                                const s = modelData.signalStrength
                                if (s >= 0.75) return "󰤨"
                                if (s >= 0.5)  return "󰤥"
                                if (s >= 0.25) return "󰤢"
                                return "󰤟"
                            }
                            font.pixelSize:   16
                            color: modelData.connected
                                   ? Theme.m3_primary
                                   : Qt.alpha(Theme.m3_onSurface, 0.7)
                            Layout.alignment: Qt.AlignVCenter
                        }

                        Text {
                            text:           modelData.name === "" ? qsTr("شبكة مخفية") : modelData.name
                            color:          Theme.m3_onSurface
                            font.pixelSize: 12
                            elide:          Text.ElideRight
                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignVCenter
                        }

                        Text {
                            visible: modelData.security !== undefined
                                     && modelData.security !== null
                                     && modelData.security !== ""
                            text:             "󰌾"
                            font.pixelSize:   13
                            color:            Qt.alpha(Theme.m3_onSurface, 0.45)
                            Layout.alignment: Qt.AlignVCenter
                        }

                        Text {
                            visible:          modelData.connected
                            text:             "󰄬"
                            font.pixelSize:   13
                            color:            Theme.m3_primary
                            Layout.alignment: Qt.AlignVCenter
                        }
                    }

                    MouseArea {
                        id:           itemArea
                        anchors.fill: parent
                        hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (modelData.connected) return
                            if (!modelData.security || modelData.security === "") {
                                NetworkManager.connectToNetwork(modelData.name, "")
                            } else {
                                NetworkManager.pendingNetwork = modelData
                                NetworkManager.connectToNetwork(modelData.name, "", function() {
                                    if (NetworkManager.pendingNetwork) {
                                        passwordDialog.targetNetwork = NetworkManager.pendingNetwork
                                        passwordDialog.open()
                                        NetworkManager.pendingNetwork = null
                                    }
                                })
                            }
                        }
                    }
                }
            }
        }

        // ===== لا توجد شبكات =====
        Rectangle {
            Layout.fillWidth: true
            height:  60; radius: 12
            color:   Qt.alpha(Theme.m3_onSurface, 0.04)
            visible: Networking.wifiEnabled &&
                     (!NetworkManager.adapter || NetworkManager.adapter.networks.values.length === 0)

            Column {
                anchors.centerIn: parent
                spacing: 4

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text:           "󰤮"
                    font.pixelSize: 20
                    color:          Qt.alpha(Theme.m3_onSurface, 0.25)
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text:           qsTr("لا توجد شبكات")
                    font.pixelSize: 10
                    color:          Qt.alpha(Theme.m3_onSurface, 0.35)
                }
            }
        }

        Rectangle { Layout.fillWidth: true; height: 1; color: Qt.alpha(Theme.m3_outline, 0.1) }

        // ==================== زر الإعدادات ====================
        Rectangle {
            Layout.fillWidth: true
            height: 34; radius: 10
            color: settingsArea.containsMouse
                   ? Qt.alpha(Theme.m3_onSurface, 0.07)
                   : "transparent"
            Behavior on color { ColorAnimation { duration: 150 } }

            RowLayout {
                anchors.centerIn: parent
                spacing: 6

                Text { text: "󰒓"; font.pixelSize: 12; color: Qt.alpha(Theme.m3_onSurface, 0.5) }
                Text { text: qsTr("إعدادات الشبكة"); font.pixelSize: 11; color: Qt.alpha(Theme.m3_onSurface, 0.5) }
            }

            MouseArea {
                id:           settingsArea
                anchors.fill: parent
                hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                onClicked: {
                    NetworkManager.openSettings()
                    popup.isOpen = false
                }
            }
        }
    }

    // ==================== نافذة كلمة السر ====================
    Item {
        id: passwordDialog

        property var  targetNetwork: null
        property bool isOpen:        false

        z: 999
        anchors.fill: parent

        // ✅ ربط الظهور بالشفافية فقط، لتختفي بسلام بعد الأنيميشن دون ترك بقايا شبحية
        visible: opacity > 0
        opacity: isOpen ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }

        function open() {
            isOpen = true
            Qt.callLater(() => passField.forceActiveFocus())
        }

        function close() {
            isOpen         = false
            passField.text = ""
            targetNetwork  = null
        }

        // خلفية داكنة تحجب النقرات عن القائمة أسفلها
        Rectangle {
            anchors.fill: parent
            color:        Qt.rgba(0, 0, 0, 0.4)
            radius:       SettingsManager.cornerRadius // لتأخذ نفس حواف النافذة الأم
            MouseArea { anchors.fill: parent; hoverEnabled: true } 
        }

        Rectangle {
            anchors.centerIn: parent
            width: 280; height: 170; radius: 16
            color:        Theme.m3_surfaceContainerHigh
            border.color: Qt.alpha(Theme.m3_outline, 0.15)
            border.width: 1
            
            // ✅ أنيميشن الارتداد عند ظهور المربع (Bounce Effect)
            scale: passwordDialog.isOpen ? 1 : 0.85
            Behavior on scale { SpringAnimation { spring: 6.0; damping: 0.7; epsilon: 0.001 } }

            ColumnLayout {
                anchors.fill:    parent
                anchors.margins: 20
                spacing:         12

                Text {
                    text: passwordDialog.targetNetwork
                          ? qsTr("الاتصال بـ: ") + passwordDialog.targetNetwork.name
                          : qsTr("أدخل كلمة المرور")
                    color:          Theme.m3_onSurface
                    font.pixelSize: 13; font.weight: Font.DemiBold
                    elide:          Text.ElideRight
                    Layout.fillWidth: true
                }

                QQC.TextField {
                    id:               passField
                    Layout.fillWidth: true
                    echoMode:         QQC.TextField.Password
                    placeholderText:  qsTr("كلمة المرور")
                    color:            Theme.m3_onSurface
                    onAccepted: {
                        if (passwordDialog.targetNetwork && text.length > 0) {
                            NetworkManager.connectToNetwork(passwordDialog.targetNetwork.name, text)
                            passwordDialog.close()
                        }
                    }
                    background: Rectangle {
                        color:  Theme.m3_surfaceContainerHighest
                        radius: 8
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    Rectangle {
                        Layout.fillWidth: true
                        height: 36; radius: 10
                        color: cancelBtn.containsMouse
                               ? Qt.alpha(Theme.m3_error, 0.1)
                               : Qt.alpha(Theme.m3_error, 0.06)
                        border.color: Qt.alpha(Theme.m3_error, 0.3)
                        border.width: 1
                        Behavior on color { ColorAnimation { duration: 150 } }
                        
                        scale: cancelBtn.pressed ? 0.95 : 1.0
                        Behavior on scale { NumberAnimation { duration: 100 } }

                        Text {
                            anchors.centerIn: parent
                            text:           qsTr("إلغاء")
                            color:          Theme.m3_error
                            font.pixelSize: 12; font.weight: Font.Medium
                        }

                        MouseArea {
                            id:           cancelBtn
                            anchors.fill: parent
                            hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked:    passwordDialog.close()
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        height: 36; radius: 10
                        color: connectPassBtn.containsMouse
                               ? Qt.alpha(Theme.m3_primary, 0.15)
                               : Qt.alpha(Theme.m3_primary, 0.1)
                        border.color: Qt.alpha(Theme.m3_primary, 0.3)
                        border.width: 1
                        Behavior on color { ColorAnimation { duration: 150 } }
                        
                        scale: connectPassBtn.pressed ? 0.95 : 1.0
                        Behavior on scale { NumberAnimation { duration: 100 } }

                        Text {
                            anchors.centerIn: parent
                            text:           qsTr("اتصال")
                            color:          Theme.m3_primary
                            font.pixelSize: 12; font.weight: Font.Medium
                        }

                        MouseArea {
                            id:           connectPassBtn
                            anchors.fill: parent
                            hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (passwordDialog.targetNetwork && passField.text.length > 0) {
                                    NetworkManager.connectToNetwork(passwordDialog.targetNetwork.name, passField.text)
                                    passwordDialog.close()
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}