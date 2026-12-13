// PillBtn.qml
import QtQuick
import QtQuick.Layouts
import qs.themes 1.0
import qs.components.Settings.AppManager.Modules

Rectangle {
    id: pb
    property string pbIcon:    ""
    property string pbLabel:   ""
    property color  pbColor:   Theme.m3_secondaryContainer
    property color  pbOnColor: Theme.m3_onSecondaryContainer
    signal tapped()

    height: 40
    width:  pbLabel !== "" ? pbInner.implicitWidth + 28 : 40
    radius: height / 2
    color: pbM.containsMouse ? pb.pbColor : Qt.alpha(pb.pbColor, 0.6)
    Behavior on color { ColorAnimation { duration: 200; easing.type: Easing.OutCubic } }
    Behavior on width { NumberAnimation { duration: 260; easing.type: Easing.OutExpo  } }
    scale: pbM.pressed ? 0.91 : 1.0
    Behavior on scale { NumberAnimation { duration: 280; easing.type: Easing.OutBack; easing.overshoot: 2.5 } }

    RowLayout {
        id: pbInner
        anchors.centerIn: parent
        spacing: 6
        Text {
            text: pb.pbIcon
            font.pixelSize: 16
            color: pb.pbOnColor
        }
        Text {
            text: pb.pbLabel
            font.pixelSize: 12
            font.weight: Font.Medium
            color: pb.pbOnColor
            visible: pb.pbLabel !== ""
        }
    }
    MouseArea {
        id: pbM
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: pb.tapped()
    }
}