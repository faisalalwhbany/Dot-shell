// BluetoothMenu.qml
import QtQuick
import QtQuick.Controls as QQC
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell.Bluetooth
import Quickshell.Io
import qs.services 1.0
import qs.themes 1.0
import qs.modules

BasePopup {
    id: popup

    readonly property var devices: BluetoothManager.sortDevices(BluetoothManager.allDevices)

    popupWidth:   320
    popupHeight:  contentColumn.implicitHeight + 32
    //bgRadius:     20
    bgColor:      Theme.m3_surfaceContainerHigh
    borderColor:  Qt.alpha(Theme.m3_outline, 0.12)
    shadowBlur:   0.8
    shadowOffsetY: 8
    shadowColor:  Qt.rgba(0, 0, 0, 0.22)

    onIsOpenChanged: {
        if (!isOpen) BluetoothManager.stopDiscovery()
    }

    //BluetoothManager { id: bt }

    Process {
        id:      btSettingsProc
        command: ["blueman-manager"]
    }

    ColumnLayout {
        id: contentColumn
        anchors.fill:    parent
        anchors.margins: 16
        spacing:         10

        // ===== الرأس =====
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
                    width: 36; height: 36; radius: 11
                    color: Qt.alpha(Theme.m3_secondary, 0.15)

                    Text {
                        anchors.centerIn: parent
                        text:           BluetoothManager.icon
                        font.pixelSize: 18
                        color:          Theme.m3_secondary
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 1

                    Text {
                        text:           "Bluetooth"
                        font.pixelSize: 13; font.weight: Font.Bold
                        color:          Theme.m3_onSurface
                    }

                    RowLayout {
                        spacing: 4
                        visible: BluetoothManager.enabled

                        Text {
                            text:           BluetoothManager.connected ? BluetoothManager.deviceName : devices.length + " device(s)"
                            font.pixelSize: 10
                            color:          Qt.alpha(Theme.m3_onSurface, 0.5)
                        }

                        Rectangle {
                            width: 1; height: 10
                            color:   Qt.alpha(Theme.m3_outline, 0.3)
                            visible: BluetoothManager.batteryAvailable
                        }

                        Text {
                            visible:        BluetoothManager.batteryAvailable
                            text:           BluetoothManager.batteryIcon
                            font.pixelSize: 11
                            color:          BluetoothManager.batteryColor
                            Behavior on color { ColorAnimation { duration: 300 } }
                        }

                        Text {
                            visible:        BluetoothManager.batteryAvailable
                            text:           BluetoothManager.batteryPercent + "%"
                            font.pixelSize: 10; font.weight: Font.DemiBold
                            color:          BluetoothManager.batteryColor
                            Behavior on color { ColorAnimation { duration: 300 } }
                        }
                    }
                }

                // ===== سويتش التفعيل =====
                Rectangle {
                    width: 44; height: 24; radius: 12
                    color: BluetoothManager.enabled ? Theme.m3_primary : Qt.alpha(Theme.m3_onSurface, 0.15)
                    Behavior on color { ColorAnimation { duration: 200 } }

                    Rectangle {
                        width: 18; height: 18; radius: 9
                        anchors.verticalCenter: parent.verticalCenter
                        x:     BluetoothManager.enabled ? 23 : 3
                        color: "white"
                        layer.enabled: true
                        layer.effect: MultiEffect {
                            shadowEnabled:        true
                            shadowBlur:           0.4
                            shadowVerticalOffset: 1
                            shadowColor:          Qt.rgba(0, 0, 0, 0.2)
                        }
                        Behavior on x { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape:  Qt.PointingHandCursor
                        onClicked:    BluetoothManager.toggleBluetooth()
                    }
                }
            }
        }

        // ===== زر البحث =====
        Rectangle {
            Layout.fillWidth: true
            height:  38; radius: 12
            visible: BluetoothManager.enabled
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
                    text:           BluetoothManager.discovering ? "󰓛" : "󰑐"
                    font.pixelSize: 14
                    color: BluetoothManager.discovering
                           ? Theme.m3_primary
                           : Qt.alpha(Theme.m3_onSurface, 0.7)
                    Behavior on color { ColorAnimation { duration: 150 } }

                    RotationAnimation on rotation {
                        running:  BluetoothManager.discovering
                        from: 0; to: 360; duration: 1000
                        loops: Animation.Infinite
                    }
                }

                Text {
                    text:           BluetoothManager.discovering ? "Scanning..." : "Search Devices"
                    font.pixelSize: 12; font.weight: Font.Medium
                    color: BluetoothManager.discovering
                           ? Theme.m3_primary
                           : Qt.alpha(Theme.m3_onSurface, 0.8)
                    Behavior on color { ColorAnimation { duration: 150 } }
                }
            }

            MouseArea {
                id:           scanArea
                anchors.fill: parent
                hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                onClicked: BluetoothManager.discovering ? BluetoothManager.stopDiscovery() : BluetoothManager.startDiscovery()
            }
        }

        // ===== قائمة الأجهزة =====
        Rectangle {
            Layout.fillWidth:       true
            Layout.preferredHeight: Math.min(deviceList.contentHeight + 8, 260)
            color:        Qt.alpha(Theme.m3_surface, 0.5)
            radius:       14; clip: true
            visible:      devices.length > 0 && BluetoothManager.enabled
            border.color: Qt.alpha(Theme.m3_outline, 0.08)
            border.width: 1

            ListView {
                id: deviceList
                anchors.fill:        parent
                anchors.margins:     4
                anchors.rightMargin: 10
                spacing: 2
                model:   popup.devices
                clip:    true

                QQC.ScrollBar {
                    id: vertScrollBar
                    anchors.right:       parent.right
                    anchors.top:         parent.top
                    anchors.bottom:      parent.bottom
                    anchors.rightMargin: -6
                    policy:      QQC.ScrollBar.AsNeeded
                    orientation: Qt.Vertical

                    contentItem: Rectangle {
                        implicitWidth: 3; radius: 2
                        color:   vertScrollBar.pressed
                                 ? Theme.m3_primary
                                 : Qt.alpha(Theme.m3_onSurface, 0.25)
                        opacity: vertScrollBar.active ? 1 : 0
                        Behavior on opacity { NumberAnimation { duration: 250 } }
                        Behavior on color   { ColorAnimation  { duration: 150 } }
                    }
                    background: Item {}
                }

                delegate: Rectangle {
                    width:  deviceList.width
                    height: 52; radius: 10
                    color: dArea.containsMouse
                           ? Qt.alpha(Theme.m3_secondaryContainer, 0.4)
                           : "transparent"
                    border.color: modelData.connected
                                  ? Qt.alpha(Theme.m3_secondary, 0.25)
                                  : "transparent"
                    border.width: 1
                    Behavior on color        { ColorAnimation { duration: 150 } }
                    Behavior on border.color { ColorAnimation { duration: 150 } }

                    RowLayout {
                        anchors.fill:        parent
                        anchors.leftMargin:  10
                        anchors.rightMargin: 10
                        spacing: 10

                        Rectangle {
                            width: 32; height: 32; radius: 9
                            color: modelData.connected
                                   ? Qt.alpha(Theme.m3_secondary, 0.15)
                                   : Qt.alpha(Theme.m3_onSurface, 0.06)
                            Behavior on color { ColorAnimation { duration: 150 } }

                            Text {
                                anchors.centerIn: parent
                                text:           BluetoothManager.getDeviceIcon(modelData)
                                font.pixelSize: 15
                                color: modelData.connected
                                       ? Theme.m3_secondary
                                       : Qt.alpha(Theme.m3_onSurface, 0.5)
                                Behavior on color { ColorAnimation { duration: 150 } }
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 1

                            Text {
                                text:           modelData.name || "Unknown Device"
                                font.pixelSize: 12; font.weight: Font.Medium
                                color:          Theme.m3_onSurface
                                elide:          Text.ElideRight
                                Layout.fillWidth: true
                            }

                            RowLayout {
                                spacing: 4

                                Text {
                                    text:           BluetoothManager.getDeviceStatus(modelData)
                                    font.pixelSize: 9
                                    color: modelData.connected
                                           ? Qt.alpha(Theme.m3_secondary, 0.8)
                                           : Qt.alpha(Theme.m3_onSurface, 0.45)
                                }

                                Rectangle {
                                    width: 1; height: 8
                                    color:   Qt.alpha(Theme.m3_outline, 0.3)
                                    visible: modelData.connected && (modelData.batteryAvailable ?? false)
                                }

                                Text {
                                    visible:        modelData.connected && (modelData.batteryAvailable ?? false)
                                    text:           BluetoothManager.getDeviceBatteryIcon(modelData)
                                    font.pixelSize: 10
                                    color:          BluetoothManager.getDeviceBatteryColor(modelData)
                                }

                                Text {
                                    visible:        modelData.connected && (modelData.batteryAvailable ?? false)
                                    text:           BluetoothManager.getDeviceBatteryPercent(modelData) + "%"
                                    font.pixelSize: 9; font.weight: Font.DemiBold
                                    color:          BluetoothManager.getDeviceBatteryColor(modelData)
                                }
                            }
                        }

                        Text {
                            visible:        BluetoothManager.isDeviceBusy(modelData)
                            text:           "󰪑"
                            font.pixelSize: 14
                            color:          Qt.alpha(Theme.m3_onSurface, 0.4)
                            RotationAnimation on rotation {
                                running:  BluetoothManager.isDeviceBusy(modelData)
                                loops:    Animation.Infinite
                                from: 0; to: 360; duration: 1000
                            }
                        }

                        Rectangle {
                            width: 28; height: 28; radius: 9
                            visible: !BluetoothManager.isDeviceBusy(modelData)
                            color:   connectBtn.containsMouse
                                     ? Qt.alpha(Theme.m3_secondary, 0.15)
                                     : "transparent"
                            scale: connectBtn.pressed ? 0.88 : 1
                            Behavior on color { ColorAnimation  { duration: 150 } }
                            Behavior on scale { NumberAnimation { duration: 100; easing.type: Easing.OutBack } }

                            Text {
                                anchors.centerIn: parent
                                text:           modelData.connected ? "󰌊" : "󰌘"
                                font.pixelSize: 14
                                color: modelData.connected
                                       ? Theme.m3_secondary
                                       : Qt.alpha(Theme.m3_onSurface, 0.35)
                                Behavior on color { ColorAnimation { duration: 150 } }
                            }

                            MouseArea {
                                id:           connectBtn
                                anchors.fill: parent
                                hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked:    BluetoothManager.toggleDevice(modelData)
                            }
                        }
                    }

                    MouseArea {
                        id:           dArea
                        anchors.fill: parent
                        hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        z: -1; propagateComposedEvents: true
                        onClicked: (mouse) => { mouse.accepted = false }
                    }
                }
            }
        }

        // ===== لا توجد أجهزة =====
        Rectangle {
            Layout.fillWidth: true
            height:  60; radius: 12
            color:   Qt.alpha(Theme.m3_onSurface, 0.04)
            visible: devices.length === 0 && BluetoothManager.enabled

            Column {
                anchors.centerIn: parent
                spacing: 4

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text:           "󰂯"
                    font.pixelSize: 20
                    color:          Qt.alpha(Theme.m3_onSurface, 0.25)
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text:           "No devices found"
                    font.pixelSize: 10
                    color:          Qt.alpha(Theme.m3_onSurface, 0.35)
                }
            }
        }

        // ===== الفوتر =====
        Rectangle {
            Layout.fillWidth: true
            height: 1
            color:  Qt.alpha(Theme.m3_outline, 0.1)
        }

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

                Text {
                    text:           "󰒓"
                    font.pixelSize: 12
                    color:          Qt.alpha(Theme.m3_onSurface, 0.5)
                }

                Text {
                    text:           "Bluetooth Settings"
                    font.pixelSize: 11
                    color:          Qt.alpha(Theme.m3_onSurface, 0.5)
                }
            }

            MouseArea {
                id:           settingsArea
                anchors.fill: parent
                hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                onClicked: {
                    btSettingsProc.running = true
                    popup.isOpen = false
                }
            }
        }
    }
}
