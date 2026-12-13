import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import QtQuick.Controls
import qs.themes
import qs.components.desktop.components
import qs.services
import qs.modules
 
 M3Popup {
        id: renameDialog
        parent: root
        width: 320
        anchors.centerIn: parent

        property string currentName: ""
        property string newName: ""

        modal: true
        focus: true
        closePolicy: Popup.CloseOnEscape

        onOpened: {
            renameField.selectAll()
            renameField.forceActiveFocus()
        }

        contentItem: ColumnLayout {
            spacing: 24

            Text {
                text: "إعادة تسمية الأيقونة"
                color: Theme.m3_onSurface
                font.pixelSize: 22
                font.weight: Font.DemiBold
                Layout.fillWidth: true
            }

            TextField {
                id: renameField
                text: renameDialog.newName
                onTextChanged: renameDialog.newName = text
                color: Theme.m3_onSurface
                font.pixelSize: 16

                Layout.fillWidth: true
                Layout.preferredHeight: 56

                Keys.onReturnPressed: {
                    root.renameIcon(renameDialog.currentName, renameDialog.newName)
                    renameDialog.close()
                }

                background: Rectangle {
                    color: renameField.activeFocus ? Theme.m3_surfaceContainerHigh : Theme.m3_surfaceContainer
                    radius: 16
                    border.width: renameField.activeFocus ? 2 : 1
                    border.color: renameField.activeFocus ? Theme.m3_primary : Theme.m3_outlineVariant

                    Behavior on border.color { ColorAnimation { duration: 250; easing.type: Easing.OutCubic } }
                    Behavior on color { ColorAnimation { duration: 250; easing.type: Easing.OutCubic } }
                }

                leftPadding: 16
                rightPadding: 16
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignLeft
                spacing: 8

                Item { Layout.fillWidth: true }

                Rectangle {
                    Layout.preferredWidth: 80
                    Layout.preferredHeight: 40
                    radius: 20
                    color: cancelHover.hovered ? Theme.m3_primary : Theme.m3_primaryContainer

                    Behavior on color { ColorAnimation { duration: 150 } }

                    Text {
                        anchors.centerIn: parent
                        text: "إلغاء"
                        color: cancelHover.hovered ? Theme.m3_onPrimary : Theme.m3_onPrimaryContainer
                        font.pixelSize: 14
                        font.weight: Font.Medium
                    }
                    HoverHandler { id: cancelHover }
                    TapHandler {
                        gesturePolicy: TapHandler.WithinBounds
                        onTapped: renameDialog.close()
                    }
                }

                Rectangle {
                    Layout.preferredWidth: 80
                    Layout.preferredHeight: 40
                    radius: 20
                    color: saveHover.hovered ? Theme.m3_primary : Theme.m3_primaryContainer

                    Behavior on color { ColorAnimation { duration: 150 } }

                    Text {
                        anchors.centerIn: parent
                        text: "حفظ"
                        color: saveHover.hovered ? Theme.m3_onPrimary : Theme.m3_onPrimaryContainer
                        font.pixelSize: 14
                        font.weight: Font.Medium
                    }
                    HoverHandler { id: saveHover }
                    TapHandler {
                        gesturePolicy: TapHandler.WithinBounds
                        onTapped: {
                            root.renameIcon(renameDialog.currentName, renameDialog.newName)
                            renameDialog.close()
                        }
                    }
                }
            }
        }
    }