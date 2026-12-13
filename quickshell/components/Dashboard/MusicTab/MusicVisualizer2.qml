//MusicVisualizer.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell.Widgets
import qs.themes 1.0

Item {
    id: root
    Layout.fillWidth: true
    Layout.preferredHeight: 350 // زيادة بسيطة للمساحة

    property var musicService
    property var barHeights: []

    // ── تأثير التوهج الخلفي (Ambient Glow) ──
    Rectangle {
        id: ambientGlow
        anchors.centerIn: parent
        // حجم يتمدد مع الموسيقى
        width: 240 + (root.barHeights[5] || 0) * 1.5
        height: width; radius: width / 2
        color: Theme.m3_primary
        opacity: root.musicService.isPlaying ? 0.15 : 0.0
        
        layer.enabled: true
        layer.effect: MultiEffect {
            blurEnabled: true
            blur: 1.0
            blurMax: 64
        }
        
        Behavior on width { NumberAnimation { duration: 100 } }
        Behavior on opacity { NumberAnimation { duration: 500 } }
    }

    // ── المحلل المرئي الدائري المطور ──
    Canvas {
        id: visualizerCanvas
        anchors.fill: parent
        antialiasing: true
        opacity: root.musicService.isPlaying ? 1.0 : 0.0
        
        Behavior on opacity { NumberAnimation { duration: 400 } }

        onPaint: {
            var ctx = getContext("2d"); ctx.reset();
            if (root.barHeights.length === 0) return;

            var centerX = width / 2;
            var centerY = height / 2;
            var innerRadius = 135; // ترك مسافة بسيطة حول الصورة

            // إعداد التدرج اللوني (Gradient)
            var gradient = ctx.createRadialGradient(centerX, centerY, innerRadius, centerX, centerY, innerRadius + 60);
            gradient.addColorStop(0, Theme.m3_primary);
            gradient.addColorStop(1, Qt.alpha(Theme.m3_tertiary, 0.2));

            ctx.strokeStyle = gradient;
            ctx.lineWidth = 5; // خطوط أعرض وأكثر بروزاً
            ctx.lineCap = "round";

            for (var i = 0; i < root.barHeights.length; i++) {
                var angle = (i / root.barHeights.length) * Math.PI * 2;
                // إضافة تنعيم بسيط للحركة
                var h = Math.max(4, root.barHeights[i]); 

                var startX = centerX + Math.cos(angle) * innerRadius;
                var startY = centerY + Math.sin(angle) * innerRadius;
                var endX   = centerX + Math.cos(angle) * (innerRadius + h);
                var endY   = centerY + Math.sin(angle) * (innerRadius + h);

                ctx.beginPath();
                ctx.moveTo(startX, startY);
                ctx.lineTo(endX, endY);
                ctx.stroke();
            }
        }
    }

    // ── صورة الألبوم بتصميم M3 ──
    Rectangle {
        id: albumContainer
        anchors.centerIn: parent
        width: 260; height: 260; radius: width / 2
        color: Theme.m3_surfaceContainerHigh
        border.color: Qt.alpha(Theme.m3_outlineVariant, 0.5)
        border.width: 1

        scale: root.musicService.isPlaying ? 1.0 : 0.9
        rotation: rotationTimer.running ? rotationTimer.angle : 0

        // إضافة ظل عميق للبروز
        layer.enabled: true
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: Qt.rgba(0,0,0,0.2)
            shadowBlur: 0.8
            shadowVerticalOffset: 8
        }

        ClippingRectangle {
            anchors.fill: parent; anchors.margins: 6 // هامش بسيط لإظهار الإطار
            radius: width / 2; clip: true

            Image {
                anchors.fill: parent
                source: root.musicService.artUrl || ""
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                // تأثير تلاشي عند تغيير الصورة
                opacity: status === Image.Ready ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 500 } }
            }

            // أيقونة بديلة في حال عدم وجود صورة
            Text {
                visible: !root.musicService.artUrl
                anchors.centerIn: parent
                text: "󰝚"; font.pixelSize: 80
                color: Theme.m3_primary
            }
        }

        Behavior on scale { NumberAnimation { duration: 600; easing.type: Easing.OutBack } }
    }

    // ── منطق الدوران الانسيابي ──
    Timer {
        id: rotationTimer
        property real angle: 0
        interval: 16 // 60 FPS
        repeat: true
        running: root.musicService.isPlaying
        onTriggered: angle = (angle + 0.5) % 360
    }

    onBarHeightsChanged: visualizerCanvas.requestPaint()
}