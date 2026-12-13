//MediaArtRing.qml
import QtQuick
import QtQuick.Effects
import Quickshell.Widgets
import qs.themes 1.0
import qs.modules

Item {
    id: root

    property real size: 34
    property real progress: 0
    property bool isPlaying: false
    // ✅ الإصلاح: string بدل url — قيمة url الفارغة "" تُحلَّل تلقائياً
    // كرابط نسبي لمجلد المكوّن (base URL) وليست "" فعلاً، فتفشل كل
    // مقارنة (artUrl === "") إلى الأبد وتظهر Image فارغة بدل الأيقونة البديلة.
    property string artUrl: ""
    property color ringColor: Theme.m3_primary
    property color trackColor: Qt.alpha(Theme.m3_onSurface, 0.1)
    property real strokeWidth: 2
    property real strokeMargin: 1
    property real gapMultiplier: 1.5
    property bool showHalo: true
    property bool interactive: false
    signal clicked()

    implicitWidth: size
    implicitHeight: size

    scale: (root.interactive && artMouse.pressed) ? 0.92 : 1.0
    Behavior on scale { NumberAnimation { duration: 150; easing.type: Easing.OutBack } }

    CircularProgressRing {
        anchors.fill: parent
        progress: root.progress
        strokeWidth: root.strokeWidth
        strokeMargin: root.strokeMargin
        trackColor: root.trackColor
        ringColor: root.ringColor
        gapMultiplier: root.gapMultiplier
    }

    Timer {
        id: rotationTimer
        property real angle: 0
        interval: 16
        repeat: true
        running: root.isPlaying
        onTriggered: angle = (angle + 0.6) % 360
    }

    ClippingRectangle {
        id: artClip
        anchors.centerIn: parent
        width: Math.max(4, root.size - (root.strokeWidth + root.strokeMargin) * 4)
        height: width
        radius: width / 2
        color: Theme.m3_surfaceContainerLow

        Item {
            id: artRotating
            anchors.fill: parent
            rotation: rotationTimer.angle

            Behavior on rotation {
                RotationAnimation { duration: 16; direction: RotationAnimation.Clockwise }
            }

            Image {
                id: artImg
                anchors.fill: parent
                source: root.artUrl
                fillMode: Image.PreserveAspectCrop
                visible: root.artUrl !== ""
                asynchronous: false
                cache: true

                layer.enabled: true
                layer.effect: MultiEffect {
                    maskEnabled: true
                    maskSource: ShaderEffectSource {
                        sourceItem: Rectangle {
                            width: artClip.width
                            height: artClip.height
                            radius: width / 2
                        }
                    }
                }
            }
        }

        Text {
            anchors.centerIn: parent
            visible: root.artUrl === ""
            text: "󰝚"
            font.pixelSize: root.size * 0.32
            color: Qt.alpha(Theme.m3_onSurface, 0.4)
        }

        Rectangle {
            anchors.centerIn: parent
            width: 6; height: 6; radius: 3
            color: Theme.m3_surfaceContainerHigh
            border.color: Qt.alpha(Theme.m3_outline, 0.2)
            border.width: 1
            visible: root.artUrl !== ""
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: "transparent"
        border.color: Qt.alpha(root.ringColor, 0.20)
        border.width: 1.5
        visible: root.showHalo && root.isPlaying

        SequentialAnimation on scale {
            running: root.showHalo && root.isPlaying
            loops: Animation.Infinite
            NumberAnimation { to: 1.25; duration: 900; easing.type: Easing.OutSine }
            NumberAnimation { to: 1.00; duration: 900; easing.type: Easing.InSine }
        }
        SequentialAnimation on opacity {
            running: root.showHalo && root.isPlaying
            loops: Animation.Infinite
            NumberAnimation { to: 0.0; duration: 900; easing.type: Easing.OutSine }
            NumberAnimation { to: 1.0; duration: 900; easing.type: Easing.InSine }
        }
    }

    MouseArea {
        id: artMouse
        anchors.fill: parent
        enabled: root.interactive
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}