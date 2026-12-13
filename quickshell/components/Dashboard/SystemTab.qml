// SystemTab.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import QtQuick.Controls as QQC
import Quickshell
import qs.themes 1.0
import qs.services

ColumnLayout {
    id: systemRoot
    spacing: 20
    Layout.fillWidth:  true
    Layout.fillHeight: true

    // ── الرأس ──
    RowLayout {
        Layout.fillWidth:    true
        Layout.fillHeight:   false
        Layout.bottomMargin: 4

        ColumnLayout {
            spacing: 4
            Text {
                text: "النظام"
                font.pixelSize: 34; font.weight: Font.Black
                color: Theme.m3_onSurface
            }
            RowLayout {
                spacing: 8
                Text { text: "󰻠"; font.pixelSize: 15; color: Theme.m3_primary }
                Text {
                    text: "نظرة عامة على أداء الجهاز"
                    font.pixelSize: 14; font.weight: Font.Medium
                    color: Theme.m3_onSurfaceVariant; opacity: 0.8
                }
            }
        }

        Item { Layout.fillWidth: true }

        // ── كبسولة Uptime ──
        Rectangle {
            implicitWidth:  uptimeRow.implicitWidth + 32
            implicitHeight: 40; radius: 20
            color: uptimeHover.containsMouse
                   ? Theme.m3_secondaryContainer
                   : Qt.alpha(Theme.m3_secondaryContainer, 0.6)
            border.color: uptimeHover.containsMouse ? Theme.m3_secondary : "transparent"
            border.width: 1
            scale: uptimeHover.pressed ? 0.94 : 1.0
            Behavior on color        { ColorAnimation  { duration: 200 } }
            Behavior on border.color { ColorAnimation  { duration: 200 } }
            Behavior on scale        { NumberAnimation { duration: 250; easing.type: Easing.OutBack } }

            RowLayout {
                id: uptimeRow; anchors.centerIn: parent; spacing: 8
                Text { text: "󰔟"; font.pixelSize: 16; color: Theme.m3_onSecondaryContainer }
                Text {
                    text: SystemManager.uptime !== "" ? SystemManager.uptime : "..."
                    font.pixelSize: 13; font.weight: Font.Bold
                    color: Theme.m3_onSecondaryContainer
                }
            }
            MouseArea { id: uptimeHover; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor }
        }
    }

    // ── صف الدوائر ──
    RowLayout {
        Layout.fillWidth: true
        Layout.preferredHeight: systemRoot.height * 0.38
        spacing: 16

        ExpressiveCircle {
            title: "المعالج"; icon: "󰍛"
            value:          SystemManager.cpuLoad
            subText:        Math.round(SystemManager.cpuTemp) + "°C"
            extraInfo:      SystemManager.cpuName
            accentColor:    Theme.m3_primary
            containerColor: Qt.alpha(Theme.m3_primaryContainer, 0.4)
        }

        ExpressiveCircle {
            title: "الذاكرة"; icon: "󰘚"
            value:          SystemManager.ramLoad
            subText:        SystemManager.ramInfoStr
            accentColor:    Theme.m3_tertiary
            containerColor: Qt.alpha(Theme.m3_tertiaryContainer, 0.4)
        }

        ExpressiveCircle {
            title: "القرص"; icon: "󰋊"
            value:          SystemManager.diskLoad
            subText:        SystemManager.diskInfoStr
            accentColor:    "#48B0AD"
            containerColor: Qt.alpha("#48B0AD", 0.15)
        }

        ExpressiveCircle {
            title: "كرت الشاشة"; icon: "󰍹"
            value:          SystemManager.gpuLoadVal
            subText:        SystemManager.gpuTemp !== "N/A" && SystemManager.gpuTemp !== ""
                            ? SystemManager.gpuTemp : SystemManager.gpuLoad
            extraInfo:      SystemManager.gpuName
            accentColor:    "#B06548"
            containerColor: Qt.alpha("#B06548", 0.15)
        }

        ExpressiveCircle {
            title: "الشبكة"; icon: "󰛳"
            value:          SystemManager.netDownVal
            subText:        "↓ " + SystemManager.netDown
            extraInfo:      "↑ " + SystemManager.netUp
            accentColor:    Theme.m3_secondary
            containerColor: Qt.alpha(Theme.m3_secondaryContainer, 0.4)
        }
    }

    // ── صف بطاقات المعلومات ──
    RowLayout {
        Layout.fillWidth:       true
        Layout.preferredHeight: 88
        spacing: 12

        InfoCard {
            icon: "󰌢"; label: "النواة"
            value: SystemManager.kernelVersion !== "" ? SystemManager.kernelVersion : "..."
            accentColor: Theme.m3_primary
        }
        InfoCard {
            icon: "󰻠"; label: "اسم الجهاز"
            value: SystemManager.hostname !== "" ? SystemManager.hostname : "..."
            accentColor: Theme.m3_tertiary
        }
        InfoCard {
            icon: "󰘚"; label: "نظام التشغيل"
            value: SystemManager.osName !== "" ? SystemManager.osName : "..."
            accentColor: Theme.m3_secondary
        }
        InfoCard {
            icon: "󰩟"; label: "IP المحلي"
            value: SystemManager.localIp !== "" ? SystemManager.localIp : "..."
            accentColor: Theme.m3_primary
        }
    }

    // ── InfoCard ──
    component InfoCard: Rectangle {
        id: infoCard

        property string icon
        property string label
        property string value
        property color  accentColor

        Layout.fillWidth: true; Layout.fillHeight: true
        radius: 24
        color: cardHover.containsMouse
               ? Qt.alpha(Theme.m3_surfaceContainerHigh, 0.8)
               : Theme.m3_surfaceContainerLow
        border.color: cardHover.containsMouse
                      ? Qt.alpha(infoCard.accentColor, 0.3)
                      : Qt.alpha(infoCard.accentColor, 0.12)
        border.width: 1
        Behavior on color        { ColorAnimation { duration: 200 } }
        Behavior on border.color { ColorAnimation { duration: 200 } }

        scale: cardHover.pressed ? 0.94 : (cardHover.containsMouse ? 1.03 : 1.0)
        Behavior on scale { NumberAnimation { duration: 250; easing.type: Easing.OutBack; easing.overshoot: 1.5 } }

        Rectangle {
            anchors.fill: parent; anchors.margins: 1
            radius: parent.radius - 1; color: "transparent"
            border.color: Qt.alpha(Theme.m3_onSurface, 0.06); border.width: 1
        }

        layer.enabled: true
        layer.effect: MultiEffect {
            shadowEnabled: true; shadowColor: Qt.rgba(0, 0, 0, 0.08)
            shadowBlur: 0.8; shadowVerticalOffset: 3
        }

        MouseArea { id: cardHover; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.ArrowCursor }

        ColumnLayout {
            anchors.centerIn: parent
            anchors.left:     parent.left
            anchors.right:    parent.right
            anchors.margins:  16
            spacing: 6

            Rectangle {
                width: 36; height: 36; radius: 13
                Layout.alignment: Qt.AlignHCenter
                color: Qt.alpha(infoCard.accentColor, 0.12)
                scale: cardHover.containsMouse ? 1.12 : 1.0
                Behavior on scale { NumberAnimation { duration: 300; easing.type: Easing.OutBack } }
                Text { anchors.centerIn: parent; text: infoCard.icon; font.pixelSize: 17; color: infoCard.accentColor }
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: infoCard.label; font.pixelSize: 11; font.weight: Font.Medium
                color: Theme.m3_onSurfaceVariant; opacity: 0.75
            }

            Text {
                Layout.alignment:    Qt.AlignHCenter
                Layout.fillWidth:    true
                text: infoCard.value; font.pixelSize: 12; font.weight: Font.Bold
                color: Theme.m3_onSurface; elide: Text.ElideRight
                horizontalAlignment: Text.AlignHCenter
            }
        }
    }
}