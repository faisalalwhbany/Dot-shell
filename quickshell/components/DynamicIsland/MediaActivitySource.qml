// MediaActivitySource.qml
// يربط MusicService بسجل الأنشطة العام.
// suppressOsd: يمنع ظهور OSD (ونقل التركيز إليه) أثناء استخدام واجهة المشغّل
// نفسها لتغيير الصوت — بنفس آلية QuickSettingsActivitySource.

import QtQuick
import qs.services

QtObject {
    id: source

    required property var registry
    readonly property string activityId: "media.primary"

    // يُمرَّر من DynamicIsland.qml: المشغّل موسّع فعلياً وهو العنصر المركَّز
    property bool isOpen: false
    property int closeGraceMs: 1200
    property bool closingGrace: false

    readonly property bool suppressOsd: source.isOpen || source.closingGrace

    property Timer closeGraceTimer: Timer {
        interval: source.closeGraceMs
        onTriggered: source.closingGrace = false
    }

    onIsOpenChanged: {
        if (source.isOpen) {
            closeGraceTimer.stop()
            source.closingGrace = false
        } else {
            source.closingGrace = true
            closeGraceTimer.restart()
        }
    }

    readonly property var snapshot: MusicService.activePlayer !== null ? {
        id: source.activityId,
        kind: "media",
        persistent: true,
        priority: 100,
        dismissible: false,
        title: MusicService.title,
        subtitle: MusicService.artist,
        progress: (MusicService.duration > 0)
            ? Math.max(0, Math.min(1, MusicService.position / MusicService.duration))
            : 0,
        meta: { isPlaying: MusicService.isPlaying, artUrl: MusicService.artUrl }
    } : null

    onSnapshotChanged: {
        if (snapshot) registry.publish(snapshot)
        else registry.end(activityId)
    }

    Component.onCompleted: if (snapshot) registry.publish(snapshot)
}