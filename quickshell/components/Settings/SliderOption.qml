import QtQuick
import QtQuick.Layouts
import qs.themes 1.0

Rectangle {
    id: root
    property string title:     ""
    property string icon:      ""
    property real   value:     0.5
    property string valueText: Math.round(value * 100) + "%"
    property bool   enabled:   true
    signal moved(real value)

    Layout.fillWidth: true
    height:  66; radius: 14; color: "transparent"
    opacity: enabled ? 1.0 : 0.45
    Behavior on opacity { NumberAnimation { duration: 200 } }

    RowLayout {
        anchors.fill:        parent
        anchors.leftMargin:  14
        anchors.rightMargin: 14
        spacing: 14

        Rectangle {
            width: 36; height: 36; radius: 12
            color: Qt.alpha(Theme.m3_primaryContainer, 0.5)
            Text { anchors.centerIn: parent; text: root.icon; font.pixelSize: 17; color: Theme.m3_primary }
        }

        ColumnLayout {
            Layout.fillWidth: true; spacing: 8

            RowLayout {
                Layout.fillWidth: true
                Text {
                    text: root.title; font.pixelSize: 13; font.weight: Font.DemiBold
                    color: Theme.m3_onSurface; Layout.fillWidth: true
                }
                Rectangle {
                    height: 20; width: valTxt.implicitWidth + 12; radius: 10
                    color: Qt.alpha(Theme.m3_primaryContainer, 0.7)
                    Text { id: valTxt; anchors.centerIn: parent; text: root.valueText; font.pixelSize: 10; font.weight: Font.Bold; color: Theme.m3_primary }
                }
            }

            Item {
                Layout.fillWidth: true; height: 20

                Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 6; radius: 3; color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.9) }
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.max(6, parent.width * root.value); height: 6; radius: 3
                    color: Theme.m3_primary
                    Behavior on width { NumberAnimation { duration: 80 } }
                }
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    x:      Math.max(0, Math.min(parent.width - width, parent.width * root.value - width / 2))
                    width:  slHandle.containsMouse || slHandle.pressed ? 20 : 14
                    height: width; radius: width / 2; color: Theme.m3_primary
                    Behavior on x     { NumberAnimation { duration: 80 } }
                    Behavior on width { NumberAnimation { duration: 200; easing.type: Easing.OutBack; easing.overshoot: 2.0 } }
                }

                MouseArea {
                    id: slHandle; anchors.fill: parent; anchors.margins: -6
                    enabled: root.enabled; hoverEnabled: true; cursorShape: Qt.SizeHorCursor
                    onPositionChanged: (e) => { if (pressed) root.moved(Math.max(0, Math.min(1, e.x / width))) }
                    onClicked: (e) => root.moved(Math.max(0, Math.min(1, e.x / width)))
                }
            }
        }
    }
}
