// M3DeleteConfirmPopup.qml
// نافذة تأكيد صغيرة تظهر قبل إزالة تطبيق من المجلد (قابلة للتعطيل عبر
// root.confirmBeforeDelete). التحكّم بظهورها والبيانات المعلّقة يتم عبر
// root.deleteConfirmVisible / root.deleteConfirmAppId / root.deleteConfirmAppName.
import QtQuick
import QtQuick.Layouts
import qs.themes 1.0

Item {
    id: deleteConfirmPopup

    required property var root

    parent: root.Window ? root.Window.contentItem : root
    anchors.fill: parent
    visible: root.deleteConfirmVisible
    z: 10001

    Keys.onEscapePressed: root.deleteConfirmVisible = false

    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, 0.5)
        opacity: deleteConfirmPopup.visible ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 200 } }
        MouseArea { anchors.fill: parent; onClicked: root.deleteConfirmVisible = false }
    }

    Rectangle {
        anchors.centerIn: parent
        width: 320; height: 190
        radius: 28
        color: Theme.m3_surfaceContainerHigh
        border.width: 1; border.color: Theme.m3_outlineVariant

        scale: deleteConfirmPopup.visible ? 1.0 : 0.8
        opacity: deleteConfirmPopup.visible ? 1.0 : 0.0
        Behavior on scale { NumberAnimation { duration: 280; easing.type: Easing.OutBack; easing.overshoot: 1.6 } }
        Behavior on opacity { NumberAnimation { duration: 200 } }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 22
            spacing: 14

            Text {
                text: "إزالة التطبيق؟"
                font.pixelSize: 17; font.weight: Font.Bold
                color: Theme.m3_onSurface
            }
            Text {
                Layout.fillWidth: true
                text: "سيتم إزالة \"" + root.deleteConfirmAppName + "\" من هذا المجلد."
                font.pixelSize: 13
                color: Theme.m3_onSurfaceVariant
                wrapMode: Text.WordWrap
            }

            Item { Layout.fillHeight: true }

            RowLayout {
                Layout.fillWidth: true; spacing: 10
                Rectangle {
                    Layout.fillWidth: true; Layout.preferredHeight: 42; radius: 21
                    color: Theme.m3_surfaceContainerHighest
                    Text { anchors.centerIn: parent; text: "إلغاء"; font.pixelSize: 13; color: Theme.m3_onSurfaceVariant }
                    MouseArea {
                        anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: root.deleteConfirmVisible = false
                    }
                }
                Rectangle {
                    Layout.fillWidth: true; Layout.preferredHeight: 42; radius: 21
                    color: confirmDelM.containsMouse ? Theme.m3_error : Theme.m3_errorContainer
                    Behavior on color { ColorAnimation { duration: 150 } }
                    Text { anchors.centerIn: parent; text: "إزالة"; font.pixelSize: 13; font.weight: Font.Medium; color: confirmDelM.containsMouse ? Theme.m3_onError : Theme.m3_onErrorContainer }
                    MouseArea {
                        id: confirmDelM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            root.removeApp(root.deleteConfirmAppId)
                            root.showStatus("تمت إزالة " + root.deleteConfirmAppName)
                            root.deleteConfirmVisible = false
                        }
                    }
                }
            }
        }
    }
}