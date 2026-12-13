import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import qs.themes 1.0

Rectangle {
    id: root
    Layout.fillWidth: true

    property bool   active: false
    property bool   menuOpen: false
    property string icon: ""
    property string title: ""
    property string subtitle: ""
    property string subtitleOff: "Off"
    property string menuIconOpen: "󰅃"
    property string menuIconClosed: "󰅀"
    property bool showLabel: true
    property bool largeSize: false

    signal toggled(bool active)
    signal menuClicked()

    Layout.preferredHeight: largeSize ? 80 : 64
    Behavior on Layout.preferredHeight {
        NumberAnimation { duration: 250; easing.type: Easing.OutCubic }
    }

    radius: largeSize ? 24 : 20
    Behavior on radius {
        NumberAnimation { duration: 250; easing.type: Easing.OutCubic }
    }

    color: active ? Theme.m3_primary : Theme.m3_surfaceContainerHigh
    Behavior on color { ColorAnimation { duration: 300; easing.type: Easing.OutCubic } }

    scale: (toggleArea.pressed || menuArea.pressed) ? 0.97
         : (toggleArea.containsMouse || menuArea.containsMouse) ? 1.01
         : 1.0
    Behavior on scale { NumberAnimation { duration: 150; easing.type: Easing.OutBack } }

    layer.enabled: true
    layer.effect: MultiEffect {
        shadowEnabled: true
        shadowOpacity: root.active ? 0.25 : 0.05
        shadowBlur: 0.4
        shadowVerticalOffset: 3
    }

    RowLayout {
        anchors.fill: parent
        spacing: 0

        MouseArea {
            id: toggleArea
            Layout.fillWidth: true
            Layout.fillHeight: true
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.toggled(!root.active)
            clip: true

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: root.active ? 24 : 20
                anchors.rightMargin: 12
                spacing: largeSize ? 18 : 16

                Behavior on anchors.leftMargin {
                    NumberAnimation { duration: 300; easing.type: Easing.OutBack }
                }

                Text {
                    text: root.icon
                    font.pixelSize: largeSize ? 28 : 22
                    color: root.active ? Theme.m3_onPrimary : Theme.m3_onSurface
                    verticalAlignment: Text.AlignVCenter

                    Behavior on font.pixelSize {
                        NumberAnimation { duration: 200; easing.type: Easing.OutCubic }
                    }
                    Behavior on color { ColorAnimation { duration: 250 } }
                }

                ColumnLayout {
                    spacing: 2
                    visible: root.showLabel
                    opacity: root.showLabel ? 1.0 : 0.0
                    Layout.fillWidth: true

                    Behavior on opacity {
                        NumberAnimation { duration: 200; easing.type: Easing.OutCubic }
                    }

                    HoverMarqueeText {
                        Layout.fillWidth: true
                        text: root.title
                        textColor: root.active ? Theme.m3_onPrimary : Theme.m3_onSurface
                        fontPixelSize: root.largeSize ? 14 : 13
                        fontWeight: Font.Bold
                        hoverActive: toggleArea.containsMouse
                    }

                    HoverMarqueeText {
                        Layout.fillWidth: true
                        Layout.preferredWidth: 140
                        text: root.active ? root.subtitle : root.subtitleOff
                        textColor: root.active ? Theme.m3_onPrimary : Theme.m3_onSurfaceVariant
                        fontPixelSize: root.largeSize ? 12 : 11
                        hoverActive: toggleArea.containsMouse
                        inactiveOpacity: 0.85
                        pauseStart: 750
                        pauseEnd: 500
                    }
                }
            }

            Rectangle {
                anchors.fill: parent
                radius: root.radius
                color: "white"
                opacity: toggleArea.pressed ? 0.08 : 0
                Behavior on opacity { NumberAnimation { duration: 150 } }
            }
        }

        Rectangle {
            Layout.preferredWidth: 1
            Layout.preferredHeight: 28
            color: root.active ? Theme.m3_onPrimary : Theme.m3_outlineVariant
            opacity: 0.2
        }

        Item {
            Layout.preferredWidth: root.showLabel ? 56 : 40
            Layout.fillHeight: true

            Behavior on Layout.preferredWidth {
                NumberAnimation { duration: 250; easing.type: Easing.OutCubic }
            }

            Text {
                id: menuIconLabel
                anchors.centerIn: parent
                text: root.menuOpen ? root.menuIconOpen : root.menuIconClosed
                font.pixelSize: largeSize ? 20 : 18
                color: root.active ? Theme.m3_onPrimary : Theme.m3_onSurface

                Behavior on font.pixelSize {
                    NumberAnimation { duration: 200; easing.type: Easing.OutCubic }
                }

                Behavior on text {
                    SequentialAnimation {
                        NumberAnimation {
                            target: menuIconLabel
                            property: "opacity"
                            to: 0
                            duration: 60
                        }
                        PropertyAction {
                            target: menuIconLabel
                            property: "text"
                        }
                        NumberAnimation {
                            target: menuIconLabel
                            property: "opacity"
                            to: 1
                            duration: 60
                        }
                    }
                }
            }

            MouseArea {
                id: menuArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.menuClicked()

                Rectangle {
                    anchors.fill: parent
                    anchors.margins: 4
                    radius: 12
                    color: root.active ? "white" : Theme.m3_onSurface
                    opacity: menuArea.pressed ? 0.15 : (menuArea.containsMouse ? 0.05 : 0)
                    Behavior on opacity { NumberAnimation { duration: 150 } }
                }
            }
        }
    }
}