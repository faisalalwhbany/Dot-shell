// QuickSettingsActivityRenderer.qml
import QtQuick
import qs.components.DynamicIsland.Activities.QuickSettings 

QtObject {
    id: renderer

    property var expandedSize: Qt.size(530, 900)
    property real compactWidth: 340

    property Component compact: Component {
        Item {
            id: root
            property var activity: null
            anchors.fill: parent

            QuickSettingsCompactMetrics {
                anchors.centerIn: parent
                activity: root.activity
                showMetrics: root.width >= 300
                
            }
        }
    }

    property Component expanded: Component {
        QuickSettingsPanel {
            // Panel مستقل تماماً الآن! يستمد بياناته من Singleton.
        }
    }
}