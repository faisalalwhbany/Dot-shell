// AppsActivitySource.qml — نشاط ثابت لعرض التطبيقات المثبّتة
import QtQuick

QtObject {
    id: source

    required property var registry
    property bool alwaysVisible: true
    readonly property string activityId: "apps.launcher"
    property var collapse: function() {}

    // تأخير خفيف جدًا ريثما يكتمل الإطار الأول للواجهة
    property Timer _publishDelay: Timer {
        interval: 150
        repeat: false
        onTriggered: if (source.alwaysVisible) source.publish()
    }

    function publish() {
        registry.publish({
            id: source.activityId,
            kind: "apps",
            persistent: false,
            priority: 1,
            dismissible: false,
            title: "التطبيقات",
            subtitle: "",
            progress: 0,
            meta: { controls: { collapse: () => source.collapse() } },
            raw: { dismiss: () => {} }
        })
    }

    Component.onCompleted: if (alwaysVisible) _publishDelay.start()
    onAlwaysVisibleChanged: {
        if (alwaysVisible) _publishDelay.restart()
        else { _publishDelay.stop(); registry.end(activityId) }
    }
}