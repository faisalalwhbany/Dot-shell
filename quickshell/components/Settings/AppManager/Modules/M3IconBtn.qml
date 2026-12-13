// M3IconBtn.qml
import QtQuick
import qs.themes 1.0

Rectangle {
    id: ib
    property string ibIcon:          ""
    property bool   ibActive:        false
    property color  ibColor:         Theme.m3_surfaceContainerHigh
    property color  ibOnColor:       Theme.m3_onSurface
    property color  ibActiveColor:   Theme.m3_primaryContainer
    property color  ibActiveOnColor: Theme.m3_onPrimaryContainer
    signal tapped()

    width: 40; height: 40; radius: 12
    color: ib.ibActive
        ? ib.ibActiveColor
        : (ibM.containsMouse ? ib.ibColor : Qt.alpha(ib.ibColor, 0.7))
    Behavior on color { ColorAnimation { duration: 200; easing.type: Easing.OutCubic } }
    scale: ibM.pressed ? 0.85 : (ibM.containsMouse ? 1.06 : 1.0)
    Behavior on scale { NumberAnimation { duration: 260; easing.type: Easing.OutBack; easing.overshoot: 2.0 } }

    Text {
        anchors.centerIn: parent
        text: ib.ibIcon
        font.pixelSize: 17
        color: ib.ibActive ? ib.ibActiveOnColor : ib.ibOnColor
        Behavior on color { ColorAnimation { duration: 180 } }
        rotation: ibM.pressed ? 12 : 0
        Behavior on rotation { NumberAnimation { duration: 260; easing.type: Easing.OutBack } }
    }
    MouseArea {
        id: ibM
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: ib.tapped()
    }
    
}