// CavaService.qml
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

/**
 * CavaService — Singleton عالمي لبيانات الـ cava
 * الاستخدام:
 *   import qs.services 1.0
 *   CavaService.barHeights
 */
Singleton {
    id: root

    // ── بيانات الإخراج (للقراءة فقط من الخارج) ──
    property var barHeights:     []
    property var smoothedHeights: []
    property var peakHeights:    []

    // ── تحكم بالتشغيل ──
    property bool running: false

    // ── معاملات التمهيد (قابلة للتخصيص) ──
    property real riseFactor:  0.84
    property real fallFactor:  0.74
    property real peakDecay:   1.8
    readonly property int barCount: 120

    // ── طاقة النطاقات (مشتقة، للقراءة فقط) ──
    readonly property real avgEnergy: {
        if (barHeights.length === 0) return 0
        var sum = 0
        for (var i = 0; i < barHeights.length; i++) sum += barHeights[i]
        return sum / barHeights.length / 100
    }

    readonly property real bassEnergy: {
        if (barHeights.length < 8) return 0
        var sum = 0
        for (var i = 0; i < 8; i++) sum += barHeights[i]
        return sum / 8 / 100
    }

    readonly property real midEnergy: {
        if (barHeights.length < 60) return 0
        var sum = 0
        for (var i = 8; i < 60; i++) sum += barHeights[i]
        return sum / 52 / 100
    }

    // ── عملية CAVA الداخلية ──
    property var _proc: Process {
        id: cavaProc
        running: root.running
        command: [
            "bash", "-c",
            "cava -p <(echo -e " +
            "'[general]\\nsensitivity=310\\n" +
            "[output]\\nmethod=raw\\ndata_format=ascii\\n" +
            "ascii_max_range=150\\nbar_delimiter=32\\nbars=" + root.barCount + "')"
        ]

        stdout: SplitParser {
            onRead: root._processFrame(data)
        }
    }

    // ── معالجة كل إطار ──
    function _processFrame(data) {
        var clean = data.trim()
        if (clean.length === 0) return
        var parts = clean.split(/\s+/)
        if (parts.length < root.barCount) return

        var raw = parts.slice(0, root.barCount)
                       .map(v => Math.min(100, (parseInt(v) || 0) / 150 * 100))

        if (root.smoothedHeights.length !== root.barCount) {
            root.smoothedHeights = raw.slice()
            root.peakHeights     = raw.slice()
        } else {
            root.smoothedHeights = raw.map((v, i) => {
                var cur = root.smoothedHeights[i] || 0
                return v > cur
                    ? cur * (1 - root.riseFactor) + v * root.riseFactor
                    : cur * root.fallFactor       + v * (1 - root.fallFactor)
            })

            root.peakHeights = root.smoothedHeights.map((v, i) => {
                var pk = root.peakHeights[i] || 0
                return v >= pk ? v : Math.max(v, pk - root.peakDecay)
            })
        }

        root.barHeights = root.smoothedHeights.slice()
    }
}