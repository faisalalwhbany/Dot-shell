import QtQuick
import qs.themes 1.0

Rectangle {
    id: itemRoot
    property string icon: ""
    property string label: ""
    signal triggered()

    width: 130
    height: 35
    radius: 8
    color: "transparent"

    Row {
        anchors.fill: parent
        anchors.leftMargin: 10
        spacing: 10

        Text {
            text: icon
            color: Theme.m3_onSurface
            font.pixelSize: 16
            anchors.verticalCenter: parent.verticalCenter
        }
        Text {
            text: label
            color: Theme.m3_onSurface
            font.pixelSize: 14
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        onEntered: itemRoot.color = Qt.alpha(Theme.m3_onSurface, 0.1)
        onExited: itemRoot.color = "transparent"
        onClicked: itemRoot.triggered()
    }
}