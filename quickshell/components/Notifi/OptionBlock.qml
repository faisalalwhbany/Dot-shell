// OptionBlock.qml
import QtQuick
import QtQuick.Layouts
import qs.themes 1.0
import qs.modules

ColumnLayout {
    id: ob

    property string label: ""
    property var options: []
    property var values: []
    property var icons: []
    property var current
    signal picked(var value)

    Layout.fillWidth: true
    spacing: 0

    Text {
        Layout.fillWidth: true
        Layout.topMargin: 4
        text: ob.label
        horizontalAlignment: Text.AlignRight
        font.pixelSize: 12
        color: Qt.alpha(Theme.m3_onSurface, 0.7)
    }

    VerticalOptions {
        Layout.fillWidth: true
        Layout.preferredHeight: 36 + 22
        Layout.leftMargin: -16
        Layout.rightMargin: -16
        pillHeight: 36
        showCheck: false
        options: ob.options
        values: ob.values
        icons: ob.icons
        current: ob.current
        onPicked: (v) => ob.picked(v)
    }
}