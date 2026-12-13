// ScreenMonitorSection.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import qs.themes 1.0
import qs.services
import qs.modules

ColumnLayout {
    id: monitorSectionRoot
    Layout.fillWidth: true
    spacing: 12

    readonly property bool isRtl: Qt.locale().name.indexOf("ar") === 0
    function tr(arText, enText) { return isRtl ? arText : enText }

    // =========================================================================
    // 1) الشاشات وترتيبها وأنماط العرض (Monitors & Modes)
    // =========================================================================
    ContentCard {
        cardTitle: Translations.t("screen_monitors_title")
        cardIcon: "desktop_windows"
        cardBadge: String(ScreenService.monitors.length)
        accentColor: Theme.m3_primary
        visible: ScreenService.monitors.length > 0
        contentSpacing: 10

        MonitorArrangeCanvas {
            visible: ScreenService.monitors.length > 1
        }

        // ألسنة اختيار الشاشة النشطة
        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: 4; Layout.rightMargin: 4
            spacing: 8

            Repeater {
                model: ScreenService.monitors
                delegate: Rectangle {
                    required property var modelData
                    required property int index
                    readonly property bool sel: ScreenService.activeMonitor === index

                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    height: 42
                    radius: monTabMouse.containsPress ? 11 : 21
                    scale: monTabMouse.containsPress ? 0.96 : 1.0
                    color: sel
                        ? Theme.m3_primaryContainer
                        : (monTabMouse.containsMouse ? Qt.alpha(Theme.m3_surfaceContainerHighest, 0.85) : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.55))
                    border.color: sel ? Theme.m3_primary : Qt.alpha(Theme.m3_outlineVariant, 0.32)
                    border.width: sel ? 1.5 : 1

                    Behavior on color  { ColorAnimation  { duration: 160 } }
                    Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                    Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                    RowLayout {
                        anchors.centerIn: parent; spacing: 7
                        MaterialSymbol {
                            icon: modelData.focused ? "monitor" : "desktop_windows"
                            size: 16; filled: sel
                            color: sel ? Theme.m3_primary : Theme.m3_onSurfaceVariant
                        }
                        Text {
                            id: monLabel
                            text: modelData.name
                            font.pixelSize: 12
                            font.weight: sel ? Font.Black : Font.Bold
                            color: sel ? Theme.m3_onPrimaryContainer : Theme.m3_onSurface
                        }
                    }

                    MouseArea {
                        id: monTabMouse; anchors.fill: parent; hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor; onClicked: ScreenService.activeMonitor = index
                    }
                }
            }
        }

        // بطاقة مواصفات الشاشة المحددة وأنماط الدقة والتردد
        Rectangle {
            Layout.fillWidth: true
            Layout.leftMargin: 4; Layout.rightMargin: 4
            implicitHeight: infoCol.implicitHeight + 26
            radius: 20
            color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.48)
            border.color: Qt.alpha(Theme.m3_outlineVariant, 0.28)
            border.width: 1
            visible: ScreenService.currentName !== ""

            ColumnLayout {
                id: infoCol
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14 }
                spacing: 12

                // شبكة رباعية للمواصفات الأساسية
                GridLayout {
                    Layout.fillWidth: true
                    columns: 4
                    columnSpacing: 8
                    rowSpacing: 8

                    Repeater {
                        model: [
                            { label: Translations.t("screen_info_resolution"), value: ScreenService.currentWidth + "×" + ScreenService.currentHeight, icon: "aspect_ratio", accent: Theme.m3_primary },
                            { label: Translations.t("screen_info_refresh"),    value: ScreenService.currentRefreshRate.toFixed(0) + " Hz",                icon: "speed",        accent: Theme.m3_tertiary },
                            { label: Translations.t("screen_info_scale"),      value: "×" + ScreenService.currentScale.toFixed(2),                        icon: "zoom_in",      accent: Theme.m3_secondary },
                            { label: Translations.t("screen_info_position"),   value: ScreenService.currentX + ", " + ScreenService.currentY,             icon: "open_with",    accent: Theme.m3_primary }
                        ]
                        delegate: Rectangle {
                            required property var modelData
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            height: 62
                            radius: 15
                            color: Qt.alpha(modelData.accent, 0.10)
                            border.color: Qt.alpha(modelData.accent, 0.22)
                            border.width: 1

                            ColumnLayout {
                                anchors.centerIn: parent
                                spacing: 2
                                Text {
                                    Layout.alignment: Qt.AlignHCenter
                                    text: modelData.label
                                    font.pixelSize: 10; font.weight: Font.Medium
                                    color: Theme.m3_onSurfaceVariant
                                }
                                Text {
                                    Layout.alignment: Qt.AlignHCenter
                                    text: modelData.value
                                    font.pixelSize: 13; font.weight: Font.Black
                                    color: modelData.accent
                                }
                            }
                        }
                    }
                }

                // اسم الطراز وشارات الحالة
                RowLayout {
                    Layout.fillWidth: true; spacing: 8
                    MaterialSymbol { icon: "monitor"; size: 15; color: Theme.m3_onSurfaceVariant }
                    Text {
                        text: ScreenService.currentMake + " " + ScreenService.currentModel
                        font.pixelSize: 12; font.weight: Font.DemiBold
                        color: Theme.m3_onSurfaceVariant
                        elide: Text.ElideRight; Layout.fillWidth: true
                    }
                    Rectangle {
                        visible: ScreenService.currentVrr
                        implicitWidth: vrrBadge.implicitWidth + 12; height: 22; radius: 11
                        color: Theme.m3_tertiaryContainer
                        Text { id: vrrBadge; anchors.centerIn: parent; text: "VRR"; font.pixelSize: 10; font.weight: Font.Black; color: Theme.m3_onTertiaryContainer }
                    }
                    Rectangle {
                        visible: ScreenService.currentFocused
                        implicitWidth: focBadge.implicitWidth + 12; height: 22; radius: 11
                        color: Theme.m3_primaryContainer
                        Text { id: focBadge; anchors.centerIn: parent; text: Translations.t("screen_badge_active"); font.pixelSize: 10; font.weight: Font.Black; color: Theme.m3_onPrimaryContainer }
                    }
                }

                Rectangle {
                    visible: ScreenService.currentModes.length > 0
                    Layout.fillWidth: true; height: 1
                    color: Qt.alpha(Theme.m3_outlineVariant, 0.25)
                }

                Text {
                    text: Translations.t("screen_available_modes")
                    font.pixelSize: 11; font.weight: Font.Bold
                    color: Theme.m3_onSurfaceVariant
                    visible: ScreenService.currentModes.length > 0
                }

                Flow {
                    Layout.fillWidth: true; spacing: 6
                    visible: ScreenService.currentModes.length > 0

                    Repeater {
                        model: ScreenService.currentModes
                        delegate: Rectangle {
                            required property string modelData
                            readonly property bool isCurrent: modelData === (
                                ScreenService.currentWidth + "x" + ScreenService.currentHeight + "@" +
                                ScreenService.currentRefreshRate.toFixed(2) + "Hz")

                            implicitWidth: modeLabel.implicitWidth + 16
                            height: 28
                            radius: modeMouse.containsPress ? 9 : 14
                            scale: modeMouse.containsPress ? 0.94 : 1.0
                            color: isCurrent
                                ? Theme.m3_primary
                                : (modeMouse.containsMouse ? Theme.m3_primaryContainer : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.8))
                            border.color: isCurrent ? Theme.m3_primary : Qt.alpha(Theme.m3_outlineVariant, 0.3)
                            border.width: 1

                            Behavior on color  { ColorAnimation  { duration: 150 } }
                            Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                            Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                            Text {
                                id: modeLabel; anchors.centerIn: parent
                                text: modelData
                                font.pixelSize: 10; font.family: "monospace"
                                font.weight: isCurrent ? Font.Black : Font.Bold
                                color: isCurrent ? Theme.m3_onPrimary : Theme.m3_onSurface
                            }

                            MouseArea {
                                id: modeMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    const parts = modelData.replace("Hz", "").split(/[@x]/)
                                    if (parts.length < 3) return
                                    ScreenService.applyAndSave(
                                        ScreenService.currentName,
                                        parts[0] + "x" + parts[1], parts[2],
                                        ScreenService.currentX, ScreenService.currentY,
                                        ScreenService.currentScale,
                                        ScreenService.currentTransform,
                                        ScreenService.currentVrr)
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // =========================================================================
    // 2) التحكم بالشاشات المتصلة (Connected Displays Control)
    // =========================================================================
    ContentCard {
        cardTitle: monitorSectionRoot.tr("التحكم بالشاشات المتصلة", "Connected Displays Control")
        cardIcon: "settings_overscan"
        accentColor: Theme.m3_secondary
        visible: ScreenService.monitors.length > 0 || ScreenService._lastMirroredMonitor !== ""
        contentSpacing: 10

        // بانر إلغاء المرآة
        Rectangle {
            Layout.fillWidth: true; Layout.leftMargin: 4; Layout.rightMargin: 4
            visible: ScreenService._lastMirroredMonitor !== ""
            height: 54; radius: 18
            color: Qt.alpha(Theme.m3_tertiaryContainer, 0.6)
            border.color: Qt.alpha(Theme.m3_tertiary, 0.35); border.width: 1

            RowLayout {
                anchors.fill: parent; anchors.leftMargin: 14; anchors.rightMargin: 12; spacing: 10
                MaterialSymbol { icon: "screen_share"; size: 19; filled: true; color: Theme.m3_tertiary }
                Text {
                    Layout.fillWidth: true
                    text: ScreenService._lastMirroredMonitor + monitorSectionRoot.tr(" تعرض الآن نفس محتوى شاشة أخرى", " is mirroring another display")
                    font.pixelSize: 12; font.weight: Font.Bold; color: Theme.m3_onTertiaryContainer; wrapMode: Text.WordWrap
                }
                Rectangle {
                    implicitWidth: unmirrorLabel.implicitWidth + 22; height: 34; radius: 17
                    color: unmirrorMouse.containsMouse ? Theme.m3_tertiary : Theme.m3_tertiaryContainer
                    border.color: Qt.alpha(Theme.m3_tertiary, 0.45); border.width: 1
                    Text {
                        id: unmirrorLabel; anchors.centerIn: parent
                        text: monitorSectionRoot.tr("إلغاء المرآة", "Stop Mirror")
                        font.pixelSize: 11; font.weight: Font.Black
                        color: unmirrorMouse.containsMouse ? Theme.m3_onTertiary : Theme.m3_onTertiaryContainer
                    }
                    MouseArea {
                        id: unmirrorMouse; anchors.fill: parent; hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor; onClicked: ScreenService.clearAnyMirror()
                    }
                }
            }
        }

        // صف الإجراءات العامة للشاشات
        RowLayout {
            Layout.fillWidth: true; Layout.leftMargin: 4; Layout.rightMargin: 4; spacing: 8
            visible: ScreenService.monitors.length > 0

            Rectangle {
                Layout.fillWidth: true; Layout.preferredWidth: 1
                height: 44; radius: identifyMouse.containsPress ? 11 : 22
                scale: identifyMouse.containsPress ? 0.95 : 1.0
                color: identifyMouse.containsMouse ? Theme.m3_primaryContainer : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.65)
                border.color: Qt.alpha(Theme.m3_primary, 0.35); border.width: 1
                Behavior on color  { ColorAnimation  { duration: 150 } }
                Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                RowLayout {
                    anchors.centerIn: parent; spacing: 7
                    MaterialSymbol { icon: "tag"; size: 17; filled: true; color: Theme.m3_primary }
                    Text { text: monitorSectionRoot.tr("تحديد الشاشات", "Identify"); font.pixelSize: 12; font.weight: Font.Black; color: Theme.m3_onSurface }
                }
                MouseArea {
                    id: identifyMouse; anchors.fill: parent; hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor; onClicked: ScreenService.identifyMonitors()
                }
            }

            Rectangle {
                Layout.fillWidth: true; Layout.preferredWidth: 1
                visible: ScreenService.monitors.length > 1
                height: 44; radius: arrangeMouse.containsPress ? 11 : 22
                scale: arrangeMouse.containsPress ? 0.95 : 1.0
                color: arrangeMouse.containsMouse ? Theme.m3_secondaryContainer : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.65)
                border.color: Qt.alpha(Theme.m3_secondary, 0.35); border.width: 1
                Behavior on color  { ColorAnimation  { duration: 150 } }
                Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                RowLayout {
                    anchors.centerIn: parent; spacing: 7
                    MaterialSymbol { icon: "view_column"; size: 17; filled: true; color: Theme.m3_secondary }
                    Text { text: monitorSectionRoot.tr("ترتيب أفقي تلقائي", "Arrange Horizontal"); font.pixelSize: 12; font.weight: Font.Black; color: Theme.m3_onSurface }
                }
                MouseArea {
                    id: arrangeMouse; anchors.fill: parent; hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor; onClicked: ScreenService.arrangeHorizontally()
                }
            }

            Rectangle {
                width: 44; height: 44
                visible: ScreenService.monitors.length === 2
                radius: swapMouse.containsPress ? 11 : 22
                scale: swapMouse.containsPress ? 0.92 : 1.0
                color: swapMouse.containsMouse ? Theme.m3_tertiaryContainer : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.65)
                border.color: Qt.alpha(Theme.m3_tertiary, 0.35); border.width: 1
                Behavior on color  { ColorAnimation  { duration: 150 } }
                Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                MaterialSymbol { anchors.centerIn: parent; icon: "swap_horiz"; size: 19; color: Theme.m3_tertiary }
                ToolTip.visible: swapMouse.containsMouse
                ToolTip.text: monitorSectionRoot.tr("تبديل مواضع الشاشتين", "Swap Monitors")
                MouseArea {
                    id: swapMouse; anchors.fill: parent; hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (ScreenService.monitors.length === 2)
                            ScreenService.swapPositions(ScreenService.monitors[0].name, ScreenService.monitors[1].name)
                    }
                }
            }
        }

        // قائمة الشاشات المتصلة بإجراءات فردية
        Repeater {
            model: ScreenService.monitors
            delegate: Rectangle {
                id: monRow
                required property var modelData
                required property int index
                readonly property bool isMirrored: !!modelData.mirrorOf && modelData.mirrorOf !== "none" && modelData.mirrorOf !== ""
                readonly property bool isPrim: ScreenService.isPrimary(modelData.name)

                Layout.fillWidth: true
                Layout.leftMargin: 4; Layout.rightMargin: 4
                implicitHeight: rowCol.implicitHeight + 24
                radius: 20
                color: isPrim
                    ? Qt.alpha(Theme.m3_primaryContainer, 0.25)
                    : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.48)
                border.color: isPrim ? Qt.alpha(Theme.m3_primary, 0.42) : Qt.alpha(Theme.m3_outlineVariant, 0.28)
                border.width: isPrim ? 1.5 : 1
                opacity: modelData.disabled === true ? 0.58 : 1.0
                Behavior on opacity { NumberAnimation { duration: 200 } }

                ColumnLayout {
                    id: rowCol
                    anchors { left: parent.left; right: parent.right; top: parent.top; margins: 12 }
                    spacing: 8

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 10

                        Rectangle {
                            width: 36; height: 36; radius: 12
                            color: isPrim ? Theme.m3_primary : Qt.alpha(Theme.m3_onSurface, 0.08)
                            MaterialSymbol {
                                anchors.centerIn: parent
                                icon: modelData.disabled === true ? "desktop_access_disabled" : (isPrim ? "star" : "desktop_windows")
                                size: 18; filled: isPrim
                                color: isPrim ? Theme.m3_onPrimary : Theme.m3_onSurfaceVariant
                            }
                        }

                        Text {
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                            text: modelData.name
                            font.pixelSize: 14; font.weight: Font.Black; color: Theme.m3_onSurface
                        }

                        Rectangle {
                            visible: isPrim
                            height: 22; implicitWidth: primBadgeTxt.implicitWidth + 12; radius: 11
                            color: Theme.m3_primaryContainer
                            Text { id: primBadgeTxt; anchors.centerIn: parent; text: monitorSectionRoot.tr("أساسية", "Primary"); font.pixelSize: 10; font.weight: Font.Black; color: Theme.m3_onPrimaryContainer }
                        }

                        Rectangle {
                            visible: monRow.isMirrored
                            height: 22; implicitWidth: mirBadgeTxt.implicitWidth + 12; radius: 11
                            color: Theme.m3_tertiaryContainer
                            Text { id: mirBadgeTxt; anchors.centerIn: parent; text: monitorSectionRoot.tr("مرآة", "Mirror"); font.pixelSize: 10; font.weight: Font.Black; color: Theme.m3_onTertiaryContainer }
                        }

                        // زر تعيين كأساسية
                        Rectangle {
                            width: 34; height: 34; radius: 11
                            visible: modelData.disabled !== true && !isPrim
                            color: primaryMouse.containsMouse ? Theme.m3_primaryContainer : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.8)
                            border.color: Qt.alpha(Theme.m3_primary, 0.3); border.width: 1
                            MaterialSymbol { anchors.centerIn: parent; icon: "star"; size: 17; color: Theme.m3_primary }
                            ToolTip.visible: primaryMouse.containsMouse
                            ToolTip.text: monitorSectionRoot.tr("تعيين كشاشة أساسية", "Set as Primary")
                            MouseArea {
                                id: primaryMouse; anchors.fill: parent; hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor; onClicked: ScreenService.setPrimaryMonitor(modelData.name)
                            }
                        }

                        // زر المرآة
                        Rectangle {
                            width: 34; height: 34; radius: 11
                            visible: modelData.disabled !== true && (ScreenService.monitors.length === 2 || monRow.isMirrored)
                            color: mirrorMouse.containsMouse
                                ? (monRow.isMirrored ? Theme.m3_errorContainer : Theme.m3_tertiaryContainer)
                                : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.8)
                            border.color: Qt.alpha(monRow.isMirrored ? Theme.m3_error : Theme.m3_tertiary, 0.3); border.width: 1
                            MaterialSymbol {
                                anchors.centerIn: parent
                                icon: monRow.isMirrored ? "stop_screen_share" : "screen_share"
                                size: 17
                                color: monRow.isMirrored ? Theme.m3_error : Theme.m3_tertiary
                            }
                            ToolTip.visible: mirrorMouse.containsMouse
                            ToolTip.text: monRow.isMirrored
                                ? monitorSectionRoot.tr("إلغاء المرآة عن هذه الشاشة", "Stop Mirroring")
                                : monitorSectionRoot.tr("اجعلها تعرض نفس محتوى الشاشة الأخرى", "Mirror Other Display")
                            MouseArea {
                                id: mirrorMouse; anchors.fill: parent; hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (monRow.isMirrored) {
                                        ScreenService.clearMirror(modelData.name)
                                    } else {
                                        const others = ScreenService.monitors.filter(m => m.name !== modelData.name)
                                        if (others.length > 0) ScreenService.setMirrorOf(modelData.name, others[0].name)
                                    }
                                }
                            }
                        }
                    }

                    SwitchOption {
                        Layout.fillWidth: true
                        title: monitorSectionRoot.tr("تفعيل الشاشة", "Enable Display")
                        description: modelData.disabled === true
                            ? monitorSectionRoot.tr("معطَّلة", "Disabled")
                            : (monRow.isMirrored
                                ? (monitorSectionRoot.tr("تعرض نفس محتوى ", "Mirroring ") + modelData.mirrorOf)
                                : (modelData.width + "×" + modelData.height + "  @  (" + modelData.x + ", " + modelData.y + ")"))
                        icon: modelData.disabled === true ? "󰶐" : "󰐊"
                        checked: modelData.disabled !== true
                        enabled: modelData.disabled === true || ScreenService.monitors.filter(m => m.disabled !== true).length > 1
                        onToggled: function(v) {
                            if (v) ScreenService.enableMonitor(modelData.name)
                            else   ScreenService.disableMonitor(modelData.name)
                        }
                    }
                }
            }
        }
    }

    // =========================================================================
    // 3) إعدادات الشاشة (Brightness, Scale, Rotation, Position, VRR, HDR)
    // =========================================================================
    ContentCard {
        cardTitle: Translations.t("screen_settings_title")
        cardIcon: "tune"
        cardBadge: ScreenService.currentName
        accentColor: Theme.m3_primary
        visible: ScreenService.currentName !== ""
        contentSpacing: 8

        // شرائط السطوع لكل شاشة
        Repeater {
            model: Brightness.monitors
            delegate: Rectangle {
                id: monDelegate
                required property var modelData
                required property int index

                Layout.fillWidth: true
                Layout.leftMargin: 4; Layout.rightMargin: 4
                implicitHeight: brtCol.implicitHeight + 20
                radius: 20
                color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.48)
                border.color: Qt.alpha(Theme.m3_outlineVariant, 0.28)
                border.width: 1

                ColumnLayout {
                    id: brtCol
                    anchors.top: parent.top; anchors.left: parent.left; anchors.right: parent.right
                    anchors.margins: 12
                    spacing: 6

                    RowLayout {
                        Layout.fillWidth: true; spacing: 8
                        MaterialSymbol {
                            icon: monDelegate.modelData.isDdc ? "monitor" : "brightness_6"
                            size: 17; filled: true; color: Theme.m3_primary
                        }
                        Text {
                            text: Brightness.monitors.length > 1
                                ? Translations.t("screen_brightness") + " — " + monDelegate.modelData.screen.name
                                : Translations.t("screen_brightness")
                            font.pixelSize: 13; font.weight: Font.Bold; color: Theme.m3_onSurface
                            Layout.fillWidth: true
                        }
                        Rectangle {
                            visible: monDelegate.modelData.controllable
                            height: 22; implicitWidth: brtPctTxt.implicitWidth + 12; radius: 11
                            color: Theme.m3_primaryContainer
                            Text {
                                id: brtPctTxt; anchors.centerIn: parent
                                text: Math.round(monDelegate.modelData.brightness * 100) + "%"
                                font.pixelSize: 11; font.weight: Font.Black; color: Theme.m3_onPrimaryContainer
                            }
                        }
                    }

                    StyleSlider {
                        id: brtSlider; Layout.fillWidth: true; Layout.preferredHeight: 32
                        visible: monDelegate.modelData.controllable
                        size: "s"; from: 1; to: 100; stepSize: 1
                        value: Math.round(monDelegate.modelData.brightness * 100)
                        showToolTip: true; iconText: monDelegate.modelData.isDdc ? "󰍹" : "󰃠"; scrollEnabled: false
                        Connections {
                            target: monDelegate.modelData
                            function onBrightnessChanged() {
                                if (!brtSlider.pressed)
                                    brtSlider.value = Math.round(monDelegate.modelData.brightness * 100)
                            }
                        }
                        onUserMoved:    function(v) { monDelegate.modelData.setBrightness(v / 100) }
                        onUserReleased: function(v) { monDelegate.modelData.setBrightness(v / 100) }
                    }

                    Text {
                        visible: !monDelegate.modelData.controllable
                        Layout.fillWidth: true
                        text: monitorSectionRoot.tr("لا يمكن التحكم بسطوع هذه الشاشة (تعذّر التأكد من دعم DDC/CI لها)",
                                                    "Brightness control unavailable for this display (DDC/CI unsupported)")
                        font.pixelSize: 11; color: Theme.m3_onSurfaceVariant
                        wrapMode: Text.WordWrap
                    }
                }
            }
        }

        // مقياس الشاشة
        VerticalOptions {
            title: Translations.t("screen_scale"); icon: "󰆙"
            options: ["0.5×","0.75×","1×","1.25×","1.5×","1.75×","2×","2.25×","2.5×","3×"]
            values:  ["0.5", "0.75", "1", "1.25", "1.5", "1.75", "2", "2.25", "2.5", "3"]
            current: {
                const s = ScreenService.currentScale
                const candidates = [0.5, 0.75, 1, 1.25, 1.5, 1.75, 2, 2.25, 2.5, 3]
                const closest = candidates.reduce((a, b) => Math.abs(b - s) < Math.abs(a - s) ? b : a)
                return String(closest)
            }
            onPicked: function(v) {
                ScreenService.applyAndSave(
                    ScreenService.currentName,
                    ScreenService.currentWidth + "x" + ScreenService.currentHeight,
                    ScreenService.currentRefreshRate,
                    ScreenService.currentX, ScreenService.currentY,
                    v,
                    ScreenService.currentTransform,
                    ScreenService.currentVrr)
            }
        }

        // دوران الشاشة
        OptionsOption {
            title: Translations.t("screen_rotation"); icon: "󰑵"
            options: [Translations.t("screen_rotation_normal"), "90°", "180°", "270°"]
            values: ["0","1","2","3"]
            current: String(ScreenService.currentTransform % 4)
            onPicked: function(v) {
                const isFlipped = ScreenService.currentTransform >= 4
                ScreenService.applyAndSave(
                    ScreenService.currentName,
                    ScreenService.currentWidth + "x" + ScreenService.currentHeight,
                    ScreenService.currentRefreshRate,
                    ScreenService.currentX, ScreenService.currentY,
                    ScreenService.currentScale,
                    parseInt(v) + (isFlipped ? 4 : 0),
                    ScreenService.currentVrr)
            }
        }

        // عكس الشاشة
        SwitchOption {
            title: Translations.t("screen_mirror"); description: Translations.t("screen_mirror_desc")
            icon: "󰃛"; checked: ScreenService.currentTransform >= 4
            onToggled: function(v) {
                const rot = ScreenService.currentTransform % 4
                ScreenService.applyAndSave(
                    ScreenService.currentName,
                    ScreenService.currentWidth + "x" + ScreenService.currentHeight,
                    ScreenService.currentRefreshRate,
                    ScreenService.currentX, ScreenService.currentY,
                    ScreenService.currentScale,
                    v ? (rot + 4) : rot,
                    ScreenService.currentVrr)
            }
        }

        // موضع الشاشة X / Y
        Rectangle {
            visible: ScreenService.monitors.length > 1
            Layout.fillWidth: true
            Layout.leftMargin: 4; Layout.rightMargin: 4
            implicitHeight: posCol.implicitHeight + 22
            radius: 20
            color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.48)
            border.color: Qt.alpha(Theme.m3_outlineVariant, 0.28)
            border.width: 1

            ColumnLayout {
                id: posCol
                anchors.top: parent.top; anchors.left: parent.left; anchors.right: parent.right
                anchors.margins: 12
                spacing: 8

                RowLayout {
                    spacing: 8
                    MaterialSymbol { icon: "open_with"; size: 16; filled: true; color: Theme.m3_primary }
                    Text {
                        text: Translations.t("screen_position")
                        font.pixelSize: 13; font.weight: Font.Bold; color: Theme.m3_onSurface
                    }
                }

                RowLayout {
                    Layout.fillWidth: true; spacing: 8

                    // إحداثي X
                    Rectangle {
                        Layout.fillWidth: true; Layout.preferredWidth: 1
                        height: 44; radius: 14
                        color: Theme.m3_surfaceContainerHigh
                        border.color: posXInput.activeFocus ? Theme.m3_primary : Qt.alpha(Theme.m3_outlineVariant, 0.4)
                        border.width: posXInput.activeFocus ? 1.5 : 1

                        RowLayout {
                            anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12; spacing: 6
                            Text { text: "X"; font.pixelSize: 11; font.weight: Font.Black; color: Theme.m3_primary }
                            TextInput {
                                id: posXInput; Layout.fillWidth: true
                                verticalAlignment: TextInput.AlignVCenter
                                text: ScreenService.currentX
                                font.pixelSize: 13; font.weight: Font.Bold; font.family: "monospace"; color: Theme.m3_onSurface
                                inputMethodHints: Qt.ImhDigitsOnly
                                validator: IntValidator { bottom: -7680; top: 7680 }
                                selectionColor: Qt.alpha(Theme.m3_primary, 0.3)
                                onAccepted: {
                                    ScreenService._pendingSavePosX = posXInput.text
                                    ScreenService._pendingSavePosY = posYInput.text
                                    ScreenService.applyAndSave(
                                        ScreenService.currentName,
                                        ScreenService.currentWidth + "x" + ScreenService.currentHeight,
                                        ScreenService.currentRefreshRate,
                                        parseInt(posXInput.text) || 0, parseInt(posYInput.text) || 0,
                                        ScreenService.currentScale, ScreenService.currentTransform, ScreenService.currentVrr)
                                }
                            }
                            Text { text: "px"; font.pixelSize: 10; color: Theme.m3_onSurfaceVariant }
                        }
                    }

                    // إحداثي Y
                    Rectangle {
                        Layout.fillWidth: true; Layout.preferredWidth: 1
                        height: 44; radius: 14
                        color: Theme.m3_surfaceContainerHigh
                        border.color: posYInput.activeFocus ? Theme.m3_primary : Qt.alpha(Theme.m3_outlineVariant, 0.4)
                        border.width: posYInput.activeFocus ? 1.5 : 1

                        RowLayout {
                            anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12; spacing: 6
                            Text { text: "Y"; font.pixelSize: 11; font.weight: Font.Black; color: Theme.m3_primary }
                            TextInput {
                                id: posYInput; Layout.fillWidth: true
                                verticalAlignment: TextInput.AlignVCenter
                                text: ScreenService.currentY
                                font.pixelSize: 13; font.weight: Font.Bold; font.family: "monospace"; color: Theme.m3_onSurface
                                inputMethodHints: Qt.ImhDigitsOnly
                                validator: IntValidator { bottom: -4320; top: 4320 }
                                selectionColor: Qt.alpha(Theme.m3_primary, 0.3)
                                onAccepted: {
                                    ScreenService._pendingSavePosX = posXInput.text
                                    ScreenService._pendingSavePosY = posYInput.text
                                    ScreenService.applyAndSave(
                                        ScreenService.currentName,
                                        ScreenService.currentWidth + "x" + ScreenService.currentHeight,
                                        ScreenService.currentRefreshRate,
                                        parseInt(posXInput.text) || 0, parseInt(posYInput.text) || 0,
                                        ScreenService.currentScale, ScreenService.currentTransform, ScreenService.currentVrr)
                                }
                            }
                            Text { text: "px"; font.pixelSize: 10; color: Theme.m3_onSurfaceVariant }
                        }
                    }

                    // زر حفظ الموضع
                    Rectangle {
                        height: 44; implicitWidth: applyPosRow.implicitWidth + 22
                        radius: posApplyMouse.containsPress ? 11 : 22
                        scale: posApplyMouse.containsPress ? 0.94 : 1.0
                        color: posApplyMouse.containsMouse ? Theme.m3_primary : Theme.m3_primaryContainer
                        border.color: Qt.alpha(Theme.m3_primary, 0.4); border.width: 1

                        Behavior on color  { ColorAnimation  { duration: 150 } }
                        Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                        Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                        RowLayout {
                            id: applyPosRow; anchors.centerIn: parent; spacing: 5
                            MaterialSymbol {
                                icon: "check"; size: 16; iconWeight: 700
                                color: posApplyMouse.containsMouse ? Theme.m3_onPrimary : Theme.m3_onPrimaryContainer
                            }
                            Text {
                                text: monitorSectionRoot.tr("تطبيق", "Apply")
                                font.pixelSize: 12; font.weight: Font.Black
                                color: posApplyMouse.containsMouse ? Theme.m3_onPrimary : Theme.m3_onPrimaryContainer
                            }
                        }

                        MouseArea {
                            id: posApplyMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                ScreenService._pendingSavePosX = posXInput.text
                                ScreenService._pendingSavePosY = posYInput.text
                                ScreenService.applyAndSave(
                                    ScreenService.currentName,
                                    ScreenService.currentWidth + "x" + ScreenService.currentHeight,
                                    ScreenService.currentRefreshRate,
                                    parseInt(posXInput.text) || 0, parseInt(posYInput.text) || 0,
                                    ScreenService.currentScale, ScreenService.currentTransform, ScreenService.currentVrr)
                            }
                        }
                    }
                }
            }
        }

        // VRR / Adaptive Sync
        SwitchOption {
            title: "VRR / Adaptive Sync"; description: Translations.t("screen_vrr_desc")
            icon: "󰾴"; checked: ScreenService.currentVrr
            onToggled: function(v) {
                ScreenService.applyAndSave(
                    ScreenService.currentName,
                    ScreenService.currentWidth + "x" + ScreenService.currentHeight,
                    ScreenService.currentRefreshRate,
                    ScreenService.currentX, ScreenService.currentY,
                    ScreenService.currentScale, ScreenService.currentTransform, v)
            }
        }

        // HDR
        SwitchOption {
            title: "HDR"; description: Translations.t("screen_hdr_desc")
            icon: "󰖦"; checked: ScreenService.currentHdr
            onToggled: function(v) {
                ScreenService.currentHdr = v
                ScreenService.applyAndSave(
                    ScreenService.currentName,
                    ScreenService.currentWidth + "x" + ScreenService.currentHeight,
                    ScreenService.currentRefreshRate,
                    ScreenService.currentX, ScreenService.currentY,
                    ScreenService.currentScale, ScreenService.currentTransform, ScreenService.currentVrr)
            }
        }
    }
}