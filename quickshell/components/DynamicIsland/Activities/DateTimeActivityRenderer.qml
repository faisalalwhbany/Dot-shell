// DateTimeActivityRenderer.qml
// عارض نشاط الوقت/التاريخ (kind: "datetime")
// يستخدم SystemClock المدمج في Quickshell لعرض الوقت والتاريخ الرقمي مباشرة.

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.themes 1.0
import qs.modules
import qs.components.Dashboard

QtObject {
    id: renderer

    readonly property var expandedSize: Qt.size(720, 590)

    // ── ساعة النظام المدمجة في Quickshell ──
    readonly property SystemClock clock: SystemClock {
        precision: SystemClock.Minutes // يتحدث تلقائياً عند تغير الدقيقة بالضبط
    }

    // ── الحالة المضغوطة (Compact State - سطر واحد) ──
    readonly property Component compact: Component {
        Item {
            id: root
            property var activity: null
            anchors.fill: parent

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 12
                anchors.rightMargin: 12
                spacing: 10

                // أيقونة الساعة
                Rectangle {
                    Layout.preferredWidth: 28
                    Layout.preferredHeight: 28
                    radius: 10
                    color: Qt.alpha(Theme.m3_primary, 0.16)

                    MaterialSymbol {
                        anchors.centerIn: parent
                        icon: "schedule"
                        size: 17
                        filled: true
                        iconWeight: 500
                        color: Theme.m3_primary
                    }
                }

                // الوقت والتاريخ في نفس السطر
                RowLayout {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 8

                    // الوقت المباشر من SystemClock (أو من النشاط إن وُجد)
                    Text {
                        text: Qt.formatDateTime(renderer.clock.date, "hh:mm AP")
                        color: Theme.m3_onSurface
                        font.pixelSize: 14
                        font.weight: Font.Bold
                        Layout.alignment: Qt.AlignVCenter
                    }

                    // فاصل نقطي صغير
                    Rectangle {
                        width: 4
                        height: 4
                        radius: 2
                        color: Qt.alpha(Theme.m3_onSurfaceVariant, 0.45)
                        Layout.alignment: Qt.AlignVCenter
                    }

                    // كبسولة التاريخ الرقمي القصير مباشرة من SystemClock
                    Rectangle {
                        Layout.preferredHeight: 22
                        Layout.preferredWidth: dateRow.implicitWidth + 12
                        Layout.alignment: Qt.AlignVCenter
                        radius: 11
                        color: Qt.alpha(Theme.m3_surfaceContainerHighest ?? Theme.m3_primaryContainer, 0.65)

                        RowLayout {
                            id: dateRow
                            anchors.centerIn: parent
                            spacing: 4

                            /*MaterialSymbol {
                                icon: "calendar_today"
                                size: 13
                                color: Theme.m3_primary
                            }*/

                            Text {
                                // صيغة رقمية قصيرة: يوم/شهر (ويمكن جعلها "yyyy/MM/dd" أو "dd/MM/yy")
                                text: Qt.formatDateTime(renderer.clock.date, "dd/MM")
                                color: Theme.m3_primary
                                font.pixelSize: 12
                                font.weight: Font.Bold
                            }
                        }
                    }

                    Item { Layout.fillWidth: true }
                }
            }
        }
    }

    // ── الحالة الموسّعة (Expanded State) ── تعرض OverviewTab كاملاً
    readonly property Component expanded: Component {
        Item {
            id: root
            property var activity: null
            anchors.fill: parent

            OverviewTab {
                anchors.fill: parent
                anchors.margins: 8
            }
        }
    }
}