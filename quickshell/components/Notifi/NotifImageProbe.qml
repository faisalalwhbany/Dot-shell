import QtQuick

// عنصر غير مرئي: يحمّل الصورة ويقرر هل هي "صورة محتوى" أم صورة مرسل/أفاتار
Item {
    id: probe

    property string source: ""

    readonly property bool ready: img.status === Image.Ready
    readonly property real w: img.implicitWidth
    readonly property real h: img.implicitHeight
    readonly property real ratio: (ready && w > 0) ? h / w : 1.0

    // صورة المرسل غالباً مربعة وصغيرة (حتى ~128px)
    readonly property bool isPicture: ready && (
        Math.max(w, h) >= 200 ||
        (Math.max(w, h) >= 120 && (ratio < 0.8 || ratio > 1.25))
    )

    visible: false
    width: 0
    height: 0

    Image {
        id: img
        source: probe.source
        asynchronous: true
        cache: false
        visible: false
    }
}