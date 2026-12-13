// NotificationPopupActivityRenderer.qml — كبسولة الإشعار الجديد (مطوية ⇄ موسّعة)
import QtQuick
import QtQuick.Layouts
import qs.themes 1.0

QtObject {
    id: renderer

    property var expandedSize: Qt.size(360, 200)

    // ── مطوي: التطبيق + عنوان الإشعار ──
    property Component compact: Component {
        Item {
            id: root
            property var activity: null
            anchors.fill: parent

            readonly property var entry: root.activity?.meta?.items?.[0] ?? null

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 14
                anchors.rightMargin: 16
                spacing: 12

                Rectangle {
                    Layout.preferredWidth: 30
                    Layout.preferredHeight: 30
                    radius: 10
                    color: Qt.alpha(Theme.m3_primary, 0.2)
                    Text {
                        anchors.centerIn: parent
                        text: (root.entry?.appName || "?").charAt(0).toUpperCase()
                        color: Theme.m3_primary
                        font.pixelSize: 15
                        font.bold: true
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 1
                    Text {
                        Layout.fillWidth: true
                        text: root.entry?.appName || "إشعار"
                        color: Theme.m3_primary
                        font.pixelSize: 11
                        font.weight: Font.Medium
                        elide: Text.ElideRight
                    }
                    Text {
                        Layout.fillWidth: true
                        text: root.entry?.summary ?? ""
                        color: Theme.m3_onSurface
                        font.pixelSize: 13
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                    }
                }
            }
        }
    }

    // ── موسّع: هذا الإشعار فقط ──
    property Component expanded: Component {
        Item {
            id: root
            property var activity: null
            anchors.fill: parent

            readonly property var entry: root.activity?.meta?.items?.[0] ?? null
            readonly property var controls: root.activity?.meta?.controls

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 16
                spacing: 10

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    Rectangle {
                        Layout.preferredWidth: 36
                        Layout.preferredHeight: 36
                        radius: 12
                        color: Qt.alpha(Theme.m3_primary, 0.2)
                        Text {
                            anchors.centerIn: parent
                            text: (root.entry?.appName || "?").charAt(0).toUpperCase()
                            color: Theme.m3_primary
                            font.pixelSize: 16
                            font.bold: true
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2
                        Text {
                            Layout.fillWidth: true
                            text: root.entry?.appName || "إشعار"
                            color: Theme.m3_primary
                            font.pixelSize: 11
                            font.weight: Font.Medium
                            elide: Text.ElideRight
                        }
                        Text {
                            Layout.fillWidth: true
                            text: root.entry?.summary ?? ""
                            color: Theme.m3_onSurface
                            font.pixelSize: 14
                            font.weight: Font.DemiBold
                            elide: Text.ElideRight
                        }
                    }
                }

                // نص الإشعار الكامل، قابل للتمرير إذا طال
                Flickable {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    contentWidth: width
                    contentHeight: bodyText.implicitHeight
                    boundsBehavior: Flickable.StopAtBounds

                    Text {
                        id: bodyText
                        width: parent.width
                        text: root.entry?.body ?? ""
                        color: Qt.alpha(Theme.m3_onSurface, 0.8)
                        font.pixelSize: 12
                        lineHeight: 1.35
                        wrapMode: Text.WordWrap
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 34
                        radius: 17
                        color: hideMouse.pressed ? Qt.alpha(Theme.m3_primary, 0.25)
                                                 : Qt.alpha(Theme.m3_primary, 0.12)
                        scale: hideMouse.pressed ? 0.96 : 1.0
                        Behavior on color { ColorAnimation { duration: 150 } }
                        Behavior on scale { NumberAnimation { duration: 150; easing.type: Easing.OutBack } }
                        Text {
                            anchors.centerIn: parent
                            text: "إخفاء"
                            color: Theme.m3_primary
                            font.pixelSize: 12
                            font.bold: true
                        }
                        MouseArea {
                            id: hideMouse
                            anchors.fill: parent
                            onClicked: root.controls?.hidePopup?.()
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 34
                        radius: 17
                        color: delMouse.pressed ? Qt.alpha(Theme.m3_error, 0.25)
                                                : Qt.alpha(Theme.m3_error, 0.12)
                        scale: delMouse.pressed ? 0.96 : 1.0
                        Behavior on color { ColorAnimation { duration: 150 } }
                        Behavior on scale { NumberAnimation { duration: 150; easing.type: Easing.OutBack } }
                        Text {
                            anchors.centerIn: parent
                            text: "حذف"
                            color: Theme.m3_error
                            font.pixelSize: 12
                            font.bold: true
                        }
                        MouseArea {
                            id: delMouse
                            anchors.fill: parent
                            onClicked: root.controls?.dismissItem?.(root.entry?.id)
                        }
                    }
                }
            }
        }
    }
}