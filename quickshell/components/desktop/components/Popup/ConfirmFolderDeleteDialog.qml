// ConfirmFolderDeleteDialog.qml
// نافذة تحذير قبل نقل مجلد غير فارغ إلى سلة المهملات

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import qs.themes
import qs.components.desktop.components

M3Popup {
    id: root

    // لا نعيّن parent هنا؛ QML يضبطه تلقائيًا على العنصر الأب الذي يُعرَّف بداخله (root في DesktopIconsLayer)
    anchors.centerIn: parent
    modal: true
    focus: true
    closePolicy: Popup.CloseOnEscape

    width: 380
    height: mainColumn.implicitHeight + 48

    property string pendingName: ""
    property string pendingPath: ""
    property int itemCount: 0

    signal confirmed(string name, string path)

    contentItem: ColumnLayout {
        id: mainColumn
        width: root.width - 48
        anchors.centerIn: parent
        spacing: 18

        // ── الرأس: أيقونة تحذير + عنوان ─────────────────────────
        RowLayout {
            Layout.fillWidth: true
            spacing: 14

            Rectangle {
                Layout.preferredWidth: 48
                Layout.preferredHeight: 48
                radius: 14
                color: Theme.m3_errorContainer ?? "#4a2b2b"

                Text {
                    anchors.centerIn: parent
                    text: "warning"
                    font.family: "Material Symbols Rounded"
                    font.pixelSize: 26
                    color: Theme.m3_error ?? "#f28b82"
                }
            }

            Text {
                text: "نقل مجلد غير فارغ إلى سلة المهملات؟"
                color: Theme.m3_onSurface
                font.pixelSize: 15
                font.weight: Font.DemiBold
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
            }
        }

        // ── خط فاصل ناعم ─────────────────────────────────────────
        Rectangle {
            Layout.fillWidth: true
            height: 1
            color: Theme.m3_outlineVariant
            opacity: 0.5
        }

        // ── نص التوضيح ─────────────────────────────────────────
        Text {
            text: "المجلد \"" + root.pendingName + "\" يحتوي على " + root.itemCount + " عنصر داخله. سيتم نقل المجلد وكل محتوياته إلى سلة المهملات."
            color: Theme.m3_onSurfaceVariant
            font.pixelSize: 13
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
            lineHeight: 1.3
        }

        // ── الأزرار ─────────────────────────────────────────────
        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: 4
            spacing: 10

            Item { Layout.fillWidth: true }

            Rectangle {
                Layout.preferredWidth: 88
                Layout.preferredHeight: 40
                radius: 20
                color: cancelHover.hovered ? Theme.m3_primary : Theme.m3_secondaryContainer

                Behavior on color { ColorAnimation { duration: 150 } }

                Text {
                    anchors.centerIn: parent
                    text: "إلغاء"
                    color: cancelHover.hovered ? Theme.m3_onPrimary : Theme.m3_onSecondaryContainer
                    font.pixelSize: 14
                }
                HoverHandler { id: cancelHover }
                TapHandler {
                    gesturePolicy: TapHandler.WithinBounds
                    onTapped: root.close()
                }
            }

            Rectangle {
                Layout.preferredWidth: 128
                Layout.preferredHeight: 40
                radius: 20
                color: confirmHover.hovered ? Theme.m3_error : Theme.m3_errorContainer

                Behavior on color { ColorAnimation { duration: 150 } }

                Text {
                    anchors.centerIn: parent
                    text: "نقل إلى السلة"
                    color: confirmHover.hovered ? (Theme.m3_onError ?? "white") : (Theme.m3_onErrorContainer ?? Theme.m3_error)
                    font.pixelSize: 14
                    font.weight: Font.Medium
                }
                HoverHandler { id: confirmHover }
                TapHandler {
                    gesturePolicy: TapHandler.WithinBounds
                    onTapped: {
                        root.confirmed(root.pendingName, root.pendingPath)
                        root.close()
                    }
                }
            }
        }
    }
}