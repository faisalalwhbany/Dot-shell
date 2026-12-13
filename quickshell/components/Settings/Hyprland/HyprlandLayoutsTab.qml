// components/Settings/Hyprland/HyprlandLayoutsTab.qml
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

    readonly property string activeLayoutLabel: {
        if (HyprlandConfig.hyprLayout === "master")    return "Master"
        if (HyprlandConfig.hyprLayout === "scrolling") return "Scrolling"
        if (HyprlandConfig.hyprLayout === "monocle")   return "Monocle"
        return "Dwindle"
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
            // 1) اختيار التخطيط العام + معاينة حية (Layout Studio)
            // =================================================================
            ContentCard {
                cardTitle: "تخطيط النوافذ (Tiling Layout)"
                cardSubtitle: "اختر محرك ترتيب النوافذ التلقائي مع محاكاة هندسية حية"
                cardIcon: "dashboard_customize"
                cardBadge: tabRoot.activeLayoutLabel
                elevated: true
                accentColor: Theme.m3_primary
                contentSpacing: 10

                // ── استوديو معاينة حية للتخطيط المختار ──
                Rectangle {
                    id: layoutPreviewStage
                    Layout.fillWidth: true
                    Layout.leftMargin: 4; Layout.rightMargin: 4
                    height: 150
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

                    // حاوية المحاكاة الداخلية
                    Item {
                        anchors.fill: parent
                        anchors.margins: 14

                        // ── 1. معاينة Dwindle (تقسيم شجري حلزوني) ──
                        RowLayout {
                            visible: HyprlandConfig.hyprLayout === "dwindle"
                            anchors.fill: parent
                            spacing: 8

                            readonly property real ratio: Math.max(0.25, Math.min(0.75, HyprlandConfig.hyprDwindleDefaultSplitRatio * 0.5))

                            // النافذة الرئيسية (يسار)
                            Rectangle {
                                Layout.fillHeight: true
                                Layout.preferredWidth: parent.width * parent.ratio
                                radius: 14
                                color: Qt.alpha(Theme.m3_surfaceContainerLow, 0.92)
                                border.color: Theme.m3_primary
                                border.width: 2

                                ColumnLayout {
                                    anchors.centerIn: parent
                                    spacing: 2
                                    MaterialSymbol { Layout.alignment: Qt.AlignHCenter; icon: "looks_one"; size: 18; filled: true; color: Theme.m3_primary }
                                    Text { Layout.alignment: Qt.AlignHCenter; text: "النافذة 1"; font.pixelSize: 10; font.weight: Font.Black; color: Theme.m3_onSurface }
                                }
                            }

                            // النصف الثانوي مقسم عمودياً
                            ColumnLayout {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                spacing: 8

                                Rectangle {
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    radius: 12
                                    color: Qt.alpha(Theme.m3_surfaceContainerHigh, 0.85)
                                    border.color: Qt.alpha(Theme.m3_outlineVariant, 0.5); border.width: 1
                                    Text { anchors.centerIn: parent; text: "النافذة 2"; font.pixelSize: 10; font.weight: Font.Bold; color: Theme.m3_onSurfaceVariant }
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    spacing: 8
                                    Rectangle {
                                        Layout.fillWidth: true; Layout.fillHeight: true; radius: 12
                                        color: Qt.alpha(Theme.m3_surfaceContainerHigh, 0.85)
                                        border.color: Qt.alpha(Theme.m3_outlineVariant, 0.5); border.width: 1
                                        Text { anchors.centerIn: parent; text: "3"; font.pixelSize: 10; font.weight: Font.Bold; color: Theme.m3_onSurfaceVariant }
                                    }
                                    Rectangle {
                                        Layout.fillWidth: true; Layout.fillHeight: true; radius: 12
                                        color: Qt.alpha(Theme.m3_surfaceContainerHigh, 0.85)
                                        border.color: Qt.alpha(Theme.m3_outlineVariant, 0.5); border.width: 1
                                        Text { anchors.centerIn: parent; text: "4"; font.pixelSize: 10; font.weight: Font.Bold; color: Theme.m3_onSurfaceVariant }
                                    }
                                }
                            }
                        }

                        // ── 2. معاينة Master (رئيسي + ثانوي) ──
                        Item {
                            visible: HyprlandConfig.hyprLayout === "master"
                            anchors.fill: parent

                            readonly property string side: HyprlandConfig.hyprMasterSide
                            readonly property bool isVert: side === "top" || side === "bottom"
                            readonly property real mfact: HyprlandConfig.hyprMasterScale

                            // الحاوية الرئيسية (Master)
                            Rectangle {
                                id: masterMock
                                radius: 14
                                color: Qt.alpha(Theme.m3_surfaceContainerLow, 0.92)
                                border.color: Theme.m3_secondary
                                border.width: 2

                                x: parent.side === "right" ? (parent.width - width) : 0
                                y: parent.side === "bottom" ? (parent.height - height) : 0
                                width: parent.isVert ? parent.width : (parent.width * parent.mfact - 4)
                                height: parent.isVert ? (parent.height * parent.mfact - 4) : parent.height

                                ColumnLayout {
                                    anchors.centerIn: parent
                                    spacing: 2
                                    MaterialSymbol { Layout.alignment: Qt.AlignHCenter; icon: "star"; size: 18; filled: true; color: Theme.m3_secondary }
                                    Text { Layout.alignment: Qt.AlignHCenter; text: "Master (" + Math.round(HyprlandConfig.hyprMasterScale * 100) + "%)"; font.pixelSize: 10; font.weight: Font.Black; color: Theme.m3_onSurface }
                                }
                            }

                            // حاوية النوافذ الثانوية (Slaves)
                            Grid {
                                rows: parent.isVert ? 1 : 2
                                columns: parent.isVert ? 2 : 1
                                spacing: 8

                                x: parent.side === "left" ? (masterMock.width + 8) : 0
                                y: parent.side === "top" ? (masterMock.height + 8) : 0
                                width: parent.isVert ? parent.width : (parent.width - masterMock.width - 8)
                                height: parent.isVert ? (parent.height - masterMock.height - 8) : parent.height

                                Repeater {
                                    model: ["Slave 1", "Slave 2"]
                                    delegate: Rectangle {
                                        required property string modelData
                                        width: parent.columns === 2 ? (parent.width - 8) / 2 : parent.width
                                        height: parent.rows === 2 ? (parent.height - 8) / 2 : parent.height
                                        radius: 12
                                        color: Qt.alpha(Theme.m3_surfaceContainerHigh, 0.85)
                                        border.color: Qt.alpha(Theme.m3_outlineVariant, 0.5); border.width: 1
                                        Text { anchors.centerIn: parent; text: modelData; font.pixelSize: 10; font.weight: Font.Bold; color: Theme.m3_onSurfaceVariant }
                                    }
                                }
                            }
                        }

                        // ── 3. معاينة Scrolling (أعمدة أفقية) ──
                        Row {
                            visible: HyprlandConfig.hyprLayout === "scrolling"
                            anchors.fill: parent
                            spacing: 8
                            readonly property real colW: Math.max(70, parent.width * Math.max(0.35, HyprlandConfig.hyprScrollColumnWidth))

                            Repeater {
                                model: ["العمود 1 (نشط)", "العمود 2", "العمود 3"]
                                delegate: Rectangle {
                                    required property string modelData
                                    required property int index
                                    width: parent.colW
                                    height: parent.height
                                    radius: 14
                                    color: index === 0 ? Qt.alpha(Theme.m3_surfaceContainerLow, 0.92) : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.78)
                                    border.color: index === 0 ? Theme.m3_tertiary : Qt.alpha(Theme.m3_outlineVariant, 0.45)
                                    border.width: index === 0 ? 2 : 1
                                    Text {
                                        anchors.centerIn: parent
                                        text: modelData
                                        font.pixelSize: 10
                                        font.weight: index === 0 ? Font.Black : Font.Bold
                                        color: index === 0 ? Theme.m3_onSurface : Theme.m3_onSurfaceVariant
                                    }
                                }
                            }
                        }

                        // ── 4. معاينة Monocle (نافذة مكبّرة واحدة) ──
                        Rectangle {
                            visible: HyprlandConfig.hyprLayout === "monocle"
                            anchors.centerIn: parent
                            width: parent.width * HyprlandConfig.hyprMonocleScale
                            height: parent.height * HyprlandConfig.hyprMonocleScale
                            radius: 16
                            color: Qt.alpha(Theme.m3_surfaceContainerLow, 0.94)
                            border.color: Theme.m3_tertiary
                            border.width: 2

                            ColumnLayout {
                                anchors.centerIn: parent
                                spacing: 4
                                MaterialSymbol { Layout.alignment: Qt.AlignHCenter; icon: "fullscreen"; size: 22; filled: true; color: Theme.m3_tertiary }
                                Text {
                                    Layout.alignment: Qt.AlignHCenter
                                    text: "Monocle — نافذة واحدة مركّزة (" + Math.round(HyprlandConfig.hyprMonocleScale * 100) + "%)"
                                    font.pixelSize: 11; font.weight: Font.Black; color: Theme.m3_onSurface
                                }
                            }
                        }
                    }
                }

                // ── بطاقات اختيار التخطيط الرباعية (Expressive Segmented Cards) ──
                RowLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4; Layout.rightMargin: 4
                    spacing: 8

                    Repeater {
                        model: [
                            { label: "Dwindle",   sub: "شجري",    icon: "account_tree",     val: "dwindle"   },
                            { label: "Master",    sub: "رئيسي",   icon: "view_sidebar",     val: "master"    },
                            { label: "Scrolling", sub: "تمرير",   icon: "view_column",      val: "scrolling" },
                            { label: "Monocle",   sub: "مكبّر",   icon: "crop_free",        val: "monocle"   }
                        ]
                        delegate: Rectangle {
                            required property var modelData
                            readonly property bool sel: HyprlandConfig.hyprLayout === modelData.val

                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            height: 62
                            radius: layM.containsPress ? 12 : (sel ? 20 : 16)
                            color: sel ? Theme.m3_primaryContainer
                                       : (layM.containsMouse ? Qt.alpha(Theme.m3_surfaceContainerHighest, 0.78)
                                                             : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.5))
                            border.color: sel ? Theme.m3_primary : Qt.alpha(Theme.m3_outlineVariant, 0.28)
                            border.width: sel ? 1.5 : 1
                            scale: layM.containsPress ? 0.96 : 1.0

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
                                    size: 19
                                    filled: sel
                                    color: sel ? Theme.m3_onPrimaryContainer : Theme.m3_onSurfaceVariant
                                }
                                Text {
                                    Layout.alignment: Qt.AlignHCenter
                                    text: modelData.label
                                    font.pixelSize: 11; font.weight: sel ? Font.Black : Font.Bold
                                    color: sel ? Theme.m3_onPrimaryContainer : Theme.m3_onSurface
                                }
                                Text {
                                    Layout.alignment: Qt.AlignHCenter
                                    text: modelData.sub
                                    font.pixelSize: 9; font.weight: Font.Medium
                                    color: sel ? Theme.m3_onPrimaryContainer : Theme.m3_onSurfaceVariant
                                }
                            }

                            MouseArea {
                                id: layM
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    HyprlandConfig.hyprLayout = modelData.val
                                    tabRoot.controller.hypr("general:layout", modelData.val)
                                }
                            }
                        }
                    }
                }
            }

            // =================================================================
            // 2) إعدادات تخطيط Dwindle
            // =================================================================
            ContentCard {
                cardTitle: "إعدادات Dwindle (التقسيم الشجري)"
                cardSubtitle: "التحكم في اتجاه التقسيم ونسبه الذكية حسب موضع المؤشر"
                cardIcon: "account_tree"
                collapsible: true
                collapsed: HyprlandConfig.hyprLayout !== "dwindle"
                cardBadge: HyprlandConfig.hyprLayout === "dwindle" ? "نشط" : "غير نشط"
                accentColor: HyprlandConfig.hyprLayout === "dwindle" ? Theme.m3_primary : Theme.m3_outline
                contentSpacing: 8

                opacity: HyprlandConfig.hyprLayout === "dwindle" ? 1.0 : 0.42
                Behavior on opacity { NumberAnimation { duration: Appearance.normal } }

                // ── شبكة ثنائية: مضاعف عرض التقسيم + نسبة التقسيم الافتراضية ──
                GridLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4; Layout.rightMargin: 4
                    columns: 2
                    columnSpacing: 8
                    rowSpacing: 8

                    // مضاعف عرض التقسيم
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
                                MaterialSymbol { icon: "aspect_ratio"; size: 16; color: Theme.m3_primary }
                                Text { text: "مضاعِف العرض"; font.pixelSize: 12; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.fillWidth: true; elide: Text.ElideRight }
                                Rectangle {
                                    height: 20; implicitWidth: _dwmVal.implicitWidth + 10; radius: 10
                                    color: Qt.alpha(Theme.m3_primary, 0.16)
                                    Text { id: _dwmVal; anchors.centerIn: parent; text: HyprlandConfig.hyprDwindleSplitWidthMultiplier.toFixed(1) + "×"; font.pixelSize: 10; font.weight: Font.Black; color: Theme.m3_primary }
                                }
                            }
                            StyleSlider {
                                Layout.fillWidth: true; Layout.preferredHeight: 32; size: "s"
                                from: 0; to: 100; stepSize: 1
                                enabled: HyprlandConfig.hyprLayout === "dwindle"
                                value: (HyprlandConfig.hyprDwindleSplitWidthMultiplier - 0.5) / 2.5 * 100
                                showToolTip: false; scrollEnabled: false
                                onUserMoved: function(v) { HyprlandConfig.hyprDwindleSplitWidthMultiplier = parseFloat((0.5 + v/100*2.5).toFixed(1)) }
                                onUserReleased: function(v) {
                                    let m = parseFloat((0.5 + v/100*2.5).toFixed(1))
                                    HyprlandConfig.hyprDwindleSplitWidthMultiplier = m
                                    tabRoot.controller.hypr("dwindle:split_width_multiplier", m)
                                }
                            }
                        }
                    }

                    // نسبة التقسيم الافتراضية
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
                                MaterialSymbol { icon: "vertical_split"; size: 16; color: Theme.m3_primary }
                                Text { text: "نسبة التقسيم"; font.pixelSize: 12; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.fillWidth: true; elide: Text.ElideRight }
                                Rectangle {
                                    height: 20; implicitWidth: _dwrVal.implicitWidth + 10; radius: 10
                                    color: Qt.alpha(Theme.m3_primary, 0.16)
                                    Text { id: _dwrVal; anchors.centerIn: parent; text: HyprlandConfig.hyprDwindleDefaultSplitRatio.toFixed(1); font.pixelSize: 10; font.weight: Font.Black; color: Theme.m3_primary }
                                }
                            }
                            StyleSlider {
                                Layout.fillWidth: true; Layout.preferredHeight: 32; size: "s"
                                from: 0; to: 100; stepSize: 1
                                enabled: HyprlandConfig.hyprLayout === "dwindle"
                                value: (HyprlandConfig.hyprDwindleDefaultSplitRatio - 0.1) / 1.8 * 100
                                showToolTip: false; scrollEnabled: false
                                onUserMoved: function(v) { HyprlandConfig.hyprDwindleDefaultSplitRatio = parseFloat((0.1 + v/100*1.8).toFixed(1)) }
                                onUserReleased: function(v) {
                                    let r = parseFloat((0.1 + v/100*1.8).toFixed(1))
                                    HyprlandConfig.hyprDwindleDefaultSplitRatio = r
                                    tabRoot.controller.hypr("dwindle:default_split_ratio", r)
                                }
                            }
                        }
                    }
                }

                // ── مَن يأخذ نسبة التقسيم (Segmented Cards) ──
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4; Layout.rightMargin: 4
                    spacing: 6

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        MaterialSymbol { icon: "balance"; size: 17; color: Theme.m3_primary }
                        Text { text: "انحياز نسبة التقسيم (Split Bias)"; font.pixelSize: 13; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.fillWidth: true }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        Repeater {
                            model: [
                                { label: "الاتجاهية (يسار / أعلى)", val: 0 },
                                { label: "النافذة الحالية النشطة",  val: 1 }
                            ]
                            delegate: Rectangle {
                                required property var modelData
                                readonly property bool sel: HyprlandConfig.hyprDwindleSplitBias === modelData.val
                                Layout.fillWidth: true
                                Layout.preferredWidth: 1
                                height: 44
                                radius: sbM.containsPress ? 11 : (sel ? 16 : 13)
                                color: sel ? Theme.m3_primaryContainer
                                           : (sbM.containsMouse ? Qt.alpha(Theme.m3_surfaceContainerHighest, 0.78)
                                                                : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.5))
                                border.color: sel ? Theme.m3_primary : Qt.alpha(Theme.m3_outlineVariant, 0.28)
                                border.width: sel ? 1.5 : 1

                                Behavior on color  { ColorAnimation  { duration: 150 } }
                                Behavior on radius { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }

                                Text {
                                    anchors.centerIn: parent
                                    text: modelData.label
                                    font.pixelSize: 11; font.weight: sel ? Font.Black : Font.DemiBold
                                    color: sel ? Theme.m3_onPrimaryContainer : Theme.m3_onSurfaceVariant
                                }
                                MouseArea {
                                    id: sbM
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    enabled: HyprlandConfig.hyprLayout === "dwindle"
                                    onClicked: {
                                        HyprlandConfig.hyprDwindleSplitBias = modelData.val
                                        tabRoot.controller.hypr("dwindle:split_bias", modelData.val)
                                    }
                                }
                            }
                        }
                    }
                }

                SwitchOption {
                    title: "Preserve Split"
                    description: "dwindle:preserve_split — يحافظ على اتجاه التقسيم عند إزالة نافذة"
                    icon: "󰤻"
                    checked: HyprlandConfig.hyprDwindlePreserveSplit
                    enabled: HyprlandConfig.hyprLayout === "dwindle"
                    onToggled: function(v) {
                        HyprlandConfig.hyprDwindlePreserveSplit = v
                        tabRoot.controller.hypr("dwindle:preserve_split", v ? "true" : "false")
                    }
                }

                SwitchOption {
                    title: "Smart Split"
                    description: "dwindle:smart_split — تحديد اتجاه التقسيم حسب ربع موضع المؤشر"
                    icon: "󰙌"
                    checked: HyprlandConfig.hyprDwindleSmartSplit
                    enabled: HyprlandConfig.hyprLayout === "dwindle"
                    onToggled: function(v) {
                        HyprlandConfig.hyprDwindleSmartSplit = v
                        tabRoot.controller.hypr("dwindle:smart_split", v ? "true" : "false")
                    }
                }

                SwitchOption {
                    title: "Smart Resizing"
                    description: "dwindle:smart_resizing — تغيير الحجم حسب أقرب زاوية للمؤشر"
                    icon: "󰩨"
                    checked: HyprlandConfig.hyprDwindleSmartResizing
                    enabled: HyprlandConfig.hyprLayout === "dwindle"
                    onToggled: function(v) {
                        HyprlandConfig.hyprDwindleSmartResizing = v
                        tabRoot.controller.hypr("dwindle:smart_resizing", v ? "true" : "false")
                    }
                }

                SwitchOption {
                    title: "Force Split يمين/يسار"
                    description: "dwindle:force_split — إجبار التقسيم على جهة محددة دائماً"
                    icon: "󰄾"
                    checked: HyprlandConfig.hyprDwindleForce
                    enabled: HyprlandConfig.hyprLayout === "dwindle"
                    onToggled: function(v) {
                        HyprlandConfig.hyprDwindleForce = v
                        tabRoot.controller.hypr("dwindle:force_split", v ? "2" : "0")
                    }
                }

                SwitchOption {
                    title: "سحب دقيق للنوافذ"
                    description: "dwindle:precise_mouse_move — إسقاط النافذة بدقة حسب موضع المؤشر"
                    icon: "󰇀"
                    checked: HyprlandConfig.hyprDwindlePreciseMouseMove
                    enabled: HyprlandConfig.hyprLayout === "dwindle"
                    onToggled: function(v) {
                        HyprlandConfig.hyprDwindlePreciseMouseMove = v
                        tabRoot.controller.hypr("dwindle:precise_mouse_move", v ? "true" : "false")
                    }
                }

                SwitchOption {
                    title: "تفضيل النافذة النشطة للتقسيم"
                    description: "dwindle:use_active_for_splits"
                    icon: "󰖯"
                    checked: HyprlandConfig.hyprDwindleUseActiveForSplits
                    enabled: HyprlandConfig.hyprLayout === "dwindle"
                    onToggled: function(v) {
                        HyprlandConfig.hyprDwindleUseActiveForSplits = v
                        tabRoot.controller.hypr("dwindle:use_active_for_splits", v ? "true" : "false")
                    }
                }

                SwitchOption {
                    title: "Pseudotile"
                    description: "النوافذ العائمة تحافظ على حجمها في وضع التجانب"
                    icon: "󰘴"
                    checked: HyprlandConfig.hyprDwindlePseudo
                    enabled: HyprlandConfig.hyprLayout === "dwindle"
                    onToggled: function(v) { HyprlandConfig.hyprDwindlePseudo = v }
                }
            }

            // =================================================================
            // 3) إعدادات تخطيط Master
            // =================================================================
            ContentCard {
                cardTitle: "إعدادات Master (الرئيسي والثانوي)"
                cardSubtitle: "تحديد موضع النافذة الرئيسية وحجمها وسلوك النوافذ التابعة"
                cardIcon: "view_sidebar"
                collapsible: true
                collapsed: HyprlandConfig.hyprLayout !== "master"
                cardBadge: HyprlandConfig.hyprLayout === "master" ? (Math.round(HyprlandConfig.hyprMasterScale * 100) + "%") : "غير نشط"
                accentColor: HyprlandConfig.hyprLayout === "master" ? Theme.m3_secondary : Theme.m3_outline
                contentSpacing: 10

                opacity: HyprlandConfig.hyprLayout === "master" ? 1.0 : 0.42
                Behavior on opacity { NumberAnimation { duration: Appearance.normal } }

                // ── موضع النافذة الرئيسية (Segmented Cards) ──
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4; Layout.rightMargin: 4
                    spacing: 6

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        MaterialSymbol { icon: "dock_to_left"; size: 17; color: Theme.m3_secondary }
                        Text { text: "موضع النافذة الرئيسية"; font.pixelSize: 13; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.fillWidth: true }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6
                        Repeater {
                            model: [
                                { label: "يسار", icon: "west",  val: "left"   },
                                { label: "يمين", icon: "east",  val: "right"  },
                                { label: "أعلى", icon: "north", val: "top"    },
                                { label: "أسفل", icon: "south", val: "bottom" }
                            ]
                            delegate: Rectangle {
                                required property var modelData
                                readonly property bool sel: HyprlandConfig.hyprMasterSide === modelData.val

                                Layout.fillWidth: true
                                Layout.preferredWidth: 1
                                height: 48
                                radius: msM.containsPress ? 11 : (sel ? 17 : 14)
                                color: sel ? Theme.m3_secondaryContainer
                                           : (msM.containsMouse ? Qt.alpha(Theme.m3_surfaceContainerHighest, 0.78)
                                                                : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.5))
                                border.color: sel ? Theme.m3_secondary : Qt.alpha(Theme.m3_outlineVariant, 0.28)
                                border.width: sel ? 1.5 : 1

                                Behavior on color  { ColorAnimation  { duration: 150 } }
                                Behavior on radius { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }

                                ColumnLayout {
                                    anchors.centerIn: parent
                                    spacing: 1
                                    MaterialSymbol {
                                        Layout.alignment: Qt.AlignHCenter
                                        icon: modelData.icon
                                        size: 16
                                        color: sel ? Theme.m3_onSecondaryContainer : Theme.m3_onSurfaceVariant
                                    }
                                    Text {
                                        Layout.alignment: Qt.AlignHCenter
                                        text: modelData.label
                                        font.pixelSize: 10; font.weight: sel ? Font.Black : Font.DemiBold
                                        color: sel ? Theme.m3_onSecondaryContainer : Theme.m3_onSurfaceVariant
                                    }
                                }

                                MouseArea {
                                    id: msM
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    enabled: HyprlandConfig.hyprLayout === "master"
                                    onClicked: HyprlandConfig.hyprMasterSide = modelData.val
                                }
                            }
                        }
                    }
                }

                // ── أوامر توجيه فورية (layoutmsg orientation) ──
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4; Layout.rightMargin: 4
                    spacing: 6

                    Text { text: "توجيه فوري لمساحة العمل الحالية"; font.pixelSize: 11; font.weight: Font.Bold; color: Theme.m3_onSurfaceVariant }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6
                        Repeater {
                            model: [
                                { label: "يسار",  cmd: "orientationleft"   },
                                { label: "يمين",  cmd: "orientationright"  },
                                { label: "أعلى",  cmd: "orientationtop"    },
                                { label: "أسفل",  cmd: "orientationbottom" },
                                { label: "توسّط", cmd: "orientationcenter" }
                            ]
                            delegate: Rectangle {
                                required property var modelData
                                Layout.fillWidth: true
                                height: 34
                                radius: orM.pressed ? 10 : 14
                                color: orM.containsMouse ? Theme.m3_secondary : Qt.alpha(Theme.m3_secondaryContainer, 0.65)
                                border.color: Qt.alpha(Theme.m3_secondary, 0.3); border.width: 1
                                Behavior on color { ColorAnimation { duration: Appearance.fast } }

                                Text {
                                    anchors.centerIn: parent
                                    text: modelData.label
                                    font.pixelSize: 10; font.weight: Font.Black
                                    color: orM.containsMouse ? Theme.m3_onSecondary : Theme.m3_onSecondaryContainer
                                }
                                MouseArea {
                                    id: orM
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    enabled: HyprlandConfig.hyprLayout === "master"
                                    onClicked: tabRoot.controller.hyprDispatch(["layoutmsg", modelData.cmd])
                                }
                            }
                        }
                    }
                }

                // ── شبكة ثنائية: حجم النافذة الرئيسية + حد الـ Slaves للتوسط ──
                GridLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4; Layout.rightMargin: 4
                    columns: 2
                    columnSpacing: 8
                    rowSpacing: 8

                    // حجم النافذة الرئيسية (mfact)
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
                                MaterialSymbol { icon: "width_normal"; size: 16; color: Theme.m3_secondary }
                                Text { text: "حجم الرئيسية"; font.pixelSize: 12; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.fillWidth: true; elide: Text.ElideRight }
                                Rectangle {
                                    height: 20; implicitWidth: _mfVal.implicitWidth + 10; radius: 10
                                    color: Qt.alpha(Theme.m3_secondary, 0.16)
                                    Text { id: _mfVal; anchors.centerIn: parent; text: Math.round(HyprlandConfig.hyprMasterScale * 100) + "%"; font.pixelSize: 10; font.weight: Font.Black; color: Theme.m3_secondary }
                                }
                            }
                            StyleSlider {
                                Layout.fillWidth: true; Layout.preferredHeight: 32; size: "s"
                                from: 0; to: 100; stepSize: 1
                                value: (HyprlandConfig.hyprMasterScale - 0.3) / 0.5 * 100
                                enabled: HyprlandConfig.hyprLayout === "master"
                                showToolTip: false; scrollEnabled: false
                                onUserMoved: function(v) { HyprlandConfig.hyprMasterScale = parseFloat((0.3 + v/100*0.5).toFixed(2)) }
                                onUserReleased: function(v) {
                                    let s = parseFloat((0.3 + v/100*0.5).toFixed(2))
                                    HyprlandConfig.hyprMasterScale = s
                                    tabRoot.controller.hypr("master:mfact", s)
                                }
                            }
                        }
                    }

                    // الحد الأدنى لعدد الـ Slaves للتوسط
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
                                MaterialSymbol { icon: "filter_center_focus"; size: 16; color: Theme.m3_secondary }
                                Text { text: "Slaves للتوسّط"; font.pixelSize: 12; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.fillWidth: true; elide: Text.ElideRight }
                                Rectangle {
                                    height: 20; implicitWidth: _scVal.implicitWidth + 10; radius: 10
                                    color: Qt.alpha(Theme.m3_secondary, 0.16)
                                    Text { id: _scVal; anchors.centerIn: parent; text: String(HyprlandConfig.hyprMasterSlaveCountCenter); font.pixelSize: 10; font.weight: Font.Black; color: Theme.m3_secondary }
                                }
                            }
                            StyleSlider {
                                Layout.fillWidth: true; Layout.preferredHeight: 32; size: "s"
                                from: 0; to: 8; stepSize: 1
                                enabled: HyprlandConfig.hyprLayout === "master"
                                value: HyprlandConfig.hyprMasterSlaveCountCenter
                                showToolTip: false; scrollEnabled: false
                                onUserMoved: function(v) { HyprlandConfig.hyprMasterSlaveCountCenter = Math.round(v) }
                                onUserReleased: function(v) {
                                    let s = Math.round(v)
                                    HyprlandConfig.hyprMasterSlaveCountCenter = s
                                    tabRoot.controller.hypr("master:slave_count_for_center_master", s)
                                }
                            }
                        }
                    }
                }

                SwitchOption {
                    title: "New Window is Master"
                    description: "master:new_status — النافذة الجديدة تأخذ موضع النافذة الرئيسية"
                    icon: "󰐿"
                    checked: HyprlandConfig.hyprMasterNewOnTop
                    enabled: HyprlandConfig.hyprLayout === "master"
                    onToggled: function(v) {
                        HyprlandConfig.hyprMasterNewOnTop = v
                        tabRoot.controller.hypr("master:new_status", v ? "master" : "slave")
                    }
                }

                SwitchOption {
                    title: "السماح بتقسيم أفقي إضافي"
                    description: "master:allow_small_split"
                    icon: "󰝘"
                    checked: HyprlandConfig.hyprMasterAllowSmallSplit
                    enabled: HyprlandConfig.hyprLayout === "master"
                    onToggled: function(v) {
                        HyprlandConfig.hyprMasterAllowSmallSplit = v
                        tabRoot.controller.hypr("master:allow_small_split", v ? "true" : "false")
                    }
                }

                SwitchOption {
                    title: "إسقاط النافذة عند موضع المؤشر"
                    description: "master:drop_at_cursor"
                    icon: "󰇀"
                    checked: HyprlandConfig.hyprMasterDropAtCursor
                    enabled: HyprlandConfig.hyprLayout === "master"
                    onToggled: function(v) {
                        HyprlandConfig.hyprMasterDropAtCursor = v
                        tabRoot.controller.hypr("master:drop_at_cursor", v ? "true" : "false")
                    }
                }

                SwitchOption {
                    title: "إبقاء موضع الـ Master بلا Slaves"
                    description: "master:always_keep_position"
                    icon: "󰋲"
                    checked: HyprlandConfig.hyprMasterAlwaysKeepPosition
                    enabled: HyprlandConfig.hyprLayout === "master"
                    onToggled: function(v) {
                        HyprlandConfig.hyprMasterAlwaysKeepPosition = v
                        tabRoot.controller.hypr("master:always_keep_position", v ? "true" : "false")
                    }
                }

                SwitchOption {
                    title: "التركيز على Master عند الإغلاق"
                    description: "master:focus_master_on_close"
                    icon: "󰅖"
                    checked: HyprlandConfig.hyprMasterFocusOnClose
                    enabled: HyprlandConfig.hyprLayout === "master"
                    onToggled: function(v) {
                        HyprlandConfig.hyprMasterFocusOnClose = v
                        tabRoot.controller.hypr("master:focus_master_on_close", v ? "true" : "false")
                    }
                }

                VerticalOptions {
                    title: "مكان النافذة الجديدة نسبة للتركيز"
                    icon: "󰐿"
                    options: ["بلا (new_on_top)", "قبل النافذة الحالية", "بعد النافذة الحالية"]
                    values: ["none", "before", "after"]
                    current: HyprlandConfig.hyprMasterNewOnActive
                    enabled: HyprlandConfig.hyprLayout === "master"
                    onPicked: function(v) {
                        HyprlandConfig.hyprMasterNewOnActive = v
                        tabRoot.controller.hypr("master:new_on_active", v)
                    }
                }

                VerticalOptions {
                    title: "الوضع الاحتياطي قبل التوسّط"
                    icon: "󰋲"
                    options: ["يسار", "يمين", "أعلى", "أسفل"]
                    values: ["left", "right", "top", "bottom"]
                    current: HyprlandConfig.hyprMasterCenterFallback
                    enabled: HyprlandConfig.hyprLayout === "master"
                    onPicked: function(v) {
                        HyprlandConfig.hyprMasterCenterFallback = v
                        tabRoot.controller.hypr("master:center_master_fallback", v)
                    }
                }
            }

            // =================================================================
            // 4) إعدادات Scrolling & Monocle
            // =================================================================
            ContentCard {
                collapsible: true
                collapsed: HyprlandConfig.hyprLayout !== "scrolling" && HyprlandConfig.hyprLayout !== "monocle"
                cardTitle: "إعدادات Scrolling و Monocle"
                cardSubtitle: "تخصيص عرض الأعمدة الأفقية والتكبير الكامل للنوافذ"
                cardIcon: "view_column"
                accentColor: (HyprlandConfig.hyprLayout === "scrolling" || HyprlandConfig.hyprLayout === "monocle")
                             ? Theme.m3_tertiary
                             : Theme.m3_outline
                contentSpacing: 10

                // ── قسم Scrolling ──
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    opacity: HyprlandConfig.hyprLayout === "scrolling" ? 1.0 : 0.42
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
                                color: Qt.alpha(Theme.m3_tertiary, 0.14)
                                MaterialSymbol { anchors.centerIn: parent; icon: "view_week"; size: 19; filled: true; color: Theme.m3_tertiary }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 4
                                RowLayout {
                                    Layout.fillWidth: true
                                    Text { text: "عرض العمود الافتراضي (Scrolling)"; font.pixelSize: 13; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.fillWidth: true }
                                    Rectangle {
                                        height: 22; implicitWidth: _scwVal.implicitWidth + 12; radius: 11
                                        color: Theme.m3_tertiaryContainer
                                        Text {
                                            id: _scwVal
                                            anchors.centerIn: parent
                                            text: {
                                                var v = HyprlandConfig.hyprScrollColumnWidth
                                                return v === 0.5 ? "½ الشاشة" : v === 0.667 ? "⅔ الشاشة" : v === 1.0 ? "كامل" : Math.round(v*100) + "%"
                                            }
                                            font.pixelSize: 11; font.weight: Font.Black; color: Theme.m3_onTertiaryContainer
                                        }
                                    }
                                }
                                StyleSlider {
                                    Layout.fillWidth: true; Layout.preferredHeight: 32; size: "s"
                                    from: 0; to: 100; stepSize: 1
                                    value: HyprlandConfig.hyprScrollColumnWidth * 100
                                    enabled: HyprlandConfig.hyprLayout === "scrolling"
                                    showToolTip: false; scrollEnabled: false
                                    onUserMoved: function(v) { HyprlandConfig.hyprScrollColumnWidth = parseFloat((v/100).toFixed(2)) }
                                    onUserReleased: function(v) {
                                        var w = parseFloat((v/100).toFixed(2))
                                        HyprlandConfig.hyprScrollColumnWidth = w
                                        tabRoot.controller.hypr("scrolling:column_width", w)
                                    }
                                }
                            }
                        }
                    }

                    SwitchOption {
                        title: "التمرير اللانهائي (Wrap Focus)"
                        description: "scrolling:wrap_focus — الانتقال من آخر عمود إلى أول عمود تلقائياً"
                        icon: "󰑖"
                        checked: HyprlandConfig.hyprScrollCyclize
                        enabled: HyprlandConfig.hyprLayout === "scrolling"
                        onToggled: function(v) {
                            HyprlandConfig.hyprScrollCyclize = v
                            tabRoot.controller.hypr("scrolling:wrap_focus", v ? "true" : "false")
                        }
                    }

                    SwitchOption {
                        title: "مؤشر الموضع"
                        description: "محفوظ للواجهة (لا يوجد مكافئ مباشر في النواة حالياً)"
                        icon: "󰿬"
                        checked: HyprlandConfig.hyprScrollIndicator
                        enabled: HyprlandConfig.hyprLayout === "scrolling"
                        onToggled: function(v) { HyprlandConfig.hyprScrollIndicator = v }
                    }
                }

                // خط فاصل متدرج
                Rectangle {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4; Layout.rightMargin: 4
                    height: 1
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0.0; color: "transparent" }
                        GradientStop { position: 0.2; color: Qt.alpha(Theme.m3_outlineVariant, 0.28) }
                        GradientStop { position: 0.8; color: Qt.alpha(Theme.m3_outlineVariant, 0.28) }
                        GradientStop { position: 1.0; color: "transparent" }
                    }
                }

                // ── قسم Monocle ──
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    opacity: HyprlandConfig.hyprLayout === "monocle" ? 1.0 : 0.42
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
                                color: Qt.alpha(Theme.m3_tertiary, 0.14)
                                MaterialSymbol { anchors.centerIn: parent; icon: "fit_screen"; size: 19; filled: true; color: Theme.m3_tertiary }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 4
                                RowLayout {
                                    Layout.fillWidth: true
                                    Text { text: "مقياس النافذة النشطة (Monocle)"; font.pixelSize: 13; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.fillWidth: true }
                                    Rectangle {
                                        height: 22; implicitWidth: _mcsVal.implicitWidth + 12; radius: 11
                                        color: Theme.m3_tertiaryContainer
                                        Text { id: _mcsVal; anchors.centerIn: parent; text: Math.round(HyprlandConfig.hyprMonocleScale * 100) + "%"; font.pixelSize: 11; font.weight: Font.Black; color: Theme.m3_onTertiaryContainer }
                                    }
                                }
                                StyleSlider {
                                    Layout.fillWidth: true; Layout.preferredHeight: 32; size: "s"
                                    from: 0; to: 100; stepSize: 1
                                    value: (HyprlandConfig.hyprMonocleScale - 0.5) / 0.5 * 100
                                    enabled: HyprlandConfig.hyprLayout === "monocle"
                                    showToolTip: false; scrollEnabled: false
                                    onUserMoved: function(v) { HyprlandConfig.hyprMonocleScale = parseFloat((0.5 + v/100*0.5).toFixed(2)) }
                                    onUserReleased: function(v) {
                                        HyprlandConfig.hyprMonocleScale = parseFloat((0.5 + v/100*0.5).toFixed(2))
                                    }
                                }
                            }
                        }
                    }

                    SwitchOption {
                        title: "تصغير النوافذ الخلفية"
                        description: "إخفاء النوافذ غير النشطة لتوفير الأداء في وضع Monocle"
                        icon: "󰘝"
                        checked: HyprlandConfig.hyprMonocleMinimize
                        enabled: HyprlandConfig.hyprLayout === "monocle"
                        onToggled: function(v) { HyprlandConfig.hyprMonocleMinimize = v }
                    }

                    SwitchOption {
                        title: "حجم كامل للشاشة"
                        description: "النافذة النشطة تأخذ المساحة الكاملة مع احترام الـ Gaps"
                        icon: "󰊓"
                        checked: HyprlandConfig.hyprMonocleFullscreen
                        enabled: HyprlandConfig.hyprLayout === "monocle"
                        onToggled: function(v) { HyprlandConfig.hyprMonocleFullscreen = v }
                    }
                }
            }

            Item { height: 22 }
        }
    }
}