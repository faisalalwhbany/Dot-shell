// DetailRow.qml
// صف عرض التفاصيل في الجزء الموسّع
import QtQuick
import QtQuick.Layouts

RowLayout {
    id: root
    property string label:     ""
    property string value:     "—"
    property bool   fullWidth: false

    Layout.columnSpan: fullWidth ? 2 : 1
    Layout.fillWidth:  true
    spacing: 4

    Text {
        text:  root.label + ":"
        font { pixelSize: 11; family: "IBM Plex Arabic" }
        color: Qt.rgba(1, 1, 1, 0.35)
        Layout.minimumWidth: 90
    }

    Item { Layout.fillWidth: true }

    Text {
        text:  root.value
        font { pixelSize: 11; family: "IBM Plex Arabic"; weight: Font.Medium }
        color: Qt.rgba(1, 1, 1, 0.78)
        horizontalAlignment: Text.AlignRight
        elide: Text.ElideRight
        Layout.maximumWidth: 160
    }
}