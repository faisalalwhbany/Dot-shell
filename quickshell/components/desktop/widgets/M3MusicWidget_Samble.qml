// M3MusicWidget.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Mpris
import qs.themes 1.0
import qs.modules
import qs.services

M3WidgetSurface {
    id: root
    width: 540
    height: 176

    readonly property bool hasPlayer: MusicService.activePlayer !== null
    readonly property bool isPlaying: MusicService.isPlaying
    readonly property string title: MusicService.title
    readonly property string artist: MusicService.artist
    readonly property string album: MusicService.album
    readonly property string identity: MusicService.identity
    readonly property string artUrl: MusicService.artUrl
    readonly property real position: MusicService.position
    readonly property real length: MusicService.duration
    readonly property bool canPrev: MusicService.canPrev
    readonly property bool canNext: MusicService.canNext
    readonly property bool canPlayToggle: MusicService.canToggle
    readonly property bool shuffle: MusicService.shuffle
    readonly property var loopState: MusicService.loopState

    readonly property color accentColor: isPlaying ? Theme.m3_primaryContainer : Theme.m3_secondaryContainer
    readonly property color onAccentColor: isPlaying ? Theme.m3_onPrimaryContainer : Theme.m3_onSecondaryContainer

    Binding {
        target: CavaService
        property: "running"
        value: root.isPlaying
    }

    Timer {
        interval: 1000
        running: root.hasPlayer
        repeat: true
        onTriggered: MusicService.syncPosition()
    }

    Image {
        anchors.fill: parent
        source: root.artUrl
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        visible: root.artUrl.length > 0
        opacity: 0.20
    }

    Rectangle {
        anchors.fill: parent
        radius: parent.radius
        gradient: Gradient {
            orientation: Gradient.Vertical
            GradientStop { position: 0.0; color: Qt.alpha(root.accentColor, 0.18) }
            GradientStop { position: 0.45; color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.14) }
            GradientStop { position: 1.0; color: Qt.alpha(Theme.m3_surfaceContainer, 0.32) }
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: parent.radius
        color: "transparent"
        border.width: 1
        border.color: Qt.alpha("white", 0.05)
    }

    Item {
        anchors.fill: parent
        visible: !root.hasPlayer

        RowLayout {
            anchors.fill: parent
            anchors.margins: 22
            spacing: 18

            Rectangle {
                Layout.preferredWidth: 132
                Layout.fillHeight: true
                radius: 28
                color: Qt.alpha(Theme.m3_surfaceContainerHigh, 0.88)
                border.width: 1
                border.color: Qt.alpha(Theme.m3_outlineVariant, 0.18)

                ColumnLayout {
                    anchors.centerIn: parent
                    spacing: 8

                    Text {
                        text: "󰎆"
                        font.pixelSize: 34
                        color: Qt.alpha(Theme.m3_primary, 0.72)
                        Layout.alignment: Qt.AlignHCenter
                    }

                    Text {
                        text: "لا يوجد تشغيل"
                        font.pixelSize: 11
                        font.weight: Font.DemiBold
                        color: Theme.m3_onSurfaceVariant
                        Layout.alignment: Qt.AlignHCenter
                    }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 8

                Item { Layout.fillHeight: true }

                Text {
                    text: "مشغل الوسائط"
                    font.pixelSize: 22
                    font.weight: Font.Black
                    color: Theme.m3_onSurface
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignRight
                }

                Text {
                    text: "ابدأ تشغيل أي مقطع موسيقي لتظهر بيانات الأغنية والتحكم السريع هنا"
                    font.pixelSize: 13
                    font.weight: Font.Medium
                    color: Qt.alpha(Theme.m3_onSurface, 0.62)
                    wrapMode: Text.WordWrap
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignRight
                }

                Item { Layout.fillHeight: true }
            }
        }
    }

    Item {
        anchors.fill: parent
        visible: root.hasPlayer

        RowLayout {
            anchors.fill: parent
            anchors.margins: 18
            spacing: 16

            ClippingRectangle {
                Layout.preferredWidth: 138
                Layout.fillHeight: true
                radius: 30
                color: Qt.alpha(root.accentColor, 0.78)
                border.width: 1
                border.color: Qt.alpha(root.onAccentColor, 0.12)
                clip: true

                Image {
                    id: artImage
                    anchors.fill: parent
                    source: root.artUrl
                    fillMode: Image.PreserveAspectCrop
                    smooth: true
                    asynchronous: true
                    visible: root.artUrl.length > 0 && status === Image.Ready
                }

                Rectangle {
                    anchors.fill: parent
                    visible: artImage.visible
                    gradient: Gradient {
                        orientation: Gradient.Vertical
                        GradientStop { position: 0.0; color: "transparent" }
                        GradientStop { position: 1.0; color: Qt.alpha("#000000", 0.20) }
                    }
                }

                Rectangle {
                    anchors.fill: parent
                    visible: artImage.visible
                    color: "transparent"
                    border.width: 1
                    border.color: Qt.alpha("white", 0.08)
                }

                ColumnLayout {
                    anchors.centerIn: parent
                    spacing: 7
                    visible: !artImage.visible

                    Text {
                        text: root.isPlaying ? "󰐊" : "󰓛"
                        font.pixelSize: 34
                        color: root.onAccentColor
                        opacity: 0.78
                        Layout.alignment: Qt.AlignHCenter
                    }

                    Text {
                        text: root.isPlaying ? "قيد التشغيل" : "متوقف"
                        font.pixelSize: 10
                        font.weight: Font.DemiBold
                        color: Qt.alpha(root.onAccentColor, 0.70)
                        Layout.alignment: Qt.AlignHCenter
                    }
                }

                Rectangle {
                    width: 42
                    height: 42
                    radius: 21
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.margins: 10
                    color: Qt.alpha("#ffffff", 0.12)
                    visible: root.isPlaying

                    Text {
                        anchors.centerIn: parent
                        text: "󰝚"
                        font.pixelSize: 17
                        color: "white"
                        opacity: 0.92
                    }
                }

                Canvas {
                    id: cavaOverlay
                    anchors.fill: parent
                    visible: root.isPlaying
                    opacity: root.isPlaying ? 1.0 : 0.0
                    z: 20
                    Behavior on opacity { NumberAnimation { duration: 220 } }

                    Connections {
                        target: CavaService
                        function onBarHeightsChanged() { cavaOverlay.requestPaint() }
                    }

                    onPaint: {
                        var ctx = getContext("2d")
                        ctx.clearRect(0, 0, width, height)
                        var bars = CavaService.barHeights
                        if (!bars || bars.length === 0) return

                        var N = bars.length
                        var step = width / N
                        var baseY = height * 0.92
                        var maxH = height * 0.22
                        var barW = Math.max(1.4, step * 0.34)
                        var radius = Math.max(1.2, barW * 0.5)

                        for (var i = 0; i < N; i++) {
                            var norm = (bars[i] || 0) / 100
                            var h = Math.max(2, norm * maxH + CavaService.bassEnergy * 8)
                            var x = (i + 0.5) * step - barW / 2
                            var y = baseY - h
                            var alpha = 0.14 + norm * 0.78

                            var g = ctx.createLinearGradient(0, y, 0, baseY)
                            g.addColorStop(0.00, Qt.alpha(Theme.m3_primary, alpha))
                            g.addColorStop(0.65, Qt.alpha(Theme.m3_primary, Math.min(1.0, alpha + 0.10)))
                            g.addColorStop(1.00, Qt.alpha(Theme.m3_primary, 0.92))

                            ctx.fillStyle = g
                            if (ctx.roundRect) {
                                ctx.beginPath()
                                ctx.roundRect(x, y, barW, h, radius)
                                ctx.fill()
                            } else {
                                ctx.fillRect(x, y, barW, h)
                            }
                        }
                    }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 10

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    Item { Layout.fillWidth: true }

                    MiniStatusChip {
                        visible: root.identity.length > 0
                        text: root.identity
                        active: false
                    }

                    MiniStatusChip {
                        visible: root.isPlaying
                        text: "يعزف الآن"
                        active: true
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 4

                    Text {
                        Layout.fillWidth: true
                        text: root.title
                        font.pixelSize: 20
                        font.weight: Font.Black
                        color: Theme.m3_onSurface
                        elide: Text.ElideRight
                        horizontalAlignment: Text.AlignRight
                    }

                    Text {
                        Layout.fillWidth: true
                        text: root.album.length > 0 ? root.artist + " · " + root.album : root.artist
                        font.pixelSize: 12
                        font.weight: Font.Medium
                        color: Qt.alpha(Theme.m3_onSurface, 0.64)
                        elide: Text.ElideRight
                        horizontalAlignment: Text.AlignRight
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 54
                    radius: 20
                    color: Qt.alpha(Theme.m3_surfaceContainerHigh, 0.82)
                    border.width: 1
                    border.color: Qt.alpha(Theme.m3_outlineVariant, 0.14)

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 14
                        anchors.rightMargin: 14
                        anchors.topMargin: 8
                        anchors.bottomMargin: 7
                        spacing: 5

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 10

                            Text {
                                text: MusicService.formatTime(root.position)
                                font.pixelSize: 11
                                font.weight: Font.Bold
                                color: Theme.m3_primary
                            }

                            Item { Layout.fillWidth: true }

                            Text {
                                text: MusicService.formatTime(root.length)
                                font.pixelSize: 11
                                font.weight: Font.Medium
                                color: Theme.m3_onSurfaceVariant
                            }
                        }

                        WaveProgressBar {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            music: MusicService
                            lineThickness: 3.4
                            handleThickness: 3.4
                            handleHeight: 18
                            handleRadius: 3
                            waveAmplitude: 2.8
                            waveDensity: 6
                        }
                    }
                }

                Item { Layout.fillHeight: true }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 12

                    MediaIconButton {
                        icon: "󰒮"
                        size: 18
                        enabled: root.canPrev
                        onClicked: MusicService.previous()
                    }

                    Rectangle {
                        width: 66
                        height: 66
                        radius: root.isPlaying ? 22 : 33
                        color: Theme.m3_primaryContainer
                        opacity: root.canPlayToggle ? 1.0 : 0.45

                        Behavior on radius {
                            NumberAnimation { duration: 360; easing.type: Easing.OutBack; easing.overshoot: 1.5 }
                        }

                        scale: playBtn.pressed ? 0.84 : (playBtn.containsMouse ? 1.07 : 1.0)
                        Behavior on scale {
                            NumberAnimation { duration: 280; easing.type: Easing.OutBack; easing.overshoot: 2.3 }
                        }

                        Rectangle {
                            anchors.fill: parent
                            radius: parent.radius
                            color: Qt.alpha(Theme.m3_onPrimaryContainer, playBtn.pressed ? 0.12 : (playBtn.containsMouse ? 0.08 : 0.0))
                        }

                        Text {
                            id: playIcon
                            anchors.centerIn: parent
                            text: root.isPlaying ? "󰏤" : "󰐊"
                            color: Theme.m3_onPrimaryContainer
                            font.pixelSize: 28
                            anchors.horizontalCenterOffset: text === "󰐊" ? 2 : 0

                            Behavior on text {
                                SequentialAnimation {
                                    NumberAnimation { target: playIcon; property: "scale"; to: 0.3; duration: 120; easing.type: Easing.InBack }
                                    PropertyAction { }
                                    NumberAnimation { target: playIcon; property: "scale"; to: 1.0; duration: 300; easing.type: Easing.OutBack; easing.overshoot: 2.4 }
                                }
                            }
                        }

                        MouseArea {
                            id: playBtn
                            anchors.fill: parent
                            enabled: root.canPlayToggle
                            hoverEnabled: true
                            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                            onClicked: MusicService.togglePlay()
                        }
                    }

                    MediaIconButton {
                        icon: "󰒭"
                        size: 18
                        enabled: root.canNext
                        onClicked: MusicService.next()
                    }

                    Item { Layout.fillWidth: true }

                    MediaIconButton {
                        icon: "󰒟"
                        size: 17
                        enabled: MusicService.canControl && MusicService.shuffleSupported
                        active: root.shuffle
                        onClicked: MusicService.toggleShuffle()
                    }

                    MediaIconButton {
                        icon: root.loopState === MprisLoopState.Track ? "󰑖" : "󰑘"
                        size: 17
                        enabled: MusicService.canControl && MusicService.loopSupported
                        active: root.loopState !== MprisLoopState.None
                        onClicked: MusicService.cycleLoop()
                    }
                }
            }
        }
    }

    component MiniStatusChip: Rectangle {
        property string text: ""
        property bool active: false

        radius: 13
        height: 26
        width: chipLabel.implicitWidth + 18
        color: active ? Qt.alpha(Theme.m3_primaryContainer, 0.92) : Qt.alpha(Theme.m3_secondaryContainer, 0.78)
        border.width: 1
        border.color: Qt.alpha(active ? Theme.m3_onPrimaryContainer : Theme.m3_onSecondaryContainer, 0.10)

        Text {
            id: chipLabel
            anchors.centerIn: parent
            text: parent.text
            font.pixelSize: 10
            font.weight: Font.DemiBold
            color: active ? Theme.m3_onPrimaryContainer : Theme.m3_onSecondaryContainer
        }
    }

    component MediaIconButton: Rectangle {
        id: btnRoot
        property string icon: ""
        property int size: 20
        property bool active: false
        signal clicked()

        width: 48
        height: 48
        radius: 24
        color: active ? Qt.alpha(Theme.m3_primaryContainer, 0.94) : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.55)
        opacity: enabled ? 1.0 : 0.35
        border.width: active ? 0 : 1
        border.color: Qt.alpha(Theme.m3_outlineVariant, 0.12)

        scale: btnMouse.pressed ? 0.86 : (btnMouse.containsMouse ? 1.05 : 1.0)
        Behavior on scale {
            NumberAnimation { duration: 260; easing.type: Easing.OutBack; easing.overshoot: 2.0 }
        }

        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            color: Qt.alpha(active ? Theme.m3_onPrimaryContainer : Theme.m3_onSurfaceVariant, btnMouse.pressed ? 0.12 : (btnMouse.containsMouse ? 0.08 : 0.0))
        }

        Text {
            anchors.centerIn: parent
            text: btnRoot.icon
            font.pixelSize: btnRoot.size
            color: active ? Theme.m3_onPrimaryContainer : (btnMouse.pressed ? Theme.m3_onSurface : Theme.m3_onSurfaceVariant)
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