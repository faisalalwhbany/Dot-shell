// KeywordEditor.qml
import QtQuick
import QtQuick.Layouts
import qs.themes 1.0
import qs.modules

ColumnLayout {
    id: ke

    property string icon: ""
    property string title: ""
    property string hint: ""
    property var words: []
    property color chipBg: Theme.m3_secondaryContainer
    property color chipFg: Theme.m3_onSecondaryContainer

    signal addWord(string w)
    signal removeWord(string w)

    Layout.fillWidth: true
    spacing: 6

    Text {
        Layout.fillWidth: true
        text: ke.title
        horizontalAlignment: Text.AlignRight
        font.pixelSize: 13
        font.weight: Font.Bold
        color: Theme.m3_onSurface
    }
    Text {
        Layout.fillWidth: true
        visible: ke.hint !== ""
        text: ke.hint
        horizontalAlignment: Text.AlignRight
        wrapMode: Text.WordWrap
        font.pixelSize: 11
        color: Qt.alpha(Theme.m3_onSurface, 0.6)
    }

    Rectangle {
        Layout.fillWidth: true
        Layout.preferredHeight: 42
        radius: inp.activeFocus ? 14 : 21
        color: Theme.m3_surfaceContainerHigh
        border.width: inp.activeFocus ? 1.5 : 0
        border.color: Theme.m3_primary
        Behavior on radius { SpringAnimation { spring: 4.2; damping: 0.48; epsilon: 0.05 } }

        RowLayout {
            anchors { fill: parent; leftMargin: 6; rightMargin: 14 }
            layoutDirection: Qt.RightToLeft
            spacing: 8

            MaterialSymbol {
                icon: ke.icon
                size: 18
                color: Qt.alpha(Theme.m3_onSurface, 0.65)
            }
            TextInput {
                id: inp
                Layout.fillWidth: true
                font.pixelSize: 13
                color: Theme.m3_onSurface
                horizontalAlignment: TextInput.AlignRight
                clip: true
                Keys.onReturnPressed: {
                    const w = inp.text.trim()
                    if (w !== "") { ke.addWord(w); inp.text = "" }
                }
                Text {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    visible: !inp.text && !inp.activeFocus
                    text: qsTr("أضف كلمة...")
                    font.pixelSize: 13
                    color: Qt.alpha(Theme.m3_onSurface, 0.45)
                }
            }

            // ★ M3Button
            M3Button {
                Layout.preferredWidth: 30
                Layout.preferredHeight: 30
                variant: "subtle"
                icon: "add"
                iconSize: 17
                enabled: inp.text.trim() !== ""
                active: inp.text.trim() !== ""
                activeBgOverride: Theme.m3_primary
                activeFgOverride: Theme.m3_onPrimary
                onClicked: {
                    const w = inp.text.trim()
                    if (w !== "") { ke.addWord(w); inp.text = "" }
                }
            }
        }
    }

    Flow {
        Layout.fillWidth: true
        visible: ke.words.length > 0
        layoutDirection: Qt.RightToLeft
        spacing: 6

        Repeater {
            model: ke.words
            delegate: Rectangle {
                id: chip
                required property var modelData
                height: 28
                width: kwRow.implicitWidth + 16
                clip: true
                radius: kwMouse.pressed ? 8 : (kwMouse.containsMouse ? 9 : 14)
                color: kwMouse.containsMouse ? Theme.m3_errorContainer : ke.chipBg
                Behavior on radius { SpringAnimation { spring: 4.4; damping: 0.48; epsilon: 0.05 } }
                Behavior on color  { ColorAnimation  { duration: 140 } }

                // تموج M3 عند الضغط
                M3Ripple {
                    id: kwRipple
                    color: kwMouse.containsMouse ? Theme.m3_onErrorContainer : ke.chipFg
                    duration: 300
                }

                RowLayout {
                    id: kwRow
                    anchors.centerIn: parent
                    layoutDirection: Qt.RightToLeft
                    spacing: 4
                    Text {
                        text: chip.modelData
                        font.pixelSize: 11
                        font.weight: Font.Bold
                        color: kwMouse.containsMouse ? Theme.m3_onErrorContainer : ke.chipFg
                    }
                    MaterialSymbol {
                        icon: "close"
                        size: 13
                        color: kwMouse.containsMouse ? Theme.m3_onErrorContainer : ke.chipFg
                    }
                }
                MouseArea {
                    id: kwMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onPressed: (m) => kwRipple.trigger(m.x, m.y)
                    onClicked: ke.removeWord(chip.modelData)
                }
            }
        }
    }
}