import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell.Widgets
import Quickshell.Io
import Quickshell.Services.Mpris
import qs.themes 1.0
import qs.services
import qs.modules

ClippingRectangle {
    id: mediaRoot

    readonly property bool isPlaying: MusicService.isPlaying
    readonly property real progress: (MusicService.duration > 0)
        ? Math.max(0, Math.min(1, MusicService.position / MusicService.duration))
        : 0

    implicitWidth: MusicService.activePlayer
        ? artContainer.width + textCol.implicitWidth + controlsRow.implicitWidth + 36
        : 0
    height: 36
    radius: height / 2

    visible: MusicService.activePlayer !== null
    clip: true

    color: Qt.alpha(Theme.m3_surfaceContainerHigh, 0.92)
    border.color: Qt.alpha(Theme.m3_outline, 0.12)
    border.width: 1

    layer.enabled: true
    layer.effect: MultiEffect {
        shadowEnabled: true
        shadowBlur: 0.6
        shadowVerticalOffset: 2
        shadowColor: Qt.rgba(0, 0, 0, 0.15)
    }

    Image {
        anchors.fill: parent
        source: MusicService.artUrl
        fillMode: Image.PreserveAspectCrop
        opacity: 0.20
        visible: MusicService.artUrl !== ""
        asynchronous: false
    }

    Behavior on implicitWidth {
        NumberAnimation { duration: 420; easing.type: Easing.OutBack; easing.overshoot: 0.3 }
    }

    Timer {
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
        onTriggered: angle = (angle + 0.6) % 360
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 6
        anchors.rightMargin: 12
        spacing: 12

        Item {
            id: artContainer
            width: 34
            height: 34
            Layout.alignment: Qt.AlignVCenter

            scale: artMouse.pressed ? 0.92 : 1.0
            Behavior on scale { NumberAnimation { duration: 150; easing.type: Easing.OutBack } }

            CircularProgressRing {
                anchors.fill: parent
                progress: mediaRoot.progress
                strokeWidth: 2
                strokeMargin: 1
                trackColor: Qt.alpha(Theme.m3_onSurface, 0.1)
                ringColor: Theme.m3_primary
                gapMultiplier: 1.5
            }

            ClippingRectangle {
                anchors.centerIn: parent
                width: 26
                height: 26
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
                        source: MusicService.artUrl
                        fillMode: Image.PreserveAspectCrop
                        visible: MusicService.artUrl !== ""
                        asynchronous: false

                        layer.enabled: true
                        layer.effect: MultiEffect {
                            maskEnabled: true
                            maskSource: ShaderEffectSource {
                                sourceItem: Rectangle {
                                    width: 26
                                    height: 26
                                    radius: 13
                                }
                            }
                        }
                    }
                }

                Text {
                    anchors.centerIn: parent
                    visible: MusicService.artUrl === ""
                    text: "󰝚"
                    font.pixelSize: 11
                    color: Qt.alpha(Theme.m3_onSurface, 0.4)
                }

                Rectangle {
                    anchors.centerIn: parent
                    width: 6
                    height: 6
                    radius: 3
                    color: Theme.m3_surfaceContainerHigh
                    border.color: Qt.alpha(Theme.m3_outline, 0.2)
                    border.width: 1
                    visible: MusicService.artUrl !== ""
                }
            }

            Rectangle {
                anchors.fill: parent
                radius: width / 2
                color: "transparent"
                border.color: Qt.alpha(Theme.m3_primary, 0.20)
                border.width: 1.5
                visible: mediaRoot.isPlaying

                SequentialAnimation on scale {
                    running: mediaRoot.isPlaying
                    loops: Animation.Infinite
                    NumberAnimation { to: 1.25; duration: 900; easing.type: Easing.OutSine }
                    NumberAnimation { to: 1.00; duration: 900; easing.type: Easing.InSine }
                }

                SequentialAnimation on opacity {
                    running: mediaRoot.isPlaying
                    loops: Animation.Infinite
                    NumberAnimation { to: 0.0; duration: 900; easing.type: Easing.OutSine }
                    NumberAnimation { to: 1.0; duration: 900; easing.type: Easing.InSine }
                }
            }

            MouseArea {
                id: artMouse
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    if (typeof mainDashboard !== "undefined" && mainDashboard) {
                        mainDashboard.currentTab = 3
                        if (!mainDashboard.isOpen) {
                            if (typeof mainDashboard.open === "function")
                                mainDashboard.open()
                            else
                                mainDashboard.toggle()
                        }
                    }
                }
            }
        }

        Column {
            id: textCol
            Layout.fillWidth: true
            Layout.minimumWidth: 80
            Layout.maximumWidth: 160
            spacing: 2
            Layout.alignment: Qt.AlignVCenter

            opacity: (titleMouse.pressed || artistMouse.pressed) ? 0.6 : 1.0
            Behavior on opacity { NumberAnimation { duration: 150 } }

            Text {
                text: MusicService.title !== "" ? MusicService.title : "—"
                color: Theme.m3_onSurface
                font.pixelSize: 12
                font.weight: Font.DemiBold
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight

                Behavior on text {
                    SequentialAnimation {
                        NumberAnimation { target: textCol; property: "opacity"; to: 0; duration: 100 }
                        PropertyAction { }
                        NumberAnimation { target: textCol; property: "opacity"; to: 1.0; duration: 180 }
                    }
                }

                MouseArea {
                    id: titleMouse
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (typeof mainDashboard !== "undefined" && mainDashboard) {
                            mainDashboard.currentTab = 3
                            if (!mainDashboard.isOpen) {
                                if (typeof mainDashboard.open === "function")
                                    mainDashboard.open()
                                else
                                    mainDashboard.toggle()
                            }
                        }
                    }
                }
            }

            Text {
                text: MusicService.artist
                color: Qt.alpha(Theme.m3_onSurface, 0.6)
                font.pixelSize: 10
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight
                visible: text !== ""

                MouseArea {
                    id: artistMouse
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (typeof mainDashboard !== "undefined" && mainDashboard) {
                            mainDashboard.currentTab = 3
                            if (!mainDashboard.isOpen) {
                                if (typeof mainDashboard.open === "function")
                                    mainDashboard.open()
                                else
                                    mainDashboard.toggle()
                            }
                        }
                    }
                }
            }
        }

        Row {
            id: controlsRow
            spacing: 4
            Layout.alignment: Qt.AlignVCenter

            BarIconButton {
                icon: "󰒮"
                size: 14
                enabled: MusicService.canPrev
                onClicked: MusicService.previous()
            }

            Rectangle {
                width: 28
                height: 28
                radius: 14
                color: Qt.alpha(Theme.m3_primaryContainer, 0.85)
                border.color: Qt.alpha(Theme.m3_primary, 0.15)
                border.width: 1
                opacity: MusicService.canToggle ? 1.0 : 0.45

                scale: playBtnArea.pressed ? 0.88 : 1.0
                Behavior on scale { NumberAnimation { duration: 130; easing.type: Easing.OutBack } }

                Rectangle {
                    anchors.fill: parent
                    radius: parent.radius
                    color: Qt.alpha(Theme.m3_onPrimaryContainer, playBtnArea.containsMouse ? 0.08 : 0.0)
                    Behavior on color { ColorAnimation { duration: 150 } }
                }

                Text {
                    id: playIcon
                    anchors.centerIn: parent
                    text: mediaRoot.isPlaying ? "󰏤" : "󰐊"
                    font.pixelSize: 15
                    color: Theme.m3_onPrimaryContainer

                    Behavior on text {
                        SequentialAnimation {
                            NumberAnimation { target: playIcon; property: "scale"; to: 0.7; duration: 80 }
                            PropertyAction { }
                            NumberAnimation { target: playIcon; property: "scale"; to: 1.0; duration: 150; easing.type: Easing.OutBack }
                        }
                    }
                }

                MouseArea {
                    id: playBtnArea
                    anchors.fill: parent
                    hoverEnabled: true
                    enabled: MusicService.canToggle
                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: MusicService.togglePlay()
                }
            }

            BarIconButton {
                icon: "󰒭"
                size: 14
                enabled: MusicService.canNext
                onClicked: MusicService.next()
            }
        }
    }

    component BarIconButton: Rectangle {
        id: btnRoot
        property string icon: ""
        property int size: 13
        signal clicked()

        width: 26
        height: 26
        radius: 13
        color: btnMouse.containsMouse ? Qt.alpha(Theme.m3_onSurface, 0.08) : "transparent"
        opacity: enabled ? 1.0 : 0.35
        Behavior on color { ColorAnimation { duration: 150 } }

        scale: btnMouse.pressed ? 0.85 : 1.0
        Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutBack } }

        Text {
            anchors.centerIn: parent
            text: btnRoot.icon
            font.pixelSize: btnRoot.size
            color: btnMouse.containsMouse ? Theme.m3_onSurface : Qt.alpha(Theme.m3_onSurface, 0.6)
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