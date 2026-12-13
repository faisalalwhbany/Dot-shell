// Bluetooth.qml
import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services 1.0
import qs.themes 1.0

BarPill {
    id: bluetoothRoot

    //BluetoothManager { id: bt }

    isActive:   BluetoothManager.enabled && !BluetoothManager.connected
    isCharging: BluetoothManager.connected

    implicitWidth: BluetoothManager.connected ? (BluetoothManager.batteryAvailable ? 165 : 130) : 36
    Behavior on implicitWidth {
        NumberAnimation { duration: 380; easing.type: Easing.OutBack; easing.overshoot: 0.3 }
    }

    // ✅ LazyLoader: ينشئ BluetoothMenu بشكل غير متزامن في الخلفية
    LazyLoader {
        id: btLoader
        loading: true

        BluetoothMenu {
            id:         btPopup
            callerItem: bluetoothRoot
        }
    }

    onClicked: (mouse) => {
        // الوصول إلى btLoader.item يفرض إنهاء التحميل فورًا إن لم يكتمل بعد
        if (btLoader.item)
            btLoader.item.toggle()
    }

    // ===== نبضة الاتصال =====
    /*Rectangle {
        id: pulseRing
        anchors.fill: parent
        radius:       parent.radius
        color:        "transparent"
        border.color: Qt.alpha(Theme.m3_secondary, 0.35)
        border.width: 2
        visible:      opacity > 0
        opacity:      BluetoothManager.connected ? 1 : 0

        onVisibleChanged: {
            if (!BluetoothManager.connected) {
                pulseScale.stop(); pulseOpacity.stop()
                pulseRing.scale = 1; pulseRing.opacity = 0
            }
        }

        SequentialAnimation {
            id: pulseScale
            running: BluetoothManager.connected; loops: Animation.Infinite
            NumberAnimation { target: pulseRing; property: "scale";   to: 1.1; duration: 1100; easing.type: Easing.InOutSine }
            NumberAnimation { target: pulseRing; property: "scale";   to: 1.0; duration: 1100; easing.type: Easing.InOutSine }
        }
        SequentialAnimation {
            id: pulseOpacity
            running: BluetoothManager.connected; loops: Animation.Infinite
            NumberAnimation { target: pulseRing; property: "opacity"; to: 0;   duration: 1100; easing.type: Easing.InOutSine }
            NumberAnimation { target: pulseRing; property: "opacity"; to: 1;   duration: 1100; easing.type: Easing.InOutSine }
        }
    }*/

    RowLayout {
        anchors.centerIn: parent
        spacing: 5

        Text {
            text:           BluetoothManager.icon
            font.pixelSize: 15
            color:          bluetoothRoot.derivedFg

            Connections {
                target: BluetoothManager
                function onEnabledChanged()   { iconRotate.start() }
                function onConnectedChanged() { iconRotate.start() }
            }
            Behavior on color { ColorAnimation { duration: 200 } }

            SequentialAnimation on rotation {
                id: iconRotate; running: false
                NumberAnimation { to:  10; duration: 80; easing.type: Easing.OutQuad }
                NumberAnimation { to: -10; duration: 80; easing.type: Easing.OutQuad }
                NumberAnimation { to:   0; duration: 80; easing.type: Easing.OutBack }
            }
        }

        Rectangle {
            width: 6; height: 6; radius: 3
            color:   "#4CAF50"
            visible: BluetoothManager.connected
            opacity: BluetoothManager.connected ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 200 } }
        }

        Text {
            visible:        BluetoothManager.connected
            opacity:        BluetoothManager.connected ? 1 : 0
            text:           BluetoothManager.deviceName
            font.pixelSize: 11; font.weight: Font.DemiBold
            color:          bluetoothRoot.derivedFg
            Layout.maximumWidth: 76; elide: Text.ElideRight
            Behavior on opacity { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
        }

        Rectangle {
            width: 1; height: 14
            color:   Qt.alpha(bluetoothRoot.derivedFg, 0.25)
            visible: BluetoothManager.connected && BluetoothManager.batteryAvailable
            opacity: visible ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 220 } }
        }

        Text {
            visible: BluetoothManager.connected && BluetoothManager.batteryAvailable
            opacity: visible ? 1 : 0
            text:    BluetoothManager.batteryIcon; font.pixelSize: 13
            color:   BluetoothManager.batteryColor
            Behavior on opacity { NumberAnimation { duration: 220 } }
            Behavior on color   { ColorAnimation  { duration: 300 } }
        }

        Text {
            visible: BluetoothManager.connected && BluetoothManager.batteryAvailable
            opacity: visible ? 1 : 0
            text:    BluetoothManager.batteryPercent + "%"; font.pixelSize: 10; font.weight: Font.DemiBold
            color:   BluetoothManager.batteryColor
            Behavior on opacity { NumberAnimation { duration: 220 } }
            Behavior on color   { ColorAnimation  { duration: 300 } }
        }

        Rectangle {
            visible: BluetoothManager.discovering; opacity: BluetoothManager.discovering ? 1 : 0
            width: 6; height: 6; radius: 3
            color: Theme.m3_secondary
            Behavior on opacity { NumberAnimation { duration: 200 } }
            SequentialAnimation on opacity {
                running: BluetoothManager.discovering; loops: Animation.Infinite
                NumberAnimation { to: 0.3; duration: 500; easing.type: Easing.InOutSine }
                NumberAnimation { to: 1.0; duration: 500; easing.type: Easing.InOutSine }
            }
        }
    }
}