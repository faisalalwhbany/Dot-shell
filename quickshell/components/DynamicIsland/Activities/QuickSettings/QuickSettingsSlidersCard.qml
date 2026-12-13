// QuickSettingsSlidersCard.qml
import QtQuick
import QtQuick.Layouts
import Quickshell.Hyprland
import qs.themes 1.0
import qs.services
import qs.modules
import qs.components.controlcenter

ColumnLayout {
    id: slidersCard

    required property var qsRoot

    spacing: 8

    // ── جلب الشاشة الداخلية أو النشطة مباشرة ──
    readonly property var targetMonitor: {
        const focusedName = Hyprland.focusedMonitor?.name ?? ""
        return Brightness.monitors.find(m => m.screen.name === focusedName && m.controllable)
            ?? Brightness.monitors.find(m => m.isInternalPanel)
            ?? Brightness.monitors[0]
            ?? null
    }

    StyleSlider {
        id: volumeSlider
        Layout.fillWidth: true
        size: "m"
        from: 0; to: 100
        iconText: AudioManager.outputMuted || AudioManager.outputVolume <= 0 ? "󰝟"
            : AudioManager.outputVolume > 1.0                            ? "󰕾"
            : AudioManager.outputVolume < 0.5                            ? "󰖀"
            :                                                              "󰕾"

        property bool userActive: false
        Timer {
            id: volActiveTimer
            interval: 600
            onTriggered: volumeSlider.userActive = false
        }

        onUserMoved: (v) => {
            //onsole.log("[SLIDER] moved v=" + v)
            volumeSlider.userActive = true
            volActiveTimer.restart()
            slidersCard.qsRoot.controls.setVolume?.(v / 100)
        }
        onUserReleased: (v) => {
            volActiveTimer.restart()
            slidersCard.qsRoot.controls.setVolume?.(v / 100)
        }
        onIconClicked: slidersCard.qsRoot.controls.toggleMute?.()

        Binding {
            target: volumeSlider
            property: "value"
            value: Math.round((AudioManager.outputMuted ? 0 : AudioManager.outputVolume) * 100)
            when: !volumeSlider.pressed && !volumeSlider.userActive
        }
    }

    StyleSlider {
        id: brightnessSlider
        Layout.fillWidth: true
        visible: parent.height >= 100
        size: "m"
        from: 0; to: 100
        useAnim: true
        scrollEnabled: true
        iconText: value < 33 ? "󰃞" : (value < 66 ? "󰃟" : "󰃠")

        property bool userActive: false
        Timer {
            id: brtActiveTimer
            interval: 600
            onTriggered: brightnessSlider.userActive = false
        }

        onUserMoved: (v) => {
            brightnessSlider.userActive = true
            brtActiveTimer.restart()
            slidersCard.targetMonitor?.setBrightness(v / 100)
        }
        onUserReleased: (v) => {
            brtActiveTimer.restart()
            slidersCard.targetMonitor?.setBrightness(v / 100)
        }

        Binding {
            target: brightnessSlider
            property: "value"
            value: Math.round((slidersCard.targetMonitor?.brightness ?? 0.5) * 100)
            when: !brightnessSlider.pressed && !brightnessSlider.userActive
        }
    }
}