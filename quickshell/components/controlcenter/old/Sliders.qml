import qs.themes
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io 

ColumnLayout {
    spacing: 15
    Layout.fillWidth: true

    // --- العمليات (المنطق البرمجي) ---

    Process {
        id: readVolume
        command: ["wpctl", "get-volume", "@DEFAULT_AUDIO_SINK@"]
        stdout: SplitParser {
            onRead: (data) => {
                let output = data.toString().trim();
                let volMatch = output.match(/Volume:\s+([\d.]+)/);
                if (volMatch && !volumeSlider.isDragging) {
                    volumeSlider.value = parseFloat(volMatch[1]);
                }
            }
        }
    }

    Process {
        id: readBrightness
        command: ["brightnessctl", "get"]
        property real maxBrightness: 255
        stdout: SplitParser {
            onRead: (data) => {
                let current = parseFloat(data.toString().trim());
                if (!brightnessSlider.isDragging) {
                    brightnessSlider.value = current / readBrightness.maxBrightness;
                }
            }
        }
    }

    Process {
        id: readMaxBrightness
        command: ["brightnessctl", "max"]
        running: true
        stdout: SplitParser {
            onRead: (data) => readBrightness.maxBrightness = parseFloat(data.toString().trim())
        }
    }

    Timer {
        interval: 1500; running: controlCenter.isOpen; repeat: true; triggeredOnStart: true
        onTriggered: { readVolume.running = true; readBrightness.running = true; }
    }

    Process {
        id: setVolume
        property real target: 0
        command: ["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", target.toFixed(2)]
    }

    Process {
        id: setBrightness
        property real target: 0
        command: ["brightnessctl", "set", Math.round(target * 100) + "%"]
    }

    // --- واجهة المستخدم بتصميم Android 16 ---

    AndroidSlider {
        id: volumeSlider
        icon: value <= 0 ? "󰝟" : (value < 0.4 ? "󰕿" : (value < 0.7 ? "󰖀" : "󰕾"))
        activeColor: Theme.m3_primary
        onUserMoved: (val) => {
            setVolume.target = val;
            setVolume.running = true;
        }
    }

    AndroidSlider {
        id: brightnessSlider
        icon: value < 0.5 ? "󰃟" : "󰃠"
        activeColor: "#f1c40f" // اللون الأصفر المميز للسطوع
        onUserMoved: (val) => {
            setBrightness.target = val;
            setBrightness.running = true;
        }
    }

    // المكون المخصص (Android 16 Style Slider)
    component AndroidSlider : Rectangle {
        property string icon: ""
        property real value: 0.0
        property color activeColor: Theme.m3_primary
        property bool isDragging: false
        signal userMoved(real newValue)

        Layout.fillWidth: true
        height: 54 // الارتفاع السميك للأندرويد
        radius: 27 // لجعل النهايات دائرية تماماً (Pill)
        color: Theme.m3_surfaceContainerHigh
        clip: true

        // الجزء الملون (التقدم)
        Rectangle {
            id: fillRect
            width: parent.width * value
            height: parent.height
            radius: parent.radius
            color: activeColor

            // تنعيم الحركة عند التحديث التلقائي فقط
            Behavior on width {
                enabled: !isDragging
                NumberAnimation { duration: 300; easing.type: Easing.OutCubic }
            }
        }

        // الأيقونة والنص داخل الشريط
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 20
            anchors.rightMargin: 20
            z: 2 // فوق كل شيء

            Text {
                text: icon
                font.pixelSize: 20
                // تباين اللون: أبيض إذا كان الشريط خلفه، أو اللون الافتراضي إذا لم يصل إليه
                color: value > 0.08 ? "white" : Theme.m3_onSurfaceVariant
            }

            Item { Layout.fillWidth: true }

            Text {
                text: Math.round(value * 100) + "%"
                font.pixelSize: 12; font.weight: Font.Bold
                color: value > 0.9 ? "white" : Theme.m3_onSurfaceVariant
            }
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor

            function handleMove(mouse) {
                let next = Math.max(0, Math.min(1, mouse.x / width));
                value = next;
                userMoved(next);
            }

            onPressed: (mouse) => { isDragging = true; handleMove(mouse); }
            onPositionChanged: (mouse) => { if (pressed) handleMove(mouse); }
            onReleased: { isDragging = false; }
        }
    }
}