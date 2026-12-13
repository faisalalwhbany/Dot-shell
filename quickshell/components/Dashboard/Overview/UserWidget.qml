import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell.Widgets
import Quickshell
import Quickshell.Io
import qs.themes 1.0

WidgetCard {
    id: userRoot

    radius:             20
    implicitHeight:     88
    backgroundStyle:    "accentGradient"
    accentColor:        Theme.m3_primary
    accentOpacityStart: 0.45
    accentOpacityEnd:   0.25
    borderOpacity:      0.15

    property string username: "USER"
    property string uptime:   "0h 0m"

    /*Item {
        anchors.fill: parent; opacity: 0.4
        Rectangle {
            id: blob1; width: 120; height: 120; radius: 60
            x: parent.width - 80; y: -30; color: Theme.m3_primary
            layer.enabled: true
            layer.effect: MultiEffect { blurEnabled: true; blur: 1.0 }
            SequentialAnimation on x { loops: Animation.Infinite
                NumberAnimation { to: parent.width - 120; duration: 8000; easing.type: Easing.InOutSine }
                NumberAnimation { to: parent.width - 80;  duration: 8000; easing.type: Easing.InOutSine }
            }
        }
        Rectangle {
            id: blob2; width: 90; height: 90; radius: 45
            x: parent.width - 160; y: 40
            color: Theme.m3_tertiary !== undefined ? Theme.m3_tertiary : Theme.m3_secondary
            layer.enabled: true
            layer.effect: MultiEffect { blurEnabled: true; blur: 1.0 }
            SequentialAnimation on y { loops: Animation.Infinite
                NumberAnimation { to: 10; duration: 6000; easing.type: Easing.InOutSine }
                NumberAnimation { to: 40; duration: 6000; easing.type: Easing.InOutSine }
            }
        }
    }*/

    Process {
        id: userProc; command: ["whoami"]; running: true
        stdout: StdioCollector { onStreamFinished: userRoot.username = text.trim().toUpperCase() }
    }
    Process {
        id: uptimeProc
        command: ["sh", "-c", "uptime -p | sed 's/up //; s/ hours,/h/; s/ hour,/h/; s/ minutes/m/; s/ minute/m/'"]
        stdout: StdioCollector { onStreamFinished: userRoot.uptime = text.trim() }
    }
    Timer {
        interval: 60000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: { uptimeProc.running = false; uptimeProc.running = true }
    }

    RowLayout {
        anchors.fill: parent; anchors.margins: 14; spacing: 16

        Item {
            width: 58; height: 58; Layout.alignment: Qt.AlignVCenter
            Rectangle {
                anchors.centerIn: parent; width: 68; height: 68; radius: 34
                color: "transparent"
                border.color: Qt.alpha(Theme.m3_primary, 0.3); border.width: 1
                SequentialAnimation on scale { loops: Animation.Infinite
                    NumberAnimation { from: 0.95; to: 1.05; duration: 2000; easing.type: Easing.InOutSine }
                    NumberAnimation { from: 1.05; to: 0.95; duration: 2000; easing.type: Easing.InOutSine }
                }
                SequentialAnimation on opacity { loops: Animation.Infinite
                    NumberAnimation { from: 0.8; to: 0.1; duration: 2000; easing.type: Easing.InOutSine }
                    NumberAnimation { from: 0.1; to: 0.8; duration: 2000; easing.type: Easing.InOutSine }
                }
            }
            Rectangle {
                anchors.centerIn: parent; width: 62; height: 62; radius: 31
                color: "transparent"; border.width: 2.5; border.color: Theme.m3_primary
                layer.enabled: true
                layer.effect: MultiEffect {
                    shadowEnabled: true; shadowColor: Qt.alpha(Theme.m3_primary, 0.40)
                    shadowBlur: 0.8; shadowVerticalOffset: 2
                }
            }
            ClippingRectangle {
                anchors.centerIn: parent; width: 56; height: 56; radius: 28
                color: Theme.m3_primaryContainer; clip: true
                Image {
                    id: userImage; anchors.fill: parent
                    source: "file://" + Quickshell.env("HOME") + "/.face"
                    fillMode: Image.PreserveAspectCrop; asynchronous: false
                }
                Text {
                    anchors.centerIn: parent; text: userRoot.username.charAt(0)
                    font.pixelSize: 24; font.weight: Font.Black
                    color: Theme.m3_onPrimaryContainer
                    visible: userImage.status !== Image.Ready
                }
            }
            Rectangle {
                anchors.bottom: parent.bottom; anchors.right: parent.right
                anchors.bottomMargin: 1; anchors.rightMargin: 1
                width: 14; height: 14; radius: 7
                color: "#A3BE8C"
                border.color: Theme.m3_surfaceContainer; border.width: 2.5
                SequentialAnimation on color { loops: Animation.Infinite
                    ColorAnimation { to: "#8FBCBB"; duration: 1500; easing.type: Easing.InOutSine }
                    ColorAnimation { to: "#A3BE8C"; duration: 1500; easing.type: Easing.InOutSine }
                }
            }
        }

        ColumnLayout {
            spacing: 2; Layout.fillWidth: true; Layout.alignment: Qt.AlignVCenter
            Text { text: "WELCOME BACK"; font.pixelSize: 10; font.weight: Font.Bold; font.letterSpacing: 1.5; color: Qt.alpha(Theme.m3_onPrimaryContainer, 0.7) }
            Text { text: userRoot.username; font.pixelSize: 20; font.weight: Font.Black; color: Theme.m3_onSurface; Layout.fillWidth: true; elide: Text.ElideRight }
            Item { Layout.preferredHeight: 2 }
            Rectangle {
                height: 22; radius: 11; implicitWidth: uptimeRow.implicitWidth + 16
                color: Qt.alpha(Theme.m3_secondaryContainer, 0.5)
                border.color: Qt.alpha(Theme.m3_secondary, 0.15); border.width: 1
                RowLayout {
                    id: uptimeRow; anchors.centerIn: parent; spacing: 6
                    Text { text: "󱘖"; font.pixelSize: 11; color: Theme.m3_secondary }
                    Text { text: userRoot.uptime; font.pixelSize: 10; font.weight: Font.DemiBold; color: Theme.m3_onSecondaryContainer }
                }
            }
        }
    }
}