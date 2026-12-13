import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.themes

Rectangle {
    id: audioRoot
    Layout.fillWidth: true
    Layout.preferredHeight: 70
    radius: 20
    color: Theme.m3_surfaceContainerHigh

    property int volume: 0
    property bool isMuted: false

    // 1. قراءة مستوى الصوت والحالة
    Process {
        id: readAudio
        command: ["bash", "-c", "wpctl get-volume @DEFAULT_AUDIO_SINK@"]
        running: controlCenter.isOpen
        stdout: SplitParser {
            onRead: (data) => {
                let output = data.toString().trim(); // مثال: Volume: 0.45 [MUTED]
                let volMatch = output.match(/Volume:\s+([\d.]+)/);
                if (volMatch) {
                    audioRoot.volume = Math.round(parseFloat(volMatch[1]) * 100);
                }
                audioRoot.isMuted = output.includes("[MUTED]");
            }
        }
    }

    // 2. أمر تغيير الصوت عند السحب
    Process {
        id: setVolume
        property real targetVol: 0
        command: ["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", targetVol.toFixed(2)]
    }

    // 3. أمر كتم الصوت
    Process {
        id: toggleMute
        command: ["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "toggle"]
        onExited: readAudio.running = true
    }

    Timer {
        interval: 1000
        running: controlCenter.isOpen
        repeat: true
        triggeredOnStart: true
        onTriggered: readAudio.running = true
    }

    RowLayout {
        anchors.fill: parent
        anchors.margins: 15
        spacing: 12

        // أيقونة الصوت (تتغير حسب المستوى)
        Rectangle {
            width: 40; height: 40; radius: 10
            color: isMuted ? "#e74c3c" : Theme.m3_primary
            
            Text {
                anchors.centerIn: parent
                color: "white"
                font.pixelSize: 18
                text: isMuted ? "󰝟" : (volume === 0 ? "󰕿" : (volume < 50 ? "󰖀" : "󰕾"))
            }

            MouseArea {
                anchors.fill: parent
                onClicked: toggleMute.running = true
            }
        }

        // السلايدر (Slider)
        Rectangle {
            id: track
            Layout.fillWidth: true
            height: 10
            radius: 5
            color: Theme.m3_surfaceContainerLowest

            Rectangle {
                width: parent.width * (audioRoot.volume / 100)
                height: parent.height
                radius: 5
                color: audioRoot.isMuted ? Theme.m3_onSurfaceVariant : Theme.m3_primary
            }

            MouseArea {
                anchors.fill: parent
                onPositionChanged: (mouse) => {
                    if (pressed) {
                        let pos = Math.max(0, Math.min(1, mouse.x / width));
                        audioRoot.volume = Math.round(pos * 100);
                        setVolume.targetVol = pos;
                        setVolume.running = true;
                    }
                }
                onClicked: (mouse) => {
                    let pos = Math.max(0, Math.min(1, mouse.x / width));
                    audioRoot.volume = Math.round(pos * 100);
                    setVolume.targetVol = pos;
                    setVolume.running = true;
                }
            }
        }

        // نسبة الصوت
        Text {
            text: isMuted ? "Muted" : volume + "%"
            color: Theme.m3_onSurface
            font.pixelSize: 12; font.weight: Font.Bold
            Layout.preferredWidth: 40
        }
    }
}