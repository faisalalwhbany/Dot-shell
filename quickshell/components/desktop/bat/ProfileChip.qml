// ProfileChip.qml
// رقيقة وضع الطاقة التفاعلية
import QtQuick
import QtQuick.Layouts
import qs.services

Rectangle {
    id: root
    property string label:     ""
    property string icon:      ""
    property string profileId: ""
    property bool   active:    false
    property bool   available: true

    signal activate()

    Layout.fillWidth: true
    height: 36
    radius: 18

    color: {
        if (active)                    return Qt.rgba(1, 1, 1, 0.16)
        if (chipHover.containsMouse)   return Qt.rgba(1, 1, 1, 0.08)
        return Qt.rgba(1, 1, 1, 0.04)
    }

    Behavior on color { ColorAnimation { duration: 200 } }

    border.width: active ? 1 : 0
    border.color: Qt.rgba(1, 1, 1, 0.22)

    opacity: available ? 1.0 : 0.35
    Behavior on opacity { NumberAnimation { duration: 300 } }

    scale: chipTap.pressed ? 0.94 : 1
    Behavior on scale { NumberAnimation { duration: 110 } }

    RowLayout {
        anchors.centerIn: parent
        spacing: 4

        Text {
            text:            root.icon
            font.pixelSize:  13
        }
        Text {
            text:  root.label
            font {
                pixelSize: 11
                family:    "IBM Plex Arabic"
                weight:    root.active ? Font.Medium : Font.Normal
            }
            color: root.active ? "white" : Qt.rgba(1, 1, 1, 0.55)
        }
    }

    HoverHandler { id: chipHover }
    TapHandler {
        id: chipTap
        enabled: root.available && !root.active
        onTapped: root.activate()
    }
}