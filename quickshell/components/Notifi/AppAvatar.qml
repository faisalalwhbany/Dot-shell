//AppAvatar.qml
import QtQuick
import Quickshell
import Quickshell.Widgets
import qs.themes 1.0

Item {
    id: av

    property string senderImage: ""
    property string appIcon: ""
    property real   size: 48
    property bool   morphed: false
    property color  badgeBg: Theme.m3_surfaceContainerHigh
    property var    resolve

    readonly property bool hasSender: senderImage !== ""
    readonly property bool loaded: hasSender && senderImg.status === Image.Ready

    implicitWidth:  size
    implicitHeight: size

    // الحاوية الرئيسية: تتحول من دائرة كاملة إلى Squircle معبرة
    ClippingRectangle {
        anchors.fill: parent
        radius: av.morphed ? av.size * 0.28 : av.size / 2
        color: av.loaded ? "transparent" : Qt.alpha(Theme.m3_primaryContainer, 0.45)
        layer.enabled: true
        layer.smooth: true

        Behavior on radius { NumberAnimation { duration: 240; easing.type: Easing.OutBack; easing.overshoot: 1.15 } }

        Image {
            id: senderImg
            anchors.fill: parent
            visible: av.loaded
            fillMode: Image.PreserveAspectCrop
            smooth: true
            asynchronous: true
            cache: false
            source: av.hasSender && av.resolve ? av.resolve(av.senderImage) : ""
        }

        Image {
            anchors.fill: parent
            anchors.margins: av.size * 0.22
            visible: !av.loaded
            fillMode: Image.PreserveAspectFit
            smooth: true
            source: av.resolve ? av.resolve(av.appIcon) : ""
            onStatusChanged: if (status === Image.Error) source = Quickshell.iconPath("dialog-information", "")
        }
    }

    // شارة التطبيق السفلية المصغرة عند وجود صورة مرسل
    Rectangle {
        visible: av.loaded
        anchors.left: parent.left
        anchors.bottom: parent.bottom
        anchors.leftMargin: -3
        anchors.bottomMargin: -3
        width: av.size * 0.48
        height: width
        radius: width / 2
        color: av.badgeBg

        ClippingRectangle {
            anchors.fill: parent
            anchors.margins: 2.5
            radius: width / 2
            color: Theme.m3_surfaceContainerHighest
            layer.enabled: true
            layer.smooth: true

            Image {
                anchors.fill: parent
                anchors.margins: 2
                fillMode: Image.PreserveAspectFit
                smooth: true
                source: av.resolve ? av.resolve(av.appIcon) : ""
            }
        }
    }
}