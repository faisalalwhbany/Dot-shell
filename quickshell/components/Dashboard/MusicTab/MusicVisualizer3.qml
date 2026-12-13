import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import qs.themes 1.0

Item {
    id: root
    Layout.fillWidth: true
    Layout.preferredHeight: 280

    property var musicService
    property var barHeights: []

    Canvas {
        id: visualizerCanvas
        anchors.fill: parent
        antialiasing: true
        
        onPaint: {
            var ctx = getContext("2d"); ctx.reset();
            if (root.barHeights.length === 0) return;

            var centerX = width / 2;
            var centerY = height / 2;
            var innerRadius = 98; // القطر الداخلي للموجة

            // إنشاء تدرج لوني دائري للموجة المتصلة
            var gradient = ctx.createRadialGradient(centerX, centerY, innerRadius, centerX, centerY, innerRadius + 40);
            gradient.addColorStop(0, Theme.m3_primary);
            gradient.addColorStop(1, Qt.alpha(Theme.m3_primary, 0.2));

            ctx.fillStyle = gradient;
            ctx.beginPath();

            // رسم الموجة كمسار متصل واحد
            for (var i = 0; i <= root.barHeights.length; i++) {
                // نستخدم المودولو لضمان إغلاق الدائرة بسلاسة عند النقطة الأخيرة
                var index = i % root.barHeights.length;
                var angle = (index / root.barHeights.length) * Math.PI * 2;
                var h = root.barHeights[index];
                
                var x = centerX + Math.cos(angle) * (innerRadius + h);
                var y = centerY + Math.sin(angle) * (innerRadius + h);

                if (i === 0) {
                    ctx.moveTo(x, y);
                } else {
                    // استخدام bezierCurveTo أو lineTo لجعل الحواف متصلة
                    ctx.lineTo(x, y);
                }
            }

            // العودة للدائرة الداخلية لإغلاق الشكل وتعبئته
            for (var j = root.barHeights.length; j >= 0; j--) {
                var angleBack = (j / root.barHeights.length) * Math.PI * 2;
                var xb = centerX + Math.cos(angleBack) * innerRadius;
                var yb = centerY + Math.sin(angleBack) * innerRadius;
                ctx.lineTo(xb, yb);
            }

            ctx.closePath();
            ctx.fill();
        }
    }

    // صورة الألبوم في المنتصف (بدون تغيير)
    Rectangle {
        anchors.centerIn: parent
        width: 190; height: 190; radius: 95
        color: "transparent"
        layer.enabled: true
        layer.effect: Qt.createQmlObject('import QtQuick.Effects; MultiEffect { shadowEnabled: true; shadowBlur: 0.4; shadowColor: "black" }', root)

        ClippingRectangle {
            id: albumArt
            anchors.fill: parent; radius: 95; clip: true

            Image { 
                anchors.fill: parent
                source: root.musicService.artUrl
                fillMode: Image.PreserveAspectCrop
            }
            Text { 
                visible: root.musicService.artUrl === ""
                anchors.centerIn: parent; text: "󰝚"; font.pixelSize: 75; color: Theme.m3_onSurfaceVariant 
            }

            // ✅ الحل النهائي: Timer + rotation manual
            Timer {
                id: rotationTimer
                interval: 50       // كل 50ms = 20 frame/s
                repeat: true
                running: root.musicService.isPlaying
                onTriggered: albumArt.rotation = (albumArt.rotation + (360 / (25000 / interval))) % 360
            }
        }
    }

    onBarHeightsChanged: visualizerCanvas.requestPaint()
}