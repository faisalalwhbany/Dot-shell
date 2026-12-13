// DownloadActivityRenderer.qml
// عارض نشاط التحميل/تحديث الحزم — حلقة دائرية (DownloadProgressRing)
// تعرض النسبة المئوية للتقدّم في مركزها، بدل شريط تقدّم مستطيل. حبّة
// (bead) مخصّصة عند الانقسام مع نشاط آخر تسمح له بالظهور في الكبسولة
// الأساسية تماماً كنشاط الوسائط.

import QtQuick
import QtQuick.Layouts
import qs.themes 1.0
import qs.components.DynamicIsland

QtObject {
    id: renderer

    property size expandedSize: Qt.size(320, 190)

    property Component compact: Component {
        RowLayout {
            property var activity: null
            anchors.fill: parent
            anchors.leftMargin: 8
            anchors.rightMargin: 12
            spacing: 8

            DownloadProgressRing {
                Layout.preferredWidth: 26
                Layout.preferredHeight: 26
                Layout.alignment: Qt.AlignVCenter
                size: 26
                strokeWidth: 2
                strokeMargin: 1
                gapMultiplier: 1.5
                progress: activity?.progress ?? 0
                ringColor: Theme.m3_primary
                trackColor: Qt.alpha(Theme.m3_onSurface, 0.1)
            }

            Text {
                Layout.fillWidth: true
                text: activity?.title ?? ""
                color: Theme.m3_onSurfaceVariant
                font.pixelSize: 11
                elide: Text.ElideRight
            }
        }
    }

    // ── الحالة المضغوطة عند الانقسام (نشاط ثانٍ بجانب نشاط آخر أعلى أولوية) ──
    property Component bead: Component {
        Item {
            property var activity: null
            anchors.fill: parent
            DownloadProgressRing {
                anchors.centerIn: parent
                size: Math.min(parent.width, parent.height) - 4
                strokeWidth: 2
                strokeMargin: 1
                gapMultiplier: 1.5
                progress: activity?.progress ?? 0
                ringColor: Theme.m3_primary
                trackColor: Qt.alpha(Theme.m3_onSurface, 0.1)
            }
        }
    }

    property Component expanded: Component {
        ColumnLayout {
            property var activity: null
            anchors.fill: parent
            anchors.margins: 16
            spacing: 14

            RowLayout {
                Layout.fillWidth: true
                spacing: 14

                DownloadProgressRing {
                    Layout.preferredWidth: 56
                    Layout.preferredHeight: 56
                    size: 56
                    strokeWidth: 3
                    strokeMargin: 1.5
                    gapMultiplier: 1.5
                    progress: activity?.progress ?? 0
                    ringColor: Theme.m3_primary
                    trackColor: Qt.alpha(Theme.m3_onSurface, 0.12)
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    Text {
                        text: activity?.title ?? ""
                        color: "white"; font.pixelSize: 14; font.weight: Font.Medium
                    }
                    Text {
                        text: activity?.subtitle ?? ""
                        color: Theme.m3_onSurfaceVariant; font.pixelSize: 11
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }
                }
            }

            Text {
                Layout.fillWidth: true
                visible: (activity?.meta?.currentPkg ?? "") !== ""
                text: "الحزمة الحالية: " + (activity?.meta?.currentPkg ?? "")
                color: Qt.alpha(Theme.m3_onSurfaceVariant, 0.8)
                font.pixelSize: 10
                elide: Text.ElideRight
            }

            Item { Layout.fillHeight: true }
        }
    }
}