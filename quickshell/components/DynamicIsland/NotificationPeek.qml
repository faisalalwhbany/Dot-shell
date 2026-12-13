// NotificationPeek.qml
// معاينة خافتة (بلا تفاعل) لعنصر مجاور في طابور الإشعارات، تُستخدم
// أثناء السحب الحي داخل NotificationPill لإعطاء إحساس "البطاقة
// التالية/السابقة تلوح خلف الحافة".

import QtQuick
import QtQuick.Layouts
import qs.themes 1.0

Item {
    id: peek

    required property var model   // ActivityModel
    property int index: 0
    property bool active: true

    readonly property var entry: (active && index >= 0 && index < model.notificationQueue.length)
        ? model.notificationQueue[index]
        : null

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 10
        anchors.rightMargin: 10
        spacing: 8
        opacity: 0.5
        visible: peek.entry !== null

        Rectangle {
            Layout.preferredWidth: 20; Layout.preferredHeight: 20
            radius: 6
            color: Qt.alpha(Theme.m3_primary, 0.18)
        }
        Text {
            Layout.fillWidth: true
            text: peek.entry?.appName ?? ""
            color: Theme.m3_onSurfaceVariant
            font.pixelSize: 10
            elide: Text.ElideRight
        }
    }
}
