// components/Settings/Hyprland/HyprlandGroupsTab.qml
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

    property string activeColorTarget: "text" // "text" | "active" | "inactive" | "locked_active" | "locked_inactive"

    function isValidHex(s) { return /^#[0-9a-fA-F]{6}$/.test(s) }

    function qColorToHex(qc) {
        var r = ("0" + Math.round(qc.r * 255).toString(16)).slice(-2)
        var g = ("0" + Math.round(qc.g * 255).toString(16)).slice(-2)
        var b = ("0" + Math.round(qc.b * 255).toString(16)).slice(-2)
        return "#" + r + g + b
    }

    function applyGroupColor(targetKey, hex) {
        if (!isValidHex(hex)) return
        var rgba = "rgba(" + hex.replace("#", "") + "ff)"
        if (targetKey === "text") {
            HyprlandConfig.hyprGroupbarTextColor = hex
            tabRoot.controller.hypr("group:groupbar:text_color", rgba)
        } else if (targetKey === "active") {
            HyprlandConfig.hyprGroupbarColorActive = hex
            tabRoot.controller.hypr("group:groupbar:col.active", rgba)
        } else if (targetKey === "inactive") {
            HyprlandConfig.hyprGroupbarColorInactive = hex
            tabRoot.controller.hypr("group:groupbar:col.inactive", rgba)
        } else if (targetKey === "locked_active") {
            HyprlandConfig.hyprGroupbarColorLockedActive = hex
            tabRoot.controller.hypr("group:groupbar:col.locked_active", rgba)
        } else if (targetKey === "locked_inactive") {
            HyprlandConfig.hyprGroupbarColorLockedInactive = hex
            tabRoot.controller.hypr("group:groupbar:col.locked_inactive", rgba)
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
            // 1) شريط المجموعة ومظهره + معاينة حية (Groupbar Studio)
            // =================================================================
            ContentCard {
                cardTitle: "شريط المجموعة (Groupbar)"
                cardSubtitle: "تخصيص تبويبات النوافذ المجمّعة وأبعادها مع معاينة حية"
                cardIcon: "tab"
                cardBadge: HyprlandConfig.hyprGroupbarEnabled ? (HyprlandConfig.hyprGroupbarHeight + "px") : "OFF"
                elevated: true
                accentColor: HyprlandConfig.hyprGroupbarEnabled ? Theme.m3_primary : Theme.m3_outline
                contentSpacing: 10

                // ── استوديو معاينة حية لشريط المجموعة ──
                Rectangle {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4
                    Layout.rightMargin: 4
                    height: 150
                    radius: 22
                    clip: true
                    opacity: HyprlandConfig.hyprGroupbarEnabled ? 1.0 : 0.42
                    Behavior on opacity { NumberAnimation { duration: Appearance.normal } }

                    gradient: Gradient {
                        orientation: Gradient.Vertical
                        GradientStop { position: 0.0; color: Qt.alpha(Theme.m3_primaryContainer, 0.42) }
                        GradientStop { position: 0.55; color: Qt.alpha(Theme.m3_tertiaryContainer, 0.30) }
                        GradientStop { position: 1.0; color: Qt.alpha(Theme.m3_secondaryContainer, 0.48) }
                    }
                    border.color: Qt.alpha(Theme.m3_outlineVariant, 0.35)
                    border.width: 1

                    // حاوية النافذة المجمّعة المحاكية
                    Rectangle {
                        width: Math.min(parent.width - 36, 340)
                        height: 114
                        radius: 16
                        anchors.centerIn: parent
                        color: Qt.alpha(Theme.m3_surfaceContainerLow, 0.94)
                        border.color: HyprlandConfig.hyprGroupbarColorActive
                        border.width: 1.5
                        clip: true

                        // الشريط الأفقي (عند إيقاف stacking)
                        RowLayout {
                            visible: !HyprlandConfig.hyprGroupbarStacking
                            anchors.top: parent.top
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.margins: 6
                            spacing: 4
                            height: Math.max(14, Math.min(34, HyprlandConfig.hyprGroupbarHeight))

                            Repeater {
                                model: [
                                    { title: "Terminal (نشط)", active: true,  locked: false },
                                    { title: "Browser",        active: false, locked: false },
                                    { title: "Editor (مقفل)",  active: false, locked: true  }
                                ]
                                delegate: Rectangle {
                                    required property var modelData
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    radius: 7

                                    readonly property color baseCol: modelData.active
                                        ? HyprlandConfig.hyprGroupbarColorActive
                                        : (modelData.locked ? HyprlandConfig.hyprGroupbarColorLockedInactive : HyprlandConfig.hyprGroupbarColorInactive)

                                    color: baseCol
                                    opacity: HyprlandConfig.hyprGroupbarGradients ? 0.92 : 1.0

                                    // تدرج خفيف عند تفعيل gradients
                                    Rectangle {
                                        visible: HyprlandConfig.hyprGroupbarGradients
                                        anchors.fill: parent
                                        radius: parent.radius
                                        gradient: Gradient {
                                            orientation: Gradient.Vertical
                                            GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, 0.18) }
                                            GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, 0.22) }
                                        }
                                    }

                                    // مؤشر التبويب السفلي (Indicator)
                                    Rectangle {
                                        visible: HyprlandConfig.hyprGroupbarIndicatorHeight > 0
                                        anchors.bottom: parent.bottom
                                        anchors.left: parent.left
                                        anchors.right: parent.right
                                        height: Math.min(8, HyprlandConfig.hyprGroupbarIndicatorHeight)
                                        radius: height / 2
                                        color: modelData.active ? "#ffffff" : Qt.rgba(1, 1, 1, 0.25)
                                    }

                                    Text {
                                        visible: HyprlandConfig.hyprGroupbarRenderTitles
                                        anchors.centerIn: parent
                                        anchors.verticalCenterOffset: HyprlandConfig.hyprGroupbarIndicatorHeight > 0 ? -1 : 0
                                        text: modelData.title
                                        font.pixelSize: Math.max(8, Math.min(15, HyprlandConfig.hyprGroupbarFontSize))
                                        font.weight: modelData.active ? Font.Black : Font.Medium
                                        color: HyprlandConfig.hyprGroupbarTextColor
                                        elide: Text.ElideRight
                                        width: parent.width - 10
                                        horizontalAlignment: Text.AlignHCenter
                                    }
                                }
                            }
                        }

                        // الشريط العمودي المكدّس (عند تفعيل stacking)
                        ColumnLayout {
                            visible: HyprlandConfig.hyprGroupbarStacking
                            anchors.top: parent.top
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.margins: 6
                            spacing: 3

                            Repeater {
                                model: [
                                    { title: "Terminal (نشط)", active: true  },
                                    { title: "Browser",        active: false }
                                ]
                                delegate: Rectangle {
                                    required property var modelData
                                    Layout.fillWidth: true
                                    height: Math.max(12, Math.min(24, HyprlandConfig.hyprGroupbarHeight * 0.85))
                                    radius: 6
                                    color: modelData.active ? HyprlandConfig.hyprGroupbarColorActive : HyprlandConfig.hyprGroupbarColorInactive

                                    Text {
                                        visible: HyprlandConfig.hyprGroupbarRenderTitles
                                        anchors.centerIn: parent
                                        text: modelData.title
                                        font.pixelSize: Math.max(8, Math.min(13, HyprlandConfig.hyprGroupbarFontSize))
                                        font.weight: modelData.active ? Font.Black : Font.Medium
                                        color: HyprlandConfig.hyprGroupbarTextColor
                                    }
                                }
                            }
                        }

                        // جسم النافذة الداخلي
                        RowLayout {
                            anchors.bottom: parent.bottom
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.margins: 10
                            spacing: 6
                            MaterialSymbol { icon: "terminal"; size: 15; color: Theme.m3_primary }
                            Text {
                                text: "محتوى النافذة المجمّعة"
                                font.pixelSize: 10
                                font.weight: Font.Bold
                                color: Theme.m3_onSurfaceVariant
                                Layout.fillWidth: true
                            }
                            Text {
                                text: HyprlandConfig.hyprGroupbarStacking ? "مكدّس" : "أفقي"
                                font.pixelSize: 9
                                font.weight: Font.Black
                                color: Theme.m3_primary
                            }
                        }
                    }
                }

                SwitchOption {
                    title: "إظهار شريط المجموعة"
                    description: "group:groupbar:enabled — عرض تبويبات المجموعة أعلى النوافذ"
                    icon: "󰓩"
                    checked: HyprlandConfig.hyprGroupbarEnabled
                    onToggled: function(v) {
                        HyprlandConfig.hyprGroupbarEnabled = v
                        tabRoot.controller.hypr("group:groupbar:enabled", v ? "true" : "false")
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    opacity: HyprlandConfig.hyprGroupbarEnabled ? 1.0 : 0.38
                    Behavior on opacity { NumberAnimation { duration: Appearance.normal } }

                    // ── شبكة ثنائية: ارتفاع الشريط + حجم الخط ──
                    GridLayout {
                        Layout.fillWidth: true
                        Layout.leftMargin: 4; Layout.rightMargin: 4
                        columns: 2
                        columnSpacing: 8
                        rowSpacing: 8

                        // ارتفاع الشريط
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
                                    MaterialSymbol { icon: "height"; size: 16; color: Theme.m3_primary }
                                    Text { text: "ارتفاع الشريط"; font.pixelSize: 12; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.fillWidth: true; elide: Text.ElideRight }
                                    Rectangle {
                                        height: 20; implicitWidth: _gbhVal.implicitWidth + 10; radius: 10
                                        color: Qt.alpha(Theme.m3_primary, 0.16)
                                        Text { id: _gbhVal; anchors.centerIn: parent; text: HyprlandConfig.hyprGroupbarHeight + "px"; font.pixelSize: 10; font.weight: Font.Black; color: Theme.m3_primary }
                                    }
                                }
                                StyleSlider {
                                    Layout.fillWidth: true; Layout.preferredHeight: 32; size: "s"
                                    from: 8; to: 40; stepSize: 1
                                    value: HyprlandConfig.hyprGroupbarHeight
                                    enabled: HyprlandConfig.hyprGroupbarEnabled
                                    showToolTip: false; scrollEnabled: false
                                    onUserMoved: function(v) { HyprlandConfig.hyprGroupbarHeight = Math.round(v) }
                                    onUserReleased: function(v) {
                                        let h = Math.round(v)
                                        HyprlandConfig.hyprGroupbarHeight = h
                                        tabRoot.controller.hypr("group:groupbar:height", h)
                                    }
                                }
                            }
                        }

                        // حجم الخط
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
                                    MaterialSymbol { icon: "format_size"; size: 16; color: Theme.m3_secondary }
                                    Text { text: "حجم الخط"; font.pixelSize: 12; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.fillWidth: true; elide: Text.ElideRight }
                                    Rectangle {
                                        height: 20; implicitWidth: _gbfVal.implicitWidth + 10; radius: 10
                                        color: Qt.alpha(Theme.m3_secondary, 0.16)
                                        Text { id: _gbfVal; anchors.centerIn: parent; text: HyprlandConfig.hyprGroupbarFontSize + "px"; font.pixelSize: 10; font.weight: Font.Black; color: Theme.m3_secondary }
                                    }
                                }
                                StyleSlider {
                                    Layout.fillWidth: true; Layout.preferredHeight: 32; size: "s"
                                    from: 6; to: 24; stepSize: 1
                                    value: HyprlandConfig.hyprGroupbarFontSize
                                    enabled: HyprlandConfig.hyprGroupbarEnabled
                                    showToolTip: false; scrollEnabled: false
                                    onUserMoved: function(v) { HyprlandConfig.hyprGroupbarFontSize = Math.round(v) }
                                    onUserReleased: function(v) {
                                        let f = Math.round(v)
                                        HyprlandConfig.hyprGroupbarFontSize = f
                                        tabRoot.controller.hypr("group:groupbar:font_size", f)
                                    }
                                }
                            }
                        }
                    }

                    // ── ارتفاع مؤشر التبويب النشط ──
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
                                MaterialSymbol { anchors.centerIn: parent; icon: "horizontal_rule"; size: 19; color: Theme.m3_tertiary }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 4
                                RowLayout {
                                    Layout.fillWidth: true
                                    Text { text: "ارتفاع مؤشر التبويب النشط"; font.pixelSize: 13; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.fillWidth: true }
                                    Rectangle {
                                        height: 22; implicitWidth: _gbiVal.implicitWidth + 12; radius: 11
                                        color: Theme.m3_tertiaryContainer
                                        Text { id: _gbiVal; anchors.centerIn: parent; text: HyprlandConfig.hyprGroupbarIndicatorHeight + " px"; font.pixelSize: 11; font.weight: Font.Black; color: Theme.m3_onTertiaryContainer }
                                    }
                                }
                                StyleSlider {
                                    Layout.fillWidth: true; Layout.preferredHeight: 32; size: "s"
                                    from: 0; to: 12; stepSize: 1
                                    value: HyprlandConfig.hyprGroupbarIndicatorHeight
                                    enabled: HyprlandConfig.hyprGroupbarEnabled
                                    showToolTip: false; scrollEnabled: false
                                    onUserMoved: function(v) { HyprlandConfig.hyprGroupbarIndicatorHeight = Math.round(v) }
                                    onUserReleased: function(v) {
                                        let h = Math.round(v)
                                        HyprlandConfig.hyprGroupbarIndicatorHeight = h
                                        tabRoot.controller.hypr("group:groupbar:indicator_height", h)
                                    }
                                }
                            }
                        }
                    }

                    SwitchOption {
                        title: "تدرّج لوني للشريط (Gradients)"
                        description: "group:groupbar:gradients — إضافة عمق وتدرج ناعم لخلفية التبويبات"
                        icon: "󰸌"
                        checked: HyprlandConfig.hyprGroupbarGradients
                        enabled: HyprlandConfig.hyprGroupbarEnabled
                        onToggled: function(v) {
                            HyprlandConfig.hyprGroupbarGradients = v
                            tabRoot.controller.hypr("group:groupbar:gradients", v ? "true" : "false")
                        }
                    }

                    SwitchOption {
                        title: "عرض عناوين النوافذ"
                        description: "group:groupbar:render_titles — إظهار عنوان كل نافذة داخل تبويبها"
                        icon: "󰍔"
                        checked: HyprlandConfig.hyprGroupbarRenderTitles
                        enabled: HyprlandConfig.hyprGroupbarEnabled
                        onToggled: function(v) {
                            HyprlandConfig.hyprGroupbarRenderTitles = v
                            tabRoot.controller.hypr("group:groupbar:render_titles", v ? "true" : "false")
                        }
                    }

                    SwitchOption {
                        title: "تكديس الشريط عمودياً (Stacking)"
                        description: "group:groupbar:stacking — عرض التبويبات فوق بعضها بدلاً من صف واحد"
                        icon: "󰙙"
                        checked: HyprlandConfig.hyprGroupbarStacking
                        enabled: HyprlandConfig.hyprGroupbarEnabled
                        onToggled: function(v) {
                            HyprlandConfig.hyprGroupbarStacking = v
                            tabRoot.controller.hypr("group:groupbar:stacking", v ? "true" : "false")
                        }
                    }

                    SwitchOption {
                        title: "التمرير عند كثرة التبويبات"
                        description: "group:groupbar:scrolling — تمرير التبويبات بعجلة الفأرة عند امتلاء الشريط"
                        icon: "󰕐"
                        checked: HyprlandConfig.hyprGroupbarScrolling
                        enabled: HyprlandConfig.hyprGroupbarEnabled
                        onToggled: function(v) {
                            HyprlandConfig.hyprGroupbarScrolling = v
                            tabRoot.controller.hypr("group:groupbar:scrolling", v ? "true" : "false")
                        }
                    }
                }
            }

            // =================================================================
            // 2) سلوك المجموعات والدمج (Grouping & Merging Behavior)
            // =================================================================
            ContentCard {
                cardTitle: "سلوك المجموعات والدمج"
                cardSubtitle: "قواعد إدراج النوافذ الجديدة، السحب، والدمج بين مساحات العمل"
                cardIcon: "view_agenda"
                accentColor: Theme.m3_secondary
                contentSpacing: 10

                // ── تلميح حول قفل المجموعات ──
                Rectangle {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4; Layout.rightMargin: 4
                    implicitHeight: grpHintRow.implicitHeight + 16
                    radius: 16
                    color: Qt.alpha(Theme.m3_secondaryContainer, 0.35)
                    border.color: Qt.alpha(Theme.m3_secondary, 0.22)
                    border.width: 1

                    RowLayout {
                        id: grpHintRow
                        anchors.fill: parent
                        anchors.margins: 10
                        spacing: 8
                        MaterialSymbol { icon: "info"; size: 16; filled: true; color: Theme.m3_secondary }
                        Text {
                            text: "المجموعة تحوّل النوافذ إلى تبويبات داخل حاوية واحدة. يمكنك قفل المجموعة مؤقتاً عبر اختصارات lockactivegroup أو lockgroups."
                            font.pixelSize: 11; font.weight: Font.Medium; color: Theme.m3_onSurfaceVariant
                            Layout.fillWidth: true; wrapMode: Text.WordWrap
                        }
                    }
                }

                // ── وضع إدخال النافذة بالسحب (Segmented Expressive Cards) ──
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4; Layout.rightMargin: 4
                    spacing: 8

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        MaterialSymbol { icon: "move_group"; size: 17; color: Theme.m3_secondary }
                        Text { text: "إدخال النافذة عند السحب (Drag Into Group)"; font.pixelSize: 13; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.fillWidth: true }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        Repeater {
                            model: [
                                { label: "معطّل",        desc: "0", icon: "block",       val: 0 },
                                { label: "فوق أي نافذة", desc: "1", icon: "select_all",  val: 1 },
                                { label: "الشريط فقط",   desc: "2", icon: "tab",         val: 2 }
                            ]
                            delegate: Rectangle {
                                required property var modelData
                                readonly property bool sel: HyprlandConfig.hyprDragIntoGroup === modelData.val

                                Layout.fillWidth: true
                                Layout.preferredWidth: 1
                                height: 56
                                radius: digMouse.containsPress ? 12 : (sel ? 18 : 15)
                                color: sel ? Theme.m3_secondaryContainer
                                           : (digMouse.containsMouse ? Qt.alpha(Theme.m3_surfaceContainerHighest, 0.78)
                                                                     : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.5))
                                border.color: sel ? Theme.m3_secondary : Qt.alpha(Theme.m3_outlineVariant, 0.28)
                                border.width: sel ? 1.5 : 1
                                scale: digMouse.containsPress ? 0.96 : 1.0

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
                                        color: sel ? Theme.m3_onSecondaryContainer : Theme.m3_onSurfaceVariant
                                    }
                                    Text {
                                        Layout.alignment: Qt.AlignHCenter
                                        text: modelData.label
                                        font.pixelSize: 11
                                        font.weight: sel ? Font.Black : Font.DemiBold
                                        color: sel ? Theme.m3_onSecondaryContainer : Theme.m3_onSurfaceVariant
                                    }
                                }

                                MouseArea {
                                    id: digMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        HyprlandConfig.hyprDragIntoGroup = modelData.val
                                        tabRoot.controller.hypr("group:drag_into_group", modelData.val)
                                    }
                                }
                            }
                        }
                    }
                }

                SwitchOption {
                    title: "إدراج بعد النافذة الحالية"
                    description: "group:insert_after_current — وضع التبويب الجديد بعد التبويب النشط مباشرة"
                    icon: "󰅂"
                    checked: HyprlandConfig.hyprGroupInsertAfterCurrent
                    onToggled: function(v) {
                        HyprlandConfig.hyprGroupInsertAfterCurrent = v
                        tabRoot.controller.hypr("group:insert_after_current", v ? "true" : "false")
                    }
                }

                SwitchOption {
                    title: "التركيز على النافذة المزالة من المجموعة"
                    description: "group:focus_removed_window — نقل التركيز تلقائياً للنافذة عند إخراجها"
                    icon: "󰅘"
                    checked: HyprlandConfig.hyprGroupFocusRemovedWindow
                    onToggled: function(v) {
                        HyprlandConfig.hyprGroupFocusRemovedWindow = v
                        tabRoot.controller.hypr("group:focus_removed_window", v ? "true" : "false")
                    }
                }

                SwitchOption {
                    title: "دمج المجموعات بالسحب"
                    description: "group:merge_groups_on_drag — سحب مجموعة كاملة لدمجها داخل مجموعة أخرى"
                    icon: "󰅄"
                    checked: HyprlandConfig.hyprGroupMergeOnDrag
                    onToggled: function(v) {
                        HyprlandConfig.hyprGroupMergeOnDrag = v
                        tabRoot.controller.hypr("group:merge_groups_on_drag", v ? "true" : "false")
                    }
                }

                SwitchOption {
                    title: "دمج عبر شريط المجموعة"
                    description: "group:merge_groups_on_groupbar — السماح بالدمج عند الإفلات فوق شريط التبويبات"
                    icon: "󰅃"
                    checked: HyprlandConfig.hyprGroupMergeGroupbar
                    onToggled: function(v) {
                        HyprlandConfig.hyprGroupMergeGroupbar = v
                        tabRoot.controller.hypr("group:merge_groups_on_groupbar", v ? "true" : "false")
                    }
                }

                SwitchOption {
                    title: "دمج نافذة عائمة مع مجموعة مرصوفة"
                    description: "group:merge_floated_into_tiled_on_groupbar — عند سحبها إلى شريط مجموعة مرصوفة"
                    icon: "󰖲"
                    checked: HyprlandConfig.hyprMergeFloatedIntoTiledGroupbar
                    onToggled: function(v) {
                        HyprlandConfig.hyprMergeFloatedIntoTiledGroupbar = v
                        tabRoot.controller.hypr("group:merge_floated_into_tiled_on_groupbar", v ? "true" : "false")
                    }
                }

                SwitchOption {
                    title: "دمج عند النقل إلى مساحة عمل"
                    description: "group:group_on_movetoworkspace — دمج النافذة داخل مجموعة وحيدة غير مقفلة في المساحة الهدف"
                    icon: "󰕰"
                    checked: HyprlandConfig.hyprGroupOnMoveToWorkspace
                    onToggled: function(v) {
                        HyprlandConfig.hyprGroupOnMoveToWorkspace = v
                        tabRoot.controller.hypr("group:group_on_movetoworkspace", v ? "true" : "false")
                    }
                }
            }

            // =================================================================
            // 3) ألوان شريط المجموعة (Groupbar Colors)
            // =================================================================
            ContentCard {
                cardTitle: "ألوان شريط المجموعة"
                cardSubtitle: "تخصيص ألوان التبويبات النشطة، الخلفية، والمقفلة بصيغة rgba"
                cardIcon: "palette"
                accentColor: HyprlandConfig.hyprGroupbarEnabled ? Theme.m3_tertiary : Theme.m3_outline
                contentSpacing: 8

                opacity: HyprlandConfig.hyprGroupbarEnabled ? 1.0 : 0.38
                Behavior on opacity { NumberAnimation { duration: Appearance.normal } }

                Repeater {
                    model: [
                        { title: "لون نص التبويبات",       sub: "groupbar:text_color",          key: "text",            prop: "hyprGroupbarTextColor" },
                        { title: "مجموعة نشطة",            sub: "groupbar:col.active",          key: "active",          prop: "hyprGroupbarColorActive" },
                        { title: "مجموعة غير نشطة",        sub: "groupbar:col.inactive",        key: "inactive",        prop: "hyprGroupbarColorInactive" },
                        { title: "مجموعة مقفلة نشطة",     sub: "groupbar:col.locked_active",   key: "locked_active",   prop: "hyprGroupbarColorLockedActive" },
                        { title: "مجموعة مقفلة غير نشطة", sub: "groupbar:col.locked_inactive", key: "locked_inactive", prop: "hyprGroupbarColorLockedInactive" }
                    ]
                    delegate: Rectangle {
                        id: colorCard
                        required property var modelData
                        readonly property string currentColor: HyprlandConfig[modelData.prop]

                        Layout.fillWidth: true
                        Layout.leftMargin: 4; Layout.rightMargin: 4
                        height: 60
                        radius: 18
                        color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.46)
                        border.color: Qt.alpha(Theme.m3_outlineVariant, 0.28)
                        border.width: 1

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 12; anchors.rightMargin: 10
                            spacing: 10

                            // مربع معاينة اللون القابل للنقر لفتح لوحة الألوان
                            Rectangle {
                                width: 38; height: 38; radius: 13
                                color: colorCard.currentColor
                                border.color: Qt.alpha(Theme.m3_onSurface, 0.35)
                                border.width: 1.5
                                scale: swatchM.pressed ? 0.92 : 1.0
                                Behavior on scale { NumberAnimation { duration: 150; easing.type: Easing.OutBack } }

                                MouseArea {
                                    id: swatchM
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    enabled: HyprlandConfig.hyprGroupbarEnabled
                                    onClicked: {
                                        tabRoot.activeColorTarget = colorCard.modelData.key
                                        colorPicker.openWith(Qt.color(colorCard.currentColor))
                                    }
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 1
                                Text {
                                    text: colorCard.modelData.title
                                    font.pixelSize: 12
                                    font.weight: Font.Black
                                    color: Theme.m3_onSurface
                                    elide: Text.ElideRight
                                    Layout.fillWidth: true
                                }
                                Text {
                                    text: colorCard.modelData.sub
                                    font.pixelSize: 10
                                    font.family: "monospace"
                                    color: Theme.m3_onSurfaceVariant
                                    elide: Text.ElideRight
                                    Layout.fillWidth: true
                                }
                            }

                            M3TextField {
                                Layout.preferredWidth: 108
                                placeholderText: "#RRGGBB"
                                text: colorCard.currentColor
                                enabled: HyprlandConfig.hyprGroupbarEnabled
                                onEditingFinished: tabRoot.applyGroupColor(colorCard.modelData.key, text)
                            }

                            Rectangle {
                                width: 36; height: 36; radius: 13
                                color: pickColM.containsMouse ? Theme.m3_tertiary : Theme.m3_tertiaryContainer
                                Behavior on color { ColorAnimation { duration: Appearance.fast } }

                                MaterialSymbol {
                                    anchors.centerIn: parent
                                    icon: "colorize"
                                    size: 16
                                    color: pickColM.containsMouse ? Theme.m3_onTertiary : Theme.m3_onTertiaryContainer
                                }

                                MouseArea {
                                    id: pickColM
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    enabled: HyprlandConfig.hyprGroupbarEnabled
                                    onClicked: {
                                        tabRoot.activeColorTarget = colorCard.modelData.key
                                        colorPicker.openWith(Qt.color(colorCard.currentColor))
                                    }
                                }
                            }
                        }
                    }
                }
            }

            Item { height: 22 }
        }
    }

    // ── لوحة الألوان الكاملة (مشتركة لجميع ألوان شريط المجموعة) ────
    ColorPickerPopup {
        id: colorPicker
        onAccepted: function(pickedColor) {
            tabRoot.applyGroupColor(tabRoot.activeColorTarget, tabRoot.qColorToHex(pickedColor))
        }
    }
}