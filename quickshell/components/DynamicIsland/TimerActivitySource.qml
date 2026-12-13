// TimerActivitySource.qml
// مؤقّت عدّ تنازلي عام (طبخ، بومودورو، تذكير...) — مستمر بأولوية عالية
// (85) طالما يعمل، مع أزرار إيقاف مؤقّت/استئناف/إلغاء في الحالة
// الموسّعة (مُمرَّرة عبر meta.controls لأن مكوّنات العرض لا تملك مرجع
// السجل مباشرة). مستقلّ بالكامل، لا يعتمد على أي خدمة خارجية.
//
//   timerSource.start(300, "بيضة مسلوقة")   // 5 دقائق
//   timerSource.pause() / resume() / cancel()

import QtQuick

QtObject {
    id: source

    required property var registry
    readonly property string activityId: "timer.countdown"

    property int totalSeconds: 0
    property int remainingSeconds: 0
    property string label: "مؤقّت"
    property bool running: false

    function start(seconds, timerLabel) {
        source.totalSeconds = seconds
        source.remainingSeconds = seconds
        source.label = timerLabel ?? "مؤقّت"
        source.running = true
        publish()
        tick.start()
    }

    function pause() {
        source.running = false
        tick.stop()
        publish()
    }

    function resume() {
        if (source.remainingSeconds <= 0) return
        source.running = true
        tick.start()
        publish()
    }

    function cancel() {
        source.running = false
        tick.stop()
        registry.end(activityId)
    }

    function togglePause() {
        if (source.running) pause()
        else resume()
    }

    function formatTime(sec) {
        const m = Math.floor(sec / 60)
        const s = sec % 60
        return (m < 10 ? "0" + m : m) + ":" + (s < 10 ? "0" + s : s)
    }

    function publish() {
        registry.publish({
            id: source.activityId,
            kind: "timer",
            persistent: true,
            priority: 85,
            dismissible: false,
            title: source.label,
            subtitle: source.formatTime(source.remainingSeconds),
            progress: source.totalSeconds > 0 ? 1 - (source.remainingSeconds / source.totalSeconds) : 0,
            meta: {
                running: source.running,
                remainingSeconds: source.remainingSeconds,
                totalSeconds: source.totalSeconds,
                // دوال تحكّم مباشرة — تسمح لمكوّنات العرض في ActivityRenderers
                // بإيقاف/استئناف/إلغاء المؤقّت دون الحاجة لمرجع registry
                controls: {
                    togglePause: source.togglePause,
                    cancel: source.cancel
                }
            }
        })
    }

    property Timer tick: Timer {
        interval: 1000
        repeat: true
        onTriggered: {
            source.remainingSeconds = Math.max(0, source.remainingSeconds - 1)
            source.publish()
            if (source.remainingSeconds <= 0) {
                source.running = false
                tick.stop()
                doneTimer.restart()
            }
        }
    }

    // يبقى ظاهراً قليلاً بعد الانتهاء (لعرض "انتهى") ثم يختفي
    property Timer doneTimer: Timer {
        interval: 4000
        onTriggered: source.registry.end(source.activityId)
    }
}