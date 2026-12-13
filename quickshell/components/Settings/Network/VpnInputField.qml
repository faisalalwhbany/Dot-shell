// VpnInputField.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import qs.themes 1.0
import qs.modules

ColumnLayout {
    id: root
    property string label:       ""
    property string placeholder: ""
    property string icon:        ""
    property string value:       ""

    readonly property bool isMaterialSymbol: icon !== "" && /^[a-z0-9_]+$/.test(icon)

    signal valueEdited(string t)

    spacing: 6

    Text {
        text: root.label
        font.pixelSize: 11
        font.weight: Font.Bold
        color: Theme.m3_onSurfaceVariant
    }

    Rectangle {
        Layout.fillWidth: true
        height: 50
        radius: 16
        color: field.activeFocus
               ? Theme.m3_surfaceContainerHigh
               : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.75)
        border.color: field.activeFocus
                      ? Theme.m3_primary
                      : Qt.alpha(Theme.m3_outlineVariant, 0.45)
        border.width: field.activeFocus ? 1.5 : 1

        Behavior on color        { ColorAnimation { duration: 160 } }
        Behavior on border.color { ColorAnimation { duration: 160 } }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 12; anchors.rightMargin: 10
            spacing: 10

            Rectangle {
                visible: root.icon !== ""
                width: 30; height: 30; radius: 10
                color: Qt.alpha(field.activeFocus ? Theme.m3_primary : Theme.m3_onSurfaceVariant, 0.14)

                MaterialSymbol {
                    visible: root.isMaterialSymbol
                    anchors.centerIn: parent
                    icon: root.icon
                    size: 16
                    filled: field.activeFocus
                    color: field.activeFocus ? Theme.m3_primary : Theme.m3_onSurfaceVariant
                }

                Text {
                    visible: !root.isMaterialSymbol
                    anchors.centerIn: parent
                    text: root.icon
                    font.pixelSize: 15
                    color: field.activeFocus ? Theme.m3_primary : Theme.m3_onSurfaceVariant
                }
            }

            TextField {
                id: field
                Layout.fillWidth: true
                Layout.fillHeight: true
                verticalAlignment: TextInput.AlignVCenter
                font.pixelSize: 13
                font.weight: Font.Bold
                font.family: "monospace"
                color: Theme.m3_onSurface
                selectionColor: Qt.alpha(Theme.m3_primary, 0.35)
                background: Item {}
                placeholderText: root.placeholder
                placeholderTextColor: Qt.alpha(Theme.m3_onSurfaceVariant, 0.45)
                text: root.value
                onTextEdited: root.valueEdited(text)
            }

            Rectangle {
                visible: field.text.length > 0
                width: 28; height: 28; radius: 14
                color: clrM.containsMouse ? Qt.alpha(Theme.m3_onSurface, 0.1) : "transparent"

                MaterialSymbol {
                    anchors.centerIn: parent
                    icon: "close"
                    size: 14
                    color: Theme.m3_onSurfaceVariant
                }

                MouseArea {
                    id: clrM
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: { field.text = ""; root.valueEdited("") }
                }
            }
        }
    }
}