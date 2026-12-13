// M3MenuDivider.qml
import QtQuick
import qs.themes

Item {
    property real topSpacing: 6
    property real bottomSpacing: 6
    width: parent ? parent.width : 260
    height: topSpacing + 1 + bottomSpacing

    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: 16
        anchors.rightMargin: 16
        anchors.verticalCenter: parent.verticalCenter
        height: 1
        color: Qt.alpha(Theme.m3_outlineVariant ?? Theme.outlineVariant ?? "#3a3a40", 0.4)
    }
}