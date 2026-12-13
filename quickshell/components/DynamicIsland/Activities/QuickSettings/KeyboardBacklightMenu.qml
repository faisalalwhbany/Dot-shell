// KeyboardBacklightMenu.qml
// ── نافذة اختيار شدة إضاءة لوحة المفاتيح بتصميم Material 3 Expressive ──
import QtQuick
import QtQuick.Layouts
import qs.themes 1.0
import qs.modules
import qs.services
import qs.components.controlcenter

ColumnLayout {
    id: kbdMenu

    required property var qsRoot

    spacing: 14

    readonly property int maxLevel: QuickSettingsService.kbdBacklightMaxLevel > 0
        ? QuickSettingsService.kbdBacklightMaxLevel
        : (kbdMenu.qsRoot.activity?.meta?.kbdBacklightMaxLevel ?? 0)
    readonly property int currentLevel: QuickSettingsService.kbdBacklightDevice !== ""
        ? QuickSettingsService.kbdBacklightLevel
        : (kbdMenu.qsRoot.activity?.meta?.kbdBacklightLevel ?? 0)
    readonly property bool isAuto: QuickSettingsService.kbdBacklightAuto
        || Boolean(kbdMenu.qsRoot.activity?.meta?.kbdBacklightAuto)
        || (kbdMenu.currentLevel < 0)
    readonly property bool isActive: kbdMenu.isAuto || kbdMenu.currentLevel > 0
    readonly property bool supported: kbdMenu.maxLevel > 0

    // ── 1. بطاقة الحالة ومؤشر الإضاءة (Hero Status Card) ──
    Rectangle {
        Layout.fillWidth: true
        visible: kbdMenu.supported
        implicitHeight: statusCol.implicitHeight + 28
        radius: 26
        color: kbdMenu.isActive
            ? Qt.alpha(Theme.m3_primary, 0.14)
            : Theme.m3_surfaceContainer

        Behavior on color { ColorAnimation { duration: 200 } }

        ColumnLayout {
            id: statusCol
            anchors.fill: parent
            anchors.margins: 14
            spacing: 12

            RowLayout {
                Layout.fillWidth: true
                spacing: 12

                Rectangle {
                    Layout.preferredWidth: 46
                    Layout.preferredHeight: 46
                    radius: kbdMenu.isActive ? 23 : 15
                    color: kbdMenu.isActive
                        ? Theme.m3_primary
                        : Qt.alpha(Theme.m3_onSurface, 0.08)

                    Behavior on radius { SpringAnimation { spring: 6; damping: 0.45 } }
                    Behavior on color { ColorAnimation { duration: 180 } }

                    MaterialSymbol {
                        anchors.centerIn: parent
                        icon: kbdMenu.isAuto
                            ? "brightness_auto"
                            : (kbdMenu.currentLevel > 0 ? "keyboard" : "keyboard_off")
                        size: 24
                        filled: kbdMenu.isActive
                        animateChange: true
                        color: kbdMenu.isActive ? Theme.m3_onPrimary : Theme.m3_onSurfaceVariant
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2

                    Text {
                        text: kbdMenu.isAuto
                            ? "الوضع التلقائي"
                            : (kbdMenu.currentLevel > 0
                                ? "المستوى " + kbdMenu.currentLevel + " من " + kbdMenu.maxLevel
                                : "الإضاءة مُطفأة")
                        color: Theme.m3_onSurface
                        font.pixelSize: 16
                        font.weight: Font.Bold
                    }

                    Text {
                        text: kbdMenu.isAuto
                            ? "يتم ضبط الإضاءة تلقائياً حسب الإضاءة المحيطة"
                            : (kbdMenu.currentLevel > 0
                                ? "إضاءة لوحة المفاتيح الخلفية نشطة"
                                : "اختر مستوى الإضاءة المناسب للكتابة")
                        color: Theme.m3_onSurfaceVariant
                        font.pixelSize: 11
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }
                }
            }

            // شريط بصري للمستوى الحالي
            Rectangle {
                Layout.fillWidth: true
                height: 14
                radius: 7
                color: Qt.alpha(Theme.m3_onSurface, 0.08)
                clip: true

                Rectangle {
                    height: parent.height
                    radius: 7
                    width: {
                        if (kbdMenu.isAuto) return parent.width;
                        if (kbdMenu.maxLevel > 0 && kbdMenu.currentLevel > 0)
                            return parent.width * (kbdMenu.currentLevel / kbdMenu.maxLevel);
                        return 0;
                    }
                    color: kbdMenu.isAuto ? Theme.m3_tertiary : Theme.m3_primary

                    Behavior on width { SpringAnimation { spring: 6; damping: 0.55 } }
                    Behavior on color { ColorAnimation { duration: 200 } }
                }
            }
        }
    }

    // ── 2. شبكة أزرار المستويات + زر الوضع التلقائي بتأثير Shape Morphing ──
    GridLayout {
        Layout.fillWidth: true
        columns: Math.min(4, kbdMenu.maxLevel + 2)
        rowSpacing: 10
        columnSpacing: 10
        visible: kbdMenu.supported

        // زر الوضع التلقائي (Auto Chip)
        Rectangle {
            id: autoChip
            readonly property bool isCurrent: kbdMenu.isAuto

            Layout.fillWidth: true
            Layout.preferredHeight: 64
            radius: isCurrent ? 32 : (autoMouse.pressed ? 14 : 20)

            color: isCurrent
                ? Theme.m3_primary
                : (autoMouse.containsMouse ? Theme.m3_surfaceContainerHigh : Theme.m3_surfaceContainer)

            border.width: isCurrent ? 0 : 1
            border.color: Qt.alpha(Theme.m3_outline, 0.2)
            scale: autoMouse.pressed ? 0.92 : (autoMouse.containsMouse ? 1.04 : 1.0)

            Behavior on radius { SpringAnimation { spring: 6; damping: 0.45 } }
            Behavior on color { ColorAnimation { duration: 160 } }
            Behavior on scale { SpringAnimation { spring: 7; damping: 0.35 } }

            ColumnLayout {
                anchors.centerIn: parent
                spacing: 4

                MaterialSymbol {
                    Layout.alignment: Qt.AlignHCenter
                    icon: "brightness_auto"
                    size: 20
                    filled: autoChip.isCurrent
                    color: autoChip.isCurrent ? Theme.m3_onPrimary : Theme.m3_primary
                }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: "تلقائي"
                    font.pixelSize: 12
                    font.weight: Font.Bold
                    color: autoChip.isCurrent ? Theme.m3_onPrimary : Theme.m3_onSurface
                }
            }

            MouseArea {
                id: autoMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    if (QuickSettingsService.kbdBacklightDevice !== "") {
                        QuickSettingsService.setKbdBacklightAuto(true);
                    } else if (kbdMenu.qsRoot.controls?.setKbdBacklightAuto) {
                        kbdMenu.qsRoot.controls.setKbdBacklightAuto(true);
                    } else {
                        kbdMenu.qsRoot.controls?.setKbdBacklightLevel?.(-1);
                    }
                }
            }
        }

        // أزرار المستويات اليدوية (0 = إيقاف، 1..maxLevel = شدة الإضاءة)
        Repeater {
            model: kbdMenu.supported ? kbdMenu.maxLevel + 1 : 0

            delegate: Rectangle {
                id: levelChip
                required property int index
                readonly property bool isCurrent: !kbdMenu.isAuto && (levelChip.index === kbdMenu.currentLevel)
                readonly property bool isPassed: !kbdMenu.isAuto && (levelChip.index <= kbdMenu.currentLevel) && (kbdMenu.currentLevel > 0)

                Layout.fillWidth: true
                Layout.preferredHeight: 64
                radius: isCurrent ? 32 : (chipMouse.pressed ? 14 : 20)

                color: isCurrent
                    ? Theme.m3_primary
                    : (isPassed
                        ? Qt.alpha(Theme.m3_primary, 0.16)
                        : (chipMouse.containsMouse ? Theme.m3_surfaceContainerHigh : Theme.m3_surfaceContainer))

                border.width: isCurrent ? 0 : 1
                border.color: isPassed ? Qt.alpha(Theme.m3_primary, 0.35) : Qt.alpha(Theme.m3_outline, 0.2)
                scale: chipMouse.pressed ? 0.92 : (chipMouse.containsMouse ? 1.04 : 1.0)

                Behavior on radius { SpringAnimation { spring: 6; damping: 0.45 } }
                Behavior on color { ColorAnimation { duration: 160 } }
                Behavior on scale { SpringAnimation { spring: 7; damping: 0.35 } }

                ColumnLayout {
                    anchors.centerIn: parent
                    spacing: 4

                    MaterialSymbol {
                        Layout.alignment: Qt.AlignHCenter
                        icon: levelChip.index === 0 ? "power_settings_new" : "wb_iridescent"
                        size: 20
                        filled: levelChip.isCurrent
                        color: levelChip.isCurrent
                            ? Theme.m3_onPrimary
                            : (levelChip.isPassed ? Theme.m3_primary : Theme.m3_onSurfaceVariant)
                    }

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: levelChip.index === 0 ? "إيقاف" : String(levelChip.index)
                        font.pixelSize: 13
                        font.weight: Font.Bold
                        color: levelChip.isCurrent
                            ? Theme.m3_onPrimary
                            : (levelChip.isPassed ? Theme.m3_primary : Theme.m3_onSurface)
                    }
                }

                MouseArea {
                    id: chipMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (QuickSettingsService.kbdBacklightDevice !== "") {
                            QuickSettingsService.setKbdBacklightLevel(levelChip.index);
                        } else {
                            if (kbdMenu.qsRoot.controls?.setKbdBacklightAuto && kbdMenu.isAuto) {
                                kbdMenu.qsRoot.controls.setKbdBacklightAuto(false);
                            }
                            kbdMenu.qsRoot.controls?.setKbdBacklightLevel?.(levelChip.index);
                        }
                    }
                }
            }
        }
    }

    // ── 3. حالة عدم دعم العتاد ──
    Item {
        Layout.fillWidth: true
        Layout.fillHeight: true
        visible: !kbdMenu.supported

        ColumnLayout {
            anchors.centerIn: parent
            spacing: 10

            Rectangle {
                Layout.alignment: Qt.AlignHCenter
                width: 64
                height: 64
                radius: 22
                color: Qt.alpha(Theme.m3_onSurface, 0.08)

                MaterialSymbol {
                    anchors.centerIn: parent
                    icon: "keyboard_off"
                    size: 30
                    color: Theme.m3_onSurfaceVariant
                }
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: "الإضاءة الخلفية غير مدعومة"
                color: Theme.m3_onSurface
                font.pixelSize: 14
                font.weight: Font.Bold
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: "لم يتم اكتشاف لوحة مفاتيح مزودة بإضاءة خلفية"
                color: Theme.m3_onSurfaceVariant
                font.pixelSize: 11
            }
        }
    }

    Item { Layout.fillHeight: true; visible: kbdMenu.supported }
}