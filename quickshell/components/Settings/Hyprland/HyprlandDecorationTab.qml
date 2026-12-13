// components/Settings/Hyprland/HyprlandDecorationTab.qml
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

    property string shadowColorMode: "custom" // "auto" | "preset" | "custom"
    property string colorPickerTarget: "shadow" // "shadow" | "shadowInactive"

    readonly property var shadowPresets: [
        "#000000", "#1a1a1a", "#2b2b2b", "#0d1117",
        "#3b0764", "#1e3a8a", "#164e63", "#052e16"
    ]

    function isValidHex(s) { return /^#[0-9a-fA-F]{6}$/.test(s) }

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

    function applyShadowColor(hex) {
        HyprlandConfig.hyprShadowColorActive = hex
        tabRoot.controller.hypr("decoration:shadow:color", tabRoot.hexToHyprRgba(hex, HyprlandConfig.hyprShadowOpacity / 100))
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
            // 1) الزوايا والمظهر العام + معاينة حية (Corners & Live Preview)
            // =================================================================
            ContentCard {
                cardTitle: "الزوايا والمظهر العام"
                cardSubtitle: "تخصيص انحناء النوافذ ومحاكاة المظهر المباشر"
                cardIcon: "rounded_corner"
                cardBadge: HyprlandConfig.hyprRoundingPower.toFixed(1) + " power"
                elevated: true
                accentColor: Theme.m3_primary
                contentSpacing: 10

                // ── استوديو معاينة حية للمظهر (الزوايا + الظل + الشفافية + التعتيم) ──
                Rectangle {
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
                        GradientStop { position: 0.0; color: Qt.alpha(Theme.m3_primaryContainer, 0.45) }
                        GradientStop { position: 0.55; color: Qt.alpha(Theme.m3_tertiaryContainer, 0.35) }
                        GradientStop { position: 1.0; color: Qt.alpha(Theme.m3_secondaryContainer, 0.50) }
                    }

                    // أشكال زخرفية خلفية لإبراز الشفافية والضبابية
                    Rectangle {
                        width: 130; height: 130; radius: 65
                        x: 24; y: -20
                        color: Qt.alpha(Theme.m3_primary, 0.32)
                    }
                    Rectangle {
                        width: 110; height: 110; radius: 55
                        anchors.right: parent.right
                        anchors.rightMargin: 36
                        y: 35
                        color: Qt.alpha(Theme.m3_tertiary, 0.32)
                    }

                    // ── نافذة غير نشطة (خلفية) ──
                    Item {
                        width: 144; height: 86
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.horizontalCenterOffset: -74
                        anchors.verticalCenterOffset: 8

                        // ظل النافذة غير النشطة
                        Rectangle {
                            visible: HyprlandConfig.hyprShadow
                            anchors.fill: parent
                            anchors.margins: -Math.min(14, HyprlandConfig.hyprShadowRange * 0.16)
                            x: Math.max(-18, Math.min(18, HyprlandConfig.hyprShadowOffsetX * 0.3))
                            y: Math.max(-18, Math.min(18, HyprlandConfig.hyprShadowOffsetY * 0.3))
                            radius: Math.max(4, 24 - (HyprlandConfig.hyprRoundingPower - 2) * 2.2)
                            color: Qt.alpha(
                                HyprlandConfig.hyprShadowColorInactiveEnabled
                                    ? HyprlandConfig.hyprShadowColorInactive
                                    : HyprlandConfig.hyprShadowColorActive,
                                (HyprlandConfig.hyprShadowOpacity / 100) * 0.45
                            )
                        }

                        Rectangle {
                            anchors.fill: parent
                            radius: Math.max(4, 22 - (HyprlandConfig.hyprRoundingPower - 2) * 2.2)
                            opacity: HyprlandConfig.hyprOpacityInactive
                            color: Qt.alpha(Theme.m3_surfaceContainerHigh, HyprlandConfig.hyprBlur ? 0.72 : 0.96)
                            border.color: Qt.alpha(Theme.m3_outlineVariant, 0.45)
                            border.width: 1.5
                            clip: true

                            // طبقة التعتيم (Dim Inactive)
                            Rectangle {
                                anchors.fill: parent
                                color: "#000000"
                                opacity: HyprlandConfig.hyprDimInactive ? HyprlandConfig.hyprDimStrength * 0.75 : 0.0
                                Behavior on opacity { NumberAnimation { duration: 150 } }
                            }

                            Text {
                                anchors.centerIn: parent
                                text: "نافذة غير نشطة"
                                font.pixelSize: 10
                                font.weight: Font.Bold
                                color: Theme.m3_onSurfaceVariant
                            }
                        }
                    }

                    // ── نافذة نشطة (أمامية) ──
                    Item {
                        width: 158; height: 94
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.horizontalCenterOffset: 64
                        anchors.verticalCenterOffset: -4

                        // ظل النافذة النشطة
                        Rectangle {
                            visible: HyprlandConfig.hyprShadow
                            anchors.fill: parent
                            anchors.margins: -Math.min(18, HyprlandConfig.hyprShadowRange * 0.2)
                            x: Math.max(-22, Math.min(22, HyprlandConfig.hyprShadowOffsetX * 0.35))
                            y: Math.max(-22, Math.min(22, HyprlandConfig.hyprShadowOffsetY * 0.35))
                            radius: Math.max(4, 24 - (HyprlandConfig.hyprRoundingPower - 2) * 2.2)
                            color: Qt.alpha(
                                HyprlandConfig.hyprShadowColorActive,
                                (HyprlandConfig.hyprShadowOpacity / 100) * (HyprlandConfig.hyprShadowSharp ? 0.85 : 0.55)
                            )
                        }

                        Rectangle {
                            anchors.fill: parent
                            radius: Math.max(4, 22 - (HyprlandConfig.hyprRoundingPower - 2) * 2.2)
                            opacity: HyprlandConfig.hyprOpacityActive
                            color: Qt.alpha(Theme.m3_surfaceContainerLow, HyprlandConfig.hyprBlur ? 0.68 : 0.96)
                            border.color: Theme.m3_primary
                            border.width: 2
                            clip: true

                            Rectangle {
                                width: parent.width; height: 22
                                color: Qt.alpha(Theme.m3_primary, 0.22)
                                Row {
                                    anchors.left: parent.left; anchors.leftMargin: 10
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: 4
                                    Repeater {
                                        model: 3
                                        delegate: Rectangle {
                                            width: 6; height: 6; radius: 3
                                            color: index === 0 ? Theme.m3_error : (index === 1 ? Theme.m3_tertiary : Theme.m3_primary)
                                        }
                                    }
                                }
                            }

                            Text {
                                anchors.centerIn: parent
                                anchors.verticalCenterOffset: 8
                                text: "نافذة نشطة"
                                font.pixelSize: 11
                                font.weight: Font.Black
                                color: Theme.m3_onSurface
                            }
                        }
                    }
                }

                // ── قوة الانحناء (Rounding Power) ──
                Rectangle {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4; Layout.rightMargin: 4
                    height: 76; radius: 20
                    color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.48)
                    border.color: Qt.alpha(Theme.m3_outlineVariant, 0.28)
                    border.width: 1

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 14; anchors.rightMargin: 14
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
                                Text {
                                    text: "قوة الانحناء (Rounding Power)"
                                    font.pixelSize: 13; font.weight: Font.Bold; color: Theme.m3_onSurface
                                    Layout.fillWidth: true
                                }
                                Rectangle {
                                    height: 22; implicitWidth: _rpVal.implicitWidth + 12; radius: 11
                                    color: Theme.m3_primaryContainer
                                    Text {
                                        id: _rpVal
                                        anchors.centerIn: parent
                                        text: HyprlandConfig.hyprRoundingPower.toFixed(1)
                                        font.pixelSize: 11; font.weight: Font.Black; color: Theme.m3_onPrimaryContainer
                                    }
                                }
                            }
                            StyleSlider {
                                Layout.fillWidth: true; Layout.preferredHeight: 32; size: "s"
                                from: 0; to: 100; stepSize: 1
                                value: (HyprlandConfig.hyprRoundingPower - 2) / 8 * 100
                                showToolTip: false; scrollEnabled: false
                                onUserMoved: function(v) { HyprlandConfig.hyprRoundingPower = parseFloat((2 + v/100*8).toFixed(1)) }
                                onUserReleased: function(v) {
                                    let p = parseFloat((2 + v/100*8).toFixed(1))
                                    HyprlandConfig.hyprRoundingPower = p
                                    tabRoot.controller.hypr("decoration:rounding_power", p)
                                }
                            }
                        }
                    }
                }

                // ── تلميح قوة الانحناء ──
                Rectangle {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4; Layout.rightMargin: 4
                    implicitHeight: rpHintRow.implicitHeight + 14
                    radius: 16
                    color: Qt.alpha(Theme.m3_primaryContainer, 0.35)
                    border.color: Qt.alpha(Theme.m3_primary, 0.22)
                    border.width: 1

                    RowLayout {
                        id: rpHintRow
                        anchors.fill: parent
                        anchors.margins: 9
                        spacing: 8
                        MaterialSymbol { icon: "info"; size: 16; filled: true; color: Theme.m3_primary }
                        Text {
                            text: "القيمة 2.0 تعطي انحناءً دائرياً كلاسيكياً، بينما 10.0 تجعل الزوايا أقرب للمربّع (Squircle)"
                            font.pixelSize: 11; font.weight: Font.Medium; color: Theme.m3_onSurfaceVariant
                            Layout.fillWidth: true; wrapMode: Text.WordWrap
                        }
                    }
                }

                SwitchOption {
                    title: "الحد جزء من النافذة"
                    description: "border_part_of_window — يتحرك الحد مع النافذة نفسها بدل رسمه منفصلاً"
                    icon: "󰆦"
                    checked: HyprlandConfig.hyprBorderPartOfWindow
                    onToggled: function(v) {
                        HyprlandConfig.hyprBorderPartOfWindow = v
                        tabRoot.controller.hypr("decoration:border_part_of_window", v ? "true" : "false")
                    }
                }
            }

            // =================================================================
            // 2) الظل والإزاحة (Shadow & Offset)
            // =================================================================
            ContentCard {
                cardTitle: "الظل والإزاحة"
                cardSubtitle: "إسقاط الظل، انتشاره، لونه، وإزاحته تحت النوافذ"
                cardIcon: "layers"
                cardBadge: HyprlandConfig.hyprShadow ? (HyprlandConfig.hyprShadowRange + "px") : "OFF"
                accentColor: HyprlandConfig.hyprShadow ? Theme.m3_secondary : Theme.m3_outline
                contentSpacing: 10

                SwitchOption {
                    title: "ظل النوافذ"
                    description: "decoration:shadow:enabled — إضافة ظل واقعي أسفل النوافذ"
                    icon: "󰁅"
                    checked: HyprlandConfig.hyprShadow
                    onToggled: function(v) {
                        HyprlandConfig.hyprShadow = v
                        tabRoot.controller.hypr("decoration:shadow:enabled", v ? "true" : "false")
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 10
                    opacity: HyprlandConfig.hyprShadow ? 1.0 : 0.38
                    Behavior on opacity { NumberAnimation { duration: Appearance.normal } }

                    // ── نطاق الظل + شفافية الظل (شبكة ثنائية) ──
                    GridLayout {
                        Layout.fillWidth: true
                        Layout.leftMargin: 4; Layout.rightMargin: 4
                        columns: 2
                        columnSpacing: 8
                        rowSpacing: 8

                        // نطاق الظل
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
                                    MaterialSymbol { icon: "blur_circular"; size: 16; color: Theme.m3_secondary }
                                    Text { text: "نطاق الظل"; font.pixelSize: 12; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.fillWidth: true; elide: Text.ElideRight }
                                    Rectangle {
                                        height: 20; implicitWidth: _srVal.implicitWidth + 10; radius: 10
                                        color: Qt.alpha(Theme.m3_secondary, 0.16)
                                        Text { id: _srVal; anchors.centerIn: parent; text: HyprlandConfig.hyprShadowRange + "px"; font.pixelSize: 10; font.weight: Font.Black; color: Theme.m3_secondary }
                                    }
                                }
                                StyleSlider {
                                    Layout.fillWidth: true; Layout.preferredHeight: 32; size: "s"
                                    from: 0; to: 100; stepSize: 1
                                    value: (HyprlandConfig.hyprShadowRange - 4) / 96 * 100
                                    enabled: HyprlandConfig.hyprShadow
                                    showToolTip: false; scrollEnabled: false
                                    onUserMoved: function(v) { HyprlandConfig.hyprShadowRange = Math.round(4 + v/100*96) }
                                    onUserReleased: function(v) {
                                        let r = Math.round(4 + v/100*96)
                                        HyprlandConfig.hyprShadowRange = r
                                        tabRoot.controller.hypr("decoration:shadow:range", r)
                                    }
                                }
                            }
                        }

                        // شفافية الظل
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
                                    MaterialSymbol { icon: "opacity"; size: 16; color: Theme.m3_secondary }
                                    Text { text: "شفافية الظل"; font.pixelSize: 12; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.fillWidth: true; elide: Text.ElideRight }
                                    Rectangle {
                                        height: 20; implicitWidth: _soVal.implicitWidth + 10; radius: 10
                                        color: Qt.alpha(Theme.m3_secondary, 0.16)
                                        Text { id: _soVal; anchors.centerIn: parent; text: HyprlandConfig.hyprShadowOpacity + "%"; font.pixelSize: 10; font.weight: Font.Black; color: Theme.m3_secondary }
                                    }
                                }
                                StyleSlider {
                                    Layout.fillWidth: true; Layout.preferredHeight: 32; size: "s"
                                    from: 0; to: 100; stepSize: 1
                                    value: HyprlandConfig.hyprShadowOpacity
                                    enabled: HyprlandConfig.hyprShadow
                                    showToolTip: false; scrollEnabled: false
                                    onUserMoved: function(v) { HyprlandConfig.hyprShadowOpacity = Math.round(v) }
                                    onUserReleased: function(v) {
                                        let o = Math.round(v)
                                        HyprlandConfig.hyprShadowOpacity = o
                                        tabRoot.controller.hypr("decoration:shadow:color", tabRoot.hexToHyprRgba(HyprlandConfig.hyprShadowColorActive, o / 100))
                                    }
                                }
                            }
                        }

                        // الإزاحة الأفقية X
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
                                    MaterialSymbol { icon: "swap_horiz"; size: 16; color: Theme.m3_secondary }
                                    Text { text: "إزاحة أفقية X"; font.pixelSize: 12; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.fillWidth: true; elide: Text.ElideRight }
                                    Rectangle {
                                        height: 20; implicitWidth: _sxVal.implicitWidth + 10; radius: 10
                                        color: Qt.alpha(Theme.m3_secondary, 0.16)
                                        Text { id: _sxVal; anchors.centerIn: parent; text: HyprlandConfig.hyprShadowOffsetX + "px"; font.pixelSize: 10; font.weight: Font.Black; color: Theme.m3_secondary }
                                    }
                                }
                                StyleSlider {
                                    Layout.fillWidth: true; Layout.preferredHeight: 32; size: "s"
                                    from: 0; to: 100; stepSize: 1
                                    value: (HyprlandConfig.hyprShadowOffsetX + 60) / 120 * 100
                                    enabled: HyprlandConfig.hyprShadow
                                    showToolTip: false; scrollEnabled: false
                                    onUserMoved: function(v) { HyprlandConfig.hyprShadowOffsetX = Math.round(v/100*120 - 60) }
                                    onUserReleased: function(v) {
                                        let x = Math.round(v/100*120 - 60)
                                        HyprlandConfig.hyprShadowOffsetX = x
                                        tabRoot.controller.hypr("decoration:shadow:offset", x + " " + HyprlandConfig.hyprShadowOffsetY)
                                    }
                                }
                            }
                        }

                        // الإزاحة الرأسية Y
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
                                    MaterialSymbol { icon: "swap_vert"; size: 16; color: Theme.m3_secondary }
                                    Text { text: "إزاحة رأسية Y"; font.pixelSize: 12; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.fillWidth: true; elide: Text.ElideRight }
                                    Rectangle {
                                        height: 20; implicitWidth: _syVal.implicitWidth + 10; radius: 10
                                        color: Qt.alpha(Theme.m3_secondary, 0.16)
                                        Text { id: _syVal; anchors.centerIn: parent; text: HyprlandConfig.hyprShadowOffsetY + "px"; font.pixelSize: 10; font.weight: Font.Black; color: Theme.m3_secondary }
                                    }
                                }
                                StyleSlider {
                                    Layout.fillWidth: true; Layout.preferredHeight: 32; size: "s"
                                    from: 0; to: 100; stepSize: 1
                                    value: (HyprlandConfig.hyprShadowOffsetY + 60) / 120 * 100
                                    enabled: HyprlandConfig.hyprShadow
                                    showToolTip: false; scrollEnabled: false
                                    onUserMoved: function(v) { HyprlandConfig.hyprShadowOffsetY = Math.round(v/100*120 - 60) }
                                    onUserReleased: function(v) {
                                        let y = Math.round(v/100*120 - 60)
                                        HyprlandConfig.hyprShadowOffsetY = y
                                        tabRoot.controller.hypr("decoration:shadow:offset", HyprlandConfig.hyprShadowOffsetX + " " + y)
                                    }
                                }
                            }
                        }
                    }

                    // ── قوة التشتت (Segmented Expressive Cards) ──
                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.leftMargin: 4; Layout.rightMargin: 4
                        spacing: 6

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8
                            MaterialSymbol { icon: "gradient"; size: 17; color: Theme.m3_secondary }
                            Text { text: "قوة التشتت (Render Power)"; font.pixelSize: 13; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.fillWidth: true }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8
                            Repeater {
                                model: [
                                    { label: "خفيف جداً", val: 1 },
                                    { label: "خفيف",      val: 2 },
                                    { label: "متوسط",     val: 3 },
                                    { label: "قوي",       val: 4 }
                                ]
                                delegate: Rectangle {
                                    required property var modelData
                                    readonly property bool sel: HyprlandConfig.hyprShadowRenderPower === modelData.val

                                    Layout.fillWidth: true
                                    Layout.preferredWidth: 1
                                    height: 48
                                    radius: rpMouse.containsPress ? 12 : (sel ? 18 : 14)
                                    color: sel ? Theme.m3_secondaryContainer
                                               : (rpMouse.containsMouse ? Qt.alpha(Theme.m3_surfaceContainerHighest, 0.78)
                                                                        : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.5))
                                    border.color: sel ? Theme.m3_secondary : Qt.alpha(Theme.m3_outlineVariant, 0.28)
                                    border.width: sel ? 1.5 : 1
                                    scale: rpMouse.containsPress ? 0.96 : 1.0

                                    Behavior on color        { ColorAnimation  { duration: 160 } }
                                    Behavior on border.color { ColorAnimation  { duration: 160 } }
                                    Behavior on radius       { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                                    Behavior on scale        { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                                    ColumnLayout {
                                        anchors.centerIn: parent
                                        spacing: 1
                                        Text {
                                            Layout.alignment: Qt.AlignHCenter
                                            text: String(modelData.val)
                                            font.pixelSize: 12; font.weight: Font.Black
                                            color: sel ? Theme.m3_onSecondaryContainer : Theme.m3_secondary
                                        }
                                        Text {
                                            Layout.alignment: Qt.AlignHCenter
                                            text: modelData.label
                                            font.pixelSize: 10; font.weight: sel ? Font.Bold : Font.Medium
                                            color: sel ? Theme.m3_onSecondaryContainer : Theme.m3_onSurfaceVariant
                                        }
                                    }

                                    MouseArea {
                                        id: rpMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        enabled: HyprlandConfig.hyprShadow
                                        onClicked: {
                                            HyprlandConfig.hyprShadowRenderPower = modelData.val
                                            tabRoot.controller.hypr("decoration:shadow:render_power", modelData.val)
                                        }
                                    }
                                }
                            }
                        }
                    }

                    SwitchOption {
                        title: "ظل حادّ (Sharp)"
                        description: "shadow:sharp — حواف ظل حادة بدون تدرّج ناعم"
                        icon: "󰐒"
                        checked: HyprlandConfig.hyprShadowSharp
                        enabled: HyprlandConfig.hyprShadow
                        onToggled: function(v) {
                            HyprlandConfig.hyprShadowSharp = v
                            tabRoot.controller.hypr("decoration:shadow:sharp", v ? "true" : "false")
                        }
                    }

                    // ── لون الظل النشط وغير النشط ──
                    ExpandableCard {
                        Layout.leftMargin: 4
                        Layout.rightMargin: 4
                        headerIcon: "󰏘"
                        headerTitle: "تخصيص ألوان الظل"
                        headerSubtitle: HyprlandConfig.hyprShadowColorActive + (HyprlandConfig.hyprShadowColorInactiveEnabled ? (" · غير نشط: " + HyprlandConfig.hyprShadowColorInactive) : "")

                        Item { height: 4 }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 10

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 10

                                Rectangle {
                                    width: 42; height: 42; radius: 14
                                    color: HyprlandConfig.hyprShadowColorActive
                                    border.color: Qt.alpha(Theme.m3_outline, 0.45)
                                    border.width: 1.5
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 6
                                    Repeater {
                                        model: [
                                            { label: "تلقائي", val: "auto"   },
                                            { label: "جاهزة",  val: "preset" },
                                            { label: "مخصّص",  val: "custom" }
                                        ]
                                        delegate: Rectangle {
                                            required property var modelData
                                            readonly property bool sel: tabRoot.shadowColorMode === modelData.val
                                            Layout.fillWidth: true
                                            height: 42
                                            radius: smM.containsPress ? 11 : (sel ? 16 : 13)
                                            color: sel ? Theme.m3_secondaryContainer
                                                       : (smM.containsMouse ? Qt.alpha(Theme.m3_surfaceContainerHighest, 0.78)
                                                                            : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.5))
                                            border.color: sel ? Theme.m3_secondary : Qt.alpha(Theme.m3_outlineVariant, 0.28)
                                            border.width: sel ? 1.5 : 1

                                            Behavior on color  { ColorAnimation  { duration: 150 } }
                                            Behavior on radius { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }

                                            Text {
                                                anchors.centerIn: parent
                                                text: modelData.label
                                                font.pixelSize: 12; font.weight: sel ? Font.Black : Font.DemiBold
                                                color: sel ? Theme.m3_onSecondaryContainer : Theme.m3_onSurfaceVariant
                                            }
                                            MouseArea {
                                                id: smM
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                enabled: HyprlandConfig.hyprShadow
                                                onClicked: {
                                                    tabRoot.shadowColorMode = modelData.val
                                                    if (modelData.val === "auto") tabRoot.applyShadowColor("#1a1a1a")
                                                    else if (modelData.val === "custom") {
                                                        tabRoot.colorPickerTarget = "shadow"
                                                        colorPicker.openWith(Qt.color(HyprlandConfig.hyprShadowColorActive))
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }
                            }

                            Flow {
                                visible: tabRoot.shadowColorMode === "preset"
                                Layout.fillWidth: true
                                spacing: 8
                                Repeater {
                                    model: tabRoot.shadowPresets
                                    delegate: Rectangle {
                                        required property var modelData
                                        readonly property bool sel: HyprlandConfig.hyprShadowColorActive.toLowerCase() === modelData
                                        width: 34; height: 34; radius: 11
                                        color: modelData
                                        border.color: sel ? Theme.m3_secondary : Qt.alpha(Theme.m3_outline, 0.35)
                                        border.width: sel ? 2.5 : 1
                                        MouseArea {
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: tabRoot.applyShadowColor(modelData)
                                        }
                                    }
                                }
                            }

                            SwitchOption {
                                title: "لون مختلف للظل غير النشط"
                                description: "shadow:color_inactive — تمييز ظل النوافذ الخلفية"
                                icon: "󰂶"
                                checked: HyprlandConfig.hyprShadowColorInactiveEnabled
                                enabled: HyprlandConfig.hyprShadow
                                onToggled: function(v) {
                                    HyprlandConfig.hyprShadowColorInactiveEnabled = v
                                    if (v) tabRoot.controller.hypr("decoration:shadow:color_inactive", tabRoot.hexToHyprRgba(HyprlandConfig.hyprShadowColorInactive, HyprlandConfig.hyprShadowOpacity / 100))
                                }
                            }

                            RowLayout {
                                visible: HyprlandConfig.hyprShadowColorInactiveEnabled
                                Layout.fillWidth: true
                                spacing: 8

                                Rectangle {
                                    width: 36; height: 36; radius: 11
                                    color: tabRoot.isValidHex(shadowInactiveField.text) ? shadowInactiveField.text : "transparent"
                                    border.color: Qt.alpha(Theme.m3_outline, 0.45); border.width: 1
                                }

                                M3TextField {
                                    id: shadowInactiveField
                                    Layout.fillWidth: true
                                    placeholderText: "#RRGGBB"
                                    text: HyprlandConfig.hyprShadowColorInactive
                                    onEditingFinished: {
                                        if (!tabRoot.isValidHex(text)) return
                                        HyprlandConfig.hyprShadowColorInactive = text
                                        tabRoot.controller.hypr("decoration:shadow:color_inactive", tabRoot.hexToHyprRgba(text, HyprlandConfig.hyprShadowOpacity / 100))
                                    }
                                }

                                Rectangle {
                                    height: 36; radius: 18
                                    width: pickBtnRow.implicitWidth + 20
                                    color: shadowInactivePickM.containsMouse ? Theme.m3_secondary : Theme.m3_secondaryContainer
                                    Behavior on color { ColorAnimation { duration: Appearance.fast } }

                                    RowLayout {
                                        id: pickBtnRow
                                        anchors.centerIn: parent
                                        spacing: 5
                                        MaterialSymbol {
                                            icon: "palette"
                                            size: 16
                                            color: shadowInactivePickM.containsMouse ? Theme.m3_onSecondary : Theme.m3_onSecondaryContainer
                                        }
                                        Text {
                                            text: "اختيار"
                                            font.pixelSize: 11; font.weight: Font.Black
                                            color: shadowInactivePickM.containsMouse ? Theme.m3_onSecondary : Theme.m3_onSecondaryContainer
                                        }
                                    }
                                    MouseArea {
                                        id: shadowInactivePickM
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            tabRoot.colorPickerTarget = "shadowInactive"
                                            colorPicker.openWith(Qt.color(HyprlandConfig.hyprShadowColorInactive))
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // =================================================================
            // 3) الضبابية الزجاجية (Blur Studio)
            // =================================================================
            ContentCard {
                cardTitle: "الضبابية الزجاجية"
                cardSubtitle: "تأثير الزجاج المصنفر خلف النوافذ الشفافة والقوائم المنبثقة"
                cardIcon: "blur_on"
                cardBadge: HyprlandConfig.hyprBlur ? (HyprlandConfig.hyprBlurSize + "px · " + HyprlandConfig.hyprBlurPasses + "×") : "OFF"
                accentColor: HyprlandConfig.hyprBlur ? Theme.m3_tertiary : Theme.m3_outline
                contentSpacing: 10

                SwitchOption {
                    title: "تفعيل الضبابية (Blur)"
                    description: "decoration:blur:enabled — تأثير زجاجي خلف النوافذ الشفافة"
                    icon: "󰹞"
                    checked: HyprlandConfig.hyprBlur
                    onToggled: function(v) {
                        HyprlandConfig.hyprBlur = v
                        tabRoot.controller.hypr("decoration:blur:enabled", v ? "true" : "false")
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 10
                    opacity: HyprlandConfig.hyprBlur ? 1.0 : 0.38
                    Behavior on opacity { NumberAnimation { duration: Appearance.normal } }

                    // ── حجم الضبابية ──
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
                                MaterialSymbol { anchors.centerIn: parent; icon: "blur_medium"; size: 19; filled: true; color: Theme.m3_tertiary }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 4
                                RowLayout {
                                    Layout.fillWidth: true
                                    Text { text: "نصف قطر الضبابية (Size)"; font.pixelSize: 13; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.fillWidth: true }
                                    Rectangle {
                                        height: 22; implicitWidth: _bsVal.implicitWidth + 12; radius: 11
                                        color: Theme.m3_tertiaryContainer
                                        Text { id: _bsVal; anchors.centerIn: parent; text: HyprlandConfig.hyprBlurSize + "px"; font.pixelSize: 11; font.weight: Font.Black; color: Theme.m3_onTertiaryContainer }
                                    }
                                }
                                StyleSlider {
                                    Layout.fillWidth: true; Layout.preferredHeight: 32; size: "s"
                                    from: 0; to: 100; stepSize: 1
                                    value: (HyprlandConfig.hyprBlurSize - 1) / 19 * 100
                                    enabled: HyprlandConfig.hyprBlur
                                    showToolTip: false; scrollEnabled: false
                                    onUserMoved: function(v) { HyprlandConfig.hyprBlurSize = Math.max(1, Math.round(1 + v/100*19)) }
                                    onUserReleased: function(v) {
                                        let s = Math.max(1, Math.round(1 + v/100*19))
                                        HyprlandConfig.hyprBlurSize = s
                                        tabRoot.controller.hypr("decoration:blur:size", s)
                                    }
                                }
                            }
                        }
                    }

                    // ── عدد التمريرات (Segmented Cards) ──
                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.leftMargin: 4; Layout.rightMargin: 4
                        spacing: 6

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8
                            MaterialSymbol { icon: "layers"; size: 17; color: Theme.m3_tertiary }
                            Text { text: "عدد التمريرات (الجودة)"; font.pixelSize: 13; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.fillWidth: true }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8
                            Repeater {
                                model: [
                                    { label: "سريع",   val: 1 },
                                    { label: "متوازن", val: 2 },
                                    { label: "جيد",    val: 3 },
                                    { label: "فائق",   val: 4 }
                                ]
                                delegate: Rectangle {
                                    required property var modelData
                                    readonly property bool sel: HyprlandConfig.hyprBlurPasses === modelData.val

                                    Layout.fillWidth: true
                                    Layout.preferredWidth: 1
                                    height: 48
                                    radius: bpMouse.containsPress ? 12 : (sel ? 18 : 14)
                                    color: sel ? Theme.m3_tertiaryContainer
                                               : (bpMouse.containsMouse ? Qt.alpha(Theme.m3_surfaceContainerHighest, 0.78)
                                                                        : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.5))
                                    border.color: sel ? Theme.m3_tertiary : Qt.alpha(Theme.m3_outlineVariant, 0.28)
                                    border.width: sel ? 1.5 : 1
                                    scale: bpMouse.containsPress ? 0.96 : 1.0

                                    Behavior on color        { ColorAnimation  { duration: 160 } }
                                    Behavior on border.color { ColorAnimation  { duration: 160 } }
                                    Behavior on radius       { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                                    Behavior on scale        { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                                    ColumnLayout {
                                        anchors.centerIn: parent
                                        spacing: 1
                                        Text {
                                            Layout.alignment: Qt.AlignHCenter
                                            text: modelData.val + "×"
                                            font.pixelSize: 12; font.weight: Font.Black
                                            color: sel ? Theme.m3_onTertiaryContainer : Theme.m3_tertiary
                                        }
                                        Text {
                                            Layout.alignment: Qt.AlignHCenter
                                            text: modelData.label
                                            font.pixelSize: 10; font.weight: sel ? Font.Bold : Font.Medium
                                            color: sel ? Theme.m3_onTertiaryContainer : Theme.m3_onSurfaceVariant
                                        }
                                    }

                                    MouseArea {
                                        id: bpMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        enabled: HyprlandConfig.hyprBlur
                                        onClicked: {
                                            HyprlandConfig.hyprBlurPasses = modelData.val
                                            tabRoot.controller.hypr("decoration:blur:passes", modelData.val)
                                        }
                                    }
                                }
                            }
                        }
                    }

                    SwitchOption {
                        title: "تحسينات الضبابية للخلفية"
                        description: "blur:new_optimizations — تسريع ضبابية خلفية سطح المكتب"
                        icon: "󰸉"
                        checked: HyprlandConfig.hyprBlurWallpaper
                        enabled: HyprlandConfig.hyprBlur
                        onToggled: function(v) {
                            HyprlandConfig.hyprBlurWallpaper = v
                            tabRoot.controller.hypr("decoration:blur:new_optimizations", v ? "true" : "false")
                        }
                    }

                    // ── ضبط بصري متقدم (شبكة ثنائية) ──
                    ExpandableCard {
                        Layout.leftMargin: 4
                        Layout.rightMargin: 4
                        headerIcon: "󰈈"
                        headerTitle: "معايرة الألوان والتشويش"
                        headerSubtitle: "تباين · سطوع · تشبّع · تشويش"

                        Item { height: 4 }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            GridLayout {
                                Layout.fillWidth: true
                                columns: 2
                                columnSpacing: 8
                                rowSpacing: 8

                                // التباين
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
                                            MaterialSymbol { icon: "contrast"; size: 16; color: Theme.m3_tertiary }
                                            Text { text: "التباين"; font.pixelSize: 12; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.fillWidth: true; elide: Text.ElideRight }
                                            Rectangle {
                                                height: 20; implicitWidth: _bcVal.implicitWidth + 10; radius: 10
                                                color: Qt.alpha(Theme.m3_tertiary, 0.16)
                                                Text { id: _bcVal; anchors.centerIn: parent; text: HyprlandConfig.hyprBlurContrast.toFixed(2); font.pixelSize: 10; font.weight: Font.Black; color: Theme.m3_tertiary }
                                            }
                                        }
                                        StyleSlider {
                                            Layout.fillWidth: true; Layout.preferredHeight: 32; size: "s"
                                            from: 0; to: 100; stepSize: 1
                                            value: HyprlandConfig.hyprBlurContrast / 2 * 100
                                            enabled: HyprlandConfig.hyprBlur
                                            showToolTip: false; scrollEnabled: false
                                            onUserMoved: function(v) { HyprlandConfig.hyprBlurContrast = parseFloat((v/100*2).toFixed(4)) }
                                            onUserReleased: function(v) {
                                                let c = parseFloat((v/100*2).toFixed(4))
                                                HyprlandConfig.hyprBlurContrast = c
                                                tabRoot.controller.hypr("decoration:blur:contrast", c)
                                            }
                                        }
                                    }
                                }

                                // السطوع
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
                                            MaterialSymbol { icon: "brightness_6"; size: 16; color: Theme.m3_tertiary }
                                            Text { text: "السطوع"; font.pixelSize: 12; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.fillWidth: true; elide: Text.ElideRight }
                                            Rectangle {
                                                height: 20; implicitWidth: _bbVal.implicitWidth + 10; radius: 10
                                                color: Qt.alpha(Theme.m3_tertiary, 0.16)
                                                Text { id: _bbVal; anchors.centerIn: parent; text: HyprlandConfig.hyprBlurBrightness.toFixed(2); font.pixelSize: 10; font.weight: Font.Black; color: Theme.m3_tertiary }
                                            }
                                        }
                                        StyleSlider {
                                            Layout.fillWidth: true; Layout.preferredHeight: 32; size: "s"
                                            from: 0; to: 100; stepSize: 1
                                            value: HyprlandConfig.hyprBlurBrightness / 2 * 100
                                            enabled: HyprlandConfig.hyprBlur
                                            showToolTip: false; scrollEnabled: false
                                            onUserMoved: function(v) { HyprlandConfig.hyprBlurBrightness = parseFloat((v/100*2).toFixed(4)) }
                                            onUserReleased: function(v) {
                                                let b = parseFloat((v/100*2).toFixed(4))
                                                HyprlandConfig.hyprBlurBrightness = b
                                                tabRoot.controller.hypr("decoration:blur:brightness", b)
                                            }
                                        }
                                    }
                                }

                                // التشبّع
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
                                            MaterialSymbol { icon: "palette"; size: 16; color: Theme.m3_tertiary }
                                            Text { text: "التشبّع"; font.pixelSize: 12; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.fillWidth: true; elide: Text.ElideRight }
                                            Rectangle {
                                                height: 20; implicitWidth: _bvVal.implicitWidth + 10; radius: 10
                                                color: Qt.alpha(Theme.m3_tertiary, 0.16)
                                                Text { id: _bvVal; anchors.centerIn: parent; text: HyprlandConfig.hyprBlurVibrancy.toFixed(2); font.pixelSize: 10; font.weight: Font.Black; color: Theme.m3_tertiary }
                                            }
                                        }
                                        StyleSlider {
                                            Layout.fillWidth: true; Layout.preferredHeight: 32; size: "s"
                                            from: 0; to: 100; stepSize: 1
                                            value: HyprlandConfig.hyprBlurVibrancy * 100
                                            enabled: HyprlandConfig.hyprBlur
                                            showToolTip: false; scrollEnabled: false
                                            onUserMoved: function(v) { HyprlandConfig.hyprBlurVibrancy = parseFloat((v/100).toFixed(4)) }
                                            onUserReleased: function(v) {
                                                let vb = parseFloat((v/100).toFixed(4))
                                                HyprlandConfig.hyprBlurVibrancy = vb
                                                tabRoot.controller.hypr("decoration:blur:vibrancy", vb)
                                            }
                                        }
                                    }
                                }

                                // تشبّع المناطق الداكنة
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
                                            MaterialSymbol { icon: "dark_mode"; size: 16; color: Theme.m3_tertiary }
                                            Text { text: "تشبّع الداكن"; font.pixelSize: 12; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.fillWidth: true; elide: Text.ElideRight }
                                            Rectangle {
                                                height: 20; implicitWidth: _bvdVal.implicitWidth + 10; radius: 10
                                                color: Qt.alpha(Theme.m3_tertiary, 0.16)
                                                Text { id: _bvdVal; anchors.centerIn: parent; text: HyprlandConfig.hyprBlurVibrancyDarkness.toFixed(2); font.pixelSize: 10; font.weight: Font.Black; color: Theme.m3_tertiary }
                                            }
                                        }
                                        StyleSlider {
                                            Layout.fillWidth: true; Layout.preferredHeight: 32; size: "s"
                                            from: 0; to: 100; stepSize: 1
                                            value: HyprlandConfig.hyprBlurVibrancyDarkness * 100
                                            enabled: HyprlandConfig.hyprBlur
                                            showToolTip: false; scrollEnabled: false
                                            onUserMoved: function(v) { HyprlandConfig.hyprBlurVibrancyDarkness = parseFloat((v/100).toFixed(4)) }
                                            onUserReleased: function(v) {
                                                let vd = parseFloat((v/100).toFixed(4))
                                                HyprlandConfig.hyprBlurVibrancyDarkness = vd
                                                tabRoot.controller.hypr("decoration:blur:vibrancy_darkness", vd)
                                            }
                                        }
                                    }
                                }
                            }

                            // التشويش (Noise)
                            Rectangle {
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
                                        MaterialSymbol { anchors.centerIn: parent; icon: "grain"; size: 18; color: Theme.m3_tertiary }
                                    }

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 4
                                        RowLayout {
                                            Layout.fillWidth: true
                                            Text { text: "التشويش الحبيبي (Noise)"; font.pixelSize: 13; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.fillWidth: true }
                                            Rectangle {
                                                height: 22; implicitWidth: _bnVal.implicitWidth + 12; radius: 11
                                                color: Theme.m3_tertiaryContainer
                                                Text { id: _bnVal; anchors.centerIn: parent; text: HyprlandConfig.hyprBlurNoise.toFixed(4); font.pixelSize: 11; font.weight: Font.Black; color: Theme.m3_onTertiaryContainer }
                                            }
                                        }
                                        StyleSlider {
                                            Layout.fillWidth: true; Layout.preferredHeight: 32; size: "s"
                                            from: 0; to: 100; stepSize: 1
                                            value: HyprlandConfig.hyprBlurNoise * 100
                                            enabled: HyprlandConfig.hyprBlur
                                            showToolTip: false; scrollEnabled: false
                                            onUserMoved: function(v) { HyprlandConfig.hyprBlurNoise = parseFloat((v/100).toFixed(4)) }
                                            onUserReleased: function(v) {
                                                let n = parseFloat((v/100).toFixed(4))
                                                HyprlandConfig.hyprBlurNoise = n
                                                tabRoot.controller.hypr("decoration:blur:noise", n)
                                            }
                                        }
                                    }
                                }
                            }

                            SwitchOption {
                                title: "تجاهل التداخل (Xray)"
                                description: "blur:xray — تجاهل النوافذ المرصوفة في ضبابية النوافذ العائمة"
                                icon: "󰈈"
                                checked: HyprlandConfig.hyprBlurXray
                                enabled: HyprlandConfig.hyprBlur
                                onToggled: function(v) {
                                    HyprlandConfig.hyprBlurXray = v
                                    tabRoot.controller.hypr("decoration:blur:xray", v ? "true" : "false")
                                }
                            }

                            SwitchOption {
                                title: "تجاهل الشفافية في الضبابية"
                                description: "blur:ignore_opacity"
                                icon: "󰂵"
                                checked: HyprlandConfig.hyprBlurIgnoreOpacity
                                enabled: HyprlandConfig.hyprBlur
                                onToggled: function(v) {
                                    HyprlandConfig.hyprBlurIgnoreOpacity = v
                                    tabRoot.controller.hypr("decoration:blur:ignore_opacity", v ? "true" : "false")
                                }
                            }

                            SwitchOption {
                                title: "ضبابية مساحة العمل الخاصة"
                                description: "blur:special — مكلف على الأداء (Special Workspace)"
                                icon: "󰸉"
                                checked: HyprlandConfig.hyprBlurSpecial
                                enabled: HyprlandConfig.hyprBlur
                                onToggled: function(v) {
                                    HyprlandConfig.hyprBlurSpecial = v
                                    tabRoot.controller.hypr("decoration:blur:special", v ? "true" : "false")
                                }
                            }
                        }
                    }

                    // ── ضبابية القوائم المنبثقة وطرق الإدخال ──
                    ExpandableCard {
                        Layout.leftMargin: 4
                        Layout.rightMargin: 4
                        headerIcon: "󰆈"
                        headerTitle: "ضبابية القوائم المنبثقة"
                        headerSubtitle: HyprlandConfig.hyprBlurPopups ? "مفعّلة" : "معطّلة"

                        Item { height: 4 }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 10

                            SwitchOption {
                                title: "تفعيل ضبابية القوائم (Popups)"
                                description: "blur:popups — قوائم الزر الأيمن والنوافذ المنبثقة"
                                icon: "󰆈"
                                checked: HyprlandConfig.hyprBlurPopups
                                enabled: HyprlandConfig.hyprBlur
                                onToggled: function(v) {
                                    HyprlandConfig.hyprBlurPopups = v
                                    tabRoot.controller.hypr("decoration:blur:popups", v ? "true" : "false")
                                }
                            }

                            Rectangle {
                                Layout.fillWidth: true
                                height: 68; radius: 20
                                color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.48)
                                border.color: Qt.alpha(Theme.m3_outlineVariant, 0.28); border.width: 1
                                opacity: HyprlandConfig.hyprBlurPopups ? 1.0 : 0.45

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 14; anchors.rightMargin: 14
                                    spacing: 12

                                    Rectangle {
                                        width: 36; height: 36; radius: 12
                                        color: Qt.alpha(Theme.m3_tertiary, 0.14)
                                        MaterialSymbol { anchors.centerIn: parent; icon: "filter_tilt_shift"; size: 18; color: Theme.m3_tertiary }
                                    }

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 4
                                        RowLayout {
                                            Layout.fillWidth: true
                                            Text { text: "تجاهل الشفافية أسفل القيمة"; font.pixelSize: 13; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.fillWidth: true }
                                            Rectangle {
                                                height: 22; implicitWidth: _piaVal.implicitWidth + 12; radius: 11
                                                color: Theme.m3_tertiaryContainer
                                                Text { id: _piaVal; anchors.centerIn: parent; text: Math.round(HyprlandConfig.hyprBlurPopupsIgnoreAlpha * 100) + "%"; font.pixelSize: 11; font.weight: Font.Black; color: Theme.m3_onTertiaryContainer }
                                            }
                                        }
                                        StyleSlider {
                                            Layout.fillWidth: true; Layout.preferredHeight: 32; size: "s"
                                            from: 0; to: 100; stepSize: 1
                                            value: HyprlandConfig.hyprBlurPopupsIgnoreAlpha * 100
                                            enabled: HyprlandConfig.hyprBlur && HyprlandConfig.hyprBlurPopups
                                            showToolTip: false; scrollEnabled: false
                                            onUserMoved: function(v) { HyprlandConfig.hyprBlurPopupsIgnoreAlpha = parseFloat((v/100).toFixed(2)) }
                                            onUserReleased: function(v) {
                                                let a = parseFloat((v/100).toFixed(2))
                                                HyprlandConfig.hyprBlurPopupsIgnoreAlpha = a
                                                tabRoot.controller.hypr("decoration:blur:popups_ignorealpha", a)
                                            }
                                        }
                                    }
                                }
                            }

                            SwitchOption {
                                title: "ضبابية طرق الإدخال (IME)"
                                description: "blur:input_methods — لوحات المفاتيح الافتراضية ومحررات اللغات"
                                icon: "󰥻"
                                checked: HyprlandConfig.hyprBlurInputMethods
                                enabled: HyprlandConfig.hyprBlur
                                onToggled: function(v) {
                                    HyprlandConfig.hyprBlurInputMethods = v
                                    tabRoot.controller.hypr("decoration:blur:input_methods", v ? "true" : "false")
                                }
                            }
                        }
                    }
                }
            }

            // =================================================================
            // 4) الشفافية (Opacity)
            // =================================================================
            ContentCard {
                cardTitle: "الشفافية"
                cardSubtitle: "التحكم في شفافية النوافذ النشطة، الخلفية، وملء الشاشة"
                cardIcon: "opacity"
                cardBadge: Math.round(HyprlandConfig.hyprOpacityActive * 100) + "% / " + Math.round(HyprlandConfig.hyprOpacityInactive * 100) + "%"
                accentColor: Theme.m3_primary
                contentSpacing: 8

                // ── شبكة ثنائية: النشطة + غير النشطة ──
                GridLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4; Layout.rightMargin: 4
                    columns: 2
                    columnSpacing: 8
                    rowSpacing: 8

                    // النافذة النشطة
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
                                MaterialSymbol { icon: "visibility"; size: 16; color: Theme.m3_primary }
                                Text { text: "النافذة النشطة"; font.pixelSize: 12; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.fillWidth: true; elide: Text.ElideRight }
                                Rectangle {
                                    height: 20; implicitWidth: _oaVal.implicitWidth + 10; radius: 10
                                    color: Qt.alpha(Theme.m3_primary, 0.16)
                                    Text { id: _oaVal; anchors.centerIn: parent; text: Math.round(HyprlandConfig.hyprOpacityActive * 100) + "%"; font.pixelSize: 10; font.weight: Font.Black; color: Theme.m3_primary }
                                }
                            }
                            StyleSlider {
                                Layout.fillWidth: true; Layout.preferredHeight: 32; size: "s"
                                from: 0; to: 100; stepSize: 1
                                value: HyprlandConfig.hyprOpacityActive * 100
                                showToolTip: false; scrollEnabled: false
                                onUserMoved: function(v) { HyprlandConfig.hyprOpacityActive = v/100 }
                                onUserReleased: function(v) {
                                    HyprlandConfig.hyprOpacityActive = v/100
                                    tabRoot.controller.hypr("decoration:active_opacity", (v/100).toFixed(2))
                                }
                            }
                        }
                    }

                    // النافذة غير النشطة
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
                                MaterialSymbol { icon: "visibility_off"; size: 16; color: Theme.m3_secondary }
                                Text { text: "غير النشطة"; font.pixelSize: 12; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.fillWidth: true; elide: Text.ElideRight }
                                Rectangle {
                                    height: 20; implicitWidth: _oiVal.implicitWidth + 10; radius: 10
                                    color: Qt.alpha(Theme.m3_secondary, 0.16)
                                    Text { id: _oiVal; anchors.centerIn: parent; text: Math.round(HyprlandConfig.hyprOpacityInactive * 100) + "%"; font.pixelSize: 10; font.weight: Font.Black; color: Theme.m3_secondary }
                                }
                            }
                            StyleSlider {
                                Layout.fillWidth: true; Layout.preferredHeight: 32; size: "s"
                                from: 0; to: 100; stepSize: 1
                                value: HyprlandConfig.hyprOpacityInactive * 100
                                showToolTip: false; scrollEnabled: false
                                onUserMoved: function(v) { HyprlandConfig.hyprOpacityInactive = v/100 }
                                onUserReleased: function(v) {
                                    HyprlandConfig.hyprOpacityInactive = v/100
                                    tabRoot.controller.hypr("decoration:inactive_opacity", (v/100).toFixed(2))
                                }
                            }
                        }
                    }
                }

                // ── شفافية ملء الشاشة ──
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
                            MaterialSymbol { anchors.centerIn: parent; icon: "fullscreen"; size: 19; filled: true; color: Theme.m3_tertiary }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 4
                            RowLayout {
                                Layout.fillWidth: true
                                Text { text: "النافذة في وضع ملء الشاشة"; font.pixelSize: 13; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.fillWidth: true }
                                Rectangle {
                                    height: 22; implicitWidth: _ofVal.implicitWidth + 12; radius: 11
                                    color: Theme.m3_tertiaryContainer
                                    Text { id: _ofVal; anchors.centerIn: parent; text: Math.round(HyprlandConfig.hyprFullscreenOpacity * 100) + "%"; font.pixelSize: 11; font.weight: Font.Black; color: Theme.m3_onTertiaryContainer }
                                }
                            }
                            StyleSlider {
                                Layout.fillWidth: true; Layout.preferredHeight: 32; size: "s"
                                from: 0; to: 100; stepSize: 1
                                value: HyprlandConfig.hyprFullscreenOpacity * 100
                                showToolTip: false; scrollEnabled: false
                                onUserMoved: function(v) { HyprlandConfig.hyprFullscreenOpacity = v/100 }
                                onUserReleased: function(v) {
                                    HyprlandConfig.hyprFullscreenOpacity = v/100
                                    tabRoot.controller.hypr("decoration:fullscreen_opacity", (v/100).toFixed(2))
                                }
                            }
                        }
                    }
                }
            }

            // =================================================================
            // 5) التعتيم (Dimming)
            // =================================================================
            ContentCard {
                cardTitle: "التعتيم (Dimming)"
                cardSubtitle: "إبراز النافذة النشطة عبر تعتيم النوافذ الخلفية ومساحات العمل"
                cardIcon: "brightness_low"
                cardBadge: HyprlandConfig.hyprDimInactive ? (Math.round(HyprlandConfig.hyprDimStrength * 100) + "%") : "OFF"
                accentColor: HyprlandConfig.hyprDimInactive ? Theme.m3_secondary : Theme.m3_outline
                contentSpacing: 8

                SwitchOption {
                    title: "تعتيم النوافذ غير النشطة"
                    description: "decoration:dim_inactive — خفض سطوع النوافذ الخلفية"
                    icon: "󰃡"
                    checked: HyprlandConfig.hyprDimInactive
                    onToggled: function(v) {
                        HyprlandConfig.hyprDimInactive = v
                        tabRoot.controller.hypr("decoration:dim_inactive", v ? "true" : "false")
                    }
                }

                // ── نسبة تعتيم النوافذ غير النشطة ──
                Rectangle {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4; Layout.rightMargin: 4
                    height: 70; radius: 20
                    color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.48)
                    border.color: Qt.alpha(Theme.m3_outlineVariant, 0.28); border.width: 1
                    opacity: HyprlandConfig.hyprDimInactive ? 1.0 : 0.38
                    Behavior on opacity { NumberAnimation { duration: Appearance.normal } }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 14; anchors.rightMargin: 14
                        spacing: 12

                        Rectangle {
                            width: 38; height: 38; radius: 13
                            color: Qt.alpha(Theme.m3_secondary, 0.14)
                            MaterialSymbol { anchors.centerIn: parent; icon: "tonality"; size: 19; filled: true; color: Theme.m3_secondary }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 4
                            RowLayout {
                                Layout.fillWidth: true
                                Text { text: "شدة تعتيم النوافذ الخلفية"; font.pixelSize: 13; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.fillWidth: true }
                                Rectangle {
                                    height: 22; implicitWidth: _dsVal.implicitWidth + 12; radius: 11
                                    color: Theme.m3_secondaryContainer
                                    Text { id: _dsVal; anchors.centerIn: parent; text: Math.round(HyprlandConfig.hyprDimStrength * 100) + "%"; font.pixelSize: 11; font.weight: Font.Black; color: Theme.m3_onSecondaryContainer }
                                }
                            }
                            StyleSlider {
                                Layout.fillWidth: true; Layout.preferredHeight: 32; size: "s"
                                from: 0; to: 100; stepSize: 1
                                value: HyprlandConfig.hyprDimStrength * 100
                                enabled: HyprlandConfig.hyprDimInactive
                                showToolTip: false; scrollEnabled: false
                                onUserMoved: function(v) { HyprlandConfig.hyprDimStrength = v/100 }
                                onUserReleased: function(v) {
                                    HyprlandConfig.hyprDimStrength = v/100
                                    tabRoot.controller.hypr("decoration:dim_strength", (v/100).toFixed(2))
                                }
                            }
                        }
                    }
                }

                // ── شبكة ثنائية: تعتيم المساحة الخاصة + تعتيم المحيط ──
                GridLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4; Layout.rightMargin: 4
                    columns: 2
                    columnSpacing: 8
                    rowSpacing: 8

                    // تعتيم مساحة العمل الخاصة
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
                                MaterialSymbol { icon: "tab_unselected"; size: 16; color: Theme.m3_secondary }
                                Text { text: "المساحة الخاصة"; font.pixelSize: 12; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.fillWidth: true; elide: Text.ElideRight }
                                Rectangle {
                                    height: 20; implicitWidth: _dspVal.implicitWidth + 10; radius: 10
                                    color: Qt.alpha(Theme.m3_secondary, 0.16)
                                    Text { id: _dspVal; anchors.centerIn: parent; text: Math.round(HyprlandConfig.hyprDimSpecial * 100) + "%"; font.pixelSize: 10; font.weight: Font.Black; color: Theme.m3_secondary }
                                }
                            }
                            StyleSlider {
                                Layout.fillWidth: true; Layout.preferredHeight: 32; size: "s"
                                from: 0; to: 100; stepSize: 1
                                value: HyprlandConfig.hyprDimSpecial * 100
                                showToolTip: false; scrollEnabled: false
                                onUserMoved: function(v) { HyprlandConfig.hyprDimSpecial = v/100 }
                                onUserReleased: function(v) {
                                    HyprlandConfig.hyprDimSpecial = v/100
                                    tabRoot.controller.hypr("decoration:dim_special", (v/100).toFixed(2))
                                }
                            }
                        }
                    }

                    // تعتيم المحيط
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
                                MaterialSymbol { icon: "vignette"; size: 16; color: Theme.m3_tertiary }
                                Text { text: "تعتيم المحيط"; font.pixelSize: 12; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.fillWidth: true; elide: Text.ElideRight }
                                Rectangle {
                                    height: 20; implicitWidth: _daVal.implicitWidth + 10; radius: 10
                                    color: Qt.alpha(Theme.m3_tertiary, 0.16)
                                    Text { id: _daVal; anchors.centerIn: parent; text: Math.round(HyprlandConfig.hyprDimAround * 100) + "%"; font.pixelSize: 10; font.weight: Font.Black; color: Theme.m3_tertiary }
                                }
                            }
                            StyleSlider {
                                Layout.fillWidth: true; Layout.preferredHeight: 32; size: "s"
                                from: 0; to: 100; stepSize: 1
                                value: HyprlandConfig.hyprDimAround * 100
                                showToolTip: false; scrollEnabled: false
                                onUserMoved: function(v) { HyprlandConfig.hyprDimAround = v/100 }
                                onUserReleased: function(v) {
                                    HyprlandConfig.hyprDimAround = v/100
                                    tabRoot.controller.hypr("decoration:dim_around", (v/100).toFixed(2))
                                }
                            }
                        }
                    }
                }
            }

            Item { height: 22 }
        }
    }

    // ── لوحة الألوان الكاملة (مشتركة لألوان الظل) ────────────────────
    ColorPickerPopup {
        id: colorPicker
        onAccepted: function(pickedColor) {
            var hex = tabRoot.qColorToHex(pickedColor)
            if (tabRoot.colorPickerTarget === "shadow") {
                tabRoot.applyShadowColor(hex)
            } else {
                HyprlandConfig.hyprShadowColorInactive = hex
                tabRoot.controller.hypr("decoration:shadow:color_inactive", tabRoot.hexToHyprRgba(hex, HyprlandConfig.hyprShadowOpacity / 100))
            }
        }
    }
}