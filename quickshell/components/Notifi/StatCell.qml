// StatCell.qml
import QtQuick
import QtQuick.Layouts
import qs.themes 1.0
import qs.modules

Rectangle {
    id: sc

    property string icon: ""
    property var value: 0
    property string label: ""

    Layout.fillWidth: true
    Layout.preferredHeight: 68
    radius: 20
    color: Theme.m3_surfaceContainerHigh

    ColumnLayout {
        anchors.centerIn: parent
        spacing: 1

        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: 4
            MaterialSymbol { icon: sc.icon; size: 14; color: Theme.m3_primary }
            Text {
                text: sc.value
                font.pixelSize: 16
                font.weight: Font.ExtraBold
                color: Theme.m3_onSurface
            }
        }
        Text {
            Layout.alignment: Qt.AlignHCenter
            text: sc.label
            font.pixelSize: 10
            color: Qt.alpha(Theme.m3_onSurface, 0.65)
        }
    }
}