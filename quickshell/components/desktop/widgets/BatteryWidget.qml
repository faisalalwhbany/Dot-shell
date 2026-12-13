import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import qs.themes 1.0
import qs.Config
import qs.components.desktop
import qs.services

M3WidgetSurface {
    id: root

    implicitWidth: 338
    implicitHeight: expanded ? 480 : 310
    width: implicitWidth
    height: implicitHeight

    property bool expanded: false
    property real chargeProgress: Math.max(0.0, Math.min(1.0, BatteryManager.percentage / 100.0))

    property color stateColor: {
        if (BatteryManager.isCritical)    return Theme.m3_error
        if (BatteryManager.isLow)         return Theme.m3_tertiary
        if (BatteryManager.isCharging)    return Theme.m3_primary
        if (BatteryManager.isFullyCharged) return Theme.m3_secondary
        return Theme.m3_primary
    }

    property color stateContainer: {
        if (BatteryManager.isCritical)    return Theme.m3_errorContainer
        if (BatteryManager.isLow)         return Theme.m3_tertiaryContainer
        if (BatteryManager.isCharging)    return Theme.m3_primaryContainer
        if (BatteryManager.isFullyCharged) return Theme.m3_secondaryContainer
        return Theme.m3_surfaceContainerHigh
    }

    property string stateLabel: {
        if (BatteryManager.isFullyCharged) return qsTr("مكتملة")
        if (BatteryManager.isCharging)     return qsTr("تشحن الآن")
        if (BatteryManager.isCritical)     return qsTr("حرجة")
        if (BatteryManager.isLow)          return qsTr("منخفضة")
        return qsTr("مستقرة")
    }

    property string headlineText: {
        if (BatteryManager.isCharging)     return qsTr("تدفق طاقة نشط")
        if (BatteryManager.isFullyCharged) return qsTr("جاهزة للاستخدام")
        if (BatteryManager.isCritical)     return qsTr("يلزم التوصيل فوراً")
        if (BatteryManager.isLow)          return qsTr("يُنصح بالشحن قريباً")
        return qsTr("استهلاك متوازن")
    }

    Behavior on implicitHeight {
        NumberAnimation { duration: 340; easing.type: Easing.OutCubic }
    }

    // ── خلفية متدرجة تعكس حالة البطارية ──
    backgroundGradient: Gradient {
        orientation: Gradient.Vertical
        GradientStop { position: 0.0; color: Qt.alpha(root.stateContainer,              0.95 * root.effectiveOpacity) }
        GradientStop { position: 0.55; color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.95 * root.effectiveOpacity) }
        GradientStop { position: 1.0; color: Qt.alpha(Theme.m3_surfaceContainer,        0.98 * root.effectiveOpacity) }
    }

    // ── حدود خفيفة ملونة ──
    Rectangle {
        anchors.fill: parent
        anchors.margins: 1
        radius: root.radius - 1
        color: Qt.alpha(Theme.m3_surface, 0.04)
        border.width: 1
        border.color: Qt.alpha(root.stateColor, 0.20)
    }

    // ── دائرة زخرفية يمين-أعلى ──
    Rectangle {
        width: 190; height: 190; radius: 95
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.rightMargin: -52
        anchors.topMargin: -58
        color: Qt.alpha(root.stateColor, 0.09)
    }

    // ── دائرة زخرفية يسار-أسفل ──
    Rectangle {
        width: 120; height: 120; radius: 60
        anchors.left: parent.left
        anchors.bottom: parent.bottom
        anchors.leftMargin: -40
        anchors.bottomMargin: -46
        color: Qt.alpha(Theme.m3_secondary, 0.07)
    }

    // ══════════════════════════════════════
    //  المحتوى الرئيسي
    // ══════════════════════════════════════
    Item {
        anchors.fill: parent
        anchors.margins: 18

        // ── الترويسة ──
        RowLayout {
            id: headerRow
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            spacing: 12

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 4

                Text {
                    text: qsTr("البطارية")
                    font.pixelSize: 14
                    font.weight: Font.DemiBold
                    color: Qt.alpha(Theme.m3_onSurface, 0.93)
                    renderType: Text.NativeRendering
                }

                Text {
                    text: BatteryManager.timeRemainingText
                    font.pixelSize: 11
                    font.weight: Font.Normal
                    color: Qt.alpha(Theme.m3_onSurfaceVariant, 0.90)
                    renderType: Text.NativeRendering
                }
            }

            // زر التوسيع
            Rectangle {
                id: expandButton
                Layout.alignment: Qt.AlignTop
                width: 32; height: 32; radius: 16
                color: expandArea.containsMouse
                    ? Qt.alpha(Theme.m3_onSurface, 0.11)
                    : Qt.alpha(Theme.m3_onSurface, 0.06)
                border.width: 1
                border.color: Qt.alpha(Theme.m3_outline, 0.18)
                scale: expandArea.pressed ? 0.93 : 1.0

                Behavior on scale { NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }
                Behavior on color  { ColorAnimation  { duration: 150 } }

                Text {
                    anchors.centerIn: parent
                    text: root.expanded ? "−" : "+"
                    font.pixelSize: 18
                    font.weight: Font.Medium
                    color: Qt.alpha(Theme.m3_onSurface, 0.76)
                    renderType: Text.NativeRendering
                }

                MouseArea {
                    id: expandArea
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: root.expanded = !root.expanded
                }
            }
        }

        // ── القسم الرئيسي: حلقة + بيانات ──
        Item {
            id: heroSection
            anchors.top: headerRow.bottom
            anchors.topMargin: 14
            anchors.left: parent.left
            anchors.right: parent.right
            height: 128

            // حلقة الشحن
            Rectangle {
                id: ringShell
                width: 116; height: 116; radius: 58
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.88)
                border.width: 1
                border.color: Qt.alpha(root.stateColor, 0.20)

                // دائرة داخلية
                Rectangle {
                    anchors.centerIn: parent
                    width: 90; height: 90; radius: 45
                    color: Qt.alpha(Theme.m3_surface, 0.44)
                }

                // الحلقة SVG
                Shape {
                    anchors.fill: parent
                    layer.enabled: true
                    opacity: 0.96

                    // مسار الخلفية
                    ShapePath {
                        strokeColor: Qt.alpha(Theme.m3_outlineVariant, 0.30)
                        strokeWidth: 8
                        fillColor: "transparent"
                        capStyle: ShapePath.RoundCap
                        PathAngleArc {
                            centerX: 58; centerY: 58
                            radiusX: 44; radiusY: 44
                            startAngle: -90
                            sweepAngle: 359.9
                        }
                    }

                    // مسار الشحن
                    ShapePath {
                        strokeColor: root.stateColor
                        strokeWidth: 8
                        fillColor: "transparent"
                        capStyle: ShapePath.RoundCap
                        PathAngleArc {
                            centerX: 58; centerY: 58
                            radiusX: 44; radiusY: 44
                            startAngle: -90
                            sweepAngle: Math.max(6, 360 * root.chargeProgress)
                        }
                    }
                }

                // نقطة نهاية الشحن
                Rectangle {
                    width: 12; height: 12; radius: 6
                    color: root.stateColor
                    x: 52 + Math.cos((-90 + 360 * root.chargeProgress) * Math.PI / 180) * 44
                    y: 52 + Math.sin((-90 + 360 * root.chargeProgress) * Math.PI / 180) * 44
                    visible: BatteryManager.percentage > 2

                    Behavior on x { NumberAnimation { duration: 700; easing.type: Easing.OutCubic } }
                    Behavior on y { NumberAnimation { duration: 700; easing.type: Easing.OutCubic } }

                    // نبضة أثناء الشحن
                    SequentialAnimation on scale {
                        running: BatteryManager.isCharging
                        loops: Animation.Infinite
                        NumberAnimation { to: 1.32; duration: 700; easing.type: Easing.InOutSine }
                        NumberAnimation { to: 1.00; duration: 700; easing.type: Easing.InOutSine }
                    }
                }

                // النسبة والأيقونة
                Column {
                    anchors.centerIn: parent
                    spacing: -1

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: BatteryManager.percentage + "%"
                        font.pixelSize: 24
                        font.weight: Font.Bold
                        color: Qt.alpha(Theme.m3_onSurface, 0.96)
                        renderType: Text.NativeRendering
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: BatteryManager.isCharging ? "⚡" : "●"
                        font.pixelSize: 12
                        color: Qt.alpha(root.stateColor, 0.96)
                        renderType: Text.NativeRendering
                    }
                }
            }

            // البيانات الجانبية
            Column {
                anchors.left: ringShell.right
                anchors.leftMargin: 16
                anchors.right: parent.right
                anchors.verticalCenter: ringShell.verticalCenter
                spacing: 10

                // شارة الحالة
                Rectangle {
                    width: 96; height: 28; radius: 14
                    color: Qt.alpha(root.stateColor, 0.14)
                    border.width: 1
                    border.color: Qt.alpha(root.stateColor, 0.22)

                    Text {
                        anchors.centerIn: parent
                        text: root.stateLabel
                        font.pixelSize: 11
                        font.weight: Font.Medium
                        color: Qt.alpha(root.stateColor, 0.98)
                        renderType: Text.NativeRendering
                    }
                }

                // العنوان الوصفي
                Text {
                    text: root.headlineText
                    width: parent.width
                    wrapMode: Text.WordWrap
                    font.pixelSize: 16
                    font.weight: Font.DemiBold
                    color: Qt.alpha(Theme.m3_onSurface, 0.93)
                    renderType: Text.NativeRendering
                }

                // بطاقتا الواط والصحة
                Row {
                    spacing: 8

                    Rectangle {
                        width: 74; height: 52; radius: 18
                        color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.88)
                        border.width: 1
                        border.color: Qt.alpha(Theme.m3_outline, 0.14)

                        Column {
                            anchors.centerIn: parent
                            spacing: 2
                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: BatteryManager.batteryWatts.toFixed(1)
                                font.pixelSize: 16
                                font.weight: Font.Bold
                                color: Qt.alpha(Theme.m3_onSurface, 0.90)
                                renderType: Text.NativeRendering
                            }
                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: "W"
                                font.pixelSize: 10
                                color: Qt.alpha(Theme.m3_onSurfaceVariant, 0.85)
                                renderType: Text.NativeRendering
                            }
                        }
                    }

                    Rectangle {
                        width: 74; height: 52; radius: 18
                        color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.88)
                        border.width: 1
                        border.color: Qt.alpha(Theme.m3_outline, 0.14)

                        Column {
                            anchors.centerIn: parent
                            spacing: 2
                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: BatteryManager.batteryHealth.toFixed(0)
                                font.pixelSize: 16
                                font.weight: Font.Bold
                                color: Qt.alpha(Theme.m3_onSurface, 0.90)
                                renderType: Text.NativeRendering
                            }
                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: qsTr("الصحة")
                                font.pixelSize: 10
                                color: Qt.alpha(Theme.m3_onSurfaceVariant, 0.85)
                                renderType: Text.NativeRendering
                            }
                        }
                    }
                }
            }
        }

        // ── شريط تقدم الشحن ──
        Item {
            id: progressBarSection
            anchors.top: heroSection.bottom
            anchors.topMargin: 12
            anchors.left: parent.left
            anchors.right: parent.right
            height: 8

            Rectangle {
                anchors.fill: parent
                radius: 4
                color: Qt.alpha(Theme.m3_outlineVariant, 0.25)
            }

            Rectangle {
                width: parent.width * root.chargeProgress
                height: parent.height
                radius: 4
                color: root.stateColor
                opacity: 0.85

                Behavior on width { NumberAnimation { duration: 700; easing.type: Easing.OutCubic } }
            }
        }

        // ── أزرار الملف الشخصي ──
        Row {
            id: profileRow
            anchors.top: progressBarSection.bottom
            anchors.topMargin: 12
            anchors.left: parent.left
            anchors.right: parent.right
            spacing: 8

            Repeater {
                model: [
                    { key: "power-saver",  label: qsTr("توفير"),  icon: "◐" },
                    { key: "balanced",     label: qsTr("متوازن"), icon: "◎" },
                    { key: "performance",  label: qsTr("أداء"),   icon: "✦" }
                ]

                delegate: Rectangle {
                    readonly property bool active: BatteryManager.currentProfile === modelData.key
                    width: (profileRow.width - 16) / 3
                    height: 44
                    radius: 18
                    color: active
                        ? Qt.alpha(root.stateColor, 0.16)
                        : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.76)
                    border.width: 1
                    border.color: active
                        ? Qt.alpha(root.stateColor, 0.26)
                        : Qt.alpha(Theme.m3_outline, 0.12)
                    opacity: BatteryManager.profilesAvailable ? 1 : 0.4
                    scale: profileArea.pressed ? 0.95 : 1.0

                    Behavior on scale { NumberAnimation { duration: 100 } }
                    Behavior on color { ColorAnimation  { duration: 160 } }

                    Column {
                        anchors.centerIn: parent
                        spacing: 2

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: modelData.icon
                            font.pixelSize: 13
                            color: active
                                ? Qt.alpha(root.stateColor, 0.98)
                                : Qt.alpha(Theme.m3_onSurfaceVariant, 0.78)
                            renderType: Text.NativeRendering
                        }

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: modelData.label
                            font.pixelSize: 10
                            font.weight: active ? Font.DemiBold : Font.Normal
                            color: active
                                ? Qt.alpha(root.stateColor, 0.98)
                                : Qt.alpha(Theme.m3_onSurface, 0.80)
                            renderType: Text.NativeRendering
                        }
                    }

                    MouseArea {
                        id: profileArea
                        anchors.fill: parent
                        enabled: BatteryManager.profilesAvailable
                        onClicked: BatteryManager.setProfile(modelData.key)
                    }
                }
            }
        }

        // ── لوحة التفاصيل القابلة للطي ──
        Column {
            id: detailsPanel
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            spacing: 8
            opacity: root.expanded ? 1 : 0
            visible: opacity > 0

            Behavior on opacity { NumberAnimation { duration: 230 } }

            Rectangle {
                width: parent.width; height: 1
                color: Qt.alpha(Theme.m3_outlineVariant, 0.36)
            }

            GridLayout {
                width: parent.width
                columns: 2
                columnSpacing: 8
                rowSpacing: 8

                Repeater {
                    model: [
                        { t: qsTr("السعة الحالية"), v: BatteryManager.batteryWhNow.toFixed(1)  + " Wh" },
                        { t: qsTr("السعة الكاملة"), v: BatteryManager.batteryWhFull.toFixed(1) + " Wh" },
                        { t: qsTr("الدورات"),        v: BatteryManager.batteryCycles + ""            },
                        { t: qsTr("الجهد"),          v: BatteryManager.batteryVoltage.toFixed(2) + " V" },
                        { t: qsTr("الحرارة"),        v: BatteryManager.batteryTemp + " °C"           },
                        { t: qsTr("التقنية"),        v: BatteryManager.batteryTech                    }
                    ]

                    delegate: Rectangle {
                        Layout.fillWidth: true
                        height: 56
                        radius: 16
                        color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.78)
                        border.width: 1
                        border.color: Qt.alpha(Theme.m3_outline, 0.10)

                        Column {
                            anchors.fill: parent
                            anchors.margins: 12
                            spacing: 4

                            Text {
                                text: modelData.t
                                font.pixelSize: 10
                                color: Qt.alpha(Theme.m3_onSurfaceVariant, 0.88)
                                renderType: Text.NativeRendering
                            }

                            Text {
                                text: modelData.v
                                elide: Text.ElideRight
                                font.pixelSize: 13
                                font.weight: Font.DemiBold
                                color: Qt.alpha(Theme.m3_onSurface, 0.92)
                                renderType: Text.NativeRendering
                            }
                        }
                    }
                }
            }
        }
    }
}
