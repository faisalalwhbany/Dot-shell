// components/Settings/Hyprland/HyprlandGeneralTab.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import qs.themes 1.0
import qs.Config
import qs.services
import qs.modules
import qs.components.Settings

Item {
    id: tabRoot
    property var controller
    Layout.fillWidth: true
    Layout.fillHeight: true

    property string colorPickerTarget: "active" // "active" | "inactive"

    readonly property var presetColors: [
        "#ef4444", "#f97316", "#f59e0b", "#eab308",
        "#84cc16", "#22c55e", "#10b981", "#14b8a6",
        "#06b6d4", "#0ea5e9", "#3b82f6", "#6366f1",
        "#8b5cf6", "#a855f7", "#d946ef", "#ec4899"
    ]

    function isValidHex(s) { return /^#[0-9a-fA-F]{6}$/.test(s) }

    function componentToHex(c) {
        var h = Math.round(Qt.colorEqual(c, c) ? c * 255 : 0).toString(16)
        return h.length === 1 ? "0" + h : h
    }

    function qColorToHex(qc) {
        var r = ("0" + Math.round(qc.r * 255).toString(16)).slice(-2)
        var g = ("0" + Math.round(qc.g * 255).toString(16)).slice(-2)
        var b = ("0" + Math.round(qc.b * 255).toString(16)).slice(-2)
        return "#" + r + g + b
    }

    function hexToHyprRgba(hex, alpha01) {
        var a = alpha01 === undefined ? 1.0 : alpha01
        var aHex = ("0" + Math.round(a * 255).toString(16)).slice(-2)
        return "rgba(" + hex.replace("#", "") + aHex + ")"
    }

    function qColorToHyprRgba(qc) {
        return hexToHyprRgba(qColorToHex(qc), qc.a)
    }

    function applyBorderColor(target, hex) {
        if (target === "active") {
            HyprlandConfig.hyprBorderColorActive = hex
            tabRoot.controller.hypr("general:col.active_border", tabRoot.hexToHyprRgba(hex))
        } else {
            HyprlandConfig.hyprBorderColorInactive = hex
            tabRoot.controller.hypr("general:col.inactive_border", tabRoot.hexToHyprRgba(hex))
        }
    }

    function setBorderMode(target, mode) {
        if (target === "active") {
            HyprlandConfig.hyprBorderColorModeActive = mode
            if (mode === "auto") applyBorderColor("active", tabRoot.qColorToHex(Theme.m3_primary))
        } else {
            HyprlandConfig.hyprBorderColorModeInactive = mode
            if (mode === "auto") applyBorderColor("inactive", tabRoot.qColorToHex(Theme.m3_outline))
        }
    }

    Flickable {
        id: scrollArea
        anchors.fill: parent
        contentWidth: width
        contentHeight: col.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        flickableDirection: Flickable.VerticalFlick

        ScrollBar.vertical: ScrollBar {
            id: vBar
            policy: ScrollBar.AsNeeded
            width: 6
            contentItem: Rectangle {
                radius: 3
                color: Qt.alpha(Theme.m3_primary, vBar.pressed ? 0.65 : (vBar.hovered ? 0.42 : 0.22))
                Behavior on color { ColorAnimation { duration: Appearance.fast } }
            }
            background: Rectangle { color: "transparent" }
        }

        ColumnLayout {
            id: col
            width: scrollArea.width
            spacing: 12

            Item { height: 6 }

            // =================================================================
            // 1) الزوايا والحدود + معاينة حية (Geometry & Live Preview)
            // =================================================================
            ContentCard {
                cardTitle: "الزوايا والحدود"
                cardSubtitle: "تخصيص استدارة النوافذ وسمك الحدود مع محاكاة التخطيط"
                cardIcon: "crop_square"
                cardBadge: HyprlandConfig.hyprRounding + "px · " + (HyprlandConfig.hyprBorderEnabled ? (HyprlandConfig.hyprBorderSize + "px") : "بلا حدود")
                elevated: true
                accentColor: Theme.m3_primary
                contentSpacing: 10

                // ── استوديو معاينة حية (الزوايا + الحدود + المسافات) ──
                Rectangle {
                    id: layoutPreviewStage
                    Layout.fillWidth: true
                    Layout.leftMargin: 4
                    Layout.rightMargin: 4
                    height: 146
                    radius: 22
                    clip: true
                    border.color: Qt.alpha(Theme.m3_outlineVariant, 0.35)
                    border.width: 1

                    gradient: Gradient {
                        orientation: Gradient.Vertical
                        GradientStop { position: 0.0; color: Qt.alpha(Theme.m3_primaryContainer, 0.42) }
                        GradientStop { position: 0.55; color: Qt.alpha(Theme.m3_tertiaryContainer, 0.30) }
                        GradientStop { position: 1.0; color: Qt.alpha(Theme.m3_secondaryContainer, 0.48) }
                    }

                    // حاوية التخطيط المرصوف التي تحاكي gaps_out و gaps_in
                    RowLayout {
                        anchors.fill: parent
                        readonly property int prevGapsOut: Math.max(8, Math.min(26, Math.round(HyprlandConfig.hyprGapsOut * 0.32)))
                        readonly property int prevGapsIn:  Math.max(4, Math.min(22, Math.round(HyprlandConfig.hyprGapsIn * 0.38)))
                        readonly property int prevRadius:  Math.min(34, Math.round(HyprlandConfig.hyprRounding * 0.72))
                        readonly property int prevBorder:  HyprlandConfig.hyprBorderEnabled ? Math.max(1, Math.min(6, HyprlandConfig.hyprBorderSize)) : 0

                        anchors.margins: prevGapsOut
                        spacing: prevGapsIn

                        // ── نافذة نشطة (يسار/يمين حسب الاتجاه) ──
                        Rectangle {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            radius: parent.prevRadius
                            color: Qt.alpha(Theme.m3_surfaceContainerLow, 0.92)
                            border.width: parent.prevBorder
                            border.color: HyprlandConfig.hyprBorderColorsEnabled
                                          ? HyprlandConfig.hyprBorderColorActive
                                          : Theme.m3_primary

                            Behavior on radius       { NumberAnimation { duration: 160 } }
                            Behavior on border.width { NumberAnimation { duration: 160 } }
                            Behavior on border.color { ColorAnimation  { duration: 160 } }

                            ColumnLayout {
                                anchors.centerIn: parent
                                spacing: 4
                                MaterialSymbol {
                                    Layout.alignment: Qt.AlignHCenter
                                    icon: "check_circle"
                                    size: 18
                                    filled: true
                                    color: HyprlandConfig.hyprBorderColorsEnabled
                                           ? HyprlandConfig.hyprBorderColorActive
                                           : Theme.m3_primary
                                }
                                Text {
                                    Layout.alignment: Qt.AlignHCenter
                                    text: "نافذة نشطة"
                                    font.pixelSize: 11
                                    font.weight: Font.Black
                                    color: Theme.m3_onSurface
                                }
                            }
                        }

                        // ── عمود النوافذ غير النشطة ──
                        ColumnLayout {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            spacing: parent.prevGapsIn

                            Repeater {
                                model: ["نافذة ثانوية 1", "نافذة ثانوية 2"]
                                delegate: Rectangle {
                                    required property string modelData
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    radius: layoutPreviewStage.children[0].prevRadius
                                    color: Qt.alpha(Theme.m3_surfaceContainerHigh, 0.82)
                                    border.width: layoutPreviewStage.children[0].prevBorder
                                    border.color: HyprlandConfig.hyprBorderColorsEnabled
                                                  ? HyprlandConfig.hyprBorderColorInactive
                                                  : Theme.m3_outline

                                    Behavior on radius       { NumberAnimation { duration: 160 } }
                                    Behavior on border.width { NumberAnimation { duration: 160 } }
                                    Behavior on border.color { ColorAnimation  { duration: 160 } }

                                    Text {
                                        anchors.centerIn: parent
                                        text: modelData
                                        font.pixelSize: 10
                                        font.weight: Font.Bold
                                        color: Theme.m3_onSurfaceVariant
                                    }
                                }
                            }
                        }
                    }
                }

                // ── نصف قطر الزوايا (Rounding) + قوالب سريعة ──
                Rectangle {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4; Layout.rightMargin: 4
                    implicitHeight: roundingCol.implicitHeight + 20
                    radius: 20
                    color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.48)
                    border.color: Qt.alpha(Theme.m3_outlineVariant, 0.28)
                    border.width: 1

                    ColumnLayout {
                        id: roundingCol
                        anchors.fill: parent
                        anchors.leftMargin: 14; anchors.rightMargin: 14
                        anchors.topMargin: 10; anchors.bottomMargin: 10
                        spacing: 8

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 12

                            Rectangle {
                                width: 38; height: 38; radius: 13
                                color: Qt.alpha(Theme.m3_primary, 0.14)
                                MaterialSymbol { anchors.centerIn: parent; icon: "rounded_corner"; size: 19; filled: true; color: Theme.m3_primary }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 4
                                RowLayout {
                                    Layout.fillWidth: true
                                    Text { text: "نصف قطر الزوايا (Rounding)"; font.pixelSize: 13; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.fillWidth: true }
                                    Rectangle {
                                        height: 22; implicitWidth: _rndVal.implicitWidth + 12; radius: 11
                                        color: Theme.m3_primaryContainer
                                        Text { id: _rndVal; anchors.centerIn: parent; text: HyprlandConfig.hyprRounding + " px"; font.pixelSize: 11; font.weight: Font.Black; color: Theme.m3_onPrimaryContainer }
                                    }
                                }
                                StyleSlider {
                                    Layout.fillWidth: true; Layout.preferredHeight: 32; size: "s"
                                    from: 0; to: 100; stepSize: 1
                                    value: HyprlandConfig.hyprRounding
                                    showToolTip: false; scrollEnabled: false
                                    onUserMoved: function(v) { HyprlandConfig.hyprRounding = Math.round(v) }
                                    onUserReleased: function(v) {
                                        HyprlandConfig.hyprRounding = Math.round(v)
                                        tabRoot.controller.hypr("decoration:rounding", Math.round(v))
                                    }
                                }
                            }
                        }

                        // قوالب زوايا سريعة
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            Repeater {
                                model: [0, 4, 8, 16, 24, 32]
                                delegate: Rectangle {
                                    required property int modelData
                                    readonly property bool sel: HyprlandConfig.hyprRounding === modelData

                                    Layout.fillWidth: true
                                    height: 32
                                    radius: rChipM.containsPress ? 8 : Math.min(16, Math.max(6, modelData * 0.6))
                                    color: sel ? Theme.m3_primaryContainer
                                               : (rChipM.containsMouse ? Qt.alpha(Theme.m3_surfaceContainerHighest, 0.85)
                                                                       : Qt.alpha(Theme.m3_surfaceContainerLow, 0.7))
                                    border.color: sel ? Theme.m3_primary : Qt.alpha(Theme.m3_outlineVariant, 0.3)
                                    border.width: sel ? 1.5 : 1
                                    scale: rChipM.containsPress ? 0.94 : 1.0

                                    Behavior on color        { ColorAnimation  { duration: 150 } }
                                    Behavior on border.color { ColorAnimation  { duration: 150 } }
                                    Behavior on scale        { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                                    Text {
                                        anchors.centerIn: parent
                                        text: modelData + "px"
                                        font.pixelSize: 10
                                        font.weight: sel ? Font.Black : Font.Bold
                                        color: sel ? Theme.m3_onPrimaryContainer : Theme.m3_onSurfaceVariant
                                    }

                                    MouseArea {
                                        id: rChipM
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            HyprlandConfig.hyprRounding = modelData
                                            tabRoot.controller.hypr("decoration:rounding", modelData)
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                SwitchOption {
                    title: "حدود النوافذ"
                    description: "general:border_size — إظهار إطار ملون حول النوافذ"
                    icon: "󰮯"
                    checked: HyprlandConfig.hyprBorderEnabled
                    onToggled: function(v) {
                        HyprlandConfig.hyprBorderEnabled = v
                        tabRoot.controller.hypr("general:border_size", v ? HyprlandConfig.hyprBorderSize : 0)
                    }
                }

                // ── سمك الحدود ──
                Rectangle {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4; Layout.rightMargin: 4
                    height: 70; radius: 20
                    color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.48)
                    border.color: Qt.alpha(Theme.m3_outlineVariant, 0.28); border.width: 1
                    opacity: HyprlandConfig.hyprBorderEnabled ? 1.0 : 0.38
                    Behavior on opacity { NumberAnimation { duration: Appearance.normal } }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 14; anchors.rightMargin: 14
                        spacing: 12

                        Rectangle {
                            width: 38; height: 38; radius: 13
                            color: Qt.alpha(Theme.m3_primary, 0.14)
                            MaterialSymbol { anchors.centerIn: parent; icon: "line_weight"; size: 19; filled: true; color: Theme.m3_primary }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 4
                            RowLayout {
                                Layout.fillWidth: true
                                Text { text: "سمك الحدود (Border Size)"; font.pixelSize: 13; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.fillWidth: true }
                                Rectangle {
                                    height: 22; implicitWidth: _bszVal.implicitWidth + 12; radius: 11
                                    color: Theme.m3_primaryContainer
                                    Text { id: _bszVal; anchors.centerIn: parent; text: HyprlandConfig.hyprBorderSize + " px"; font.pixelSize: 11; font.weight: Font.Black; color: Theme.m3_onPrimaryContainer }
                                }
                            }
                            StyleSlider {
                                Layout.fillWidth: true; Layout.preferredHeight: 32; size: "s"
                                from: 0; to: 100; stepSize: 1
                                value: (HyprlandConfig.hyprBorderSize - 1) / 9 * 100
                                enabled: HyprlandConfig.hyprBorderEnabled
                                showToolTip: false; scrollEnabled: false
                                onUserMoved: function(v) { HyprlandConfig.hyprBorderSize = Math.max(1, Math.round(1 + v/100 * 9)) }
                                onUserReleased: function(v) {
                                    let s = Math.max(1, Math.round(1 + v/100 * 9))
                                    HyprlandConfig.hyprBorderSize = s
                                    tabRoot.controller.hypr("general:border_size", s)
                                }
                            }
                        }
                    }
                }
            }

            // =================================================================
            // 2) ألوان الحدود — تلقائي · جاهزة · مخصّص (Border Colors)
            // =================================================================
            ContentCard {
                cardTitle: "ألوان الحدود"
                cardSubtitle: "تخصيص ألوان الإطار للنافذة النشطة والخلفية بثلاثة أوضاع"
                cardIcon: "palette"
                cardBadge: HyprlandConfig.hyprBorderColorsEnabled ? "مخصّص" : "افتراضي"
                accentColor: HyprlandConfig.hyprBorderColorsEnabled ? Theme.m3_secondary : Theme.m3_outline
                contentSpacing: 10

                SwitchOption {
                    title: "تفعيل ألوان الحدود المخصصة"
                    description: "general:col.active_border / col.inactive_border"
                    icon: "󰏘"
                    checked: HyprlandConfig.hyprBorderColorsEnabled
                    onToggled: function(v) {
                        HyprlandConfig.hyprBorderColorsEnabled = v
                        if (v) {
                            tabRoot.setBorderMode("active", HyprlandConfig.hyprBorderColorModeActive)
                            tabRoot.setBorderMode("inactive", HyprlandConfig.hyprBorderColorModeInactive)
                        }
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 10
                    opacity: HyprlandConfig.hyprBorderColorsEnabled ? 1.0 : 0.38
                    Behavior on opacity { NumberAnimation { duration: Appearance.normal } }

                    // ── بطاقة لون النافذة النشطة ──
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.leftMargin: 4; Layout.rightMargin: 4
                        implicitHeight: activeBorderCol.implicitHeight + 24
                        radius: 20
                        color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.42)
                        border.color: Qt.alpha(Theme.m3_outlineVariant, 0.28)
                        border.width: 1

                        ColumnLayout {
                            id: activeBorderCol
                            anchors.fill: parent
                            anchors.margins: 12
                            spacing: 10

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 10

                                Rectangle {
                                    width: 42; height: 42; radius: 14
                                    color: HyprlandConfig.hyprBorderColorActive
                                    border.color: Qt.alpha(Theme.m3_onSurface, 0.35)
                                    border.width: 2
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 1
                                    Text { text: "لون النافذة النشطة"; font.pixelSize: 13; font.weight: Font.Black; color: Theme.m3_onSurface }
                                    Text { text: HyprlandConfig.hyprBorderColorActive; font.pixelSize: 11; font.family: "monospace"; color: Theme.m3_onSurfaceVariant }
                                }
                            }

                            // شريط الأنماط الثلاثي
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 6
                                Repeater {
                                    model: [
                                        { label: "تلقائي (الثيم)", val: "auto"   },
                                        { label: "ألوان جاهزة",   val: "preset" },
                                        { label: "لون مخصّص",    val: "custom" }
                                    ]
                                    delegate: Rectangle {
                                        required property var modelData
                                        readonly property bool sel: HyprlandConfig.hyprBorderColorModeActive === modelData.val
                                        Layout.fillWidth: true
                                        Layout.preferredWidth: 1
                                        height: 38
                                        radius: abmM.containsPress ? 10 : (sel ? 16 : 13)
                                        color: sel ? Theme.m3_secondaryContainer
                                                   : (abmM.containsMouse ? Qt.alpha(Theme.m3_surfaceContainerHighest, 0.78)
                                                                         : Qt.alpha(Theme.m3_surfaceContainerLow, 0.65))
                                        border.color: sel ? Theme.m3_secondary : Qt.alpha(Theme.m3_outlineVariant, 0.25)
                                        border.width: sel ? 1.5 : 1

                                        Behavior on color  { ColorAnimation  { duration: 150 } }
                                        Behavior on radius { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }

                                        Text {
                                            anchors.centerIn: parent
                                            text: modelData.label
                                            font.pixelSize: 11; font.weight: sel ? Font.Black : Font.DemiBold
                                            color: sel ? Theme.m3_onSecondaryContainer : Theme.m3_onSurfaceVariant
                                        }
                                        MouseArea {
                                            id: abmM
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            enabled: HyprlandConfig.hyprBorderColorsEnabled
                                            onClicked: tabRoot.setBorderMode("active", modelData.val)
                                        }
                                    }
                                }
                            }

                            // وضع "تلقائي"
                            RowLayout {
                                visible: HyprlandConfig.hyprBorderColorModeActive === "auto"
                                Layout.fillWidth: true
                                spacing: 8

                                Rectangle {
                                    width: 24; height: 24; radius: 8
                                    color: Theme.m3_primary
                                    border.color: Qt.alpha(Theme.m3_outline, 0.35); border.width: 1
                                }

                                Text {
                                    text: "يتبع لون الثيم الأساسي (Primary) — " + tabRoot.qColorToHex(Theme.m3_primary)
                                    font.pixelSize: 11; font.weight: Font.Medium
                                    color: Theme.m3_onSurfaceVariant
                                    Layout.fillWidth: true; wrapMode: Text.WordWrap
                                }

                                Rectangle {
                                    height: 32; radius: 16
                                    width: syncActiveRow.implicitWidth + 18
                                    color: syncActiveM.containsMouse ? Theme.m3_primary : Theme.m3_primaryContainer
                                    Behavior on color { ColorAnimation { duration: Appearance.fast } }

                                    RowLayout {
                                        id: syncActiveRow
                                        anchors.centerIn: parent
                                        spacing: 4
                                        MaterialSymbol {
                                            icon: "sync"
                                            size: 14
                                            color: syncActiveM.containsMouse ? Theme.m3_onPrimary : Theme.m3_onPrimaryContainer
                                        }
                                        Text {
                                            text: "مزامنة"
                                            font.pixelSize: 11; font.weight: Font.Black
                                            color: syncActiveM.containsMouse ? Theme.m3_onPrimary : Theme.m3_onPrimaryContainer
                                        }
                                    }
                                    MouseArea {
                                        id: syncActiveM
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        enabled: HyprlandConfig.hyprBorderColorsEnabled
                                        onClicked: tabRoot.applyBorderColor("active", tabRoot.qColorToHex(Theme.m3_primary))
                                    }
                                }
                            }

                            // وضع "جاهزة" — شبكة 16 لوناً
                            Flow {
                                visible: HyprlandConfig.hyprBorderColorModeActive === "preset"
                                Layout.fillWidth: true
                                spacing: 8
                                Repeater {
                                    model: tabRoot.presetColors
                                    delegate: Rectangle {
                                        required property var modelData
                                        readonly property bool sel: HyprlandConfig.hyprBorderColorActive.toLowerCase() === modelData
                                        width: 34; height: 34; radius: sel ? 17 : 11
                                        color: modelData
                                        border.color: sel ? Theme.m3_onSurface : Qt.alpha(Theme.m3_outline, 0.25)
                                        border.width: sel ? 2.5 : 1
                                        scale: presetActiveM.pressed ? 0.88 : 1.0
                                        Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                                        Behavior on scale  { NumberAnimation { duration: 150; easing.type: Easing.OutBack } }

                                        MaterialSymbol {
                                            visible: sel
                                            anchors.centerIn: parent
                                            icon: "check"
                                            size: 16
                                            iconWeight: 700
                                            color: "#ffffff"
                                        }

                                        MouseArea {
                                            id: presetActiveM
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            enabled: HyprlandConfig.hyprBorderColorsEnabled
                                            onClicked: tabRoot.applyBorderColor("active", modelData)
                                        }
                                    }
                                }
                            }

                            // وضع "مخصّص"
                            Rectangle {
                                visible: HyprlandConfig.hyprBorderColorModeActive === "custom"
                                Layout.fillWidth: true
                                height: 42
                                radius: 16
                                color: customActiveM.containsMouse ? Theme.m3_secondary : Theme.m3_secondaryContainer
                                Behavior on color { ColorAnimation { duration: Appearance.fast } }

                                RowLayout {
                                    anchors.centerIn: parent
                                    spacing: 6
                                    MaterialSymbol {
                                        icon: "colorize"
                                        size: 17
                                        color: customActiveM.containsMouse ? Theme.m3_onSecondary : Theme.m3_onSecondaryContainer
                                    }
                                    Text {
                                        text: "فتح لوحة الألوان الكاملة"
                                        font.pixelSize: 12; font.weight: Font.Black
                                        color: customActiveM.containsMouse ? Theme.m3_onSecondary : Theme.m3_onSecondaryContainer
                                    }
                                }
                                MouseArea {
                                    id: customActiveM
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    enabled: HyprlandConfig.hyprBorderColorsEnabled
                                    onClicked: {
                                        tabRoot.colorPickerTarget = "active"
                                        colorPicker.openWith(Qt.color(HyprlandConfig.hyprBorderColorActive))
                                    }
                                }
                            }
                        }
                    }

                    // ── بطاقة لون النافذة غير النشطة ──
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.leftMargin: 4; Layout.rightMargin: 4
                        implicitHeight: inactiveBorderCol.implicitHeight + 24
                        radius: 20
                        color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.42)
                        border.color: Qt.alpha(Theme.m3_outlineVariant, 0.28)
                        border.width: 1

                        ColumnLayout {
                            id: inactiveBorderCol
                            anchors.fill: parent
                            anchors.margins: 12
                            spacing: 10

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 10

                                Rectangle {
                                    width: 42; height: 42; radius: 14
                                    color: HyprlandConfig.hyprBorderColorInactive
                                    border.color: Qt.alpha(Theme.m3_onSurface, 0.35)
                                    border.width: 2
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 1
                                    Text { text: "لون النافذة غير النشطة"; font.pixelSize: 13; font.weight: Font.Black; color: Theme.m3_onSurface }
                                    Text { text: HyprlandConfig.hyprBorderColorInactive; font.pixelSize: 11; font.family: "monospace"; color: Theme.m3_onSurfaceVariant }
                                }
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 6
                                Repeater {
                                    model: [
                                        { label: "تلقائي (الثيم)", val: "auto"   },
                                        { label: "ألوان جاهزة",   val: "preset" },
                                        { label: "لون مخصّص",    val: "custom" }
                                    ]
                                    delegate: Rectangle {
                                        required property var modelData
                                        readonly property bool sel: HyprlandConfig.hyprBorderColorModeInactive === modelData.val
                                        Layout.fillWidth: true
                                        Layout.preferredWidth: 1
                                        height: 38
                                        radius: ibmM.containsPress ? 10 : (sel ? 16 : 13)
                                        color: sel ? Theme.m3_secondaryContainer
                                                   : (ibmM.containsMouse ? Qt.alpha(Theme.m3_surfaceContainerHighest, 0.78)
                                                                         : Qt.alpha(Theme.m3_surfaceContainerLow, 0.65))
                                        border.color: sel ? Theme.m3_secondary : Qt.alpha(Theme.m3_outlineVariant, 0.25)
                                        border.width: sel ? 1.5 : 1

                                        Behavior on color  { ColorAnimation  { duration: 150 } }
                                        Behavior on radius { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }

                                        Text {
                                            anchors.centerIn: parent
                                            text: modelData.label
                                            font.pixelSize: 11; font.weight: sel ? Font.Black : Font.DemiBold
                                            color: sel ? Theme.m3_onSecondaryContainer : Theme.m3_onSurfaceVariant
                                        }
                                        MouseArea {
                                            id: ibmM
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            enabled: HyprlandConfig.hyprBorderColorsEnabled
                                            onClicked: tabRoot.setBorderMode("inactive", modelData.val)
                                        }
                                    }
                                }
                            }

                            RowLayout {
                                visible: HyprlandConfig.hyprBorderColorModeInactive === "auto"
                                Layout.fillWidth: true
                                spacing: 8

                                Rectangle {
                                    width: 24; height: 24; radius: 8
                                    color: Theme.m3_outline
                                    border.color: Qt.alpha(Theme.m3_outline, 0.35); border.width: 1
                                }

                                Text {
                                    text: "يتبع لون الثيم المحايد (Outline) — " + tabRoot.qColorToHex(Theme.m3_outline)
                                    font.pixelSize: 11; font.weight: Font.Medium
                                    color: Theme.m3_onSurfaceVariant
                                    Layout.fillWidth: true; wrapMode: Text.WordWrap
                                }

                                Rectangle {
                                    height: 32; radius: 16
                                    width: syncInactiveRow.implicitWidth + 18
                                    color: syncInactiveM.containsMouse ? Theme.m3_secondary : Theme.m3_secondaryContainer
                                    Behavior on color { ColorAnimation { duration: Appearance.fast } }

                                    RowLayout {
                                        id: syncInactiveRow
                                        anchors.centerIn: parent
                                        spacing: 4
                                        MaterialSymbol {
                                            icon: "sync"
                                            size: 14
                                            color: syncInactiveM.containsMouse ? Theme.m3_onSecondary : Theme.m3_onSecondaryContainer
                                        }
                                        Text {
                                            text: "مزامنة"
                                            font.pixelSize: 11; font.weight: Font.Black
                                            color: syncInactiveM.containsMouse ? Theme.m3_onSecondary : Theme.m3_onSecondaryContainer
                                        }
                                    }
                                    MouseArea {
                                        id: syncInactiveM
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        enabled: HyprlandConfig.hyprBorderColorsEnabled
                                        onClicked: tabRoot.applyBorderColor("inactive", tabRoot.qColorToHex(Theme.m3_outline))
                                    }
                                }
                            }

                            Flow {
                                visible: HyprlandConfig.hyprBorderColorModeInactive === "preset"
                                Layout.fillWidth: true
                                spacing: 8
                                Repeater {
                                    model: tabRoot.presetColors
                                    delegate: Rectangle {
                                        required property var modelData
                                        readonly property bool sel: HyprlandConfig.hyprBorderColorInactive.toLowerCase() === modelData
                                        width: 34; height: 34; radius: sel ? 17 : 11
                                        color: modelData
                                        border.color: sel ? Theme.m3_onSurface : Qt.alpha(Theme.m3_outline, 0.25)
                                        border.width: sel ? 2.5 : 1
                                        scale: presetInactiveM.pressed ? 0.88 : 1.0
                                        Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                                        Behavior on scale  { NumberAnimation { duration: 150; easing.type: Easing.OutBack } }

                                        MaterialSymbol {
                                            visible: sel
                                            anchors.centerIn: parent
                                            icon: "check"
                                            size: 16
                                            iconWeight: 700
                                            color: "#ffffff"
                                        }

                                        MouseArea {
                                            id: presetInactiveM
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            enabled: HyprlandConfig.hyprBorderColorsEnabled
                                            onClicked: tabRoot.applyBorderColor("inactive", modelData)
                                        }
                                    }
                                }
                            }

                            Rectangle {
                                visible: HyprlandConfig.hyprBorderColorModeInactive === "custom"
                                Layout.fillWidth: true
                                height: 42
                                radius: 16
                                color: customInactiveM.containsMouse ? Theme.m3_secondary : Theme.m3_secondaryContainer
                                Behavior on color { ColorAnimation { duration: Appearance.fast } }

                                RowLayout {
                                    anchors.centerIn: parent
                                    spacing: 6
                                    MaterialSymbol {
                                        icon: "colorize"
                                        size: 17
                                        color: customInactiveM.containsMouse ? Theme.m3_onSecondary : Theme.m3_onSecondaryContainer
                                    }
                                    Text {
                                        text: "فتح لوحة الألوان الكاملة"
                                        font.pixelSize: 12; font.weight: Font.Black
                                        color: customInactiveM.containsMouse ? Theme.m3_onSecondary : Theme.m3_onSecondaryContainer
                                    }
                                }
                                MouseArea {
                                    id: customInactiveM
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    enabled: HyprlandConfig.hyprBorderColorsEnabled
                                    onClicked: {
                                        tabRoot.colorPickerTarget = "inactive"
                                        colorPicker.openWith(Qt.color(HyprlandConfig.hyprBorderColorInactive))
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // =================================================================
            // 3) المسافات والتخطيط (Gaps & Spacing)
            // =================================================================
            ContentCard {
                cardTitle: "المسافات والتخطيط"
                cardSubtitle: "ضبط الهوامش الداخلية والخارجية ومسافات النوافذ العائمة"
                cardIcon: "space_dashboard"
                cardBadge: HyprlandConfig.hyprGapsIn + " / " + HyprlandConfig.hyprGapsOut + " px"
                accentColor: Theme.m3_tertiary
                contentSpacing: 10

                // ── شبكة ثنائية: المسافة الداخلية + الخارجية ──
                GridLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4; Layout.rightMargin: 4
                    columns: 2
                    columnSpacing: 8
                    rowSpacing: 8

                    // مسافة داخلية (Gaps In)
                    Rectangle {
                        Layout.fillWidth: true; Layout.preferredWidth: 1
                        height: 76; radius: 20
                        color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.48)
                        border.color: Qt.alpha(Theme.m3_outlineVariant, 0.28); border.width: 1

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 12; anchors.rightMargin: 12
                            anchors.topMargin: 8; anchors.bottomMargin: 6
                            spacing: 4
                            RowLayout {
                                Layout.fillWidth: true; spacing: 6
                                MaterialSymbol { icon: "grid_view"; size: 16; color: Theme.m3_tertiary }
                                Text { text: "بين النوافذ (In)"; font.pixelSize: 12; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.fillWidth: true; elide: Text.ElideRight }
                                Rectangle {
                                    height: 20; implicitWidth: _giVal.implicitWidth + 10; radius: 10
                                    color: Qt.alpha(Theme.m3_tertiary, 0.16)
                                    Text { id: _giVal; anchors.centerIn: parent; text: HyprlandConfig.hyprGapsIn + "px"; font.pixelSize: 10; font.weight: Font.Black; color: Theme.m3_tertiary }
                                }
                            }
                            StyleSlider {
                                Layout.fillWidth: true; Layout.preferredHeight: 32; size: "s"
                                from: 0; to: 100; stepSize: 1
                                value: HyprlandConfig.hyprGapsIn / 60 * 100
                                showToolTip: false; scrollEnabled: false
                                onUserMoved: function(v) { HyprlandConfig.hyprGapsIn = Math.round(v/100 * 60) }
                                onUserReleased: function(v) {
                                    let g = Math.round(v/100 * 60)
                                    HyprlandConfig.hyprGapsIn = g
                                    tabRoot.controller.hypr("general:gaps_in", g)
                                }
                            }
                        }
                    }

                    // مسافة خارجية (Gaps Out)
                    Rectangle {
                        Layout.fillWidth: true; Layout.preferredWidth: 1
                        height: 76; radius: 20
                        color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.48)
                        border.color: Qt.alpha(Theme.m3_outlineVariant, 0.28); border.width: 1

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 12; anchors.rightMargin: 12
                            anchors.topMargin: 8; anchors.bottomMargin: 6
                            spacing: 4
                            RowLayout {
                                Layout.fillWidth: true; spacing: 6
                                MaterialSymbol { icon: "margin"; size: 16; color: Theme.m3_tertiary }
                                Text { text: "حواف الشاشة (Out)"; font.pixelSize: 12; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.fillWidth: true; elide: Text.ElideRight }
                                Rectangle {
                                    height: 20; implicitWidth: _goVal.implicitWidth + 10; radius: 10
                                    color: Qt.alpha(Theme.m3_tertiary, 0.16)
                                    Text { id: _goVal; anchors.centerIn: parent; text: HyprlandConfig.hyprGapsOut + "px"; font.pixelSize: 10; font.weight: Font.Black; color: Theme.m3_tertiary }
                                }
                            }
                            StyleSlider {
                                Layout.fillWidth: true; Layout.preferredHeight: 32; size: "s"
                                from: 0; to: 100; stepSize: 1
                                value: HyprlandConfig.hyprGapsOut / 80 * 100
                                showToolTip: false; scrollEnabled: false
                                onUserMoved: function(v) { HyprlandConfig.hyprGapsOut = Math.round(v/100 * 80) }
                                onUserReleased: function(v) {
                                    let g = Math.round(v/100 * 80)
                                    HyprlandConfig.hyprGapsOut = g
                                    tabRoot.controller.hypr("general:gaps_out", g)
                                }
                            }
                        }
                    }
                }

                // ── مسافة إضافية بين مساحات العمل ──
                Rectangle {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4; Layout.rightMargin: 4
                    height: 70; radius: 20
                    color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.48)
                    border.color: Qt.alpha(Theme.m3_outlineVariant, 0.28); border.width: 1

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 14; anchors.rightMargin: 14
                        spacing: 12

                        Rectangle {
                            width: 38; height: 38; radius: 13
                            color: Qt.alpha(Theme.m3_tertiary, 0.14)
                            MaterialSymbol { anchors.centerIn: parent; icon: "view_carousel"; size: 19; filled: true; color: Theme.m3_tertiary }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 4
                            RowLayout {
                                Layout.fillWidth: true
                                Text { text: "مسافة إضافية بين مساحات العمل"; font.pixelSize: 13; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.fillWidth: true }
                                Rectangle {
                                    height: 22; implicitWidth: _gwVal.implicitWidth + 12; radius: 11
                                    color: Theme.m3_tertiaryContainer
                                    Text { id: _gwVal; anchors.centerIn: parent; text: HyprlandConfig.hyprGapsWorkspaces + " px"; font.pixelSize: 11; font.weight: Font.Black; color: Theme.m3_onTertiaryContainer }
                                }
                            }
                            StyleSlider {
                                Layout.fillWidth: true; Layout.preferredHeight: 32; size: "s"
                                from: 0; to: 100; stepSize: 1
                                value: HyprlandConfig.hyprGapsWorkspaces
                                showToolTip: false; scrollEnabled: false
                                onUserMoved: function(v) { HyprlandConfig.hyprGapsWorkspaces = Math.round(v) }
                                onUserReleased: function(v) {
                                    let g = Math.round(v)
                                    HyprlandConfig.hyprGapsWorkspaces = g
                                    tabRoot.controller.hypr("general:gaps_workspaces", g)
                                }
                            }
                        }
                    }
                }

                // ── مسافات النوافذ العائمة (Float Gaps) ──
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4; Layout.rightMargin: 4
                    spacing: 8

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        MaterialSymbol { icon: "picture_in_picture_alt"; size: 17; color: Theme.m3_tertiary }
                        Text { text: "مسافات النوافذ العائمة (Float Gaps)"; font.pixelSize: 13; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.fillWidth: true }
                        Rectangle {
                            height: 22; implicitWidth: _fgBadge.implicitWidth + 12; radius: 11
                            color: Qt.alpha(Theme.m3_tertiary, 0.16)
                            Text {
                                id: _fgBadge
                                anchors.centerIn: parent
                                text: HyprlandConfig.hyprFloatGaps === -1 ? "تلقائي" : (HyprlandConfig.hyprFloatGaps === 0 ? "بلا" : (HyprlandConfig.hyprFloatGaps + "px"))
                                font.pixelSize: 10; font.weight: Font.Black; color: Theme.m3_tertiary
                            }
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        Repeater {
                            model: [
                                { label: "افتراضي (gaps_out)", icon: "auto_awesome", value: -1 },
                                { label: "بلا مسافات",         icon: "fullscreen",   value: 0  },
                                { label: "مسافة مخصّصة",       icon: "tune",         value: -2 }
                            ]
                            delegate: Rectangle {
                                required property var modelData
                                readonly property bool sel: modelData.value === -2
                                                             ? HyprlandConfig.hyprFloatGaps > 0
                                                             : HyprlandConfig.hyprFloatGaps === modelData.value

                                Layout.fillWidth: true
                                Layout.preferredWidth: 1
                                height: 52
                                radius: fgMouse.containsPress ? 12 : (sel ? 18 : 15)
                                color: sel ? Theme.m3_tertiaryContainer
                                           : (fgMouse.containsMouse ? Qt.alpha(Theme.m3_surfaceContainerHighest, 0.78)
                                                                    : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.5))
                                border.color: sel ? Theme.m3_tertiary : Qt.alpha(Theme.m3_outlineVariant, 0.28)
                                border.width: sel ? 1.5 : 1
                                scale: fgMouse.containsPress ? 0.96 : 1.0

                                Behavior on color        { ColorAnimation  { duration: 160 } }
                                Behavior on border.color { ColorAnimation  { duration: 160 } }
                                Behavior on radius       { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                                Behavior on scale        { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                                ColumnLayout {
                                    anchors.centerIn: parent
                                    spacing: 2
                                    MaterialSymbol {
                                        Layout.alignment: Qt.AlignHCenter
                                        icon: modelData.icon
                                        size: 17
                                        filled: sel
                                        color: sel ? Theme.m3_onTertiaryContainer : Theme.m3_onSurfaceVariant
                                    }
                                    Text {
                                        Layout.alignment: Qt.AlignHCenter
                                        text: modelData.label
                                        font.pixelSize: 10
                                        font.weight: sel ? Font.Black : Font.DemiBold
                                        color: sel ? Theme.m3_onTertiaryContainer : Theme.m3_onSurfaceVariant
                                    }
                                }

                                MouseArea {
                                    id: fgMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        var val = modelData.value === -2 ? Math.max(1, HyprlandConfig.hyprGapsOut) : modelData.value
                                        HyprlandConfig.hyprFloatGaps = val
                                        tabRoot.controller.hypr("general:float_gaps", val)
                                    }
                                }
                            }
                        }
                    }

                    Rectangle {
                        visible: HyprlandConfig.hyprFloatGaps > 0
                        Layout.fillWidth: true
                        height: 68; radius: 20
                        color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.48)
                        border.color: Qt.alpha(Theme.m3_outlineVariant, 0.28); border.width: 1

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 14; anchors.rightMargin: 14
                            spacing: 12

                            Rectangle {
                                width: 36; height: 36; radius: 12
                                color: Qt.alpha(Theme.m3_tertiary, 0.14)
                                MaterialSymbol { anchors.centerIn: parent; icon: "straighten"; size: 18; color: Theme.m3_tertiary }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 4
                                RowLayout {
                                    Layout.fillWidth: true
                                    Text { text: "القيمة المخصّصة للنوافذ العائمة"; font.pixelSize: 13; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.fillWidth: true }
                                    Rectangle {
                                        height: 22; implicitWidth: _fgcVal.implicitWidth + 12; radius: 11
                                        color: Theme.m3_tertiaryContainer
                                        Text { id: _fgcVal; anchors.centerIn: parent; text: HyprlandConfig.hyprFloatGaps + " px"; font.pixelSize: 11; font.weight: Font.Black; color: Theme.m3_onTertiaryContainer }
                                    }
                                }
                                StyleSlider {
                                    Layout.fillWidth: true; Layout.preferredHeight: 32; size: "s"
                                    from: 1; to: 80; stepSize: 1
                                    value: HyprlandConfig.hyprFloatGaps
                                    showToolTip: false; scrollEnabled: false
                                    onUserMoved: function(v) { HyprlandConfig.hyprFloatGaps = Math.round(v) }
                                    onUserReleased: function(v) {
                                        let g = Math.round(v)
                                        HyprlandConfig.hyprFloatGaps = g
                                        tabRoot.controller.hypr("general:float_gaps", g)
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // =================================================================
            // 4) الالتصاق الذكي للنوافذ العائمة (Snap)
            // =================================================================
            ContentCard {
                cardTitle: "الالتصاق الذكي (Snap)"
                cardSubtitle: "محاذاة النوافذ العائمة تلقائياً مع بعضها ومع حواف الشاشة"
                cardIcon: "magnet"
                cardBadge: HyprlandConfig.hyprSnapEnabled ? (HyprlandConfig.hyprSnapWindowGap + "px") : "OFF"
                accentColor: HyprlandConfig.hyprSnapEnabled ? Theme.m3_primary : Theme.m3_outline
                contentSpacing: 10

                SwitchOption {
                    title: "تفعيل الالتصاق (Snap)"
                    description: "general:snap:enabled — جذب النوافذ عند الاقتراب من الحواف"
                    icon: "󰓾"
                    checked: HyprlandConfig.hyprSnapEnabled
                    onToggled: function(v) {
                        HyprlandConfig.hyprSnapEnabled = v
                        tabRoot.controller.hypr("general:snap:enabled", v ? "true" : "false")
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    opacity: HyprlandConfig.hyprSnapEnabled ? 1.0 : 0.38
                    Behavior on opacity { NumberAnimation { duration: Appearance.normal } }

                    // شبكة ثنائية: حساسية النوافذ + حساسية الشاشة
                    GridLayout {
                        Layout.fillWidth: true
                        Layout.leftMargin: 4; Layout.rightMargin: 4
                        columns: 2
                        columnSpacing: 8
                        rowSpacing: 8

                        Rectangle {
                            Layout.fillWidth: true; Layout.preferredWidth: 1
                            height: 76; radius: 20
                            color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.48)
                            border.color: Qt.alpha(Theme.m3_outlineVariant, 0.28); border.width: 1

                            ColumnLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 12; anchors.rightMargin: 12
                                anchors.topMargin: 8; anchors.bottomMargin: 6
                                spacing: 4
                                RowLayout {
                                    Layout.fillWidth: true; spacing: 6
                                    MaterialSymbol { icon: "tab_group"; size: 16; color: Theme.m3_primary }
                                    Text { text: "بين النوافذ"; font.pixelSize: 12; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.fillWidth: true; elide: Text.ElideRight }
                                    Rectangle {
                                        height: 20; implicitWidth: _swVal.implicitWidth + 10; radius: 10
                                        color: Qt.alpha(Theme.m3_primary, 0.16)
                                        Text { id: _swVal; anchors.centerIn: parent; text: HyprlandConfig.hyprSnapWindowGap + "px"; font.pixelSize: 10; font.weight: Font.Black; color: Theme.m3_primary }
                                    }
                                }
                                StyleSlider {
                                    Layout.fillWidth: true; Layout.preferredHeight: 32; size: "s"
                                    from: 1; to: 60; stepSize: 1
                                    value: HyprlandConfig.hyprSnapWindowGap
                                    enabled: HyprlandConfig.hyprSnapEnabled
                                    showToolTip: false; scrollEnabled: false
                                    onUserMoved: function(v) { HyprlandConfig.hyprSnapWindowGap = Math.round(v) }
                                    onUserReleased: function(v) {
                                        let g = Math.round(v)
                                        HyprlandConfig.hyprSnapWindowGap = g
                                        tabRoot.controller.hypr("general:snap:window_gap", g)
                                    }
                                }
                            }
                        }

                        Rectangle {
                            Layout.fillWidth: true; Layout.preferredWidth: 1
                            height: 76; radius: 20
                            color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.48)
                            border.color: Qt.alpha(Theme.m3_outlineVariant, 0.28); border.width: 1

                            ColumnLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 12; anchors.rightMargin: 12
                                anchors.topMargin: 8; anchors.bottomMargin: 6
                                spacing: 4
                                RowLayout {
                                    Layout.fillWidth: true; spacing: 6
                                    MaterialSymbol { icon: "monitor"; size: 16; color: Theme.m3_primary }
                                    Text { text: "حواف الشاشة"; font.pixelSize: 12; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.fillWidth: true; elide: Text.ElideRight }
                                    Rectangle {
                                        height: 20; implicitWidth: _smVal.implicitWidth + 10; radius: 10
                                        color: Qt.alpha(Theme.m3_primary, 0.16)
                                        Text { id: _smVal; anchors.centerIn: parent; text: HyprlandConfig.hyprSnapMonitorGap + "px"; font.pixelSize: 10; font.weight: Font.Black; color: Theme.m3_primary }
                                    }
                                }
                                StyleSlider {
                                    Layout.fillWidth: true; Layout.preferredHeight: 32; size: "s"
                                    from: 1; to: 60; stepSize: 1
                                    value: HyprlandConfig.hyprSnapMonitorGap
                                    enabled: HyprlandConfig.hyprSnapEnabled
                                    showToolTip: false; scrollEnabled: false
                                    onUserMoved: function(v) { HyprlandConfig.hyprSnapMonitorGap = Math.round(v) }
                                    onUserReleased: function(v) {
                                        let g = Math.round(v)
                                        HyprlandConfig.hyprSnapMonitorGap = g
                                        tabRoot.controller.hypr("general:snap:monitor_gap", g)
                                    }
                                }
                            }
                        }
                    }

                    SwitchOption {
                        title: "تراكب الحدود عند الالتصاق"
                        description: "border_overlap — دمج سمك الحد المشترك بين نافذتين ملتصقتين"
                        icon: "󰮯"
                        enabled: HyprlandConfig.hyprSnapEnabled
                        checked: HyprlandConfig.hyprSnapBorderOverlap
                        onToggled: function(v) {
                            HyprlandConfig.hyprSnapBorderOverlap = v
                            tabRoot.controller.hypr("general:snap:border_overlap", v ? "true" : "false")
                        }
                    }

                    SwitchOption {
                        title: "احترام المسافات (Gaps) عند الالتصاق"
                        description: "respect_gaps — إبقاء مسافة gaps_in عند الالتصاق بدل التلامس المباشر"
                        icon: "󰡃"
                        enabled: HyprlandConfig.hyprSnapEnabled
                        checked: HyprlandConfig.hyprSnapRespectGaps
                        onToggled: function(v) {
                            HyprlandConfig.hyprSnapRespectGaps = v
                            tabRoot.controller.hypr("general:snap:respect_gaps", v ? "true" : "false")
                        }
                    }
                }
            }

            // =================================================================
            // 5) إعدادات متقدمة وسلوك الفأرة (Advanced General)
            // =================================================================
            ContentCard {
                cardTitle: "إعدادات متقدمة وسلوك الفأرة"
                cardSubtitle: "تغيير الحجم بالسحب، استجابة الألعاب، والتركيز التلقائي"
                cardIcon: "settings_applications"
                accentColor: Theme.m3_secondary
                contentSpacing: 10

                SwitchOption {
                    title: "تغيير الحجم من الحدود"
                    description: "general:resize_on_border — سحب حواف النافذة لتغيير أبعادها"
                    icon: "󰩨"
                    checked: HyprlandConfig.hyprResizeOnBorder
                    onToggled: function(v) {
                        HyprlandConfig.hyprResizeOnBorder = v
                        tabRoot.controller.hypr("general:resize_on_border", v ? "true" : "false")
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    opacity: HyprlandConfig.hyprResizeOnBorder ? 1.0 : 0.38
                    Behavior on opacity { NumberAnimation { duration: Appearance.normal } }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.leftMargin: 4; Layout.rightMargin: 4
                        height: 70; radius: 20
                        color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.48)
                        border.color: Qt.alpha(Theme.m3_outlineVariant, 0.28); border.width: 1

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 14; anchors.rightMargin: 14
                            spacing: 12

                            Rectangle {
                                width: 38; height: 38; radius: 13
                                color: Qt.alpha(Theme.m3_secondary, 0.14)
                                MaterialSymbol { anchors.centerIn: parent; icon: "open_in_full"; size: 19; color: Theme.m3_secondary }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 4
                                RowLayout {
                                    Layout.fillWidth: true
                                    Text { text: "نطاق الإمساك بالحد (Grab Area)"; font.pixelSize: 13; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.fillWidth: true }
                                    Rectangle {
                                        height: 22; implicitWidth: _ebVal.implicitWidth + 12; radius: 11
                                        color: Theme.m3_secondaryContainer
                                        Text { id: _ebVal; anchors.centerIn: parent; text: HyprlandConfig.hyprExtendBorderGrabArea + " px"; font.pixelSize: 11; font.weight: Font.Black; color: Theme.m3_onSecondaryContainer }
                                    }
                                }
                                StyleSlider {
                                    Layout.fillWidth: true; Layout.preferredHeight: 32; size: "s"
                                    from: 0; to: 100; stepSize: 1
                                    value: HyprlandConfig.hyprExtendBorderGrabArea
                                    enabled: HyprlandConfig.hyprResizeOnBorder
                                    showToolTip: false; scrollEnabled: false
                                    onUserMoved: function(v) { HyprlandConfig.hyprExtendBorderGrabArea = Math.round(v) }
                                    onUserReleased: function(v) {
                                        let g = Math.round(v)
                                        HyprlandConfig.hyprExtendBorderGrabArea = g
                                        tabRoot.controller.hypr("general:extend_border_grab_area", g)
                                    }
                                }
                            }
                        }
                    }

                    SwitchOption {
                        title: "تغيير شكل المؤشر عند الحد"
                        description: "hover_icon_on_border — إظهار أسهم التحجيم عند المرور فوق الحدود"
                        icon: "󰇀"
                        checked: HyprlandConfig.hyprHoverIconOnBorder
                        enabled: HyprlandConfig.hyprResizeOnBorder
                        onToggled: function(v) {
                            HyprlandConfig.hyprHoverIconOnBorder = v
                            tabRoot.controller.hypr("general:hover_icon_on_border", v ? "true" : "false")
                        }
                    }
                }

                // ── زاوية تغيير الحجم الإجبارية (Resize Corner) ──
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4; Layout.rightMargin: 4
                    spacing: 8

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        MaterialSymbol { icon: "aspect_ratio"; size: 17; color: Theme.m3_secondary }
                        Text { text: "زاوية تغيير الحجم الإجبارية"; font.pixelSize: 13; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.fillWidth: true }
                        Rectangle {
                            height: 22; implicitWidth: _rcBadge.implicitWidth + 12; radius: 11
                            color: Qt.alpha(Theme.m3_secondary, 0.16)
                            Text {
                                id: _rcBadge
                                anchors.centerIn: parent
                                text: HyprlandConfig.hyprResizeCorner === 0 ? "تلقائي" : ("زاوية " + HyprlandConfig.hyprResizeCorner)
                                font.pixelSize: 10; font.weight: Font.Black; color: Theme.m3_secondary
                            }
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6
                        Repeater {
                            model: [
                                { label: "تلقائي",     icon: "auto_mode",  value: 0 },
                                { label: "أعلى يسار",  icon: "north_west", value: 1 },
                                { label: "أعلى يمين",  icon: "north_east", value: 2 },
                                { label: "أسفل يمين",  icon: "south_east", value: 3 },
                                { label: "أسفل يسار",  icon: "south_west", value: 4 }
                            ]
                            delegate: Rectangle {
                                required property var modelData
                                readonly property bool sel: HyprlandConfig.hyprResizeCorner === modelData.value

                                Layout.fillWidth: true
                                Layout.preferredWidth: 1
                                height: 52
                                radius: rcMouse.containsPress ? 11 : (sel ? 17 : 14)
                                color: sel ? Theme.m3_secondaryContainer
                                           : (rcMouse.containsMouse ? Qt.alpha(Theme.m3_surfaceContainerHighest, 0.78)
                                                                    : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.5))
                                border.color: sel ? Theme.m3_secondary : Qt.alpha(Theme.m3_outlineVariant, 0.28)
                                border.width: sel ? 1.5 : 1
                                scale: rcMouse.containsPress ? 0.96 : 1.0

                                Behavior on color        { ColorAnimation  { duration: 160 } }
                                Behavior on border.color { ColorAnimation  { duration: 160 } }
                                Behavior on radius       { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                                Behavior on scale        { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                                ColumnLayout {
                                    anchors.centerIn: parent
                                    spacing: 2
                                    MaterialSymbol {
                                        Layout.alignment: Qt.AlignHCenter
                                        icon: modelData.icon
                                        size: 16
                                        color: sel ? Theme.m3_onSecondaryContainer : Theme.m3_onSurfaceVariant
                                    }
                                    Text {
                                        Layout.alignment: Qt.AlignHCenter
                                        text: modelData.label
                                        font.pixelSize: 9
                                        font.weight: sel ? Font.Black : Font.DemiBold
                                        color: sel ? Theme.m3_onSecondaryContainer : Theme.m3_onSurfaceVariant
                                    }
                                }

                                MouseArea {
                                    id: rcMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        HyprlandConfig.hyprResizeCorner = modelData.value
                                        tabRoot.controller.hypr("general:resize_corner", modelData.value)
                                    }
                                }
                            }
                        }
                    }
                }

                SwitchOption {
                    title: "السماح بالتمزق (Allow Tearing)"
                    description: "general:allow_tearing — يقلل زمن الاستجابة للألعاب (يتطلب windowrule immediate)"
                    icon: "󰲌"
                    checked: HyprlandConfig.hyprAllowTearing
                    onToggled: function(v) {
                        HyprlandConfig.hyprAllowTearing = v
                        tabRoot.controller.hypr("general:allow_tearing", v ? "true" : "false")
                    }
                }

                SwitchOption {
                    title: "تعطيل التراجع التلقائي للتركيز"
                    description: "general:no_focus_fallback — منع اختيار نافذة بديلة للتركيز تلقائياً"
                    icon: "󱣬"
                    checked: HyprlandConfig.hyprNoFocusFallback
                    onToggled: function(v) {
                        HyprlandConfig.hyprNoFocusFallback = v
                        tabRoot.controller.hypr("general:no_focus_fallback", v ? "true" : "false")
                    }
                }
            }

            Item { height: 22 }
        }
    }

    // ── لوحة الألوان الكاملة (مشتركة بين النشطة/غير النشطة) ─────────
    ColorPickerPopup {
        id: colorPicker
        onAccepted: function(pickedColor) {
            tabRoot.applyBorderColor(tabRoot.colorPickerTarget, tabRoot.qColorToHex(pickedColor))
        }
    }
}