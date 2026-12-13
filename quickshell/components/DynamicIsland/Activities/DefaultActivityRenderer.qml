// DefaultActivityRenderer.qml
// عارض احتياطي عام لأي نوع نشاط غير مسجَّل بعد — يُستخدَم تلقائياً
// حتى تُضيف ملف عارض مخصّص للنوع الجديد وتسجّله في ActivityRenderers.qml.

import QtQuick
import QtQuick.Layouts
import qs.themes 1.0

QtObject {
    id: renderer

    property size expandedSize: Qt.size(260, 150)

    property Component compact: Component {
        RowLayout {
            property var activity: null
            anchors.fill: parent
            anchors.leftMargin: 13
            anchors.rightMargin: 13
            spacing: 9
            Rectangle {
                Layout.preferredWidth: 18; Layout.preferredHeight: 18
                radius: 6
                color: Qt.alpha(Theme.m3_primary, 0.2)
            }
            Text {
                Layout.fillWidth: true
                text: activity?.title ?? ""
                color: Theme.m3_onSurfaceVariant
                font.pixelSize: 11
                elide: Text.ElideRight
            }
        }
    }

    property Component expanded: Component {
        ColumnLayout {
            property var activity: null
            anchors.fill: parent
            anchors.margins: 16
            spacing: 6
            Text {
                text: activity?.title ?? ""
                color: "white"; font.pixelSize: 13; font.weight: Font.Medium
            }
            Text {
                text: activity?.subtitle ?? ""
                color: Theme.m3_onSurfaceVariant; font.pixelSize: 11
            }
            Item { Layout.fillHeight: true }
        }
    }
}
