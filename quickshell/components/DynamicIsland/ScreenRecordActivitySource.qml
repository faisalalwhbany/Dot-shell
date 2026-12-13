//ScreenRecordActivitySource.qml
import QtQuick
import qs.services

QtObject {
    id: source

    required property var registry
    readonly property string activityId: "recording.screen"

    property int elapsedSeconds: 0
    property string currentLabel: "تسجيل الشاشة"
    readonly property bool active: ScreenRecordService.recording

    function start(recordingLabel) {
        source.currentLabel = recordingLabel ?? "تسجيل الشاشة"
        ScreenRecordService.start()
    }

    function stop() { ScreenRecordService.stop() }
    function toggle() { ScreenRecordService.toggle() }

    function formatElapsed(sec) {
        const m = Math.floor(sec / 60)
        const s = sec % 60
        return (m < 10 ? "0" + m : m) + ":" + (s < 10 ? "0" + s : s)
    }

    function publish() {
        registry.publish({
            id: source.activityId,
            kind: "recording",
            persistent: true,
            priority: 110,
            dismissible: false,
            title: source.currentLabel,
            subtitle: source.formatElapsed(source.elapsedSeconds),
            progress: 0,
            meta: { elapsedSeconds: source.elapsedSeconds, file: ScreenRecordService.lastFile }
        })
    }

    property Connections svcConn: Connections {
        target: ScreenRecordService
        function onStarted(file) {
            source.elapsedSeconds = 0
            source.publish()
            source.tick.start()
        }
        function onStopped(file, ok) {
            source.tick.stop()
            source.registry.end(source.activityId)
        }
    }

    property Timer tick: Timer {
        interval: 1000
        repeat: true
        onTriggered: {
            source.elapsedSeconds++
            source.publish()
        }
    }
}