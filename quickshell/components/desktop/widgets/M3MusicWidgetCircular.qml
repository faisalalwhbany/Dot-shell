// M3MusicWidgetCircular.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Effects
import Quickshell
//import Quickshell.Widgets
import Quickshell.Services.Mpris
import qs.themes 1.0
import qs.modules
import qs.modules.RoundedPolygon
import qs.services
//import "../../../modules/RoundedPolygon/material-shapes.js" as MaterialShapes

M3WidgetSurface {
    id: root

    width: 320
    height: 320
    color: "transparent"
    border.width: 0
    backgroundGradient: "transparent"
    radius: 0

    readonly property real designSize: 304
    readonly property real fitSize: Math.min(width, height)
    readonly property real uiScale: fitSize / designSize

    readonly property real bodySize: 252 * uiScale
    readonly property real floatOverflow: 26 * uiScale
    readonly property real bodyRadius: bodySize / 2
    readonly property real bodyOffset: floatOverflow

    readonly property real pillXFactor: 0.07
    readonly property real pillYFactor: 0.055
    readonly property real playXOverlap: -0.16
    readonly property real playYOverlap: 1.05
    readonly property real contentBiasY: 5 * uiScale

    readonly property bool hasPlayer: MusicService.activePlayer !== null
    readonly property bool isPlaying: MusicService.isPlaying
    readonly property string title: MusicService.title
    readonly property string artist: MusicService.artist
    readonly property string artUrl: MusicService.artUrl
    readonly property real position: MusicService.position
    readonly property real duration: MusicService.duration
    readonly property bool canPrev: MusicService.canPrev
    readonly property bool canNext: MusicService.canNext
    readonly property bool canPlayToggle: MusicService.canToggle
    readonly property real progressValue: duration > 0
        ? Math.max(0, Math.min(1, position / duration))
        : 0.0

    readonly property string trackKey: (artUrl || "") + "|" + (title || "") + "|" + (artist || "")
    readonly property color outlineSoft: Qt.alpha(Theme.m3_outlineVariant, 0.22)
    readonly property color outlineStrong: Qt.alpha(Theme.m3_outlineVariant, 0.34)

    property string displayedArtUrl: ""
    property string displayedTitle: ""
    property string displayedArtist: ""
    property bool transitionRunning: false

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

    function px(v) {
        return v * uiScale
    }

    function syncDisplayedMeta() {
        displayedArtUrl = artUrl
        displayedTitle = title
        displayedArtist = artist
    }

    function formatTime(sec) {
        if (!sec || sec < 0)
            return "0:00"
        var total = Math.floor(sec)
        var m = Math.floor(total / 60)
        var s = total % 60
        return m + ":" + (s < 10 ? "0" + s : s)
    }

    Component.onCompleted: syncDisplayedMeta()

    onTrackKeyChanged: {
        if (!root.hasPlayer) {
            syncDisplayedMeta()
            return
        }

        if (!trackSwap.running) {
            transitionRunning = true
            trackSwap.start()
        }
    }

    SequentialAnimation {
        id: trackSwap
        running: false

        ParallelAnimation {
            NumberAnimation {
                target: albumLayer
                property: "opacity"
                to: 0.0
                duration: 180
                easing.type: Easing.InQuad
            }
            NumberAnimation {
                target: albumLayer
                property: "scale"
                to: 0.965
                duration: 180
                easing.type: Easing.InQuad
            }
            NumberAnimation {
                target: contentColumn
                property: "opacity"
                to: 0.0
                duration: 160
                easing.type: Easing.InQuad
            }
            NumberAnimation {
                target: contentColumn
                property: "y"
                to: contentArea.height / 2 - contentColumn.height / 2 + root.contentBiasY - root.px(10)
                duration: 180
                easing.type: Easing.InQuad
            }
        }

        ScriptAction {
            script: {
                root.syncDisplayedMeta()
                albumArtSource.source = root.displayedArtUrl
            }
        }

        ParallelAnimation {
            NumberAnimation {
                target: albumLayer
                property: "opacity"
                to: root.displayedArtUrl.length > 0 ? 0.34 : 0.0
                duration: 420
                easing.type: Easing.OutCubic
            }
            NumberAnimation {
                target: albumLayer
                property: "scale"
                to: 1.0
                duration: 420
                easing.type: Easing.OutBack
            }
            NumberAnimation {
                target: contentColumn
                property: "opacity"
                to: 1.0
                duration: 360
                easing.type: Easing.OutCubic
            }
            NumberAnimation {
                target: contentColumn
                property: "y"
                to: contentArea.height / 2 - contentColumn.height / 2 + root.contentBiasY
                duration: 420
                easing.type: Easing.OutBack
            }
        }

        ScriptAction {
            script: root.transitionRunning = false
        }
    }

    Item {
        id: frame
        width: root.fitSize
        height: root.fitSize
        anchors.centerIn: parent

        readonly property real cx: body.x + body.width / 2
        readonly property real cy: body.y + body.height / 2

        Image {
            id: albumArtSource
            width: frame.width
            height: frame.height
            source: root.displayedArtUrl
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: true
            visible: false
        }

        ShapeCanvas {
            id: shapeMask
            width: frame.width
            height: frame.height
            color: "white"
            roundedPolygon: IconShapeRegistry.getPolygon("cookie12Sided") //MaterialShapes.getCookie12Sided()
            visible: false
        }

        Rectangle {
            id: ambientGlow
            anchors.centerIn: parent
            width: root.bodySize * 0.92
            height: width
            radius: width / 2
            z: -5
            color: root.isPlaying
                ? Qt.alpha(Theme.m3_primary, 0.12 + CavaService.bassEnergy * 0.10)
                : Qt.alpha(Theme.m3_primary, 0.065)
            opacity: root.hasPlayer ? 1.0 : 0.0
            scale: root.isPlaying ? 1.02 + CavaService.bassEnergy * 0.03 : 0.985

            Behavior on opacity {
                NumberAnimation { duration: 400; easing.type: Easing.InOutQuad }
            }
            Behavior on scale {
                NumberAnimation { duration: 220; easing.type: Easing.OutQuad }
            }

            layer.enabled: true
            layer.effect: MultiEffect {
                blurEnabled: true
                blurMax: 64
                blur: 1.0
            }
        }

        ShapeCanvas {
            id: shellShape
            anchors.centerIn: parent
            width: frame.width
            height: frame.height
            color: Theme.m3_surfaceContainer
            z: -4
            roundedPolygon: IconShapeRegistry.getPolygon("cookie12Sided") //MaterialShapes.getCookie12Sided()
        }

        MultiEffect {
            id: albumLayer
            anchors.centerIn: parent
            width: frame.width
            height: frame.height
            z: -3
            source: albumArtSource
            opacity: root.displayedArtUrl.length > 0 ? 0.34 : 0.0
            saturation: 0.98
            brightness: -0.02
            contrast: 0.10
            colorization: 0.12
            colorizationColor: Theme.m3_primary
            maskEnabled: true
            maskSource: shapeMask
            maskThresholdMin: 0.5
            maskSpreadAtMin: 1.0
            transformOrigin: Item.Center
            scale: 1.0

            Behavior on opacity {
                NumberAnimation { duration: 300; easing.type: Easing.OutCubic }
            }
        }

        /*Rectangle {
            anchors.centerIn: parent
            width: frame.width - root.px(10)
            height: frame.height - root.px(10)
            radius: width / 2
            z: -2
            color: "transparent"
            border.width: Math.max(1, root.px(1))
            border.color: Qt.alpha("#ffffff", 0.05)
            opacity: 0.7
        }*/

        Rectangle {
            id: body
            x: root.bodyOffset
            y: root.bodyOffset
            width: root.bodySize
            height: root.bodySize
            radius: root.bodyRadius
            clip: true
            color: Qt.alpha(Theme.m3_surfaceContainerLow, 0.10)
            border.width: Math.max(1, root.px(1))
            border.color: root.outlineStrong

            layer.enabled: true
            layer.effect: MultiEffect {
                shadowEnabled: true
                shadowBlur: 0.95
                shadowVerticalOffset: root.px(10)
                shadowColor: Qt.alpha("#000000", 0.18)
            }

            Canvas {
                id: cavaCanvas
                anchors.fill: parent
                opacity: root.isPlaying ? 0.82 : 0.0
                visible: opacity > 0.01
                renderStrategy: Canvas.Threaded

                Behavior on opacity {
                    NumberAnimation { duration: 360; easing.type: Easing.InOutQuad }
                }

                Timer {
                    interval: 16
                    running: root.isPlaying
                    repeat: true
                    onTriggered: cavaCanvas.requestPaint()
                }

                onPaint: {
                    var ctx = getContext("2d")
                    ctx.clearRect(0, 0, width, height)

                    var bars = CavaService.barHeights
                    if (bars.length === 0)
                        return

                    var cx = width / 2
                    var cy = height / 2
                    var outerR = width / 2 - root.px(5)
                    var innerPad = root.px(12)
                    var N = bars.length

                    var gradient = ctx.createLinearGradient(0, 0, width, height)
                    gradient.addColorStop(0.0, Qt.alpha(Theme.m3_primary, 0.85))
                    gradient.addColorStop(0.55, Qt.alpha(Theme.m3_tertiary, 0.72))
                    gradient.addColorStop(1.0, Qt.alpha(Theme.m3_secondary, 0.64))

                    for (var i = 0; i < N; i++) {
                        var norm = Math.max(0, Math.min(1, bars[i] / 100))
                        var h = root.px(4) + norm * root.px(10) + CavaService.bassEnergy * root.px(5.5)
                        var ang = (i / N) * Math.PI * 2 - Math.PI / 2

                        var x1 = cx + Math.cos(ang) * (outerR - h - innerPad)
                        var y1 = cy + Math.sin(ang) * (outerR - h - innerPad)
                        var x2 = cx + Math.cos(ang) * (outerR - innerPad)
                        var y2 = cy + Math.sin(ang) * (outerR - innerPad)

                        ctx.strokeStyle = gradient
                        ctx.lineWidth = Math.max(1.4, root.px(2.3))
                        ctx.lineCap = "round"
                        ctx.beginPath()
                        ctx.moveTo(x1, y1)
                        ctx.lineTo(x2, y2)
                        ctx.stroke()
                    }
                }
            }

            Rectangle {
                anchors.fill: parent
                radius: parent.radius
                gradient: Gradient {
                    orientation: Gradient.Vertical
                    GradientStop { position: 0.0; color: Qt.alpha(Theme.m3_surface, 0.05) }
                    GradientStop { position: 0.38; color: Qt.alpha(Theme.m3_surface, 0.18) }
                    GradientStop { position: 0.75; color: Qt.alpha(Theme.m3_surface, 0.38) }
                    GradientStop { position: 1.0; color: Qt.alpha(Theme.m3_surface, 0.88) }
                }
            }

            Rectangle {
                anchors.fill: parent
                radius: parent.radius
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0.0; color: Qt.alpha("#ffffff", 0.05) }
                    GradientStop { position: 0.28; color: "transparent" }
                    GradientStop { position: 1.0; color: Qt.alpha(Theme.m3_primary, 0.05) }
                }
            }

            Item {
                id: contentArea
                anchors.fill: parent

                Column {
                    id: contentColumn
                    width: parent.width * 0.70
                    x: (parent.width - width) / 2
                    y: parent.height / 2 - height / 2 + root.contentBiasY
                    spacing: root.px(8)
                    opacity: 1.0

                    Item {
                        width: parent.width
                        height: titleText.implicitHeight
                                + (artistText.visible ? artistText.implicitHeight : 0)
                                + root.px(6)

                        Column {
                            anchors.fill: parent
                            spacing: root.px(4)

                            Text {
                                id: titleText
                                width: parent.width
                                text: root.hasPlayer
                                    ? ((root.displayedTitle || "").length > 0 ? root.displayedTitle : "بدون عنوان")
                                    : "No music playing"
                                font.pixelSize: Math.max(11, root.px(15))
                                font.weight: Font.DemiBold
                                color: Theme.m3_onSurface
                                wrapMode: Text.WordWrap
                                maximumLineCount: 2
                                elide: Text.ElideRight
                                horizontalAlignment: Text.AlignHCenter
                                lineHeight: 1.05
                                lineHeightMode: Text.ProportionalHeight
                                opacity: root.hasPlayer ? 1.0 : 0.84

                                layer.enabled: true
                                layer.effect: MultiEffect {
                                    shadowEnabled: true
                                    shadowColor: Qt.alpha("#000000", 0.42)
                                    shadowBlur: 0.7
                                    shadowVerticalOffset: Math.max(1, root.px(1))
                                }
                            }

                            Text {
                                id: artistText
                                width: parent.width
                                visible: root.hasPlayer && (root.displayedArtist || "").length > 0
                                text: root.displayedArtist
                                font.pixelSize: Math.max(9, root.px(11))
                                font.weight: Font.Medium
                                color: Qt.alpha(Theme.m3_onSurface, 0.72)
                                elide: Text.ElideRight
                                horizontalAlignment: Text.AlignHCenter

                                layer.enabled: true
                                layer.effect: MultiEffect {
                                    shadowEnabled: true
                                    shadowColor: Qt.alpha("#000000", 0.28)
                                    shadowBlur: 0.5
                                    shadowVerticalOffset: Math.max(1, root.px(1))
                                }
                            }
                        }
                    }

                    Item {
                        width: parent.width * 0.92
                        height: root.px(18)
                        anchors.horizontalCenter: parent.horizontalCenter

                        WaveProgressBar {
                            id: progressBar
                            anchors.fill: parent
                            music: MusicService
                            lineThickness: Math.max(2.0, root.px(3.5))
                            handleThickness: Math.max(2.0, root.px(3.5))
                            handleHeight: Math.max(10, root.px(14))
                            handleRadius: Math.max(5, root.px(7))
                            waveAmplitude: root.isPlaying
                                ? 1.20 + CavaService.avgEnergy * 1.80
                                : 0.58
                            waveDensity: 5
                        }
                    }

                    Row {
                        width: parent.width
                        spacing: root.px(10)
                        visible: root.hasPlayer
                        opacity: root.hasPlayer ? 1.0 : 0.0

                        Behavior on opacity {
                            NumberAnimation { duration: 200 }
                        }

                        Text {
                            width: (parent.width - parent.spacing) / 2
                            text: root.formatTime(root.position)
                            font.pixelSize: Math.max(8, root.px(10))
                            font.weight: Font.Medium
                            color: Qt.alpha(Theme.m3_onSurface, 0.56)
                            horizontalAlignment: Text.AlignLeft
                        }

                        Text {
                            width: (parent.width - parent.spacing) / 2
                            text: root.formatTime(root.duration)
                            font.pixelSize: Math.max(8, root.px(10))
                            font.weight: Font.Medium
                            color: Qt.alpha(Theme.m3_onSurface, 0.56)
                            horizontalAlignment: Text.AlignRight
                        }
                    }

                    Loader {
                        anchors.horizontalCenter: parent.horizontalCenter
                        sourceComponent: !root.hasPlayer ? IdleBadge
                            : root.isPlaying ? PlayingBadge
                            : PausedBadge
                    }
                }
            }
        }

        Rectangle {
            id: skipPill
            width: skipRow.implicitWidth + root.px(24)
            height: root.px(44)
            radius: height / 2
            x: frame.cx + body.width * root.pillXFactor
            y: body.y + body.height * root.pillYFactor
            color: Qt.alpha(Theme.m3_primaryContainer, 0.94)
            border.width: Math.max(1, root.px(1))
            border.color: Qt.alpha(Theme.m3_onPrimaryContainer, 0.14)

            scale: skipHover.containsMouse ? 1.02 : 1.0
            Behavior on scale {
                NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
            }

            layer.enabled: true
            layer.effect: MultiEffect {
                shadowEnabled: true
                shadowBlur: 0.95
                shadowVerticalOffset: root.px(6)
                shadowColor: Qt.alpha(Theme.m3_primary, 0.24)
            }

            MouseArea {
                id: skipHover
                anchors.fill: parent
                hoverEnabled: true
                acceptedButtons: Qt.NoButton
            }

            Rectangle {
                anchors.fill: parent
                radius: parent.radius
                color: Qt.alpha("#ffffff", skipHover.containsMouse ? 0.05 : 0.0)
                Behavior on color {
                    ColorAnimation { duration: 150 }
                }
            }

            Row {
                id: skipRow
                anchors.centerIn: parent
                spacing: root.px(4)

                SkipButton {
                    icon: "󰒮"
                    enabled: root.canPrev
                    onClicked: MusicService.previous()
                }

                SkipButton {
                    icon: "󰒭"
                    enabled: root.canNext
                    onClicked: MusicService.next()
                }
            }
        }

        Rectangle {
            id: playCircle
            width: root.px(66)
            height: root.px(66)
            radius: width / 2
            x: body.x - width * root.playXOverlap
            y: body.y + body.height - height * root.playYOverlap
            color: Qt.alpha(Theme.m3_secondaryContainer, 0.97)
            border.width: Math.max(1, root.px(1))
            border.color: Qt.alpha(Theme.m3_onSecondaryContainer, 0.14)
            opacity: root.canPlayToggle ? 1.0 : 0.45

            scale: playMouse.pressed ? 0.90
                : playMouse.containsMouse ? 1.05
                : (root.isPlaying ? 1.0 + CavaService.bassEnergy * 0.035 : 1.0)

            Behavior on scale {
                NumberAnimation {
                    duration: playMouse.pressed ? 130 : 220
                    easing.type: Easing.OutBack
                    easing.overshoot: 1.65
                }
            }

            layer.enabled: true
            layer.effect: MultiEffect {
                shadowEnabled: true
                shadowBlur: playMouse.containsMouse ? 1.0 : 0.86
                shadowVerticalOffset: root.px(playMouse.containsMouse ? 9 : 5)
                shadowColor: Qt.alpha(
                    Theme.m3_secondary,
                    (playMouse.containsMouse ? 0.38 : 0.25) + CavaService.bassEnergy * 0.10
                )
            }

            Rectangle {
                anchors.fill: parent
                radius: parent.radius
                gradient: Gradient {
                    orientation: Gradient.Vertical
                    GradientStop { position: 0.0; color: Qt.alpha("#ffffff", 0.09) }
                    GradientStop { position: 1.0; color: Qt.alpha("#000000", 0.03) }
                }
            }

            Rectangle {
                anchors.fill: parent
                radius: parent.radius
                color: Qt.alpha(
                    Theme.m3_onSecondaryContainer,
                    playMouse.pressed ? 0.13 : (playMouse.containsMouse ? 0.08 : 0.0)
                )
                Behavior on color {
                    ColorAnimation { duration: 140 }
                }
            }

            Text {
                id: playIcon
                anchors.centerIn: parent
                anchors.horizontalCenterOffset: text === "󰐊" ? root.px(2) : 0
                text: root.isPlaying ? "󰏤" : "󰐊"
                font.pixelSize: Math.max(16, root.px(27))
                color: Theme.m3_onSecondaryContainer
                renderType: Text.NativeRendering

                scale: playMouse.pressed ? 0.84 : 1.0
                Behavior on scale {
                    NumberAnimation { duration: 140; easing.type: Easing.OutBack }
                }
            }

            MouseArea {
                id: playMouse
                anchors.fill: parent
                enabled: root.canPlayToggle
                hoverEnabled: true
                cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                onClicked: MusicService.togglePlay()
            }
        }
    }

    component StatusBadge: Rectangle {
        property string label: ""
        property color badgeColor: Theme.m3_secondaryContainer
        property color textColor: Theme.m3_onSecondaryContainer
        property bool pulse: false

        width: Math.max(root.px(74), badgeRow.implicitWidth + root.px(18))
        height: root.px(22)
        radius: height / 2
        color: badgeColor
        border.width: Math.max(1, root.px(1))
        border.color: Qt.alpha(textColor, 0.10)
        opacity: 1.0

        Rectangle {
            width: root.px(6)
            height: root.px(6)
            radius: width / 2
            anchors.verticalCenter: parent.verticalCenter
            anchors.left: parent.left
            anchors.leftMargin: root.px(10)
            color: parent.textColor
            opacity: pulse ? 0.72 + CavaService.bassEnergy * 0.28 : 0.72

            Behavior on opacity {
                NumberAnimation { duration: 120 }
            }
        }

        Row {
            id: badgeRow
            anchors.centerIn: parent
            anchors.horizontalCenterOffset: root.px(4)
            spacing: root.px(6)

            Item {
                width: root.px(6)
                height: 1
            }

            Text {
                text: label
                font.pixelSize: Math.max(8, root.px(10))
                font.weight: Font.DemiBold
                color: textColor
            }
        }
    }

    component SkipButton: Item {
        id: btn

        property string icon: ""
        property bool enabled: true
        signal clicked()

        width: root.px(36)
        height: root.px(36)
        scale: mouse.pressed ? 0.88 : (mouse.containsMouse ? 1.06 : 1.0)

        Behavior on scale {
            NumberAnimation {
                duration: 180
                easing.type: Easing.OutBack
                easing.overshoot: 1.45
            }
        }

        Rectangle {
            anchors.fill: parent
            radius: width / 2
            color: Qt.alpha(
                Theme.m3_onPrimaryContainer,
                mouse.pressed ? 0.13 : (mouse.containsMouse ? 0.07 : 0.0)
            )
            Behavior on color {
                ColorAnimation { duration: 140 }
            }
        }

        Text {
            anchors.centerIn: parent
            text: btn.icon
            font.pixelSize: Math.max(10, root.px(16))
            color: Theme.m3_onPrimaryContainer
            opacity: btn.enabled ? 1.0 : 0.40
            renderType: Text.NativeRendering
        }

        MouseArea {
            id: mouse
            anchors.fill: parent
            enabled: btn.enabled
            hoverEnabled: true
            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: btn.clicked()
        }
    }

    component PlayingBadge: StatusBadge {
        label: "Playing"
        badgeColor: Qt.alpha(Theme.m3_secondaryContainer, 0.74)
        textColor: Theme.m3_onSecondaryContainer
        pulse: true
    }

    component PausedBadge: StatusBadge {
        label: "Paused"
        badgeColor: Qt.alpha(Theme.m3_tertiaryContainer, 0.72)
        textColor: Theme.m3_onTertiaryContainer
        pulse: false
    }

    component IdleBadge: StatusBadge {
        label: "Idle"
        badgeColor: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.72)
        textColor: Theme.m3_onSurfaceVariant
        pulse: false
    }
}