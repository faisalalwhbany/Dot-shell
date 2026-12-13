// M3ShapeMorph.qml
import QtQuick
import qs.themes 1.0

Item {
    id: root

    property color shapeColor: Theme.m3_primary
    property color containerColor: Qt.alpha(Theme.m3_primaryContainer, 0.55)
    property bool  contained: true
    property int   containerSize: 48
    property int   shapeSize: 24
    property bool  running: true
    property bool  rotateShape: false
    property bool  showShapeName: true

    property int   morphDuration: 900
    property int   holdDuration: 1300

    property var   sequence: ["circle","cookie6","cookie9","gem","heart","flower","pill","triangle"]

    width: containerSize; height: containerSize

    readonly property var shapeDefs: ({
        circle:        { type:"star", sides:24, inner:1.0,  corner:1.0,  rot:0 },
        square:        { type:"star", sides:4,  inner:1.0,  corner:0.30, rot:45 },
        slanted:       { type:"star", sides:4,  inner:0.94, corner:0.22, rot:23 },
        arch:          { type:"special", kind:"arch" },
        semiCircle:    { type:"special", kind:"semiCircle" },

        oval:          { type:"ellipse", rx:1.30, ry:0.85, rot:-32 },
        pill:          { type:"star", sides:16, inner:0.96, corner:1.0,  rot:0 },
        triangle:      { type:"star", sides:3,  inner:0.42, corner:0.34, rot:-90 },
        arrow:         { type:"star", sides:3,  inner:0.62, corner:0.20, rot:-90 },
        fan:           { type:"special", kind:"fan" },

        diamond:       { type:"star", sides:4,  inner:0.55, corner:0.06, rot:0 },
        clamShell:     { type:"special", kind:"clamShell" },
        pentagon:      { type:"star", sides:5,  inner:0.88, corner:0.28, rot:-90 },
        gem:           { type:"star", sides:6,  inner:0.86, corner:0.30, rot:-90 },
        verySunny:     { type:"star", sides:12, inner:0.78, corner:0.55, rot:0 },

        sunny:         { type:"star", sides:8,  inner:0.82, corner:0.62, rot:0 },
        cookie4:       { type:"star", sides:4,  inner:0.68, corner:0.85, rot:45 },
        cookie6:       { type:"star", sides:6,  inner:0.80, corner:0.80, rot:0 },
        cookie7:       { type:"star", sides:7,  inner:0.82, corner:0.80, rot:0 },
        cookie9:       { type:"star", sides:9,  inner:0.84, corner:0.80, rot:0 },

        cookie12:      { type:"star", sides:12, inner:0.86, corner:0.82, rot:0 },
        clover4:       { type:"star", sides:4,  inner:0.48, corner:0.90, rot:45 },
        clover8:       { type:"star", sides:8,  inner:0.60, corner:0.75, rot:0 },
        burst:         { type:"star", sides:10, inner:0.68, corner:0.0,  rot:0 },
        softBurst:     { type:"star", sides:10, inner:0.78, corner:0.42, rot:0 },

        boom:          { type:"star", sides:16, inner:0.62, corner:0.0,  rot:0 },
        softBoom:      { type:"star", sides:14, inner:0.80, corner:0.55, rot:0 },
        flower:        { type:"star", sides:8,  inner:0.50, corner:0.55, rot:0 },
        puffy:         { type:"star", sides:12, inner:0.90, corner:0.95, rot:0 },
        puffyDiamond:  { type:"star", sides:4,  inner:0.55, corner:0.85, rot:45 },

        ghostish:      { type:"special", kind:"ghostish" },
        pixelCircle:   { type:"special", kind:"pixelCircle" },
        pixelTriangle: { type:"special", kind:"pixelTriangle" },
        bun:           { type:"special", kind:"bun" },
        heart:         { type:"special", kind:"heart" }
    })

    Rectangle {
        anchors.centerIn: parent
        width:  root.contained ? root.containerSize : 0
        height: width
        radius: width / 2
        color:  root.contained ? root.containerColor : "transparent"
        Behavior on color { ColorAnimation { duration: 280 } }
    }

    property int  step: 0
    property real morphT: 0.0
    readonly property string curName:  sequence[step % sequence.length]
    readonly property string nextName: sequence[(step + 1) % sequence.length]

    Canvas {
        id: cv
        anchors.centerIn: parent
        width:  root.shapeSize * 2.4
        height: root.shapeSize * 2.4
        antialiasing: true

        function drawStar(ctx, def, r) {
            const cx = width/2, cy = height/2
            const n = def.sides
            const outerR = r
            const innerR = r * def.inner
            const rot = ((def.rot || 0) * Math.PI) / 180 - Math.PI/2
            const smooth = def.corner

            const pts = []
            for (let i = 0; i < n * 2; i++) {
                const ang = rot + (Math.PI * i) / n
                const rad = (i % 2 === 0) ? outerR : innerR
                pts.push({ x: cx + Math.cos(ang) * rad, y: cy + Math.sin(ang) * rad })
            }

            const mids = pts.map((p, i) => {
                const q = pts[(i + 1) % pts.length]
                return { x: (p.x + q.x) / 2, y: (p.y + q.y) / 2 }
            })

            ctx.beginPath()
            ctx.moveTo(mids[mids.length - 1].x, mids[mids.length - 1].y)

            for (let i = 0; i < pts.length; i++) {
                const p = pts[i]
                const nextMid = mids[i]
                const prevMid = mids[(i - 1 + mids.length) % mids.length]

                if (smooth <= 0.02) {
                    ctx.lineTo(p.x, p.y)
                } else {
                    const tension = 1 - (smooth * 0.85);

                    const cp1x = p.x - (p.x - prevMid.x) * tension;
                    const cp1y = p.y - (p.y - prevMid.y) * tension;

                    const cp2x = p.x - (p.x - nextMid.x) * tension;
                    const cp2y = p.y - (p.y - nextMid.y) * tension;

                    ctx.bezierCurveTo(cp1x, cp1y, cp2x, cp2y, nextMid.x, nextMid.y)
                }
            }
            ctx.closePath()
        }

        function drawEllipse(ctx, def, r) {
            const cx = width/2, cy = height/2
            ctx.save()
            ctx.translate(cx, cy)
            ctx.rotate(((def.rot||0) * Math.PI) / 180)
            ctx.beginPath()
            ctx.ellipse(-r*def.rx, -r*def.ry, r*def.rx*2, r*def.ry*2)
            ctx.restore()
        }

        function drawSpecial(ctx, def, r) {
            const cx = width/2, cy = height/2
            ctx.beginPath()
            switch(def.kind) {
                case "semiCircle":
                    ctx.moveTo(cx-r, cy+r*0.15)
                    ctx.arc(cx, cy+r*0.15, r, Math.PI, 0, false)
                    ctx.lineTo(cx+r, cy+r*0.15)
                    ctx.closePath()
                    break
                case "arch":
                    ctx.moveTo(cx-r, cy+r)
                    ctx.lineTo(cx-r, cy-r*0.1)
                    ctx.arc(cx, cy-r*0.1, r, Math.PI, 0, false)
                    ctx.lineTo(cx+r, cy+r)
                    ctx.closePath()
                    break
                case "clamShell":
                    ctx.moveTo(cx-r, cy)
                    ctx.bezierCurveTo(cx-r, cy-r, cx+r, cy-r, cx+r, cy)
                    ctx.bezierCurveTo(cx+r*0.6, cy+r*0.9, cx-r*0.6, cy+r*0.9, cx-r, cy)
                    ctx.closePath()
                    break
                case "fan":
                    ctx.moveTo(cx-r, cy+r)
                    ctx.lineTo(cx-r, cy-r*0.85)
                    ctx.arc(cx-r, cy+r, r*1.0, -Math.PI/2, 0, false)
                    ctx.closePath()
                    break
                case "ghostish":
                    ctx.moveTo(cx-r, cy+r*0.75)
                    ctx.arc(cx-r*0.45, cy-r*0.05, r*0.55, Math.PI, 0, false)
                    ctx.arc(cx+r*0.45, cy-r*0.05, r*0.55, Math.PI, 0, false)
                    ctx.quadraticCurveTo(cx+r, cy+r*0.85, cx+r*0.55, cy+r*0.75)
                    ctx.quadraticCurveTo(cx, cy+r*1.0, cx-r*0.55, cy+r*0.75)
                    ctx.closePath()
                    break
                case "bun":
                    ctx.moveTo(cx-r, cy-r*0.5)
                    ctx.quadraticCurveTo(cx, cy-r*0.75, cx+r, cy-r*0.5)
                    ctx.quadraticCurveTo(cx+r*0.55, cy, cx+r, cy+r*0.5)
                    ctx.quadraticCurveTo(cx, cy+r*0.75, cx-r, cy+r*0.5)
                    ctx.quadraticCurveTo(cx-r*0.55, cy, cx-r, cy-r*0.5)
                    ctx.closePath()
                    break
                case "heart":
                    ctx.moveTo(cx, cy+r*0.9)
                    ctx.bezierCurveTo(cx-r*1.35, cy-r*0.1, cx-r*0.5, cy-r*1.15, cx, cy-r*0.4)
                    ctx.bezierCurveTo(cx+r*0.5, cy-r*1.15, cx+r*1.35, cy-r*0.1, cx, cy+r*0.9)
                    ctx.closePath()
                    break
                case "pixelCircle":
                    drawPixel(ctx, cx, cy, r, "circle")
                    return
                case "pixelTriangle":
                    drawPixel(ctx, cx, cy, r, "triangle")
                    return
            }
        }

        function drawPixel(ctx, cx, cy, r, shape) {
            const cells = 9
            const cell = (r*2)/cells
            ctx.beginPath()
            for (let yi=0; yi<cells; yi++) {
                for (let xi=0; xi<cells; xi++) {
                    const px = cx - r + xi*cell
                    const py = cy - r + yi*cell
                    const dx = (xi+0.5)/cells*2-1
                    const dy = (yi+0.5)/cells*2-1
                    let inside
                    if (shape === "circle") inside = (dx*dx+dy*dy <= 1.0)
                    else inside = (dx <= 0.9) && (Math.abs(dy) <= (dx*0.5 + 0.5))
                    if (inside) ctx.rect(px, py, cell*0.9, cell*0.9)
                }
            }
        }

        function pathFor(ctx, name, r) {
            const def = root.shapeDefs[name]
            if (!def) return
            if (def.type === "ellipse") drawEllipse(ctx, def, r)
            else if (def.type === "star") drawStar(ctx, def, r)
            else drawSpecial(ctx, def, r)
        }

        onPaint: {
            const ctx = getContext("2d")
            ctx.reset()
            const r = root.shapeSize * 0.5
            ctx.fillStyle = root.shapeColor

            ctx.globalAlpha = 1.0 - root.morphT
            pathFor(ctx, root.curName, r)
            ctx.fill()

            ctx.globalAlpha = root.morphT
            pathFor(ctx, root.nextName, r)
            ctx.fill()

            ctx.globalAlpha = 1.0
        }

        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()

        RotationAnimator on rotation {
            running: root.running && root.rotateShape
            from: 0; to: 360
            duration: 4666
            loops: Animation.Infinite
            easing.type: Easing.Linear
        }
    }

    // --- خلفية لونية متمددة بذكاء حول النص ---
    Rectangle {
        id: textContainer
        anchors.top: parent.bottom
        anchors.topMargin: 12
        anchors.horizontalCenter: parent.horizontalCenter

        width: Math.max(text1.implicitWidth, text2.implicitWidth) + 24
        height: 24
        radius: height / 2

        color: root.containerColor
        visible: root.showShapeName

        Text {
            id: text1
            anchors.centerIn: parent
            text: root.curName
            color: root.shapeColor
            opacity: 1.0 - root.morphT
            font.pixelSize: 12
            font.bold: true
            font.capitalization: Font.Capitalize
        }

        Text {
            id: text2
            anchors.centerIn: parent
            text: root.nextName
            color: root.shapeColor
            opacity: root.morphT
            font.pixelSize: 12
            font.bold: true
            font.capitalization: Font.Capitalize
        }
    }

    onShapeColorChanged: cv.requestPaint()
    onStepChanged: cv.requestPaint()
    onMorphTChanged: cv.requestPaint()

    

    SequentialAnimation {
        running: root.running
        loops: Animation.Infinite
        PauseAnimation { duration: root.holdDuration }
        NumberAnimation {
            target: root; property: "morphT"
            from: 0; to: 1
            duration: root.morphDuration
            easing.type: Easing.BezierSpline
            // Expressive default spatial: cubic-bezier(0.38, 1.21, 0.22, 1.00)
            easing.bezierCurve: [0.38, 1.21, 0.22, 1.00, 1.0, 1.0]
        }
        ScriptAction { script: root.step = (root.step + 1) % root.sequence.length }
        ScriptAction { script: root.morphT = 0 }
    }
}