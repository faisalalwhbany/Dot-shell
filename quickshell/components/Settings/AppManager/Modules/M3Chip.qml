// M3Chip.qml
import QtQuick
import QtQuick.Layouts
import qs.themes 1.0

Rectangle {
    id: chip
    property string chipIcon:  ""
    property string chipLabel: ""
    property bool   chipSel:   false
    signal tapped()

    height: 36
    radius: 10
    width: chipRow.implicitWidth + 20
    color: chipSel
        ? Theme.m3_secondaryContainer
        : (chipM.containsMouse ? Qt.alpha(Theme.m3_onSurface, 0.08) : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.6))
    border.color: chipSel ? "transparent" : Qt.alpha(Theme.m3_outline, 0.35)
    border.width: chipSel ? 0 : 1
    Behavior on color        { ColorAnimation { duration: 220; easing.type: Easing.OutCubic } }
    Behavior on border.color { ColorAnimation { duration: 220 } }
    scale: chipM.pressed ? 0.92 : 1.0
    Behavior on scale { NumberAnimation { duration: 260; easing.type: Easing.OutBack; easing.overshoot: 3.0 } }

    RowLayout {
        id: chipRow
        anchors.centerIn: parent
        spacing: 5
        Text {
            text: "󰄬"
            font.pixelSize: 12
            color: Theme.m3_onSecondaryContainer
            visible: chip.chipSel
            opacity: chip.chipSel ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 180 } }
        }
        Text {
            text: chip.chipIcon
            font.pixelSize: 13
            color: chip.chipSel ? Theme.m3_onSecondaryContainer : Theme.m3_onSurfaceVariant
            visible: !chip.chipSel
            Behavior on color { ColorAnimation { duration: 180 } }
        }
        Text {
            text: chip.chipLabel
            font.pixelSize: 12
            font.weight: chip.chipSel ? Font.DemiBold : Font.Normal
            color: chip.chipSel ? Theme.m3_onSecondaryContainer : Theme.m3_onSurfaceVariant
            Behavior on color { ColorAnimation { duration: 180 } }
        }
    }
    MouseArea {
        id: chipM
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: chip.tapped()
    }
}