// OsdService.qml
pragma Singleton
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import qs.services

Singleton {
    id: root

    property bool   visible: false
    property string type:    "volume"
    property real   value:   0.0
    property bool   muted:   false

    // ===== السطوع =====
    property real currentBrightness: 0.5
    property bool brightnessReady:   false

    FileView {
        id: brightnessFile
        path: "/sys/class/backlight/intel_backlight/brightness"
        watchChanges: true
        onFileChanged: brightnessFile.reload()
        onLoaded: {
            const raw     = parseInt(brightnessFile.text())
            const monitor = Brightness.monitors[0]
            if (!monitor || monitor.rawMaxBrightness === 0) return
            const val = raw / monitor.rawMaxBrightness
            root.currentBrightness = val
            if (!root.brightnessReady) { root.brightnessReady = true; return }
            root.value = val
            root.type  = "brightness"
            root._show()
        }
    }

    // ===== CapsLock =====
    property bool capsLock:      false
    property bool capsLockReady: false

    FileView {
        id: capsLockFile
        path: "/sys/class/leds/input3::capslock/brightness"
        watchChanges: false
        onLoaded: {
            const val = parseInt(capsLockFile.text()) === 1
            if (!root.capsLockReady) { root.capsLock = val; root.capsLockReady = true; return }
            if (root.capsLock === val) return
            root.capsLock = val
            root.type     = "capslock"
            root.value    = val ? 1.0 : 0.0
            root._show()
        }
    }

    // ===== NumLock =====
    property bool numLock:      false
    property bool numLockReady: false

    FileView {
        id: numLockFile
        path: "/sys/class/leds/input3::numlock/brightness"
        watchChanges: false
        onLoaded: {
            const val = parseInt(numLockFile.text()) === 1
            if (!root.numLockReady) { root.numLock = val; root.numLockReady = true; return }
            if (root.numLock === val) return
            root.numLock = val
            root.type    = "numlock"
            root.value   = val ? 1.0 : 0.0
            root._show()
        }
    }

    Timer {
        interval: 200; running: true; repeat: true
        onTriggered: { capsLockFile.reload(); numLockFile.reload() }
    }

    // ===== الصوت =====
    property bool pipeWireReady: false

    PwObjectTracker {
        objects: [ Pipewire.defaultAudioSink ]
    }

    // ✅ FIX: target صريح بدون optional chaining — Connections لا يدعمها في target
    Connections {
        id: audioConnections
        target: Pipewire.defaultAudioSink ? Pipewire.defaultAudioSink.audio : null

        function onVolumeChanged() {
            if (!root.pipeWireReady) { root.pipeWireReady = true; return }
            const audio = Pipewire.defaultAudioSink?.audio
            if (!audio) return
            root.value = audio.volume
            root.muted = audio.muted
            root.type  = "volume"
            root._show()
        }

        function onMutedChanged() {
            //if (!root.pipeWireReady) return
            const audio = Pipewire.defaultAudioSink?.audio
            if (!audio) return
            root.muted = audio.muted
            root.value = audio.volume
            root.type  = "mute"
            root._show()
        }
    }

    // ✅ FIX: عند تغيير الـ defaultAudioSink نعيد ربط الـ target
    Connections {
        target: Pipewire
        function onDefaultAudioSinkChanged() {
            audioConnections.target = Pipewire.defaultAudioSink
                ? Pipewire.defaultAudioSink.audio
                : null
            root.pipeWireReady = false
        }
    }

    // ===== IpcHandler =====
    IpcHandler {
        target: "osd"

        function showBrightness(val: real) {
            root.value = val
            root.type  = "brightness"
            root._show()
        }

        function showVolume(val: real) {
            root.value = val
            root.type  = "volume"
            root._show()
        }
    }

    // ===== Timer للإخفاء =====
    Timer {
        id: hideTimer
        interval: 1800
        onTriggered: root.visible = false
    }

    function _show() {
        visible = true
        hideTimer.restart()
    }
}