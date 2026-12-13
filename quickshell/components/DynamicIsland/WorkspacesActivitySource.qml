// WorkspacesActivitySource.qml — نشاط مساحات العمل
import QtQuick
import Quickshell.Hyprland

QtObject {
    id: source

    required property var registry
    property bool alwaysVisible: true
    property int maxWorkspaces: 5
    readonly property string activityId: "workspaces.switcher"

    signal stateChanged(string id)

    property bool ready: false

    readonly property int focusedId: {
        const vals = Hyprland.workspaces.values
        for (let i = 0; i < vals.length; ++i)
            if (vals[i].focused) return vals[i].id
        return 1
    }

    property double suppressUntil: 0

    function suppressFor(ms) {
        suppressUntil = Date.now() + ms
    }

    function publish() {
        if (!source.alwaysVisible) {
            registry.end(source.activityId)
            return
        }
        registry.publish({
            id: source.activityId,
            kind: "workspaces",
            persistent: false,
            priority: 3,
            dismissible: false,
            title: "مساحات العمل",
            subtitle: "مساحة " + source.focusedId,
            progress: 0,
            meta: { maxWorkspaces: source.maxWorkspaces, focusedId: source.focusedId },
            raw: { dismiss: () => {} }
        })
    }

    onFocusedIdChanged: {
        publish()
        if (!ready) return
        if (Date.now() < suppressUntil) {
            suppressUntil = 0   // يُستهلك مرة واحدة
            return
        }
        stateChanged(activityId)
    }
    onAlwaysVisibleChanged: publish()
    onMaxWorkspacesChanged: publish()

    Component.onCompleted: {
        Hyprland.refreshMonitors()
        Hyprland.refreshWorkspaces()
        Hyprland.refreshToplevels()
        publish()
        ready = true
    }

    property QtObject hyprConn: Connections {
        target: Hyprland
        function onRawEvent(event) {
            switch (event.name) {
            case "workspace":
            case "moveworkspace":
            case "moveworkspacev2":
            case "activespecial":
            case "focusedmon":
            case "createworkspace":
            case "createworkspacev2":
            case "destroyworkspace":
            case "destroyworkspacev2":
                Hyprland.refreshWorkspaces()
                Hyprland.refreshMonitors()
                break
            case "openwindow":
            case "closewindow":
            case "movewindowv2":
                Qt.callLater(() => Hyprland.refreshToplevels())
                break
            case "configreloaded":
                Hyprland.refreshWorkspaces()
                Hyprland.refreshMonitors()
                Hyprland.refreshToplevels()
                break
            }
        }
    }
}