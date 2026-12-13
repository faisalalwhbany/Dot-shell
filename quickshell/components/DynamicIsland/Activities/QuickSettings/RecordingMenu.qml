// RecordingMenu.qml
// ── إعدادات تسجيل الشاشة بتصميم Material 3 Expressive ──
import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.themes 1.0
import qs.services
import qs.modules

Item {
    id: menu
    property var qsRoot: null
    readonly property var cfg: ScreenRecordService.config

    component Chip: Rectangle {
        id: chip
        property string label: ""
        property string iconName: ""
        property bool selected: false
        signal clicked()

        implicitHeight: 36
        implicitWidth: chipRow.implicitWidth + 24
        radius: selected ? 18 : (ma.pressed ? 10 : 12)
        color: selected
            ? Theme.m3_primary
            : (ma.containsMouse ? Theme.m3_surfaceContainerHighest : Theme.m3_surfaceContainerHigh)
        scale: ma.pressed ? 0.93 : (ma.containsMouse ? 1.03 : 1.0)

        Behavior on radius { SpringAnimation { spring: 6; damping: 0.45 } }
        Behavior on color { ColorAnimation { duration: 150 } }
        Behavior on scale { SpringAnimation { spring: 6; damping: 0.3 } }

        RowLayout {
            id: chipRow
            anchors.centerIn: parent
            spacing: 6

            MaterialSymbol {
                visible: chip.iconName !== ""
                icon: chip.iconName
                size: 16
                filled: chip.selected
                color: chip.selected ? Theme.m3_onPrimary : Theme.m3_onSurfaceVariant
            }

            Text {
                text: chip.label
                font.pixelSize: 12
                font.weight: chip.selected ? Font.Bold : Font.Medium
                color: chip.selected ? Theme.m3_onPrimary : Theme.m3_onSurface
            }
        }

        MouseArea {
            id: ma
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: chip.clicked()
        }
    }

    component SectionLabel: Text {
        color: Theme.m3_onSurfaceVariant
        font.pixelSize: 11
        font.weight: Font.Bold
    }

    Flickable {
        anchors.fill: parent
        contentHeight: col.implicitHeight
        clip: true
        boundsBehavior: Flickable.DragAndOvershootBounds

        ColumnLayout {
            id: col
            width: parent.width
            spacing: 10

            // ── 1. مجموعة الصوت ومنطقة التسجيل ──
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: captureCol.implicitHeight + 24
                radius: 22
                color: Theme.m3_surfaceContainer

                ColumnLayout {
                    id: captureCol
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 10

                    SectionLabel { text: "مصدر الصوت" }
                    Flow {
                        Layout.fillWidth: true
                        spacing: 8
                        Chip {
                            label: "بدون صوت"
                            iconName: "mic_off"
                            selected: !menu.cfg.audio
                            onClicked: menu.cfg.audio = false
                        }
                        Chip {
                            label: "مع الصوت"
                            iconName: "volume_up"
                            selected: menu.cfg.audio
                            onClicked: menu.cfg.audio = true
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        height: 1
                        color: Qt.alpha(Theme.m3_outline, 0.15)
                    }

                    SectionLabel { text: "منطقة التسجيل" }
                    Flow {
                        Layout.fillWidth: true
                        spacing: 8
                        Chip {
                            label: "شاشة كاملة"
                            iconName: "fullscreen"
                            selected: !menu.cfg.region
                            onClicked: menu.cfg.region = false
                        }
                        Chip {
                            label: "اختيار منطقة"
                            iconName: "screenshot_region"
                            selected: menu.cfg.region
                            onClicked: menu.cfg.region = true
                        }
                    }

                    SectionLabel { text: "الشاشة المستهدفة"; visible: !menu.cfg.region }
                    Flow {
                        Layout.fillWidth: true
                        spacing: 8
                        visible: !menu.cfg.region
                        Chip {
                            label: "الافتراضية"
                            iconName: "monitor"
                            selected: menu.cfg.output === ""
                            onClicked: menu.cfg.output = ""
                        }
                        Repeater {
                            model: Quickshell.screens
                            delegate: Chip {
                                required property var modelData
                                label: modelData.name
                                iconName: "tv"
                                selected: menu.cfg.output === modelData.name
                                onClicked: menu.cfg.output = modelData.name
                            }
                        }
                    }
                }
            }

            // ── 2. مجموعة معدل الإطارات (FPS) ──
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: fpsCol.implicitHeight + 24
                radius: 22
                color: Theme.m3_surfaceContainer

                ColumnLayout {
                    id: fpsCol
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 8

                    SectionLabel { text: "معدل الإطارات (FPS)" }
                    Flow {
                        Layout.fillWidth: true
                        spacing: 8
                        Repeater {
                            model: [0, 24, 30, 60]
                            delegate: Chip {
                                required property int modelData
                                label: modelData === 0 ? "تلقائي" : modelData + " fps"
                                iconName: modelData === 60 ? "bolt" : ""
                                selected: menu.cfg.fps === modelData
                                onClicked: menu.cfg.fps = modelData
                            }
                        }
                    }
                }
            }

            // ── 3. زر بدء / إيقاف التسجيل ──
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 48
                radius: actionMouse.pressed ? 16 : (ScreenRecordService.recording ? 18 : 24)
                color: ScreenRecordService.recording ? Theme.m3_error : Theme.m3_primary
                scale: actionMouse.pressed ? 0.96 : (actionMouse.containsMouse ? 1.01 : 1.0)

                Behavior on radius { SpringAnimation { spring: 6; damping: 0.45 } }
                Behavior on scale { SpringAnimation { spring: 8; damping: 0.4 } }
                Behavior on color { ColorAnimation { duration: 180 } }

                RowLayout {
                    anchors.centerIn: parent
                    spacing: 8

                    MaterialSymbol {
                        icon: ScreenRecordService.recording ? "stop_circle" : "fiber_manual_record"
                        size: 20
                        filled: true
                        color: ScreenRecordService.recording ? Theme.m3_onError : Theme.m3_onPrimary
                    }

                    Text {
                        text: ScreenRecordService.recording ? "إيقاف التسجيل" : "بدء التسجيل"
                        font.pixelSize: 14
                        font.weight: Font.Bold
                        color: ScreenRecordService.recording ? Theme.m3_onError : Theme.m3_onPrimary
                    }
                }

                MouseArea {
                    id: actionMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (menu.qsRoot) menu.qsRoot.closeMenu()
                        ScreenRecordService.toggle()
                    }
                }
            }

            // ── 4. مسار الحفظ ──
            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                spacing: 6

                MaterialSymbol {
                    icon: "folder_open"
                    size: 14
                    color: Theme.m3_onSurfaceVariant
                }

                Text {
                    text: "الحفظ في: ~/Videos/Recordings"
                    color: Theme.m3_onSurfaceVariant
                    font.pixelSize: 11
                }
            }
        }
    }
}