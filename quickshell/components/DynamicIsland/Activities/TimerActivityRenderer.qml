// TimerActivityRenderer.qml
// عارض نشاط المؤقّت — عدّاد mm:ss + شريط تقدّم + أزرار تحكّم عبر
// activity.meta.controls (togglePause/cancel) الممرَّرة من TimerActivitySource.

import QtQuick
import QtQuick.Layouts
import qs.themes 1.0
import qs.components.DynamicIsland

QtObject {
    id: renderer

    property size expandedSize: Qt.size(250, 160)

    property Component compact: Component {
        RowLayout {
            property var activity: null
            anchors.fill: parent
            anchors.leftMargin: 13
            anchors.rightMargin: 13
            spacing: 8

            Text { text: ""; font.pixelSize: 12; Layout.alignment: Qt.AlignVCenter }
            Text {
                Layout.fillWidth: true
                text: activity?.title ?? ""
                color: Theme.m3_onSurfaceVariant
                font.pixelSize: 11
                elide: Text.ElideRight
            }
            Text {
                text: activity?.subtitle ?? ""
                color: Theme.m3_primary
                font.pixelSize: 11
                font.weight: Font.DemiBold
                font.family: "monospace"
                Layout.alignment: Qt.AlignVCenter
            }
        }
    }

    property Component expanded: Component {
        ColumnLayout {
            property var activity: null
            anchors.fill: parent
            anchors.margins: 16
            spacing: 10

            RowLayout {
                Layout.fillWidth: true
                spacing: 10
                Text { text: "⏱"; font.pixelSize: 18 }
                Text {
                    text: activity?.title ?? ""
                    color: "white"; font.pixelSize: 13; font.weight: Font.Medium
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                }
                Text {
                    text: activity?.subtitle ?? ""
                    color: Theme.m3_primary
                    font.pixelSize: 20
                    font.weight: Font.DemiBold
                    font.family: "monospace"
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 5
                radius: 2.5
                color: Qt.alpha("white", 0.15)
                Rectangle {
                    height: parent.height
                    radius: 2.5
                    width: parent.width * (activity?.progress ?? 0)
                    color: Theme.m3_primary
                    Behavior on width { NumberAnimation { duration: 300 } }
                }
            }

            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                spacing: 20
                IslandIconButton {
                    icon: "✕"
                    onClicked: activity?.meta?.controls?.cancel?.()
                }
                IslandIconButton {
                    icon: (activity?.meta?.running ?? false) ? "⏸" : "▶"
                    large: true
                    onClicked: activity?.meta?.controls?.togglePause?.()
                }
            }
        }
    }
}