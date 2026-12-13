// TaskbarActivitySource.qml — نشاط شريط المهام
import QtQuick
import Quickshell.Hyprland

QtObject {
    id: source

    required property var registry
    property bool alwaysVisible: false
    readonly property string activityId: "taskbar.windows"
    property var workspacesSource: null

    readonly property int count: Hyprland.toplevels.values.length
    readonly property string activeTitle: Hyprland.activeToplevel?.title ?? ""

    function sync() {
        if (source.count === 0 && !source.alwaysVisible) {
            registry.end(source.activityId)
            return
        }
        registry.publish({
            id: source.activityId,
            kind: "taskbar",
            persistent: false,
            priority: 5,
            dismissible: false,
            title: "النوافذ",
            subtitle: source.activeTitle,
            progress: 0,
            meta: {
                count: source.count,
                controls: {
                    markLocalSwitch: () => source.workspacesSource?.suppressFor(800)
                }
            },
            raw: { dismiss: () => {} }
        })
    }

    onCountChanged: sync()
    onActiveTitleChanged: sync()
    onAlwaysVisibleChanged: sync()
    Component.onCompleted: sync()

    property QtObject hyprConn: Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "openwindow" || event.name === "closewindow"
                || event.name === "windowtitle")
                Qt.callLater(() => Hyprland.refreshToplevels())
        }
    }
}