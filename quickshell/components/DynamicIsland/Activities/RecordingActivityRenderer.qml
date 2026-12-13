// RecordingActivityRenderer.qml
// عارض نشاط تسجيل الشاشة: مضغوط، حبّة أساسية (bead)، وموسّع بزر إيقاف ومعلومات.

import QtQuick
import QtQuick.Layouts
import qs.themes 1.0
import qs.services

QtObject {
    id: renderer

    property size expandedSize: Qt.size(320, 176)
    property real compactWidth: 230

    // ── مؤشر REC: نقطة حمراء بحلقة نابضة ──
    component RecDot: Item {
        id: dot
        property real dotSize: 10
        property color dotColor: Theme.m3_error
        implicitWidth: dotSize * 2
        implicitHeight: dotSize * 2

        Rectangle {
            id: ring
            width: dot.dotSize; height: dot.dotSize
            x: (dot.width - width) / 2
            y: (dot.height - height) / 2
            radius: width / 2
            color: "transparent"
            border.width: Math.max(1, dot.dotSize * 0.12)
            border.color: dot.dotColor
            opacity: 0
            ParallelAnimation {
                running: true
                loops: Animation.Infinite
                NumberAnimation { target: ring; property: "scale"; from: 1; to: 2.0; duration: 1300; easing.type: Easing.OutCubic }
                SequentialAnimation {
                    NumberAnimation { target: ring; property: "opacity"; from: 0.7; to: 0.0; duration: 1300; easing.type: Easing.OutQuad }
                }
            }
        }
        Rectangle {
            id: core
            width: dot.dotSize; height: dot.dotSize
            x: (dot.width - width) / 2
            y: (dot.height - height) / 2
            radius: width / 2
            color: dot.dotColor
            SequentialAnimation on opacity {
                running: true
                loops: Animation.Infinite
                NumberAnimation { to: 0.55; duration: 650; easing.type: Easing.InOutSine }
                NumberAnimation { to: 1.0;  duration: 650; easing.type: Easing.InOutSine }
            }
        }
    }

    // ── كبسولة معلومات صغيرة ──
    component InfoChip: Rectangle {
        id: chip
        property string label: ""
        implicitHeight: 22
        implicitWidth: chipText.implicitWidth + 18
        radius: 11
        color: Qt.alpha(Theme.m3_onSurface, 0.08)
        Text {
            id: chipText
            anchors.centerIn: parent
            text: chip.label
            color: Theme.m3_onSurfaceVariant
            font.pixelSize: 10
            font.weight: Font.DemiBold
        }
    }

    // ══════════ مضغوط (في الوسط) ══════════
    property Component compact: Component {
        Item {
            id: c
            property var activity: null
            anchors.fill: parent
            readonly property bool tight: width < 210

            // خلفية حمراء شفافة تميّز الحبّة الأساسية
            Rectangle {
                anchors.fill: parent
                visible: c.tight
                radius: height / 2
                color: Qt.alpha(Theme.m3_error, 0.14)
            }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: c.tight ? 8 : 10
                anchors.rightMargin: c.tight ? 12 : 14
                spacing: c.tight ? 5 : 6

                RecDot {
                    Layout.preferredWidth: 22
                    Layout.preferredHeight: 22
                    Layout.alignment: Qt.AlignVCenter
                    dotSize: 9
                }

                // الحبّة الأساسية: وسم REC بدل العنوان
                Text {
                    visible: c.tight
                    Layout.alignment: Qt.AlignVCenter
                    text: "REC"
                    color: Theme.m3_error
                    font.pixelSize: 10
                    font.weight: Font.Black
                    font.letterSpacing: 1.2
                }

                Text {
                    visible: !c.tight
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    text: c.activity?.title ?? "تسجيل الشاشة"
                    color: Theme.m3_onSurface
                    font.pixelSize: 11
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                }

                Item { visible: c.tight; Layout.fillWidth: true }

                Text {
                    Layout.alignment: Qt.AlignVCenter
                    text: c.activity?.subtitle ?? "00:00"
                    color: Theme.m3_error
                    font.pixelSize: 12
                    font.weight: Font.Bold
                    font.family: "monospace"
                }
            }
        }
    }

    // ══════════ الحبّة الأساسية (على جانب الجزيرة) ══════════
    // دائرة حمراء نابضة؛ إذا اتسعت الحبّة يظهر العدّاد بجانبها.
    property Component bead: Component {
        Item {
            id: b
            property var activity: null
            anchors.fill: parent

            Rectangle {
                anchors.fill: parent
                radius: width / 2
                color: Qt.alpha(Theme.m3_error, 0.18)
            }

            RecDot {
                anchors.centerIn: parent
                dotSize: Math.max(8, Math.min(b.height * 0.36, 12))
                width: dotSize * 2
                height: dotSize * 2
            }
        }
    }

    // ══════════ موسّع ══════════
    property Component expanded: Component {
        Item {
            id: root
            property var activity: null
            anchors.fill: parent

            readonly property var cfg: ScreenRecordService.config
            readonly property string fileName: {
                const f = ScreenRecordService.lastFile
                return f ? f.substring(f.lastIndexOf("/") + 1) : ""
            }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 16
                spacing: 12

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 14

                    RecDot {
                        Layout.preferredWidth: 52
                        Layout.preferredHeight: 52
                        Layout.alignment: Qt.AlignVCenter
                        dotSize: 20
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter
                        spacing: 0

                        Text {
                            Layout.fillWidth: true
                            text: root.activity?.title ?? "تسجيل الشاشة"
                            color: Theme.m3_onSurfaceVariant
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                            elide: Text.ElideRight
                        }
                        Text {
                            text: root.activity?.subtitle ?? "00:00"
                            color: Theme.m3_error
                            font.pixelSize: 30
                            font.weight: Font.Bold
                            font.family: "monospace"
                        }
                    }

                    // زر الإيقاف
                    Rectangle {
                        id: stopBtn
                        Layout.preferredWidth: 52
                        Layout.preferredHeight: 52
                        Layout.alignment: Qt.AlignVCenter
                        radius: stopMouse.pressed ? 14 : 26
                        color: Theme.m3_error
                        scale: stopMouse.pressed ? 0.92 : (stopMouse.containsMouse ? 1.06 : 1.0)
                        Behavior on radius { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                        Behavior on scale { SpringAnimation { spring: 6; damping: 0.3 } }

                        Rectangle {
                            anchors.centerIn: parent
                            width: 18; height: 18; radius: 4
                            color: Theme.m3_onError
                        }
                        MouseArea {
                            id: stopMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: ScreenRecordService.stop()
                        }
                    }
                }

                Flow {
                    Layout.fillWidth: true
                    spacing: 6
                    InfoChip { label: root.cfg.audio ? "مع الصوت" : "بدون صوت" }
                    InfoChip { label: root.cfg.region ? "منطقة محددة" : (root.cfg.output !== "" ? root.cfg.output : "شاشة كاملة") }
                    InfoChip { visible: root.cfg.fps > 0; label: root.cfg.fps + " fps" }
                }

                Text {
                    Layout.fillWidth: true
                    visible: root.fileName !== ""
                    text: root.fileName
                    color: Qt.alpha(Theme.m3_onSurface, 0.5)
                    font.pixelSize: 10
                    font.family: "monospace"
                    elide: Text.ElideMiddle
                }
            }
        }
    }
}