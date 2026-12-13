// AppsActivityRenderer.qml
import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.themes 1.0
import qs.modules
import qs.components.AppsLauncher

QtObject {
    id: renderer

    property var expandedSize: Qt.size(860, 1200)

    property Component compact: Component {
        Item {
            id: root
            property var activity: null
            anchors.fill: parent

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
                        icon: "apps"
                        size: 18
                        filled: true
                        iconWeight: 500
                        color: Theme.m3_primary
                    }
                }

                Text {
                    Layout.fillWidth: true
                    text: root.activity?.title ?? "التطبيقات"
                    color: Theme.m3_onSurface
                    font.pixelSize: 14
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                }

                Rectangle {
                    Layout.preferredHeight: 22
                    Layout.preferredWidth: Math.max(28, countText.implicitWidth + 12)
                    radius: 11
                    color: Qt.alpha(Theme.m3_surfaceContainerHighest ?? Theme.m3_onSurface, 0.12)

                    Text {
                        id: countText
                        anchors.centerIn: parent
                        text: DesktopEntries.applications.values.length
                        color: Theme.m3_onSurfaceVariant ?? Qt.alpha(Theme.m3_onSurface, 0.7)
                        font.pixelSize: 11
                        font.weight: Font.Bold
                    }
                }
            }
        }
    }

    property Component expanded: Component {
        Item {
            id: root
            property var activity: null
            anchors.fill: parent

            // عرض الشبكة مباشرة بدون Loader غير متزامن لتجنب التقطيع ومؤشر التحميل
            LauncherGrid {
                id: launcherGrid
                anchors.fill: parent
                useV2Columns: true

                // تسريع الرسم عبر تخزين الطبقة رسوميًا أثناء الأنيميشن
                layer.enabled: true

                onCloseRequested: {
                    root.activity?.meta?.controls?.collapse?.()
                }
            }
        }
    }
}