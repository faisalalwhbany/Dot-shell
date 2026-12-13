// DateTimeActivitySource.qml
// نشاط عام يعرض الوقت والتاريخ الحاليين — مستقلّ بالكامل، لا يعتمد
// على أي خدمة خارجية (يقرأ الوقت مباشرة عبر new Date() بمؤقّت داخلي).
//
// ── alwaysVisible ──
// بنفس نمط BatteryActivitySource/WeatherActivitySource: خاصية عامة
// (افتراضياً true) تتحكّم بظهور بطاقة الوقت/التاريخ بشكل دائم في
// الطابور الثانوي. نقطة الربط الجاهزة لإعداد مستقبلي في لوحة إعدادات
// الجزيرة:
//
//   DateTimeActivitySource { alwaysVisible: SettingsManager.islandClockAlwaysVisible }
//
// priority منخفضة عمداً (3) — بطاقة أرشيفية/معلوماتية بلا استعجال،
// لا تتنافس أبداً على القسم الأساسي (persistent: false دائماً).
//
// use24Hour وshowSeconds خاصيتان عامتان لضبط صيغة العرض دون تعديل أي
// منطق داخلي — رابط جاهز أيضاً لإعدادات مستقبلية.

import QtQuick

QtObject {
    id: source

    required property var registry
    readonly property string activityId: "datetime.clock"

    // اربطها لاحقاً بإعداد الجزيرة؛ true = ظاهرة دائماً في الطابور.
    property bool alwaysVisible: true

    // صيغة العرض — قابلة للربط بإعدادات لاحقاً
    property bool use24Hour: false
    property bool showSeconds: false

    // يتحدَّث كل ثانية فقط إذا showSeconds مفعّلة، وإلا كل دقيقة يكفي
    property var now: new Date()

    readonly property var weekdayNames: [
        "الأحد", "الإثنين", "الثلاثاء", "الأربعاء", "الخميس", "الجمعة", "السبت"
    ]
    readonly property var monthNames: [
        "يناير", "فبراير", "مارس", "أبريل", "مايو", "يونيو",
        "يوليو", "أغسطس", "سبتمبر", "أكتوبر", "نوفمبر", "ديسمبر"
    ]

    function pad(n) { return n < 10 ? "0" + n : "" + n }

    function timeText(d) {
        let h = d.getHours()
        const parts = []
        if (source.use24Hour) {
            parts.push(pad(h) + ":" + pad(d.getMinutes()))
            if (source.showSeconds) parts[0] += ":" + pad(d.getSeconds())
            return parts[0]
        }
        const period = h >= 12 ? "م" : "ص"
        h = h % 12
        if (h === 0) h = 12
        let t = pad(h) + ":" + pad(d.getMinutes())
        if (source.showSeconds) t += ":" + pad(d.getSeconds())
        return t + " " + period
    }

    function dateText(d) {
        return source.weekdayNames[d.getDay()] + "، " + d.getDate() + " " + source.monthNames[d.getMonth()]
    }

    readonly property var snapshot: source.alwaysVisible ? {
        id: source.activityId,
        kind: "datetime",
        persistent: false,
        priority: 3,
        dismissible: false,
        title: source.timeText(source.now),
        subtitle: source.dateText(source.now),
        progress: 0,
        meta: {
            hour: source.now.getHours(),
            minute: source.now.getMinutes(),
            weekday: source.weekdayNames[source.now.getDay()],
            use24Hour: source.use24Hour
        }
    } : null

    onSnapshotChanged: {
        if (snapshot) registry.publish(snapshot)
        else registry.end(activityId)
    }

    // مؤقّت التحديث: كل ثانية إن showSeconds مفعّلة، وإلا كل دقيقة —
    // لا حاجة لاستهلاك أكثر مما يُعرَض فعلياً
    property Timer clockTimer: Timer {
        interval: source.showSeconds ? 1000 : 60000
        running: true
        repeat: true
        triggeredOnStart: false
        onTriggered: source.now = new Date()
    }

    Component.onCompleted: if (snapshot) registry.publish(snapshot)
}