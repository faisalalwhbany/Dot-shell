// WaveProgressBar.qml
import QtQuick
import qs.themes 1.0

Item {
    id: root

    // مرجع لمدير الموسيقى (يتم تمريره من الخارج)
    property var music: null
    
    // ===== خصائص التحكم في المظهر =====
    property real lineThickness: 4       // سماكة خط الشريط/الموجة
    property real handleThickness: 4     // سماكة (عرض) المقبض
    property real handleHeight: 16       // ارتفاع المقبض
    property real handleRadius: 2        // ✅ استدارة حواف المقبض (Radius)
    property real waveAmplitude: 2.5     // ارتفاع الموجة (Amplitude)
    property real waveDensity: 4         // كثافة الموجة (كلما قل الرقم زادت الكثافة)
    
    onLineThicknessChanged:   squigglyBar.requestPaint()
    onHandleThicknessChanged: squigglyBar.requestPaint()
    onHandleHeightChanged:    squigglyBar.requestPaint()
    onHandleRadiusChanged:    squigglyBar.requestPaint() // ✅ تحديث عند تغيير الاستدارة
    onWaveAmplitudeChanged:   squigglyBar.requestPaint()
    onWaveDensityChanged:     squigglyBar.requestPaint()
    
    // خصائص داخلية للتحكم بالحالة
    property bool isDragging: false
    property real waveOffset: 0.0

    // ارتفاع افتراضي للودجت
    implicitHeight: 28

    // تايمر حركة الموجة
    Timer {
        id: waveTimer
        interval: 16
        running: root.music && root.music.isPlaying && !root.isDragging
        repeat: true
        onTriggered: {
            root.waveOffset -= 0.06
            squigglyBar.requestPaint()
        }
    }

    Canvas {
        id: squigglyBar
        anchors.fill: parent
        anchors.verticalCenter: parent.verticalCenter

        property real progress: (root.music && root.music.duration > 0)
            ? Math.max(0, Math.min(1, (root.music.position / root.music.duration)))
            : 0
            
        property real currentAmplitude: (root.music && root.music.isPlaying) ? root.waveAmplitude : 0.0

        Behavior on currentAmplitude {
            NumberAnimation { duration: 500; easing.type: Easing.OutElastic; easing.overshoot: 1.2 }
        }

        onCurrentAmplitudeChanged: requestPaint()
        onProgressChanged:  requestPaint()

        onPaint: {
            let ctx = getContext("2d")
            ctx.reset()
            let w = width, h = height, centerY = h / 2
            let progressX = w * progress

            ctx.lineWidth = root.lineThickness 
            ctx.lineCap   = "round"
            ctx.lineJoin  = "round"

            // المسار المتبقي
            ctx.beginPath()
            ctx.strokeStyle = Qt.alpha(Theme.m3_onSurfaceVariant, 0.25)
            ctx.moveTo(progressX, centerY)
            ctx.lineTo(w, centerY)
            ctx.stroke()

            // المسار النشط (الموجة)
            if (progressX > 0) {
                ctx.beginPath()
                ctx.strokeStyle = Theme.m3_primary
                
                let wavelength = Math.max(0.1, root.waveDensity) 
                for (let x = 0; x <= progressX; x += 1) {
                    let y = centerY + Math.sin((x / wavelength) + root.waveOffset) * currentAmplitude
                    if (x === 0) ctx.moveTo(x, y)
                    else         ctx.lineTo(x, y)
                }
                ctx.stroke()
            }

            // ✅ المقبض بحواف دائرية (Rounded Rectangle)
            let handleW = root.isDragging ? (root.handleThickness + 1.5) : root.handleThickness
            let handleH = root.isDragging ? (root.handleHeight * 1.5) : root.handleHeight 
            let hX = progressX - (handleW / 2)
            let hY = centerY - (handleH / 2)

            ctx.beginPath()
            ctx.fillStyle = Theme.m3_primary
            // استخدام roundedRect بدلاً من fillRect
            ctx.roundedRect(hX, hY, handleW, handleH, root.handleRadius, root.handleRadius)
            ctx.fill()
            
            // ✅ توهج خلفي ديناميكي بحواف دائرية تتناسب مع المقبض
            /*if (root.isDragging) {
                let glowW = handleW + 12
                let glowH = handleH + 16
                let gX = progressX - (glowW / 2)
                let gY = centerY - (glowH / 2)
                let glowRadius = root.handleRadius + 4 // زيادة استدارة التوهج لتبدو طبيعية
                
                ctx.beginPath()
                ctx.fillStyle = Qt.alpha(Theme.m3_primary, 0.25)
                ctx.roundedRect(gX, gY, glowW, glowH, glowRadius, glowRadius)
                ctx.fill()
            }*/
        }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape:  Qt.PointingHandCursor
        preventStealing: true

        function updatePos(mouse) {
            if (!root.music) return
            let ratio = Math.max(0, Math.min(1, mouse.x / width))
            root.music.position = ratio * root.music.duration
            squigglyBar.requestPaint()
        }

        onPressed:         (mouse) => { root.isDragging = true;  updatePos(mouse) }
        onPositionChanged: (mouse) => { if (pressed) updatePos(mouse) }
        onReleased:        (mouse) => {
            updatePos(mouse)
            if (root.music && root.music.activePlayer)
                root.music.activePlayer.position = root.music.position
            root.isDragging = false
            squigglyBar.requestPaint()
        }
    }
}