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
        id: confirmEmptyTrashDialog
        parent: root
        width: 320
        anchors.centerIn: parent

        modal: true
        focus: true
        closePolicy: Popup.CloseOnEscape

        contentItem: ColumnLayout {
            spacing: 20

            Text {
                text: "إفراغ سلة المهملات؟"
                color: Theme.m3_onSurface
                font.pixelSize: 20
                font.weight: Font.DemiBold
                Layout.fillWidth: true
            }

            Text {
                text: "سيتم حذف كل العناصر الموجودة في سلة المهملات نهائياً، ولا يمكن التراجع عن هذا الإجراء."
                color: Theme.m3_onSurfaceVariant
                font.pixelSize: 14
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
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
                    color: cancelEmptyHover.hovered ? Theme.m3_primary : Theme.m3_primaryContainer

                    Behavior on color { ColorAnimation { duration: 150 } }

                    Text {
                        anchors.centerIn: parent
                        text: "إلغاء"
                        color: cancelEmptyHover.hovered ? Theme.m3_onPrimary : Theme.m3_onPrimaryContainer
                        font.pixelSize: 14
                        font.weight: Font.Medium
                    }
                    HoverHandler { id: cancelEmptyHover }
                    TapHandler {
                        gesturePolicy: TapHandler.WithinBounds
                        onTapped: confirmEmptyTrashDialog.close()
                    }
                }

                Rectangle {
                    Layout.preferredWidth: 110
                    Layout.preferredHeight: 40
                    radius: 20
                    color: confirmEmptyHover.hovered ? Theme.m3_error : Theme.m3_errorContainer

                    Behavior on color { ColorAnimation { duration: 150 } }

                    Text {
                        anchors.centerIn: parent
                        text: "إفراغ السلة"
                        color: confirmEmptyHover.hovered ? Theme.m3_onError : Theme.m3_onErrorContainer
                        font.pixelSize: 14
                        font.weight: Font.Medium
                    }
                    HoverHandler { id: confirmEmptyHover }
                    TapHandler {
                        gesturePolicy: TapHandler.WithinBounds
                        onTapped: {
                            root.emptyTrash()
                            confirmEmptyTrashDialog.close()
                        }
                    }
                }
            }
        }
    }