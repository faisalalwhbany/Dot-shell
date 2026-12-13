// MusicVisualizer.qml — v3 (يستخدم CavaService Singleton)
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Widgets
import qs.themes 1.0
import qs.services 1.0   // ← CavaService Singleton


Item {
    id: root
    Layout.fillWidth: true
    Layout.preferredHeight: 380


    property var musicService
    property string visualMode: "circle"


    // ── معاملات الرسم فقط (منطق CAVA انتقل لـ CavaService) ──
    readonly property real barMaxH:   54.0
    readonly property real beatScale: 0.062
    readonly property real spinBase:  0.30
    readonly property real spinBeat:  0.55


    // ── ربط تشغيل CAVA بحالة الموسيقى ──
    Binding {
        target:   CavaService
        property: "running"
        value:    root.musicService.isPlaying
    }


    // ── إعادة الرسم عند وصول بيانات جديدة ──
    Connections {
        target: CavaService
        function onBarHeightsChanged() { vizCanvas.requestPaint() }
    }


    // ── لون ديناميكي (لا تغيير) ──
    function lerpColor(a, b, t) {
        return Qt.rgba(
            a.r + (b.r - a.r) * t,
            a.g + (b.g - a.g) * t,
            a.b + (b.b - a.b) * t,
            a.a + (b.a - a.a) * t
        )
    }


    // ═══════════════════════════════════════════
    // خلفية: وهج ديناميكي متعدد الطبقات
    // ═══════════════════════════════════════════

    // طبقة وهج باس
    Rectangle {
        id: bassGlow
        anchors.centerIn: parent
        width:  260 + CavaService.bassEnergy * 160   // ← CavaService
        height: width
        radius: width / 2
        color: "transparent"
        opacity: root.musicService.isPlaying ? 1.0 : 0.0


        Behavior on width   { NumberAnimation { duration: 65; easing.type: Easing.OutCubic } }
        Behavior on opacity { NumberAnimation { duration: 320 } }


        layer.enabled: true
        layer.effect: MultiEffect {
            blurEnabled:        true
            blur:               1.0
            blurMax:            90
            colorization:       1.0
            colorizationColor:  Theme.m3_primary
        }


        Rectangle {
            anchors.centerIn: parent
            width: parent.width * 0.65
            height: width
            radius: width / 2
            color: Qt.alpha(Theme.m3_primary, 0.05 + CavaService.bassEnergy * 0.18)
        }
    }


    // طبقة وهج mid
    Rectangle {
        anchors.centerIn: parent
        width:  200 + CavaService.midEnergy * 80     // ← CavaService
        height: width
        radius: width / 2
        color:  Qt.alpha(Theme.m3_tertiary, 0.04 + CavaService.midEnergy * 0.10)
        opacity: root.musicService.isPlaying ? 1.0 : 0.0


        Behavior on width   { NumberAnimation { duration: 90 } }
        Behavior on opacity { NumberAnimation { duration: 320 } }


        layer.enabled: true
        layer.effect: MultiEffect {
            blurEnabled: true
            blur: 1.0
            blurMax: 55
        }
    }


    // ═══════════════════════════════════════════
    // Canvas الرئيسي
    // ═══════════════════════════════════════════
    Canvas {
        id: vizCanvas
        anchors.fill: parent
        antialiasing:   true
        renderTarget:   Canvas.FramebufferObject
        opacity: root.musicService.isPlaying ? 1.0 : 0.0
        Behavior on opacity { NumberAnimation { duration: 240 } }


        onPaint: {
            var ctx = getContext("2d")
            ctx.clearRect(0, 0, width, height)
            if (CavaService.barHeights.length === 0) return   // ← CavaService


            switch (root.visualMode) {
            case "circle":   paintCircle(ctx);   break
            case "wave":     paintWave(ctx);     break
            case "spectrum": paintSpectrum(ctx); break
            }
        }


        // ── وضع الدائرة ──────────────────────────────
        function paintCircle(ctx) {
            var cx = width / 2, cy = height / 2
            var innerR = 131
            var bars   = CavaService.barHeights    // ← CavaService
            var peaks  = CavaService.peakHeights   // ← CavaService
            var N = bars.length


            ctx.lineCap = "round"


            for (var i = 0; i < N; i++) {
                var val  = bars[i]  || 0
                var peak = peaks[i] || val
                var norm = val / 100
                var ang  = (i / N) * Math.PI * 2 - Math.PI / 2


                var h     = 3 + norm * root.barMaxH + CavaService.bassEnergy * 14
                var peakH = 3 + (peak / 100) * root.barMaxH + CavaService.bassEnergy * 14
                var lw    = 2.6 + norm * 2.6


                var x1 = cx + Math.cos(ang) * innerR
                var y1 = cy + Math.sin(ang) * innerR
                var x2 = cx + Math.cos(ang) * (innerR + h)
                var y2 = cy + Math.sin(ang) * (innerR + h)


                var grad = ctx.createLinearGradient(x1, y1, x2, y2)
                grad.addColorStop(0.00, Qt.alpha(Theme.m3_primary, 0.50))
                grad.addColorStop(0.55, Qt.alpha(Theme.m3_primary, 0.88))
                grad.addColorStop(1.00, Qt.alpha(Theme.m3_primary, 1.00))


                ctx.strokeStyle = grad
                ctx.lineWidth   = lw
                ctx.beginPath()
                ctx.moveTo(x1, y1)
                ctx.lineTo(x2, y2)
                ctx.stroke()


                // نقطة الذروة
                var px = cx + Math.cos(ang) * (innerR + peakH + 2.5)
                var py = cy + Math.sin(ang) * (innerR + peakH + 2.5)
                ctx.fillStyle = Qt.alpha(Theme.m3_primary, 0.85)
                ctx.beginPath()
                ctx.arc(px, py, 1.5, 0, Math.PI * 2)
                ctx.fill()
            }


            // حلقة الطاقة الداخلية
            var ringR = 128 + CavaService.bassEnergy * 8
            ctx.beginPath()
            ctx.arc(cx, cy, ringR, 0, Math.PI * 2)
            ctx.strokeStyle = Qt.alpha(Theme.m3_primary, 0.20 + CavaService.bassEnergy * 0.50)
            ctx.lineWidth   = 1.2 + CavaService.bassEnergy * 3.5
            ctx.stroke()
        }


        // ── وضع الموجة المزدوجة ──────────────────────
        function paintWave(ctx) {
            var bars = CavaService.barHeights   // ← CavaService
            var N    = bars.length
            var cx   = width / 2, cy = height / 2
            var step = width / N


            for (var pass = 0; pass < 2; pass++) {
                var dir = pass === 0 ? 1 : -1
                ctx.beginPath()
                for (var i = 0; i < N; i++) {
                    var x    = i * step
                    var norm = bars[i] / 100
                    var amp  = norm * 110 + CavaService.bassEnergy * 22
                    var y    = cy + dir * (Math.sin((i / N) * Math.PI * 2 + pass * Math.PI) * amp)
                    i === 0 ? ctx.moveTo(x, y) : ctx.lineTo(x, y)
                }


                var gWave = ctx.createLinearGradient(0, 0, width, 0)
                gWave.addColorStop(0.00, Qt.alpha(Theme.m3_primary, 0.00))
                gWave.addColorStop(0.15, Qt.alpha(Theme.m3_primary, pass === 0 ? 0.80 : 0.55))
                gWave.addColorStop(0.50, Qt.alpha(Theme.m3_primary, pass === 0 ? 1.00 : 0.70))
                gWave.addColorStop(0.85, Qt.alpha(Theme.m3_primary, pass === 0 ? 0.80 : 0.55))
                gWave.addColorStop(1.00, Qt.alpha(Theme.m3_primary, 0.00))


                ctx.strokeStyle = gWave
                ctx.lineWidth   = pass === 0 ? 2.8 : 1.6
                ctx.lineCap     = "round"
                ctx.stroke()
            }


            // خط مركزي خافت
            ctx.beginPath()
            ctx.moveTo(0, cy)
            ctx.lineTo(width, cy)
            ctx.strokeStyle = Qt.alpha(Theme.m3_outlineVariant, 0.15)
            ctx.lineWidth   = 0.5
            ctx.stroke()
        }


        // ── وضع الطيف ────────────────────────────────
        function paintSpectrum(ctx) {
            var bars  = CavaService.barHeights    // ← CavaService
            var peaks = CavaService.peakHeights   // ← CavaService
            var N     = bars.length
            var padB  = 30, padT = 40
            var aH    = height - padB - padT
            var bw    = width / N


            for (var i = 0; i < N; i++) {
                var norm  = bars[i] / 100
                var peakN = peaks[i] / 100
                var bh    = norm * aH + CavaService.bassEnergy * 16
                var peakY = height - padB - (peakN * aH + CavaService.bassEnergy * 16)
                var x     = i * bw


                var gSpec = ctx.createLinearGradient(x, height - padB - bh, x, height - padB)
                gSpec.addColorStop(0.00, Qt.alpha(Theme.m3_primary, 0.92))
                gSpec.addColorStop(0.55, Qt.alpha(Theme.m3_primary, 0.72))
                gSpec.addColorStop(1.00, Qt.alpha(Theme.m3_primary, 0.30))


                ctx.fillStyle = gSpec
                var rr = Math.min(3, bw * 0.38)
                ctx.beginPath()
                ctx.roundRect(x + 0.5, height - padB - bh, Math.max(1, bw - 1), bh, rr)
                ctx.fill()


                // شريط الذروة
                ctx.fillStyle = Qt.alpha(Theme.m3_primary, 0.80)
                ctx.fillRect(x + 0.5, peakY - 2, Math.max(1, bw - 1), 2)
            }
        }
    }


    // ═══════════════════════════════════════════
    // حلقة الحافة المضيئة (glowRing)
    // ═══════════════════════════════════════════
    Rectangle {
        id: glowRing
        anchors.centerIn: parent
        width:  276 + CavaService.avgEnergy * 16   // ← CavaService
        height: width
        radius: width / 2
        color:  "transparent"


        border.color: Qt.alpha(Theme.m3_primary, 0.22 + CavaService.avgEnergy * 0.52)
        border.width: 1.4 + CavaService.avgEnergy * 4.2


        Behavior on width        { NumberAnimation { duration: 50 } }
        Behavior on border.width { NumberAnimation { duration: 50 } }


        layer.enabled: true
        layer.effect: MultiEffect {
            blurEnabled: true
            blur: 0.40
            blurMax: 14
        }
    }


    // حلقة ثانوية دوّارة خافتة
    Rectangle {
        anchors.centerIn: parent
        width: 292; height: 292; radius: 146
        color: "transparent"
        border.color: Qt.alpha(Theme.m3_tertiary, 0.08 + CavaService.avgEnergy * 0.20)
        border.width: 1
        rotation: spinTimer.angle * 0.22
    }


    // ═══════════════════════════════════════════
    // ديسك الألبوم
    // ═══════════════════════════════════════════
    Rectangle {
        id: albumDisc
        anchors.centerIn: parent
        width:  260; height: 260
        radius: width / 2
        color:  Theme.m3_surfaceContainerHigh
        border.color: Qt.alpha(Theme.m3_outlineVariant, 0.25)
        border.width: 1


        scale:    root.musicService.isPlaying ? 1.0 + CavaService.bassEnergy * root.beatScale : 0.88
        rotation: spinTimer.angle


        Behavior on scale { NumberAnimation { duration: 65; easing.type: Easing.OutCubic } }


        layer.enabled: true
        layer.effect: MultiEffect {
            shadowEnabled:          true
            shadowColor:            Qt.rgba(0, 0, 0, 0.42)
            shadowBlur:             0.92
            shadowVerticalOffset:   14
            shadowHorizontalOffset: 0
        }


        ClippingRectangle {
            anchors { fill: parent; margins: 4 }
            radius: width / 2
            clip:   true


            Image {
                anchors.fill: parent
                source:       root.musicService.artUrl ?? ""
                fillMode:     Image.PreserveAspectCrop
                asynchronous: true
                opacity:      status === Image.Ready ? 1.0 : 0.0
                Behavior on opacity { NumberAnimation { duration: 550 } }
            }


            // تدرج شعاعي
            Rectangle {
                anchors.fill: parent
                radius: parent.radius
                color: "transparent"
                gradient: Gradient {
                    orientation: Gradient.Radial
                    GradientStop { position: 0.50; color: "transparent" }
                    GradientStop { position: 1.00; color: Qt.rgba(0, 0, 0, 0.40) }
                }
            }


            // بريق علوي
            Rectangle {
                anchors { top: parent.top; left: parent.left; right: parent.right }
                height: parent.height * 0.44
                radius: parent.radius
                color: "transparent"
                gradient: Gradient {
                    GradientStop { position: 0.0; color: Qt.alpha("white", 0.12) }
                    GradientStop { position: 1.0; color: "transparent" }
                }
            }


            // أيقونة افتراضية
            Text {
                visible: !root.musicService.artUrl
                anchors.centerIn: parent
                text: "󰝚"
                font.pixelSize: 78
                color: Theme.m3_primary
                opacity: 0.35
            }
        }
    }


    // ═══════════════════════════════════════════
    // Timer الدوران
    // ═══════════════════════════════════════════
    Timer {
        id: spinTimer
        property real angle: 0
        interval: 16
        repeat:   true
        running:  root.musicService.isPlaying
        onTriggered: {
            var speed = root.spinBase + CavaService.bassEnergy * root.spinBeat
            angle = (angle + speed) % 360
        }
    }


    // إعادة الرسم عند تغيير الوضع
    onVisualModeChanged: vizCanvas.requestPaint()
}