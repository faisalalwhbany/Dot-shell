// ClipboardActivitySource.qml — نشاط مدير الحافظة
import QtQuick
import qs.services

QtObject {
    id: source

    required property var registry
    property bool alwaysVisible: true
    readonly property string activityId: "clipboard.manager"

    readonly property int count: ClipboardService.count

    function publish() {
        if (!source.alwaysVisible) {
            registry.end(source.activityId)
            return
        }
        registry.publish({
            id: source.activityId,
            kind: "clipboard",
            persistent: false,
            priority: 2,
            dismissible: false,
            title: "الحافظة",
            subtitle: source.count > 0 ? (source.count + " عنصر") : "فارغة",
            progress: 0,
            meta: { count: source.count },
            raw: { dismiss: () => {} }
        })
    }

    onCountChanged: publish()
    onAlwaysVisibleChanged: publish()
    Component.onCompleted: publish()
}