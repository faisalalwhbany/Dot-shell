// BatteryMenu.qml
// ── قائمة البطارية والطاقة بتصميم Material 3 Expressive ──
import QtQuick
import QtQuick.Layouts
import qs.themes 1.0
import qs.services
import qs.modules

Item {
    id: menu
    property var qsRoot: null

    readonly property color accent:
        BatteryManager.isCritical ? Theme.m3_error
        : (BatteryManager.isLow ? Theme.m3_tertiary : Theme.m3_primary)

    readonly property string stateText:
        BatteryManager.isCharging ? "قيد الشحن"
        : (BatteryManager.isFullyCharged ? "مكتملة الشحن" : "تعمل على البطارية")

    readonly property string stateIcon:
        BatteryManager.isCharging ? "bolt"
        : (BatteryManager.isFullyCharged ? "battery_full"
        : (BatteryManager.isCritical ? "battery_alert" : "battery_5_bar"))

    Component.onCompleted: BatteryManager.fetchDetails()

    component InfoRow: RowLayout {
        property string name: ""
        property string value: ""
        Layout.fillWidth: true
        Text {
            text: parent.name
            color: Theme.m3_onSurfaceVariant
            font.pixelSize: 11
            Layout.fillWidth: true
        }
        Text {
            text: parent.value
            color: Theme.m3_onSurface
            font.pixelSize: 12
            font.weight: Font.DemiBold
            elide: Text.ElideRight
            Layout.maximumWidth: 200
        }
    }

    component ProfileChip: Rectangle {
        id: chip
        property string label: ""
        property string iconName: "speed"
        property bool selected: false
        signal clicked()

        Layout.fillWidth: true
        implicitHeight: 42
        radius: selected ? 21 : (ma.pressed ? 12 : 14)
        color: selected
            ? Theme.m3_primary
            : (ma.containsMouse ? Theme.m3_surfaceContainerHigh : Theme.m3_surfaceContainer)
        scale: ma.pressed ? 0.94 : (ma.containsMouse ? 1.02 : 1.0)

        Behavior on radius { SpringAnimation { spring: 6; damping: 0.45 } }
        Behavior on color { ColorAnimation { duration: 150 } }
        Behavior on scale { SpringAnimation { spring: 6; damping: 0.3 } }

        RowLayout {
            anchors.centerIn: parent
            spacing: 6

            MaterialSymbol {
                icon: chip.iconName
                size: 16
                filled: chip.selected
                color: chip.selected ? Theme.m3_onPrimary : Theme.m3_onSurfaceVariant
            }

            Text {
                text: chip.label
                font.pixelSize: 11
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

    Flickable {
        anchors.fill: parent
        contentHeight: col.implicitHeight
        clip: true
        boundsBehavior: Flickable.DragAndOvershootBounds

        ColumnLayout {
            id: col
            width: parent.width
            spacing: 12

            // ── 1. البطاقة الرئيسية للبطارية (Expressive Hero Card) ──
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: heroCol.implicitHeight + 28
                radius: 26
                color: Theme.m3_surfaceContainer

                ColumnLayout {
                    id: heroCol
                    anchors.fill: parent
                    anchors.margins: 14
                    spacing: 12

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 12

                        Rectangle {
                            Layout.preferredWidth: 50
                            Layout.preferredHeight: 50
                            radius: BatteryManager.isCharging ? 25 : 16
                            color: Qt.alpha(menu.accent, 0.16)

                            Behavior on radius { SpringAnimation { spring: 6; damping: 0.4 } }

                            MaterialSymbol {
                                anchors.centerIn: parent
                                icon: menu.stateIcon
                                size: 26
                                filled: true
                                color: menu.accent
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2

                            RowLayout {
                                spacing: 8
                                Text {
                                    text: Math.round(BatteryManager.percentage) + "%"
                                    color: menu.accent
                                    font.pixelSize: 30
                                    font.weight: Font.Bold
                                }

                                Rectangle {
                                    height: 22
                                    radius: 11
                                    Layout.preferredWidth: stateLbl.implicitWidth + 16
                                    color: Qt.alpha(menu.accent, 0.15)

                                    Text {
                                        id: stateLbl
                                        anchors.centerIn: parent
                                        text: menu.stateText
                                        color: menu.accent
                                        font.pixelSize: 11
                                        font.weight: Font.Bold
                                    }
                                }
                            }

                            Text {
                                Layout.fillWidth: true
                                text: BatteryManager.timeRemainingText !== ""
                                    ? BatteryManager.timeRemainingText
                                    : "حالة الطاقة مستقرة"
                                color: Theme.m3_onSurfaceVariant
                                font.pixelSize: 11
                                elide: Text.ElideRight
                            }
                        }
                    }

                    // شريط الطاقة الكبسولي العريض
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 20
                        radius: 10
                        color: Qt.alpha(Theme.m3_onSurface, 0.08)
                        clip: true

                        Rectangle {
                            height: parent.height
                            radius: 10
                            width: Math.max(20, parent.width * (Math.min(100, Math.max(0, BatteryManager.percentage)) / 100))
                            color: menu.accent

                            Behavior on width { NumberAnimation { duration: 400; easing.type: Easing.OutCubic } }
                            Behavior on color { ColorAnimation { duration: 200 } }
                        }
                    }
                }
            }

            // ── 2. أزرار وضع الطاقة ──
            Text {
                text: "وضع الطاقة"
                color: Theme.m3_onSurfaceVariant
                font.pixelSize: 11
                font.weight: Font.DemiBold
                visible: BatteryManager.profilesAvailable
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                visible: BatteryManager.profilesAvailable

                ProfileChip {
                    label: "توفير"
                    iconName: "eco"
                    selected: BatteryManager.currentProfile === "power-saver"
                    onClicked: BatteryManager.setProfile("power-saver")
                }
                ProfileChip {
                    label: "متوازن"
                    iconName: "balance"
                    selected: BatteryManager.currentProfile === "balanced"
                    onClicked: BatteryManager.setProfile("balanced")
                }
                ProfileChip {
                    label: "أداء"
                    iconName: "bolt"
                    selected: BatteryManager.currentProfile === "performance"
                    onClicked: BatteryManager.setProfile("performance")
                }
            }

            // ── 3. شبكة القراءات الحية (Bento Metrics Grid عبر Repeater) ──
            GridLayout {
                Layout.fillWidth: true
                columns: 2
                rowSpacing: 8
                columnSpacing: 8

                Repeater {
                    model: [
                        {
                            icon: "electric_bolt",
                            label: "معدل الاستهلاك",
                            value: BatteryManager.batteryWatts.toFixed(1) + " واط",
                            show: true
                        },
                        {
                            icon: "favorite",
                            label: "صحة البطارية",
                            value: BatteryManager.batteryHealth > 0 ? BatteryManager.batteryHealth.toFixed(1) + "%" : "غير متاح",
                            show: true
                        },
                        {
                            icon: "cycle",
                            label: "دورات الشحن",
                            value: String(BatteryManager.batteryCycles) + " دورة",
                            show: BatteryManager.batteryCycles > 0
                        },
                        {
                            icon: "device_thermostat",
                            label: BatteryManager.batteryTemp > 0 ? "درجة الحرارة" : "الجهد الكهربائي",
                            value: BatteryManager.batteryTemp > 0
                                ? BatteryManager.batteryTemp + "°م"
                                : BatteryManager.batteryVoltage.toFixed(2) + " فولت",
                            show: true
                        }
                    ]

                    delegate: Rectangle {
                        required property var modelData
                        visible: modelData.show
                        Layout.fillWidth: true
                        implicitHeight: 62
                        radius: 18
                        color: Theme.m3_surfaceContainer

                        RowLayout {
                            anchors.fill: parent
                            anchors.margins: 10
                            spacing: 10

                            Rectangle {
                                Layout.preferredWidth: 36
                                Layout.preferredHeight: 36
                                radius: 12
                                color: Qt.alpha(menu.accent, 0.12)

                                MaterialSymbol {
                                    anchors.centerIn: parent
                                    icon: modelData.icon
                                    size: 18
                                    color: menu.accent
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 2

                                Text {
                                    text: modelData.label
                                    color: Theme.m3_onSurfaceVariant
                                    font.pixelSize: 10
                                    elide: Text.ElideRight
                                    Layout.fillWidth: true
                                }

                                Text {
                                    text: modelData.value
                                    color: Theme.m3_onSurface
                                    font.pixelSize: 13
                                    font.weight: Font.Bold
                                    elide: Text.ElideRight
                                    Layout.fillWidth: true
                                }
                            }
                        }
                    }
                }
            }

            // ── 4. التفاصيل التقنية للبطارية ──
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: info.implicitHeight + 24
                radius: 22
                color: Theme.m3_surfaceContainer

                ColumnLayout {
                    id: info
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 8

                    InfoRow {
                        name: "الطاقة الحالية"
                        value: BatteryManager.batteryWhNow.toFixed(1) + " / "
                               + BatteryManager.batteryWhFull.toFixed(1) + " وات·س"
                    }
                    InfoRow {
                        name: "السعة الأصلية"
                        value: BatteryManager.batteryWhDesign.toFixed(1) + " وات·س"
                        visible: BatteryManager.batteryWhDesign > 0
                    }
                    InfoRow {
                        name: "الجهد"
                        value: BatteryManager.batteryVoltage.toFixed(2) + " فولت"
                        visible: BatteryManager.batteryVoltage > 0
                    }
                    InfoRow { name: "الطراز"; value: BatteryManager.batteryModel }
                    InfoRow { name: "الشركة المصنّعة"; value: BatteryManager.batteryMfr }
                    InfoRow { name: "التقنية"; value: BatteryManager.batteryTech }
                }
            }
        }
    }
}