import QtQuick
import Quickshell.Services.SystemTray

QtObject {
    id: source

    required property var registry
    property bool alwaysVisible: true

    readonly property string activityId: "systemtray.panel"
    readonly property int count: SystemTray.items.values.length

    // عدد الأيقونات التي تحتاج انتباهاً
    readonly property int attentionCount: {
        const v = SystemTray.items.values
        let n = 0
        for (let i = 0; i < v.length; i++)
            if (v[i].status === Status.NeedsAttention) n++
        return n
    }

    signal attentionRaised(string id)

    onAttentionCountChanged: {
        if (attentionCount > _lastAttention) attentionRaised(activityId)
        _lastAttention = attentionCount
    }
    property int _lastAttention: 0

    readonly property var snapshot: (alwaysVisible && count > 0) ? {
        id: activityId,
        kind: "systemtray",
        persistent: false,
        priority: attentionCount > 0 ? 8 : 3,
        dismissible: true,
        title: "أيقونات النظام",
        subtitle: attentionCount > 0 ? "تنبيه" : String(count),
        progress: 0,
        meta: { count: count, attention: attentionCount }
    } : null

    onSnapshotChanged: {
        if (snapshot) registry.publish(snapshot)
        else registry.end(activityId)
    }

    Component.onCompleted: { if (snapshot) registry.publish(snapshot) }
}