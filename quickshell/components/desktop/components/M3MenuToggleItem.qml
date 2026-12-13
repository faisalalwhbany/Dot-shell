// M3MenuToggleItem.qml
import QtQuick
import QtQuick.Controls
import qs.themes

ItemDelegate {
    id: root

    property bool isChecked: false
    signal toggleRequested()

    height: 44
    width: parent ? parent.width : 240
    hoverEnabled: true

    background: Rectangle {
        radius: 12
        anchors.fill: parent
        anchors.margins: 4
        color: root.hovered
               ? (Theme.stateLayerHover ?? Qt.rgba(1,1,1,0.08))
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
        anchors.rightMargin: 12

        Text {
            text: root.text
            font.pixelSize: 14
            font.family: Theme.fontFamily ?? "Roboto"
            color: Theme.onSurface ?? "#e6e1e5"
            anchors.verticalCenter: parent.verticalCenter
            elide: Text.ElideRight
            width: parent.width - 52
        }

        Rectangle {
            id: track
            width: 36
            height: 20
            radius: 10
            anchors.verticalCenter: parent.verticalCenter
            color: root.isChecked
                   ? (Theme.primary ?? "#d0bcff")
                   : (Theme.surfaceVariant ?? "#49454f")
            border.width: root.isChecked ? 0 : 2
            border.color: Theme.outline ?? "#938f99"

            Behavior on color {
                ColorAnimation { duration: 160; easing.type: Easing.OutCubic }
            }

            Rectangle {
                id: thumb
                width: root.isChecked ? 16 : 12
                height: width
                radius: width / 2
                anchors.verticalCenter: parent.verticalCenter
                x: root.isChecked ? (track.width - width - 2) : 4
                color: root.isChecked
                       ? (Theme.onPrimary ?? "#381e72")
                       : (Theme.outline ?? "#938f99")

                Behavior on x {
                    NumberAnimation { duration: 160; easing.type: Easing.OutCubic }
                }
                Behavior on width {
                    NumberAnimation { duration: 160; easing.type: Easing.OutCubic }
                }
            }
        }
    }

    onClicked: {
        root.isChecked = !root.isChecked
        root.toggleRequested()
    }

    Ripple {
        anchor: root
        color: Theme.primary ?? "#d0bcff"
    }
}