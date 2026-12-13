import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell.Services.Pipewire
import qs.themes 1.0
import qs.services

ColumnLayout {
    id: root
    // هذا هو السر: استخدام required property يربط البيانات بقوة
    required property PwNode node;
    property var audioManager // لتحديد الجهاز الافتراضي

    width: parent ? parent.width : 250
    spacing: 8

    // تتبع العقدة لضمان تحديث الـ Volume لحظياً
    PwObjectTracker { objects: [ node ] }

    RowLayout {
        Layout.fillWidth: true
        spacing: 12
        
        readonly property bool isDefault: node === Pipewire.defaultAudioSink

        Text {
            text: isDefault ? "󰄬" : (node.description.toLowerCase().includes("headphone") ? "󰋋" : "󰓃")
            font.pixelSize: 18
            color: isDefault ? Theme.m3_primary : "white"
        }
        

        Text {
            text: node.description || "Unknown Device"
            color: "white"
            font.pixelSize: 13
            font.bold: isDefault
            elide: Text.ElideRight
            Layout.fillWidth: true
        }

        // زر التبديل للجهاز
        MouseArea {
            Layout.preferredWidth: 20; Layout.preferredHeight: 20
            cursorShape: Qt.PointingHandCursor
            visible: !isDefault
            Text { text: "󰐊"; color: Theme.m3_primary; font.pixelSize: 14 }
            onClicked: Pipewire.defaultAudioSink = node
        }
    }

    Slider {
        Layout.fillWidth: true
        from: 0.0; to: 1.0
        // الربط المباشر مع خاصية الأوديو في النود
        value: node.audio ? node.audio.volume : 0
        
        onMoved: {
            if (node.audio) {
                node.audio.volume = value
            }
        }
        
        background: Rectangle {
            height: 4; radius: 2; color: Qt.rgba(255,255,255,0.1)
            Rectangle {
                width: parent.visualPosition * parent.width
                height: parent.height
                color: (node === Pipewire.defaultAudioSink) ? Theme.m3_primary : "white"
                radius: 2; opacity: 0.6
            }
        }
        
        handle: Rectangle {
            x: parent.leftPadding + parent.visualPosition * (parent.availableWidth - width)
            y: parent.topPadding + parent.availableHeight / 2 - height / 2
            width: 12; height: 12; radius: 6
            color: (node === Pipewire.defaultAudioSink) ? Theme.m3_primary : "white"
        }
    }
    
    Rectangle {
        Layout.fillWidth: true; Layout.preferredHeight: 1
        color: Qt.rgba(255,255,255,0.05)
        Layout.topMargin: 4
    }
}