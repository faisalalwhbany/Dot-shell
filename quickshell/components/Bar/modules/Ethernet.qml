// Bar/Ethernet.qml
import QtQuick
import QtQuick.Layouts
import qs.themes 1.0
import qs.services

BarPill {
    id: ethRoot

    readonly property bool ethConnected: NetworkManager.ethConnected
    readonly property string ethIface:   NetworkManager.ethIface
    readonly property string ethIp:      NetworkManager.ethIp

    isActive:  ethConnected
    isWarning: !ethConnected && ethIface !== ""
    isError:   false

    // يظهر فقط إذا توجد واجهة إيثرنت

    // ← يختفي عند قطع الاتصال
    visible: ethConnected || hideAnim.running
    opacity: ethConnected ? 1 : 0
    Behavior on opacity {
        NumberAnimation {
            id:       hideAnim
            duration: 250
        }
    }

    implicitWidth: ethConnected ? Math.max(80, ethIfaceText.implicitWidth + 56) : 40
    Behavior on implicitWidth {
        NumberAnimation { duration: 450; easing.type: Easing.OutBack; easing.overshoot: 0.35 }
    }

    BarTooltip {
        id:         ethTip
        callerItem: ethRoot
        showDelay:  400
        text: {
            if (!ethRoot.ethConnected)
                return "󰌙 " + ethRoot.ethIface + ": غير متصل"
            const ip = ethRoot.ethIp !== "" ? "\n󰩟 " + ethRoot.ethIp : ""
            const method = NetworkManager.ethMethod === "manual" ? "\n󰒓 IP ثابت" : "\n󰒓 DHCP"
            return "󰈀 " + ethRoot.ethIface + ip + method
        }
    }

    

    
    onHoveredChanged: hovered ? ethTip.show() : ethTip.hide()

    onEthConnectedChanged: ethIconBounce.restart()
    

    RowLayout {
        anchors.centerIn: parent
        spacing: 7

        // ── أيقونة الإيثرنت ──
        Item {
            Layout.preferredWidth:  20
            Layout.preferredHeight: 20

            Text {
                anchors.centerIn: parent
                text:           ethRoot.ethConnected ? "󰈀" : "󰌙"
                font.pixelSize: 17
                color:          ethRoot.derivedFg
                Behavior on color { ColorAnimation { duration: 200 } }
                Behavior on text  { PropertyAnimation { duration: 80 } }

                SequentialAnimation on scale {
                    id:      ethIconBounce
                    running: false
                    NumberAnimation { to: 0.7; duration: 120; easing.type: Easing.OutCubic }
                    NumberAnimation { to: 1.0; duration: 300; easing.type: Easing.OutBack; easing.overshoot: 0.7 }
                }
            }

            // نقطة حمراء عند عدم الاتصال
            Rectangle {
                visible:      !ethRoot.ethConnected
                anchors { top: parent.top; right: parent.right }
                width: 7; height: 7; radius: 3.5
                color:        Theme.m3_error
                border.color: ethRoot.derivedBg
                border.width: 1.5
                opacity:      visible ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 200 } }

                SequentialAnimation on scale {
                    running: !ethRoot.ethConnected && ethRoot.ethIface !== ""
                    loops:   Animation.Infinite
                    NumberAnimation { to: 1.2; duration: 800; easing.type: Easing.OutQuad }
                    NumberAnimation { to: 1.0; duration: 800; easing.type: Easing.InQuad }
                }
            }
        }

        // ── فاصل + اسم الواجهة ──
        Rectangle {
            width: 1; height: 14; radius: 1
            color:   Qt.alpha(ethRoot.derivedFg, 0.25)
            visible: ethRoot.ethConnected
            opacity: ethRoot.ethConnected ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 200 } }
        }

        Text {
            id:      ethIfaceText
            visible: ethRoot.ethConnected
            opacity: ethRoot.ethConnected ? 1 : 0
            text:    ethRoot.ethIface
            font.pixelSize: 12; font.weight: Font.Medium
            color:          ethRoot.derivedFg
            Layout.maximumWidth: 80; elide: Text.ElideRight
            Behavior on opacity { NumberAnimation { duration: 220 } }
        }
    }
}