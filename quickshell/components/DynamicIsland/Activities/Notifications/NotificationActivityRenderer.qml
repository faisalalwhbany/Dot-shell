// NotificationActivityRenderer.qml
import QtQuick
import qs.components.Notifi

QtObject {
    id: renderer

    property var expandedSize: Qt.size(520, 650)

    property Component compact: Component {
        NotificationCompactView {}
    }

    property Component expanded: Component {
        NotificationContent {
            property var activity: null
            anchors.fill: parent
            anchors.margins: 12
            active: visible
            Component.onDestruction: active = false
        }
    }
}