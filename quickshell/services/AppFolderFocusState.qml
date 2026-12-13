// AppFolderFocusState.qml

pragma Singleton
import QtQuick
import Quickshell

Singleton {
    id: root

    property int _openCount: 0

    readonly property bool anyOpen: _openCount > 0

    function registerOpen() {
        root._openCount += 1
    }

    function registerClosed() {
        root._openCount = Math.max(0, root._openCount - 1)
    }
}