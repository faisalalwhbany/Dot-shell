// PrayerActivitySource.qml
// يربط PrayerTimesService المطوّر بسجل الأنشطة مع دعم الإقامة، شريط التقدم، وأوقات الليل.

import QtQuick
import qs.services

QtObject {
    id: source

    required property var registry
    readonly property string activityId: "prayer.status"
    property int persistentThresholdMinutes: 10

    signal stateChanged(string id)

    readonly property bool hasNext: PrayerTimesService.nextPrayer !== ""

    readonly property string nextArabicName:
        hasNext ? (PrayerTimesService.prayerNames[PrayerTimesService.nextPrayer] ?? PrayerTimesService.nextPrayer) : ""

    readonly property string currentPrayerKey: PrayerTimesService.currentPrayer
    readonly property string currentArabicName:
        currentPrayerKey ? (PrayerTimesService.prayerNames[currentPrayerKey] ?? currentPrayerKey) : ""

    readonly property bool isNow: hasNext && (PrayerTimesService.minutesToNext <= 0 || PrayerTimesService.inIqamahWindow)
    readonly property bool isImminent: hasNext && !isNow
        && PrayerTimesService.minutesToNext <= source.persistentThresholdMinutes

    function remainingLabel() {
        if (PrayerTimesService.inIqamahWindow) {
            return PrayerTimesService.iqamahRemainingText
        }
        if (PrayerTimesService.minutesToNext <= 0) return "حان الآن"
        const mins = PrayerTimesService.minutesToNext
        if (mins < 60) return "بعد " + mins + " دقيقة"
        const h = Math.floor(mins / 60)
        const m = mins % 60
        return "بعد " + h + "س" + (m > 0 ? " " + m + "د" : "")
    }

    function buildAllTimes() {
        const model = PrayerTimesService.prayerDisplayModel ?? []
        return model.map(item => ({
            key: item.key,
            name: item.name,
            icon: item.icon,
            time12: item.displayTime,
            iqamahOffset: item.iqamahOffset,
            isNext: item.key === PrayerTimesService.nextPrayer,
            isCurrent: item.key === PrayerTimesService.currentPrayer,
            isPast: typeof PrayerTimesService.isPastPrayer === "function"
                ? PrayerTimesService.isPastPrayer(item.key) : false
        }))
    }

    readonly property var snapshot: source.hasNext ? {
        id: source.activityId,
        kind: "prayer",
        persistent: source.isImminent || source.isNow,
        priority: (source.isImminent || source.isNow) ? 95 : 6,
        dismissible: !source.isNow,
        title: PrayerTimesService.inIqamahWindow ? ("صلاة " + source.currentArabicName) : source.nextArabicName,
        subtitle: source.remainingLabel(),
        progress: PrayerTimesService.progressToNext,
        meta: {
            currentPrayer: source.currentArabicName,
            nextPrayer: source.nextArabicName,
            nextTime: PrayerTimesService.nextPrayerTime,
            imminent: source.isImminent || source.isNow,
            inIqamah: PrayerTimesService.inIqamahWindow,
            iqamahMinutes: PrayerTimesService.iqamahMinutesRemaining,
            progress: PrayerTimesService.progressToNext,
            hijri: PrayerTimesService.hijriDate,
            hijriWeekday: PrayerTimesService.hijriWeekday,
            city: PrayerTimesService.cityName,
            imsak: PrayerTimesService.formatTimeForUser(PrayerTimesService.imsak),
            midnight: PrayerTimesService.formatTimeForUser(PrayerTimesService.midnight),
            lastThird: PrayerTimesService.formatTimeForUser(PrayerTimesService.lastThird),
            use24Hour: PrayerTimesService.use24Hour,
            notificationsEnabled: PrayerTimesService.notificationsEnabled,
            loading: PrayerTimesService.loading,
            errorText: PrayerTimesService.errorText,
            lastUpdated: PrayerTimesService.lastUpdated,
            all: source.buildAllTimes()
        }
    } : null

    onSnapshotChanged: {
        if (snapshot) registry.publish(snapshot)
        else registry.end(activityId)
    }

    property bool prevImminent: false

    property Connections timeConn: Connections {
        target: PrayerTimesService
        function onMinutesToNextChanged()      { source.checkTransition() }
        function onNextPrayerChanged()         { source.checkTransition() }
        function onInIqamahWindowChanged()     { source.checkTransition() }
    }

    function checkTransition() {
        const nowImminent = source.isImminent || source.isNow
        if (nowImminent && !source.prevImminent && source.snapshot) {
            source.stateChanged(source.activityId)
        }
        source.prevImminent = nowImminent
    }

    Component.onCompleted: {
        if (snapshot) registry.publish(snapshot)
        prevImminent = isImminent || isNow
    }
}