// Bar/Network.qml
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Networking
import qs.themes 1.0
import qs.services

BarPill {
    id: networkRoot

    readonly property bool connected: {
        if (!Networking.wifiEnabled) return false
        const dev = Networking.devices.values[0] ?? null
        if (!dev) return false
        return dev.networks.values.some(n => n.connected)
    }

    readonly property bool wifiOn: Networking.wifiEnabled

    // ✅ LazyLoader: ينشئ WifiMenu بنفسه بشكل غير متزامن في الخلفية
    LazyLoader {
        id: wifiLoader
        loading: true

        WifiMenu {
            id:         wifiPopup
            callerItem: networkRoot
        }
    }

    readonly property bool wifiPopupOpen: wifiLoader.item
        ? ("isOpen" in wifiLoader.item ? wifiLoader.item.isOpen : wifiLoader.item.visible)
        : false

    isActive:  connected
    isWarning: wifiOn && !connected
    isError:   false

    implicitWidth: connected ? Math.max(80, ssidText.implicitWidth + 56) : 40
    Behavior on implicitWidth {
        NumberAnimation { duration: 450; easing.type: Easing.OutBack; easing.overshoot: 0.35 }
    }

    BarTooltip {
        id:         netTip
        callerItem: networkRoot
        showDelay:  400
        text: {
            if (!networkRoot.wifiOn)    return "󰤭 الواي فاي مغلق"
            if (!networkRoot.connected) return "󰤫 غير متصل"
            const dev     = Networking.devices.values[0] ?? null
            const network = dev?.networks.values.find(n => n.connected) ?? null
            if (!network) return "󰤨 " + NetworkManager.ssid
            const s    = network.signalStrength ?? 0
            const bars = s >= 0.75 ? "󰤨" : s >= 0.50 ? "󰤥" : s >= 0.25 ? "󰤢" : "󰤟"
            return bars + " " + NetworkManager.ssid + " · " + Math.round(s * 100) + "%"
        }
    }

    onHoveredChanged: hovered ? netTip.show() : netTip.hide()

    onClicked: (mouse) => {
        netTip.hide()
        // الوصول إلى wifiLoader.item يفرض إنهاء التحميل فورًا إن لم يكتمل بعد
        if (wifiLoader.item)
            wifiLoader.item.toggle()
    }

    onConnectedChanged: iconBounce.restart()
    onWifiOnChanged:    iconBounce.restart()

    RowLayout {
        anchors.centerIn: parent
        spacing: 7

        Item {
            Layout.preferredWidth:  20
            Layout.preferredHeight: 20

            Text {
                id:               wifiIcon
                anchors.centerIn: parent
                text:             NetworkManager.icon
                font.pixelSize:   17
                color:            networkRoot.derivedFg
                Behavior on color { ColorAnimation { duration: 200 } }

                SequentialAnimation on scale {
                    id:      iconBounce
                    running: false
                    NumberAnimation { to: 0.7; duration: 120; easing.type: Easing.OutCubic }
                    NumberAnimation { to: 1.0; duration: 300; easing.type: Easing.OutBack; easing.overshoot: 0.7 }
                }
            }

            Rectangle {
                visible: !networkRoot.connected
                anchors { top: parent.top; right: parent.right }
                width: 7; height: 7; radius: 3.5
                color:        networkRoot.wifiOn ? Theme.m3_error : Theme.m3_onSurfaceVariant
                border.color: networkRoot.derivedBg
                border.width: 1.5
                opacity:      visible ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 200 } }

                SequentialAnimation on scale {
                    running: networkRoot.wifiOn && !networkRoot.connected
                    loops:   Animation.Infinite
                    NumberAnimation { to: 1.2; duration: 800; easing.type: Easing.OutQuad }
                    NumberAnimation { to: 1.0; duration: 800; easing.type: Easing.InQuad }
                }
            }
        }

        Rectangle {
            width: 1; height: 14; radius: 1
            color:   Qt.alpha(networkRoot.derivedFg, 0.25)
            visible: networkRoot.connected
            opacity: networkRoot.connected ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 200 } }
        }

        Text {
            id:      ssidText
            visible: networkRoot.connected
            opacity: networkRoot.connected ? 1 : 0
            text: {
                const s = NetworkManager.ssid
                return (typeof s === "string" && s !== "" &&
                        s !== "Disconnected" && s !== "Wi-Fi Off") ? s : ""
            }
            font.pixelSize: 12; font.weight: Font.Medium
            color:          networkRoot.derivedFg
            Layout.maximumWidth: 90; elide: Text.ElideRight
            Behavior on opacity { NumberAnimation { duration: 220 } }
            Behavior on text {
                SequentialAnimation {
                    NumberAnimation { target: ssidText; property: "opacity"; to: 0; duration: 100 }
                    PropertyAction  {}
                    NumberAnimation { target: ssidText; property: "opacity"; to: 1; duration: 180; easing.type: Easing.OutCubic }
                }
            }
        }
    }
}