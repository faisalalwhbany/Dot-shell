import QtQuick
import QtQuick.Layouts
import qs.themes 1.0

ColumnLayout {
    id: root
    Layout.fillWidth: true
    spacing: 6

    property var musicService
    property bool isDragging: false
    property real waveOffset: 0

    property real waveHeight: musicService.isPlaying ? 4 : 0
    Behavior on waveHeight {
        NumberAnimation { duration: 300; easing.type: Easing.OutQuint }
    }

    // ✅ فقط الإشارات الموجودة فعلاً في MusicManager
    Connections {
        target: root.musicService

        function onPositionChanged() {
            if (!root.isDragging) squigglyCanvas.requestPaint();
        }
        function onIsPlayingChanged() {
            squigglyCanvas.requestPaint();
        }
        // ✅ title يتغير عند تغيير الأغنية — بديل onMetadataChanged
        function onTitleChanged() {
            root.waveOffset = 0;
            squigglyCanvas.requestPaint();
        }
    }

    Timer {
        id: refreshTimer
        interval: 16
        running: root.musicService.isPlaying || root.waveHeight > 0
        repeat: true
        onTriggered: {
            if (root.musicService.isPlaying) root.waveOffset += 0.08;
            squigglyCanvas.requestPaint();
        }
    }

    Item {
        id: squigglyContainer
        Layout.fillWidth: true
        Layout.preferredHeight: 30

        Canvas {
            id: squigglyCanvas
            anchors.fill: parent
            antialiasing: true
            onPaint: {
                var ctx = getContext("2d");
                ctx.reset();
                var duration = Math.max(root.musicService.duration, 1);
                var progressX = width * (root.musicService.position / duration);

                ctx.lineWidth = 2.5;
                ctx.strokeStyle = Theme.m3_primary;
                ctx.lineCap = "round";
                ctx.beginPath();
                for (var x = 0; x <= progressX; x += 1) {
                    var y = (height / 2) + Math.sin(x * 0.18 - root.waveOffset) * root.waveHeight;
                    if (x === 0) ctx.moveTo(x, y); else ctx.lineTo(x, y);
                }
                ctx.stroke();

                ctx.beginPath();
                ctx.strokeStyle = Qt.alpha("white", 0.1);
                ctx.moveTo(progressX, height / 2);
                ctx.lineTo(width, height / 2);
                ctx.stroke();

                ctx.fillStyle = "white";
                ctx.fillRect(progressX - 1.5, (height / 2) - 10, 3, 20);
            }
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            preventStealing: true

            function updatePos(mouse) {
                let clampedX = Math.max(0, Math.min(mouse.x, width));
                root.musicService.position = (clampedX / width) * root.musicService.duration;
                squigglyCanvas.requestPaint();
            }

            onPressed:         (mouse) => { root.isDragging = true; updatePos(mouse); }
            onPositionChanged: (mouse) => { if (pressed) updatePos(mouse); }
            onReleased: {
                if (root.musicService.activePlayer)
                    root.musicService.activePlayer.position = root.musicService.position;
                unlockTimer.restart();
            }
        }
    }

    Timer {
        id: unlockTimer
        interval: 500
        onTriggered: root.isDragging = false
    }

    RowLayout {
        Layout.fillWidth: true
        Layout.leftMargin: 5
        Layout.rightMargin: 5

        Text {
            text: formatTime(root.musicService.position)
            color: "white"
            font.pixelSize: 12
            opacity: 0.7
        }
        Item { Layout.fillWidth: true }
        Text {
            text: formatTime(root.musicService.duration)
            color: "white"
            font.pixelSize: 12
            opacity: 0.7
        }
    }

    function formatTime(s) {
        if (isNaN(s) || s < 0) return "0:00";
        let mins = Math.floor(s / 60);
        let secs = Math.floor(s % 60);
        return mins + ":" + (secs < 10 ? "0" : "") + secs;
    }
}