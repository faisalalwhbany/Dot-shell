// WavyProgress.qml
import QtQuick
import qs.themes 1.0

Item {
    id: root
    property real value: 0
    property bool rtl: true
    property color activeColor: Theme.m3_primary
    property color trackColor: Qt.alpha(Theme.m3_onSurface, 0.14)
    property real amplitude: 2.6
    property real wavelength: 26
    property real strokeWidth: 3.8
    property real phase: 0
    property bool showStopDot: true
    implicitHeight: 16

    readonly property real clampedValue: Math.max(0, Math.min(1, value))
    // إخماد الموجة تدريجياً عند البداية وعند الاكتمال الكامل 100% وفق مواصفات M3 Expressive
    readonly property real effectiveAmplitude: {
        if (clampedValue <= 0.02 || clampedValue >= 0.995) return 0
        const edgeFade = Math.min(1.0, Math.min(clampedValue * 12, (1.0 - clampedValue) * 16))
        return amplitude * edgeFade
    }

    Behavior on value { NumberAnimation { duration: 340; easing.type: Easing.OutQuint } }

    NumberAnimation on phase {
        running: root.visible && root.clampedValue > 0 && root.clampedValue < 1.0 && root.amplitude > 0
        from: 0; to: Math.PI * 2; duration: 1350; loops: Animation.Infinite
    }

    onPhaseChanged:            canvas.requestPaint()
    onValueChanged:            canvas.requestPaint()
    onEffectiveAmplitudeChanged: canvas.requestPaint()
    onActiveColorChanged:      canvas.requestPaint()
    onTrackColorChanged:       canvas.requestPaint()
    onWidthChanged:            canvas.requestPaint()

    Canvas {
        id: canvas
        anchors.fill: parent
        renderTarget: Canvas.FramebufferObject

        onPaint: {
            const ctx = getContext("2d")
            ctx.reset()
            const w = width, mid = height / 2, sw = root.strokeWidth
            const pad = sw / 2 + 1
            const usableW = Math.max(0, w - pad * 2)
            const endX = pad + root.clampedValue * usableW

            ctx.lineCap = "round"
            ctx.lineJoin = "round"
            ctx.lineWidth = sw

            if (root.rtl) {
                ctx.translate(w, 0)
                ctx.scale(-1, 1)
            }

            // 1. رسم المسار غير المكتمل مع فجوة M3 Expressive (Gap)
            const trackStart = root.clampedValue > 0.01 ? (endX + sw * 1.6) : pad
            const trackEnd = w - pad
            if (trackStart < trackEnd) {
                ctx.strokeStyle = root.trackColor
                ctx.beginPath()
                ctx.moveTo(trackStart, mid)
                ctx.lineTo(trackEnd, mid)
                ctx.stroke()
            }

            // 2. نقطة التوقف التعبيرية في نهاية المسار (M3 Stop Indicator)
            if (root.showStopDot && root.clampedValue < 0.98) {
                ctx.fillStyle = root.activeColor
                ctx.beginPath()
                ctx.arc(trackEnd, mid, sw * 0.55, 0, Math.PI * 2)
                ctx.fill()
            }

            // 3. رسم الموجة النشطة
            if (endX > pad + 1) {
                const k = (2 * Math.PI) / root.wavelength
                const amp = root.effectiveAmplitude
                ctx.strokeStyle = root.activeColor
                ctx.beginPath()
                for (let x = pad; x <= endX; x += 1.25) {
                    const y = mid + Math.sin((x - pad) * k - root.phase) * amp
                    if (x === pad) ctx.moveTo(x, y); else ctx.lineTo(x, y)
                }
                ctx.stroke()
            }
        }
    }
}