// ClipboardActivityRenderer.qml
import QtQuick
import QtQuick.Layouts
import qs.themes 1.0
import qs.services
import qs.modules
import qs.components.Clipboard


QtObject {
    id: renderer


    property var expandedSize: Qt.size(520, 590)


    // ── مضغوط: أيقونة + أحدث عنصر نصي + عدّاد ──
    property Component compact: Component {
        Item {
            id: root
            property var activity: null
            anchors.fill: parent


            readonly property string latest: {
                const c = ClipboardService.count   // يعيد التقييم عند تغيّر العدد
                const m = ClipboardService.model
                const item = c > 0 ? m?.get?.(0) : null
                return (item && !item.isImage) ? (item.content ?? "") : ""
            }


            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 16
                anchors.rightMargin: 16
                spacing: 12


                Rectangle {
                    Layout.preferredWidth: 30
                    Layout.preferredHeight: 30
                    radius: 10
                    color: Qt.alpha(Theme.m3_primary, 0.2)
                    MaterialSymbol {
                        anchors.centerIn: parent
                        icon: "content_paste"
                        size: 18
                        filled: true
                        color: Theme.m3_primary
                    }
                }


                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 1
                    Text {
                        Layout.fillWidth: true
                        text: root.activity?.title ?? "الحافظة"
                        color: Theme.m3_onSurface
                        font.pixelSize: 14
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                    }
                    Text {
                        Layout.fillWidth: true
                        text: root.latest !== "" ? root.latest.replace(/\s+/g, " ")
                                                 : (root.activity?.subtitle ?? "")
                        color: Qt.alpha(Theme.m3_onSurface, 0.6)
                        font.pixelSize: 11
                        elide: Text.ElideRight
                    }
                }


                Rectangle {
                    visible: ClipboardService.count > 0
                    radius: height / 2
                    Layout.preferredHeight: 22
                    Layout.preferredWidth: Math.max(22, badge.implicitWidth + 12)
                    color: Theme.m3_primary
                    Text {
                        id: badge
                        anchors.centerIn: parent
                        text: ClipboardService.count
                        color: Theme.m3_onPrimary
                        font.pixelSize: 11
                        font.bold: true
                    }
                }
            }
        }
    }


    // ── موسّع: ClipboardManager كما هو ──
    property Component expanded: Component {
        Item {
            id: root
            property var activity: null
            anchors.fill: parent


            // نفس سلوك ClipboardPopup: تحديث عند الفتح
            Component.onCompleted: ClipboardService.refresh()


            ClipboardManager {
                anchors.fill: parent
                anchors.margins: 4
            }
        }
    }
}