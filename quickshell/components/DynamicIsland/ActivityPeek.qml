// ActivityPeek.qml
// معاينة خافتة بلا تفاعل لعنصر مجاور في الطابور الثانوي، أثناء السحب
// الحي — تعمل مع أي نوع نشاط لأنها تعرض title فقط (حقل عام مشترك).

import QtQuick
import QtQuick.Layouts
import qs.themes 1.0

Item {
    id: peek
    property var activity: null

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 10
        anchors.rightMargin: 10
        spacing: 8
        opacity: 0.5
        visible: peek.activity !== null

        Rectangle {
            Layout.preferredWidth: 20; Layout.preferredHeight: 20
            radius: 6
            color: Qt.alpha(Theme.m3_primary, 0.18)
        }
        Text {
            Layout.fillWidth: true
            text: peek.activity?.title ?? ""
            color: Theme.m3_onSurfaceVariant
            font.pixelSize: 10
            elide: Text.ElideRight
        }
    }
}