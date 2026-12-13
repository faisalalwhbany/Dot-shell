// WallpaperNavButton.qml
import QtQuick
import qs.themes 1.0
import qs.modules

Rectangle {
    id: root

    property string iconText: ""
    property string iconName: ""
    signal clicked()

    readonly property bool useMaterial: iconName !== "" || (iconText !== "" && /^[a-z0-9_]+$/.test(iconText))
    readonly property string resolvedIcon: iconName !== "" ? iconName : iconText

    width: 44
    height: 44
    radius: area.containsPress ? 12 : (area.containsMouse ? 16 : 22)
    z: 10

    color: area.containsMouse ? Theme.m3_primaryContainer : Qt.rgba(0.08, 0.08, 0.1, 0.65)
    border.color: area.containsMouse ? Theme.m3_primary : Qt.rgba(1, 1, 1, 0.22)
    border.width: 1

    scale: area.containsPress ? 0.90 : (area.containsMouse ? 1.06 : 1.0)

    Behavior on color        { ColorAnimation  { duration: 160 } }
    Behavior on border.color { ColorAnimation  { duration: 160 } }
    Behavior on radius       { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
    Behavior on scale        { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }

    MaterialSymbol {
        visible: root.useMaterial
        anchors.centerIn: parent
        icon: root.resolvedIcon
        size: 22
        iconWeight: 600
        color: area.containsMouse ? Theme.m3_onPrimaryContainer : "white"
    }

    Text {
        visible: !root.useMaterial
        anchors.centerIn: parent
        text: root.iconText
        font.pixelSize: 22
        color: area.containsMouse ? Theme.m3_onPrimaryContainer : "white"
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}