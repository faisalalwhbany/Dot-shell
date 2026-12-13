import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell.Widgets
import Quickshell
import Quickshell.Io
import qs.themes 1.0
import qs.services
import qs.modules

WidgetCard {
    id: musicRoot

    radius: 12
    backgroundStyle: "solid"
    solidColor: Theme.m3_surfaceContainer
    accentColor: Theme.m3_outlineVariant
    borderOpacity: 0.20
    innerBorder: false

    readonly property real rawProgress: (MusicService.duration > 0)
        ? Math.min(1.0, MusicService.position / MusicService.duration)
        : 0.0
    property real animatedProgress: rawProgress
    Behavior on animatedProgress { NumberAnimation { duration: 500; easing.type: Easing.Linear } }

    Timer {
        id: positionUpdateTimer
        interval: 500
        running: MusicService.isPlaying
        repeat: true
        onTriggered: MusicService.syncPosition()
    }

    Timer {
        id: rotationTimer
        property real angle: 0
        interval: 16
        repeat: true
        running: MusicService.isPlaying
        onTriggered: angle = (angle + 0.5) % 360
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 15
        spacing: 12

        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: width
            Layout.alignment: Qt.AlignHCenter

            CircularProgressRing {
                anchors.fill: parent
                progress: musicRoot.animatedProgress
            }

            Item {
                id: rotatingContainer
                anchors.fill: parent
                anchors.margins: 8
                rotation: rotationTimer.angle

                Behavior on rotation {
                    RotationAnimation { duration: 16; direction: RotationAnimation.Clockwise }
                }

                ClippingRectangle {
                    id: artContainer
                    anchors.fill: parent
                    radius: width / 2
                    color: Theme.m3_surfaceContainerHigh

                    layer.enabled: true
                    layer.effect: MultiEffect {
                        shadowEnabled: true
                        shadowBlur: 0.8
                        shadowVerticalOffset: 4
                        shadowColor: Qt.rgba(0, 0, 0, 0.3)
                    }

                    Image {
                        anchors.fill: parent
                        fillMode: Image.PreserveAspectCrop
                        source: MusicService.artUrl !== ""
                            ? MusicService.artUrl
                            : "https://img.icons8.com/m_sharp/200/FFFFFF/music.png"
                        opacity: source.toString().includes("icons8") ? 0.7 : 1.0
                        asynchronous: false
                        Behavior on opacity { NumberAnimation { duration: 400 } }
                    }

                    Rectangle {
                        anchors.fill: parent
                        radius: width / 2
                        color: "transparent"
                        border.width: 1
                        border.color: Qt.alpha(Theme.m3_onSurface, 0.1)
                    }
                }
            }

            SequentialAnimation {
                running: MusicService.isPlaying
                loops: Animation.Infinite
                NumberAnimation {
                    target: rotatingContainer
                    property: "scale"
                    from: 1.0
                    to: 0.96
                    duration: 2000
                    easing.type: Easing.InOutSine
                }
                NumberAnimation {
                    target: rotatingContainer
                    property: "scale"
                    from: 0.96
                    to: 1.0
                    duration: 2000
                    easing.type: Easing.InOutSine
                }
            }

            Rectangle {
                anchors.centerIn: parent
                visible: MusicService.duration > 0
                width: timeCol.implicitWidth + 16
                height: timeCol.implicitHeight + 8
                radius: height / 2
                color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.85)
                border.color: Qt.alpha(Theme.m3_outlineVariant, 0.2)
                border.width: 1

                ColumnLayout {
                    id: timeCol
                    anchors.centerIn: parent
                    spacing: -1

                    Text {
                        text: formatTime(MusicService.position)
                        font.pixelSize: 11
                        font.weight: Font.Bold
                        color: Theme.m3_primary
                        Layout.alignment: Qt.AlignHCenter
                    }

                    Text {
                        text: formatTime(MusicService.duration)
                        font.pixelSize: 9
                        font.weight: Font.Medium
                        color: Theme.m3_onSurfaceVariant
                        Layout.alignment: Qt.AlignHCenter
                    }
                }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2

            Text {
                text: MusicService.title !== "" ? MusicService.title : "لا يوجد تشغيل"
                font.pixelSize: 13
                font.weight: Font.Black
                color: Theme.m3_onSurface
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight
            }

            Text {
                text: MusicService.artist !== "" ? MusicService.artist : "—"
                font.pixelSize: 10
                color: Theme.m3_onSurfaceVariant
                opacity: 0.8
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignHCenter
            spacing: 15

            MediaIconButton {
                icon: "󰒮"
                size: 32
                iconSize: 18
                enabled: MusicService.canPrev
                onClicked: MusicService.previous()
            }

            Rectangle {
                id: playBtn
                width: 38
                height: 38
                radius: MusicService.isPlaying ? 12 : 19
                color: Theme.m3_primaryContainer
                clip: true
                opacity: MusicService.canToggle ? 1.0 : 0.45

                Behavior on radius {
                    NumberAnimation { duration: 350; easing.type: Easing.OutBack; easing.overshoot: 1.5 }
                }

                scale: playMouse.pressed ? 0.85 : (playMouse.containsMouse ? 1.08 : 1.0)
                Behavior on scale {
                    NumberAnimation { duration: 300; easing.type: Easing.OutBack; easing.overshoot: 2.0 }
                }

                Rectangle {
                    anchors.fill: parent
                    radius: parent.radius
                    color: Qt.alpha(Theme.m3_onPrimaryContainer, playMouse.pressed ? 0.12 : (playMouse.containsMouse ? 0.08 : 0.0))
                    Behavior on color { ColorAnimation { duration: 150 } }
                }

                Text {
                    id: playIcon
                    anchors.centerIn: parent
                    text: MusicService.isPlaying ? "󰏤" : "󰐊"
                    font.pixelSize: 22
                    color: Theme.m3_onPrimaryContainer
                    anchors.horizontalCenterOffset: text === "󰐊" ? 2 : 0

                    Behavior on text {
                        SequentialAnimation {
                            NumberAnimation { target: playIcon; property: "scale"; to: 0.3; duration: 120; easing.type: Easing.InBack }
                            PropertyAction { }
                            NumberAnimation { target: playIcon; property: "scale"; to: 1.0; duration: 300; easing.type: Easing.OutBack; easing.overshoot: 2.5 }
                        }
                    }
                }

                MouseArea {
                    id: playMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    enabled: MusicService.canToggle
                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: MusicService.togglePlay()
                }
            }

            MediaIconButton {
                icon: "󰒭"
                size: 32
                iconSize: 18
                enabled: MusicService.canNext
                onClicked: MusicService.next()
            }
        }
    }

    function formatTime(seconds) {
        if (!seconds || isNaN(seconds) || seconds < 0)
            return "0:00"
        let mins = Math.floor(seconds / 60)
        let secs = Math.floor(seconds % 60)
        return mins + ":" + (secs < 10 ? "0" : "") + secs
    }

    component MediaIconButton: Rectangle {
        id: btnRoot
        property string icon: ""
        property int size: 32
        property int iconSize: 18
        signal clicked()

        width: size
        height: size
        radius: size / 2
        color: "transparent"
        opacity: enabled ? 1.0 : 0.35

        scale: btnMouse.pressed ? 0.85 : (btnMouse.containsMouse ? 1.08 : 1.0)
        Behavior on scale {
            NumberAnimation { duration: 300; easing.type: Easing.OutBack; easing.overshoot: 2.0 }
        }

        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            color: Qt.alpha(Theme.m3_onSurfaceVariant, btnMouse.pressed ? 0.12 : (btnMouse.containsMouse ? 0.08 : 0.0))
            Behavior on color { ColorAnimation { duration: 150 } }
        }

        Text {
            anchors.centerIn: parent
            text: btnRoot.icon
            font.pixelSize: btnRoot.iconSize
            color: btnMouse.pressed ? Theme.m3_primary : Theme.m3_onSurface
            Behavior on color { ColorAnimation { duration: 150 } }
        }

        MouseArea {
            id: btnMouse
            anchors.fill: parent
            enabled: btnRoot.enabled
            hoverEnabled: true
            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: btnRoot.clicked()
        }
    }
}