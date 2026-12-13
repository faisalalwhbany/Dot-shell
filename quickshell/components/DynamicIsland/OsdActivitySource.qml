// OsdActivitySource.qml
// يربط OsdService الموحَّد عندك (صوت + سطوع + Caps/Num Lock) بسجل
// الأنشطة.
//
// ── جديد: suppressed — تعطيل مؤقّت كامل عند تغيير الصوت/السطوع من
//    مصدر آخر يعرض واجهته الخاصة (كلوحة الإعدادات السريعة) ──
// المشكلة: تغيير الصوت/السطوع من لوحة الإعدادات السريعة يُحرّك نفس
// الخدمات الحقيقية (AudioManager، Brightness) التي يرصدها OsdService،
// فيظهر OSD ويسرق التركيز عبر activityUpdated، فتختفي لوحة الإعدادات
// خلفه. الحل: خاصية suppressed تُمرَّر من الخارج (DynamicIsland.qml)؛
// عندما تكون true، لا يُنشَر أي نشاط OSD إطلاقاً — يتوقف عند visible
// نفسها بصرف النظر عن قيمتها.

import QtQuick
import qs.services

QtObject {
    id: source

    required property var registry
    readonly property string activityId: "osd.system"

    signal activityUpdated(string id)

    // عندما true: لا يُنشَر أي نشاط OSD إطلاقاً (المصدر الآخر يعرض
    // واجهته الخاصة بنفس القيمة، فلا حاجة لـ OSD مزدوج).
    property bool suppressed: false

    property int hideGrace: 350
    property bool useRegistry: false

    function kindFor(type) {
        if (type === "brightness") return "brightness"
        if (type === "capslock" || type === "numlock") return "keylock"
        return "volume"
    }

    function titleFor(type) {
        if (type === "brightness") return "السطوع"
        if (type === "capslock") return "Caps Lock"
        if (type === "numlock") return "Num Lock"
        return OsdService.muted ? "صامت" : "مستوى الصوت"
    }

    function subtitleFor(type) {
        if (type === "capslock" || type === "numlock")
            return OsdService.value >= 1 ? "مفعّل" : "معطّل"
        return Math.round(OsdService.value * 100) + "%"
    }

    function progressFor(type) {
        if (type === "capslock" || type === "numlock") return 0
        if (type === "volume" || type === "mute") return OsdService.muted ? 0 : OsdService.value
        return OsdService.value
    }

    function metaFor(type) {
        if (type === "capslock") return { on: OsdService.value >= 1, label: "Caps Lock" }
        if (type === "numlock")  return { on: OsdService.value >= 1, label: "Num Lock" }
        if (type === "volume" || type === "mute") return { muted: OsdService.muted }
        return {}
    }

    readonly property var snapshot: (OsdService.visible && !source.suppressed) ? {
        id: source.activityId,
        kind: source.kindFor(OsdService.type),
        persistent: false,
        priority: 58,
        dismissible: false,
        title: source.titleFor(OsdService.type),
        subtitle: source.subtitleFor(OsdService.type),
        progress: source.progressFor(OsdService.type),
        meta: source.metaFor(OsdService.type)
    } : null

    property Timer endGraceTimer: Timer {
        interval: source.hideGrace
        onTriggered: source.registry.end(source.activityId)
    }

    onSnapshotChanged: {
        if (!useRegistry) return
        if (snapshot) {
            endGraceTimer.stop()
            registry.publish(snapshot)
            source.activityUpdated(snapshot.id)
        } else {
            endGraceTimer.restart()
        }
    }

    onSuppressedChanged: {
        if (useRegistry && suppressed) registry.end(source.activityId)
    }

    Component.onCompleted: {
        if (useRegistry && snapshot) {
            registry.publish(snapshot)
            source.activityUpdated(snapshot.id)
        }
    }
}