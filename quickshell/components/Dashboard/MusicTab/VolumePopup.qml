// components/Dashboard/MusicTab/VolumePopup.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import qs.themes 1.0
import qs.modules
import qs.services

Item {
    id: popupRoot
    property bool show: false

    width: 46
    height: 160
    visible: opacity > 0
    opacity: show ? 1.0 : 0.0
    Behavior on opacity { NumberAnimation { duration: 200 } }

    Rectangle {
        anchors.fill: parent
        color: "#1e1e2e"
        radius: 23
        border.color: Qt.rgba(255, 255, 255, 0.1)
        border.width: 1

        StyleSlider {
            id: internalSlider
            anchors.centerIn: parent
            width: 130
            height: 35
            rotation: -90

            isVertical: true
            trackThickness: 25
            handleHeight: 40
            iconText: ""

            // ── ربط مباشر من AudioManager ──
            value: AudioManager.outputMuted ? 0 : Math.round(AudioManager.outputVolume * 100)

            colPrimary: AudioManager.outputMuted
                ? Qt.alpha(Theme.m3_onSurface, 0.38)
                : Theme.m3_primary
            colSecondaryContainer: Qt.rgba(255, 255, 255, 0.1)
            handleBorderColor: Qt.alpha(Theme.m3_outline, 0.2)

            onUserMoved: function(val) {
                if (AudioManager.outputMuted && val > 0)
                    AudioManager.toggleOutputMute()
                AudioManager.setOutputVolumePercent(val)
            }
        }
    }
}
