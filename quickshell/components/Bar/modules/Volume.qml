// components/Bar/modules/Volume.qml
import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.themes 1.0
import qs.services
import qs.modules

BarPill {
    id: volumeRoot

    readonly property int  volValue: Math.round(AudioManager.outputVolume * 100)
    readonly property bool isMuted:  AudioManager.outputMuted

    property bool wantOpen: false

    // ✅ LazyLoader: يبدأ التحميل غير المتزامن فور ظهور الـ bar
    // لكن MixerPopup (PopupWindow) لن يُنشأ فعليًا في الذاكرة إلا عند هذه اللحظة
    LazyLoader {
        id: mixerLoader
        loading: true   // يحمّل في الخلفية بمجرد إقلاع الـ bar (لا يحجب الواجهة)

        MixerPopup {
            id: mixerPopup
            callerItem: volumeRoot
            isOpen:     volumeRoot.wantOpen

            onIsOpenChanged: if (!isOpen) volumeRoot.wantOpen = false
        }
    }

    isActive:      volumeRoot.wantOpen
    implicitWidth: isMuted ? 40 : 85

    Behavior on implicitWidth {
        NumberAnimation { duration: 250; easing.type: Easing.OutCubic }
    }

    onClicked: function(mouse) {
        if (mouse.button === Qt.LeftButton) {
            volumeRoot.wantOpen = !volumeRoot.wantOpen
            // الوصول لـ mixerLoader.item يفرض الإنهاء الفوري إن لم يكتمل التحميل بعد
            if (mixerLoader.item)
                mixerLoader.item.isOpen = volumeRoot.wantOpen
        } else {
            AudioManager.toggleOutputMute()
        }
    }

    onScrolled: function(delta) {
        var maxVol = SettingsManager.audioBoostEnabled ? 200 : 100
        AudioManager.setOutputVolumePercent(
            Math.max(0, Math.min(maxVol, volValue + (delta > 0 ? 5 : -5)))
        )
    }

    RowLayout {
        anchors.centerIn: parent
        spacing: volumeRoot.isMuted ? 0 : 6

        Text {
            text: volumeRoot.isMuted          ? "󰝟"
                : volumeRoot.volValue > 100   ? "󰕾"
                : volumeRoot.volValue > 50    ? "󰕾"
                : volumeRoot.volValue > 0     ? "󰖀"
                :                               "󰝟"
            font.pixelSize: 16
            color: volumeRoot.isMuted          ? Theme.m3_error
                 : volumeRoot.volValue > 100   ? Theme.m3_tertiary
                 : volumeRoot.derivedFg
            Layout.alignment: Qt.AlignHCenter
            Behavior on color { ColorAnimation { duration: 150 } }
        }

        Text {
            text:           volumeRoot.volValue + "%"
            font.pixelSize: 12
            font.weight:    Font.Bold
            color:          volumeRoot.volValue > 100 ? Theme.m3_tertiary : volumeRoot.derivedFg
            visible:        !volumeRoot.isMuted
            Behavior on color { ColorAnimation { duration: 150 } }
        }
    }
}