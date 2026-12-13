// BatteryShape.qml
// رسم البطارية بـ Canvas
import QtQuick
import qs.services

Canvas {
    id: root
    property int  percentage:    75
    property bool isCharging:    false
    property bool isFullCharged: false
    property bool isCritical:    false
    property bool isLow:         false

    onPercentageChanged:    requestPaint()
    onIsChargingChanged:    requestPaint()
    onIsFullChargedChanged: requestPaint()
    onIsCriticalChanged:    requestPaint()
    onIsLowChanged:         requestPaint()

    onPaint: {
        const ctx = getContext("2d")
        const w = width, h = height
        ctx.clearRect(0, 0, w, h)

        const bw   = w - 7
        const r    = 4
        const termW = 5
        const termH = h * 0.42
        const fillW = Math.max(4, (bw - 4) * percentage / 100)

        // لون الملء بحسب الحالة
        let c1, c2
        if (isCritical) {
            c1 = "#ff3333"; c2 = "#ff6666"
        } else if (isFullCharged) {
            c1 = "#00c07a"; c2 = "#00ffc0"
        } else if (isCharging) {
            c1 = "#5060ee"; c2 = "#9060ff"
        } else if (isLow) {
            c1 = "#ee7700"; c2 = "#ffcc33"
        } else {
            c1 = "#2255cc"; c2 = "#5599ff"
        }

        // جسم البطارية
        ctx.beginPath()
        ctx.roundRect(0, 0, bw, h, r)
        ctx.strokeStyle = "rgba(255,255,255,0.22)"
        ctx.lineWidth   = 1.5
        ctx.stroke()

        // ملء بـ gradient
        ctx.save()
        ctx.beginPath()
        ctx.roundRect(2, 2, bw - 4, h - 4, r - 1)
        ctx.clip()

        const grad = ctx.createLinearGradient(2, 0, 2 + fillW, 0)
        grad.addColorStop(0, c1)
        grad.addColorStop(1, c2)
        ctx.fillStyle = grad
        ctx.fillRect(2, 2, fillW, h - 4)
        ctx.restore()

        // طرف البطارية
        ctx.fillStyle = "rgba(255,255,255,0.28)"
        ctx.beginPath()
        ctx.roundRect(bw + 2, (h - termH) / 2, termW, termH, 2)
        ctx.fill()

        // رمز البرق
        if (isCharging || isFullCharged) {
            ctx.fillStyle   = "rgba(255,255,255,0.9)"
            ctx.font        = `bold ${Math.round(h * 0.7)}px sans-serif`
            ctx.textAlign   = "center"
            ctx.textBaseline = "middle"
            ctx.fillText("⚡", bw / 2 - 1, h / 2 + 1)
        }

        // تحذير حرج
        if (isCritical) {
            ctx.fillStyle   = "rgba(255,255,255,0.9)"
            ctx.font        = `${Math.round(h * 0.65)}px sans-serif`
            ctx.textAlign   = "center"
            ctx.textBaseline = "middle"
            ctx.fillText("!", bw / 2, h / 2)
        }
    }
}