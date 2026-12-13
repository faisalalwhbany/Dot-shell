// M3MenuItem.qml
import QtQuick
import QtQuick.Controls
import qs.themes

ItemDelegate {
    id: root

    property string iconGlyph: ""
    property bool hasSubmenu: false
    property bool destructive: false

    height: 44
    width: parent ? parent.width : 240
    hoverEnabled: true

    background: Rectangle {
        radius: 12
        anchors.fill: parent
        anchors.margins: 4
        
        // استخدام Qt.alpha لتوليد لون الشفافية عند التمرير (Hover) بناءً على ألوان الثيم الأساسية
        color: root.hovered
               ? (root.destructive ? Qt.alpha(Theme.m3_error, 0.12)
                                   : Qt.alpha(Theme.m3_onSurface, 0.08))
               : "transparent"

        Behavior on color {
            ColorAnimation { duration: 120; easing.type: Easing.OutCubic }
        }
    }

    contentItem: Row {
        spacing: 12
        anchors.verticalCenter: parent.verticalCenter
        anchors.left: parent.left
        anchors.leftMargin: 16
        anchors.right: parent.right
        anchors.rightMargin: 16

        Text {
            visible: root.iconGlyph !== ""
            text: root.iconGlyph
            font.family: "Material Symbols Rounded"
            font.pixelSize: 20
            // الأيقونات تستخدم onSurfaceVariant عادة، أو m3_error للحالات التحذيرية
            color: root.destructive ? Theme.m3_error : Theme.m3_onSurfaceVariant
            anchors.verticalCenter: parent.verticalCenter
        }

        Text {
            text: root.text
            font.pixelSize: 14
            font.family: Theme.fontFamily ?? "Roboto" 
            // النصوص الأساسية تستخدم onSurface، أو m3_error للحالات التحذيرية
            color: root.destructive ? Theme.m3_error : Theme.m3_onSurface
            anchors.verticalCenter: parent.verticalCenter
            elide: Text.ElideRight
            width: root.hasSubmenu ? parent.width - 60 : parent.width - 32
        }

        Text {
            visible: root.hasSubmenu
            text: "\u25B8"
            font.pixelSize: 14
            color: Theme.m3_onSurfaceVariant
            anchors.verticalCenter: parent.verticalCenter
        }
    }
}