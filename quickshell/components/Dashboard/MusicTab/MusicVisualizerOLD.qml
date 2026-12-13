// MusicVisualizer.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import qs.themes 1.0

Item {
    id: root
    Layout.fillWidth: true
    Layout.preferredHeight: 350

    property var musicService
    property var barHeights: []
    property var smoothedHeights: []

    // ── محرك Cava ──
    Process {
        id: cavaProc
        running: root.musicService.isPlaying
        command: [
            "bash", "-c",
            "cava -p <(echo -e '[output]\\nmethod=raw\\ndata_format=ascii\\nascii_max_range=400\\nbar_delimiter=32\\nbars=80')"
        ]
        stdout: SplitParser {
            onRead: {
                var clean = data.trim()
                if (clean.length === 0) return
                var parts = clean.split(/\s+/)
                if (parts.length >= 80) {
                    var newHeights = parts.slice(0, 80).map(v => (parseInt(v) || 0) / 400 * 70)
                    // تنعيم الحركة — Exponential Moving Average
                    if (root.smoothedHeights.length !== newHeights.length) {
                        root.smoothedHeights = newHeights.slice()
                    } else {
                        root.smoothedHeights = newHeights.map(
                            (v, i) => root.smoothedHeights[i] * 0.55 + v * 0.45
                        )
                    }
                    root.barHeights = root.smoothedHeights.slice()
                }
            }
        }
    }

    // ── حساب متوسط الطاقة للتأثيرات ──
    readonly property real avgEnergy: {
        if (barHeights.length === 0) return 0
        var sum = 0
        for (var i = 0; i < barHeights.length; i++) sum += barHeights[i]
        return sum / barHeights.length / 70
    }

    // ── طبقة التوهج الخارجي ──
    Rectangle {
        id: outerGlow
        anchors.centerIn: parent
        width:   300 + root.avgEnergy * 120
        height:  width
        radius:  width / 2
        color:   "transparent"
        opacity: root.musicService.isPlaying ? 1.0 : 0.0

        layer.enabled: true
        layer.effect: MultiEffect {
            blurEnabled: true
            blur:        1.0
            blurMax:     80
            colorization:       1.0
            colorizationColor:  Theme.m3_primary
        }

        Rectangle {
            anchors.centerIn: parent
            width:   parent.width * 0.7
            height:  width
            radius:  width / 2
            color:   Qt.alpha(Theme.m3_primary, 0.08 + root.avgEnergy * 0.12)
        }

        Behavior on width   { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
        Behavior on opacity { NumberAnimation { duration: 600 } }
    }

    // ── طبقة توهج ثانية بلون ثالثي ──
    Rectangle {
        anchors.centerIn: parent
        width:   200 + root.avgEnergy * 60
        height:  width; radius: width / 2
        color:   Qt.alpha(Theme.m3_tertiary, 0.06 + root.avgEnergy * 0.08)
        opacity: root.musicService.isPlaying ? 1.0 : 0.0

        layer.enabled: true
        layer.effect: MultiEffect {
            blurEnabled: true; blur: 1.0; blurMax: 60
        }

        Behavior on width   { NumberAnimation { duration: 150 } }
        Behavior on opacity { NumberAnimation { duration: 600 } }
    }

    // ── Canvas الرئيسي للـ Visualizer ──
    Canvas {
        id: visualizerCanvas
        anchors.fill: parent
        antialiasing: true
        opacity: root.musicService.isPlaying ? 1.0 : 0.0
        Behavior on opacity { NumberAnimation { duration: 500 } }

        onPaint: {
            var ctx = getContext("2d"); ctx.reset()
            if (root.barHeights.length === 0) return

            var cx   = width  / 2
            var cy   = height / 2
            var bars = root.barHeights.length

            // ── طبقة 1: أعمدة متدرجة داخلية ──
            for (var i = 0; i < bars; i++) {
                var angle = (i / bars) * Math.PI * 2 - Math.PI / 2
                var h     = 6 + root.barHeights[i] * 0.75   // ← حد أدنى 6px بدل 3px
                var ir    = 148

                var grd = ctx.createLinearGradient(
                    cx + Math.cos(angle) * ir,
                    cy + Math.sin(angle) * ir,
                    cx + Math.cos(angle) * (ir + h),
                    cy + Math.sin(angle) * (ir + h)
                )
                grd.addColorStop(0, Qt.alpha(Theme.m3_primary, 0.5))
                grd.addColorStop(1, Qt.alpha(Theme.m3_primary, 0.0))

                ctx.strokeStyle = grd
                ctx.lineWidth   = 2.5
                ctx.lineCap     = "round"

                ctx.beginPath()
                ctx.moveTo(cx + Math.cos(angle) * ir,       cy + Math.sin(angle) * ir)
                ctx.lineTo(cx + Math.cos(angle) * (ir + h), cy + Math.sin(angle) * (ir + h))
                ctx.stroke()
            }

            // ── طبقة 2: أعمدة رئيسية خارجية ──
            for (var j = 0; j < bars; j++) {
                var ang = (j / bars) * Math.PI * 2 - Math.PI / 2
                var bh  = 8 + root.barHeights[j]            // ← حد أدنى 8px بدل 4px
                var r   = 138

                var intensity = Math.min(1.0, bh / 70)
                var barGrd = ctx.createLinearGradient(
                    cx + Math.cos(ang) * r,
                    cy + Math.sin(ang) * r,
                    cx + Math.cos(ang) * (r + bh),
                    cy + Math.sin(ang) * (r + bh)
                )
                barGrd.addColorStop(0.0, Qt.alpha(Theme.m3_primary,  0.9))
                barGrd.addColorStop(0.6, Qt.alpha(Theme.m3_secondary, 0.7))
                barGrd.addColorStop(1.0, Qt.alpha(Theme.m3_tertiary,  Math.min(0.9, intensity)))

                ctx.strokeStyle = barGrd
                ctx.lineWidth   = 3.5
                ctx.lineCap     = "round"

                ctx.beginPath()
                ctx.moveTo(cx + Math.cos(ang) * r,       cy + Math.sin(ang) * r)
                ctx.lineTo(cx + Math.cos(ang) * (r + bh), cy + Math.sin(ang) * (r + bh))
                ctx.stroke()
            }

            // ── طبقة 3: دائرة نبضية داخلية ──
            var pulseR   = 126 + root.avgEnergy * 8
            var pulseGrd = ctx.createRadialGradient(cx, cy, pulseR - 6, cx, cy, pulseR + 2)
            pulseGrd.addColorStop(0,   Qt.alpha(Theme.m3_primary, 0.0))
            pulseGrd.addColorStop(0.5, Qt.alpha(Theme.m3_primary, 0.15 + root.avgEnergy * 0.2))
            pulseGrd.addColorStop(1,   Qt.alpha(Theme.m3_primary, 0.0))

            ctx.beginPath()
            ctx.arc(cx, cy, pulseR, 0, Math.PI * 2)
            ctx.strokeStyle = pulseGrd
            ctx.lineWidth   = 8
            ctx.stroke()
        }
    }

    // ── حلقة ضوئية حول الصورة ──
    Rectangle {
        id: glowRing
        anchors.centerIn: parent
        width:   272 + root.avgEnergy * 10
        height:  width; radius: width / 2
        color:   "transparent"
        border.color: Qt.alpha(Theme.m3_primary, 0.25 + root.avgEnergy * 0.4)
        border.width: 1.5 + root.avgEnergy * 3

        Behavior on border.width { NumberAnimation { duration: 80 } }
        Behavior on width        { NumberAnimation { duration: 80 } }

        layer.enabled: true
        layer.effect: MultiEffect {
            blurEnabled: true; blur: 0.3; blurMax: 12
        }
    }

    // ── حلقة ثانية متحركة ──
    Rectangle {
        anchors.centerIn: parent
        width:   286; height: 286; radius: 143
        color:   "transparent"
        border.color: Qt.alpha(Theme.m3_tertiary, 0.12 + root.avgEnergy * 0.2)
        border.width: 1
        rotation: rotationTimer.angle * 0.3
    }

    // ── صورة الألبوم ──
    Rectangle {
        id: albumContainer
        anchors.centerIn: parent
        width: 256; height: 256; radius: width / 2
        color: Theme.m3_surfaceContainerHigh
        border.color: Qt.alpha(Theme.m3_outlineVariant, 0.3)
        border.width: 1

        scale:    root.musicService.isPlaying ? 1.0 + root.avgEnergy * 0.04 : 0.88
        rotation: rotationTimer.angle

        layer.enabled: true
        layer.effect: MultiEffect {
            shadowEnabled:        true
            shadowColor:          Qt.rgba(0, 0, 0, 0.35)
            shadowBlur:           0.9
            shadowVerticalOffset: 10
            shadowHorizontalOffset: 0
        }

        Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

        // تعتيم حافة الصورة الداخلي
        ClippingRectangle {
            anchors.fill:    parent
            anchors.margins: 4
            radius: width / 2
            clip:   true

            Image {
                anchors.fill: parent
                source:       root.musicService.artUrl || ""
                fillMode:     Image.PreserveAspectCrop
                asynchronous: true
                opacity: status === Image.Ready ? 1.0 : 0.0
                Behavior on opacity { NumberAnimation { duration: 600 } }
            }

            // تدرج داكن على حافة الصورة
            Rectangle {
                anchors.fill: parent
                radius:       parent.radius
                gradient: Gradient {
                    orientation: Gradient.Radial
                    GradientStop { position: 0.6; color: "transparent" }
                    GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, 0.35) }
                }
            }

            // أيقونة بديلة
            Text {
                visible:          !root.musicService.artUrl
                anchors.centerIn: parent
                text:             "󰝚"
                font.pixelSize:   72
                color:            Theme.m3_primary
                opacity:          0.4
            }
        }
    }

    // ── مؤشر النبض المركزي (نقطة تومض مع الإيقاع) ──
    Rectangle {
        anchors.centerIn: parent
        width:   8 + root.avgEnergy * 16
        height:  width; radius: width / 2
        color:   Qt.alpha(Theme.m3_primary, 0.0)
        visible: root.musicService.isPlaying

        layer.enabled: true
        layer.effect: MultiEffect {
            blurEnabled: true; blur: 1.0; blurMax: 24
            colorization: 1.0
            colorizationColor: Theme.m3_primary
        }

        Behavior on width { NumberAnimation { duration: 80 } }
    }

    // ── دوران الصورة ──
    Timer {
        id: rotationTimer
        property real angle: 0
        interval: 16
        repeat:   true
        running:  root.musicService.isPlaying
        onTriggered: angle = (angle + 0.4) % 360
    }

    onBarHeightsChanged: visualizerCanvas.requestPaint()
}