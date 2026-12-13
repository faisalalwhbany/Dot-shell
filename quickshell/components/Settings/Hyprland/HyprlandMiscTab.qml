// components/Settings/Hyprland/HyprlandMiscTab.qml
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

    function isValidHex(s) { return /^#[0-9a-fA-F]{6}$/.test(s) }
    function hexToHyprRgba(hex) { return "rgba(" + hex.replace("#", "") + "ff)" }

    function qColorToHex(qc) {
        var r = ("0" + Math.round(qc.r * 255).toString(16)).slice(-2)
        var g = ("0" + Math.round(qc.g * 255).toString(16)).slice(-2)
        var b = ("0" + Math.round(qc.b * 255).toString(16)).slice(-2)
        return "#" + r + g + b
    }

    function applyMiscBgColor(hex) {
        if (!isValidHex(hex)) return
        HyprlandConfig.hyprMiscBackgroundColor = hex
        tabRoot.controller.hypr("misc:background_color", tabRoot.hexToHyprRgba(hex))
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
            // 1) الأداء والمزامنة (Performance & Sync)
            // =================================================================
            ContentCard {
                cardTitle: "الأداء ومعدل التحديث"
                cardSubtitle: "تحسين استهلاك الطاقة والمعالج ومزامنة الإطارات (VRR / VFR)"
                cardIcon: "speed"
                cardBadge: HyprlandConfig.hyprVRR ? "VRR ON" : (HyprlandConfig.hyprVfr ? "VFR ON" : "قياسي")
                elevated: true
                accentColor: Theme.m3_primary
                contentSpacing: 10

                SwitchOption {
                    title: "معدل التحديث المتكيف (VRR / Adaptive Sync)"
                    description: "misc:vrr — يزامن تردد الشاشة لتوفير الطاقة ومنع التمزق"
                    icon: "󰍹"
                    checked: HyprlandConfig.hyprVRR
                    onToggled: function(v) {
                        HyprlandConfig.hyprVRR = v
                        tabRoot.controller.hypr("misc:vrr", v ? "1" : "0")
                    }
                }

                // ── بطاقات اختيار وضع VRR (تطوى بسلاسة عند التعطيل) ──
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 8; Layout.rightMargin: 4
                    Layout.maximumHeight: HyprlandConfig.hyprVRR ? (vrrModeCol.implicitHeight + 8) : 0
                    opacity: HyprlandConfig.hyprVRR ? 1.0 : 0.0
                    clip: true

                    Behavior on Layout.maximumHeight { NumberAnimation { duration: Appearance.normal; easing.type: Easing.OutCubic } }
                    Behavior on opacity            { NumberAnimation { duration: Appearance.normal } }

                    ColumnLayout {
                        id: vrrModeCol
                        Layout.fillWidth: true
                        spacing: 6

                        Text { text: "وضع تفعيل VRR"; font.pixelSize: 12; font.weight: Font.Bold; color: Theme.m3_onSurface }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8
                            Repeater {
                                model: [
                                    { label: "معطّل",        icon: "block",      val: 0 },
                                    { label: "دائم",         icon: "all_inclusive", val: 1 },
                                    { label: "ملء الشاشة",   icon: "fullscreen", val: 2 }
                                ]
                                delegate: Rectangle {
                                    required property var modelData
                                    readonly property bool sel: HyprlandConfig.hyprVRRMode === modelData.val

                                    Layout.fillWidth: true
                                    Layout.preferredWidth: 1
                                    height: 48
                                    radius: vrrM.containsPress ? 11 : (sel ? 17 : 14)
                                    color: sel ? Theme.m3_primaryContainer
                                               : (vrrM.containsMouse ? Qt.alpha(Theme.m3_surfaceContainerHighest, 0.78)
                                                                     : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.5))
                                    border.color: sel ? Theme.m3_primary : Qt.alpha(Theme.m3_outlineVariant, 0.28)
                                    border.width: sel ? 1.5 : 1
                                    scale: vrrM.containsPress ? 0.96 : 1.0

                                    Behavior on color        { ColorAnimation  { duration: 150 } }
                                    Behavior on border.color { ColorAnimation  { duration: 150 } }
                                    Behavior on radius       { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                                    Behavior on scale        { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                                    RowLayout {
                                        anchors.centerIn: parent
                                        spacing: 5
                                        MaterialSymbol {
                                            icon: modelData.icon
                                            size: 16
                                            filled: sel
                                            color: sel ? Theme.m3_onPrimaryContainer : Theme.m3_onSurfaceVariant
                                        }
                                        Text {
                                            text: modelData.label
                                            font.pixelSize: 11; font.weight: sel ? Font.Black : Font.DemiBold
                                            color: sel ? Theme.m3_onPrimaryContainer : Theme.m3_onSurfaceVariant
                                        }
                                    }

                                    MouseArea {
                                        id: vrrM
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        enabled: HyprlandConfig.hyprVRR
                                        onClicked: {
                                            HyprlandConfig.hyprVRRMode = modelData.val
                                            tabRoot.controller.hypr("misc:vrr", modelData.val)
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // ── معدل الإطارات للنوافذ غير المركّزة ──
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
                            color: Qt.alpha(Theme.m3_primary, 0.14)
                            MaterialSymbol { anchors.centerIn: parent; icon: "battery_saver"; size: 19; filled: true; color: Theme.m3_primary }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 4
                            RowLayout {
                                Layout.fillWidth: true
                                Text { text: "معدّل الإطارات للنوافذ الخلفية"; font.pixelSize: 13; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.fillWidth: true }
                                Rectangle {
                                    height: 22; implicitWidth: _ufpsVal.implicitWidth + 12; radius: 11
                                    color: Theme.m3_primaryContainer
                                    Text { id: _ufpsVal; anchors.centerIn: parent; text: HyprlandConfig.hyprRenderUnfocusedFps + " FPS"; font.pixelSize: 11; font.weight: Font.Black; color: Theme.m3_onPrimaryContainer }
                                }
                            }
                            StyleSlider {
                                Layout.fillWidth: true; Layout.preferredHeight: 32; size: "s"
                                from: 1; to: 60; stepSize: 1
                                value: HyprlandConfig.hyprRenderUnfocusedFps
                                showToolTip: false; scrollEnabled: false
                                onUserMoved: function(v) { HyprlandConfig.hyprRenderUnfocusedFps = Math.max(1, Math.round(v)) }
                                onUserReleased: function(v) {
                                    let f = Math.max(1, Math.round(v))
                                    HyprlandConfig.hyprRenderUnfocusedFps = f
                                    tabRoot.controller.hypr("misc:render_unfocused_fps", f)
                                }
                            }
                        }
                    }
                }

                SwitchOption {
                    title: "معدل الإطارات المتغيّر (VFR)"
                    description: "misc:vfr — يوفر استهلاك المعالج بعدم الرسم دون داعٍ (مُوصى به)"
                    icon: "󰾆"
                    checked: HyprlandConfig.hyprVfr
                    onToggled: function(v) {
                        HyprlandConfig.hyprVfr = v
                        tabRoot.controller.hypr("misc:vfr", v ? "true" : "false")
                    }
                }

                SwitchOption {
                    title: "تتبع المناطق المتغيرة (Damage Tracking)"
                    description: "إعادة رسم الأجزاء المتغيرة فقط من الشاشة لأقصى كفاءة"
                    icon: "󰕑"
                    checked: HyprlandConfig.hyprDamageTracking
                    onToggled: function(v) { HyprlandConfig.hyprDamageTracking = v }
                }

                SwitchOption {
                    title: "تجاهل إغلاق غطاء اللاب توب (LID)"
                    description: "عدم تعطيل الشاشة الداخلية عند إغلاق الغطاء"
                    icon: "󰌹"
                    checked: HyprlandConfig.hyprIgnoreLid
                    onToggled: function(v) { HyprlandConfig.hyprIgnoreLid = v }
                }
            }

            // =================================================================
            // 2) التركيز وسلوك ملء الشاشة (Focus & Fullscreen Behavior)
            // =================================================================
            ContentCard {
                cardTitle: "التركيز وسلوك ملء الشاشة"
                cardSubtitle: "قواعد انتقال التركيز عند الإغلاق وتفاعل النوافذ في وضع ملء الشاشة"
                cardIcon: "center_focus_strong"
                accentColor: Theme.m3_secondary
                contentSpacing: 10

                // ── سياسة التركيز عند إغلاق النافذة ──
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4; Layout.rightMargin: 4
                    spacing: 6

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        MaterialSymbol { icon: "tab_close"; size: 17; color: Theme.m3_secondary }
                        Text { text: "سياسة التركيز عند إغلاق النافذة"; font.pixelSize: 13; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.fillWidth: true }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        Repeater {
                            model: [
                                { label: "المرشّح التالي",  icon: "skip_next",    val: 0 },
                                { label: "تحت المؤشر",     icon: "mouse",        val: 1 },
                                { label: "الأحدث نشاطاً",  icon: "history",      val: 2 }
                            ]
                            delegate: Rectangle {
                                required property var modelData
                                readonly property bool sel: HyprlandConfig.hyprFocusOnClose === modelData.val

                                Layout.fillWidth: true
                                Layout.preferredWidth: 1
                                height: 50
                                radius: focM.containsPress ? 12 : (sel ? 18 : 15)
                                color: sel ? Theme.m3_secondaryContainer
                                           : (focM.containsMouse ? Qt.alpha(Theme.m3_surfaceContainerHighest, 0.78)
                                                                 : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.5))
                                border.color: sel ? Theme.m3_secondary : Qt.alpha(Theme.m3_outlineVariant, 0.28)
                                border.width: sel ? 1.5 : 1
                                scale: focM.containsPress ? 0.96 : 1.0

                                Behavior on color        { ColorAnimation  { duration: 150 } }
                                Behavior on border.color { ColorAnimation  { duration: 150 } }
                                Behavior on radius       { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                                Behavior on scale        { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                                ColumnLayout {
                                    anchors.centerIn: parent
                                    spacing: 2
                                    MaterialSymbol {
                                        Layout.alignment: Qt.AlignHCenter
                                        icon: modelData.icon
                                        size: 16
                                        filled: sel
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
                                    id: focM
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        HyprlandConfig.hyprFocusOnClose = modelData.val
                                        tabRoot.controller.hypr("input:focus_on_close", modelData.val)
                                    }
                                }
                            }
                        }
                    }
                }

                // ── تتبع مساحة العمل الأولى للنوافذ الجديدة ──
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4; Layout.rightMargin: 4
                    spacing: 6

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        MaterialSymbol { icon: "workspaces"; size: 17; color: Theme.m3_secondary }
                        Text { text: "تتبّع مساحة العمل الأولى للنوافذ الجديدة"; font.pixelSize: 13; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.fillWidth: true }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        Repeater {
                            model: [
                                { label: "معطّل",        val: 0 },
                                { label: "لمرة واحدة",   val: 1 },
                                { label: "دائم (شامل)", val: 2 }
                            ]
                            delegate: Rectangle {
                                required property var modelData
                                readonly property bool sel: HyprlandConfig.hyprInitialWorkspaceTracking === modelData.val

                                Layout.fillWidth: true
                                Layout.preferredWidth: 1
                                height: 42
                                radius: iwtM.containsPress ? 11 : (sel ? 16 : 13)
                                color: sel ? Theme.m3_secondaryContainer
                                           : (iwtM.containsMouse ? Qt.alpha(Theme.m3_surfaceContainerHighest, 0.78)
                                                                 : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.5))
                                border.color: sel ? Theme.m3_secondary : Qt.alpha(Theme.m3_outlineVariant, 0.28)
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
                                    id: iwtM
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        HyprlandConfig.hyprInitialWorkspaceTracking = modelData.val
                                        tabRoot.controller.hypr("misc:initial_workspace_tracking", modelData.val)
                                    }
                                }
                            }
                        }
                    }
                }

                // ── عند طلب التركيز فوق نافذة ملء الشاشة ──
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4; Layout.rightMargin: 4
                    spacing: 6

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        MaterialSymbol { icon: "fullscreen"; size: 17; color: Theme.m3_secondary }
                        Text { text: "عند طلب التركيز فوق نافذة ملء الشاشة"; font.pixelSize: 13; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.fillWidth: true }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        Repeater {
                            model: [
                                { label: "تجاهل الطلب",      val: 0 },
                                { label: "استحواذ فوري",     val: 1 },
                                { label: "إلغاء ملء الشاشة", val: 2 }
                            ]
                            delegate: Rectangle {
                                required property var modelData
                                readonly property bool sel: HyprlandConfig.hyprOnFocusUnderFullscreen === modelData.val

                                Layout.fillWidth: true
                                Layout.preferredWidth: 1
                                height: 42
                                radius: fufM.containsPress ? 11 : (sel ? 16 : 13)
                                color: sel ? Theme.m3_secondaryContainer
                                           : (fufM.containsMouse ? Qt.alpha(Theme.m3_surfaceContainerHighest, 0.78)
                                                                 : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.5))
                                border.color: sel ? Theme.m3_secondary : Qt.alpha(Theme.m3_outlineVariant, 0.28)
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
                                    id: fufM
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        HyprlandConfig.hyprOnFocusUnderFullscreen = modelData.val
                                        tabRoot.controller.hypr("misc:on_focus_under_fullscreen", modelData.val)
                                    }
                                }
                            }
                        }
                    }
                }

                SwitchOption {
                    title: "التركيز عند طلب التفعيل (Focus on Activate)"
                    description: "misc:focus_on_activate — تفعيل النافذة تلقائياً عند طلبها من التطبيق"
                    icon: "󰗣"
                    checked: HyprlandConfig.hyprFocusOnActivate
                    onToggled: function(v) {
                        HyprlandConfig.hyprFocusOnActivate = v
                        tabRoot.controller.hypr("misc:focus_on_activate", v ? "true" : "false")
                    }
                }

                SwitchOption {
                    title: "إبقاء ملء الشاشة بعد إغلاق النافذة"
                    description: "misc:exit_window_retains_fullscreen — نقل وضع ملء الشاشة للنافذة التالية"
                    icon: "󰊓"
                    checked: HyprlandConfig.hyprExitRetainsFullscreen
                    onToggled: function(v) {
                        HyprlandConfig.hyprExitRetainsFullscreen = v
                        tabRoot.controller.hypr("misc:exit_window_retains_fullscreen", v ? "true" : "false")
                    }
                }

                SwitchOption {
                    title: "إخفاء الحدود في وضع ملء الشاشة"
                    description: "إزالة الإطار حول النافذة عند تكبيرها لملء الشاشة"
                    icon: "󰊓"
                    checked: HyprlandConfig.hyprNoBorderFullscreen
                    onToggled: function(v) { HyprlandConfig.hyprNoBorderFullscreen = v }
                }
            }

            // =================================================================
            // 3) الطاقة، التفاعل، وابتلاع الطرفية (Power, Interaction & Swallow)
            // =================================================================
            ContentCard {
                cardTitle: "الطاقة والتفاعل وابتلاع الطرفية"
                cardSubtitle: "إيقاظ الشاشة، أنيميشن السحب اليدوي، وإخفاء الطرفية تلقائياً"
                cardIcon: "bolt"
                accentColor: Theme.m3_tertiary
                contentSpacing: 8

                SwitchOption {
                    title: "تنشيط الشاشة (DPMS) بحركة الماوس"
                    description: "misc:mouse_move_enables_dpms — إيقاظ الشاشة عند تحريك المؤشر"
                    icon: "󰍽"
                    checked: HyprlandConfig.hyprMouseMoveDpms
                    onToggled: function(v) {
                        HyprlandConfig.hyprMouseMoveDpms = v
                        tabRoot.controller.hypr("misc:mouse_move_enables_dpms", v ? "true" : "false")
                    }
                }

                SwitchOption {
                    title: "تنشيط الشاشة (DPMS) بضغط مفتاح"
                    description: "misc:key_press_enables_dpms — إيقاظ الشاشة عند الضغط على لوحة المفاتيح"
                    icon: "󰌌"
                    checked: HyprlandConfig.hyprKeyPressDpms
                    onToggled: function(v) {
                        HyprlandConfig.hyprKeyPressDpms = v
                        tabRoot.controller.hypr("misc:key_press_enables_dpms", v ? "true" : "false")
                    }
                }

                SwitchOption {
                    title: "أنيميشن تغيير الحجم يدوياً"
                    description: "misc:animate_manual_resizes — تنعيم حركة تغيير الأبعاد بالسحب"
                    icon: "󰩨"
                    checked: HyprlandConfig.hyprAnimateManualResizes
                    onToggled: function(v) {
                        HyprlandConfig.hyprAnimateManualResizes = v
                        tabRoot.controller.hypr("misc:animate_manual_resizes", v ? "true" : "false")
                    }
                }

                SwitchOption {
                    title: "أنيميشن سحب النوافذ بالماوس"
                    description: "misc:animate_mouse_windowdragging"
                    icon: "󰇀"
                    checked: HyprlandConfig.hyprAnimateMouseDragging
                    onToggled: function(v) {
                        HyprlandConfig.hyprAnimateMouseDragging = v
                        tabRoot.controller.hypr("misc:animate_mouse_windowdragging", v ? "true" : "false")
                    }
                }

                SwitchOption {
                    title: "اللصق بالزر الأوسط للفأرة"
                    description: "misc:middle_click_paste — لصق النص المحدد تلقائياً عند النقر الأوسط"
                    icon: "󰍽"
                    checked: HyprlandConfig.hyprMiddleClickPaste
                    onToggled: function(v) {
                        HyprlandConfig.hyprMiddleClickPaste = v
                        tabRoot.controller.hypr("misc:middle_click_paste", v ? "true" : "false")
                    }
                }

                SwitchOption {
                    title: "إغلاق مساحة العمل الخاصة إذا فرغت"
                    description: "misc:close_special_on_empty — إخفاء المساحة الخاصة تلقائياً عند إغلاق آخر نافذة"
                    icon: "󰝤"
                    checked: HyprlandConfig.hyprCloseSpecialOnEmpty
                    onToggled: function(v) {
                        HyprlandConfig.hyprCloseSpecialOnEmpty = v
                        tabRoot.controller.hypr("misc:close_special_on_empty", v ? "true" : "false")
                    }
                }

                SwitchOption {
                    title: "تتبّع السحب والإفلات دائماً (Drag & Drop)"
                    description: "misc:always_follow_on_dnd"
                    icon: "󰆒"
                    checked: HyprlandConfig.hyprAlwaysFollowDnd
                    onToggled: function(v) {
                        HyprlandConfig.hyprAlwaysFollowDnd = v
                        tabRoot.controller.hypr("misc:always_follow_on_dnd", v ? "true" : "false")
                    }
                }

                SwitchOption {
                    title: "الطبقات تحتكر تركيز لوحة المفاتيح"
                    description: "layers:layers_hog_keyboard_focus"
                    icon: "󰌌"
                    checked: HyprlandConfig.hyprLayersHogFocus
                    onToggled: function(v) {
                        HyprlandConfig.hyprLayersHogFocus = v
                        tabRoot.controller.hypr("layers:layers_hog_keyboard_focus", v ? "true" : "false")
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

                SwitchOption {
                    title: "ابتلاع الطرفية (Window Swallowing)"
                    description: "misc:enable_swallow — إخفاء نافذة الطرفية مؤقتاً عند تشغيل تطبيق رسومي منها"
                    icon: "󰆍"
                    checked: HyprlandConfig.hyprEnableSwallow
                    onToggled: function(v) {
                        HyprlandConfig.hyprEnableSwallow = v
                        tabRoot.controller.hypr("misc:enable_swallow", v ? "true" : "false")
                    }
                }

                // ── بطاقة أنماط الطرفية (تطوى بسلاسة عند تعطيل Swallow) ──
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4; Layout.rightMargin: 4
                    Layout.maximumHeight: HyprlandConfig.hyprEnableSwallow ? (swallowBox.implicitHeight + 8) : 0
                    opacity: HyprlandConfig.hyprEnableSwallow ? 1.0 : 0.0
                    clip: true

                    Behavior on Layout.maximumHeight { NumberAnimation { duration: Appearance.normal; easing.type: Easing.OutCubic } }
                    Behavior on opacity            { NumberAnimation { duration: Appearance.normal } }

                    Rectangle {
                        id: swallowBox
                        Layout.fillWidth: true
                        implicitHeight: swallowInnerCol.implicitHeight + 24
                        radius: 20
                        color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.42)
                        border.color: Qt.alpha(Theme.m3_outlineVariant, 0.28); border.width: 1

                        ColumnLayout {
                            id: swallowInnerCol
                            anchors.fill: parent
                            anchors.margins: 12
                            spacing: 10

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 8
                                MaterialSymbol { icon: "terminal"; size: 17; color: Theme.m3_tertiary }
                                Text { text: "أنماط Regex للطرفية والاستثناءات"; font.pixelSize: 12; font.weight: Font.Black; color: Theme.m3_onSurface; Layout.fillWidth: true }
                            }

                            M3TextField {
                                id: swallowField
                                Layout.fillWidth: true
                                enabled: HyprlandConfig.hyprEnableSwallow
                                placeholderText: "نمط الطرفية — مثال: ^(kitty|foot|Alacritty)$"
                                text: HyprlandConfig.hyprSwallowRegex
                                onEditingFinished: {
                                    HyprlandConfig.hyprSwallowRegex = text
                                    tabRoot.controller.hypr("misc:swallow_regex", text)
                                }
                            }

                            M3TextField {
                                id: swallowExceptionField
                                Layout.fillWidth: true
                                enabled: HyprlandConfig.hyprEnableSwallow
                                placeholderText: "نمط الاستثناء — مثال: .*wev.*"
                                text: HyprlandConfig.hyprSwallowExceptionRegex
                                onEditingFinished: {
                                    HyprlandConfig.hyprSwallowExceptionRegex = text
                                    tabRoot.controller.hypr("misc:swallow_exception_regex", text)
                                }
                            }

                            Rectangle {
                                Layout.fillWidth: true
                                implicitHeight: swHintRow.implicitHeight + 14
                                radius: 14
                                color: Qt.alpha(Theme.m3_tertiaryContainer, 0.35)
                                border.color: Qt.alpha(Theme.m3_tertiary, 0.22); border.width: 1

                                RowLayout {
                                    id: swHintRow
                                    anchors.fill: parent
                                    anchors.margins: 8
                                    spacing: 8
                                    MaterialSymbol { icon: "info"; size: 15; filled: true; color: Theme.m3_tertiary }
                                    Text {
                                        text: "النوافذ التي يطابق عنوانها نمط الاستثناء لن تُبتلع حتى لو فُتحت من طرفية مطابقة"
                                        font.pixelSize: 10; font.weight: Font.Medium; color: Theme.m3_onSurfaceVariant
                                        Layout.fillWidth: true; wrapMode: Text.WordWrap
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // =================================================================
            // 4) الأمان وقفل الشاشة (Security & Session Lock)
            // =================================================================
            ContentCard {
                cardTitle: "الأمان وقفل الشاشة"
                cardSubtitle: "إدارة استعادة الجلسة، الخلفية أثناء القفل، وشاشة الطوارئ"
                cardIcon: "lock"
                cardBadge: HyprlandConfig.hyprAllowSessionLockRestore ? "محمي" : "قياسي"
                accentColor: Theme.m3_primary
                contentSpacing: 8

                SwitchOption {
                    title: "رؤية عبر شاشة القفل (Session Lock Xray)"
                    description: "misc:session_lock_xray — يبقي مساحات العمل تُرسَم خلف شاشة القفل"
                    icon: "󰈈"
                    checked: HyprlandConfig.hyprSessionLockXray
                    onToggled: function(v) {
                        HyprlandConfig.hyprSessionLockXray = v
                        tabRoot.controller.hypr("misc:session_lock_xray", v ? "true" : "false")
                    }
                }

                SwitchOption {
                    title: "استعادة شاشة القفل تلقائياً"
                    description: "misc:allow_session_lock_restore — إعادة تشغيل القفل فوراً إذا انهار أثناء القفل"
                    icon: "󰑓"
                    checked: HyprlandConfig.hyprAllowSessionLockRestore
                    onToggled: function(v) {
                        HyprlandConfig.hyprAllowSessionLockRestore = v
                        tabRoot.controller.hypr("misc:allow_session_lock_restore", v ? "true" : "false")
                    }
                }

                // ── تأخير شاشة الطوارئ عند فشل القفل ──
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
                            color: Qt.alpha(Theme.m3_primary, 0.14)
                            MaterialSymbol { anchors.centerIn: parent; icon: "shield"; size: 19; filled: true; color: Theme.m3_primary }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 4
                            RowLayout {
                                Layout.fillWidth: true
                                Text { text: "تأخير شاشة الطوارئ (Lockdead Delay)"; font.pixelSize: 13; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.fillWidth: true }
                                Rectangle {
                                    height: 22; implicitWidth: _ldVal.implicitWidth + 12; radius: 11
                                    color: Theme.m3_primaryContainer
                                    Text { id: _ldVal; anchors.centerIn: parent; text: HyprlandConfig.hyprLockdeadScreenDelay + " ms"; font.pixelSize: 11; font.weight: Font.Black; color: Theme.m3_onPrimaryContainer }
                                }
                            }
                            StyleSlider {
                                Layout.fillWidth: true; Layout.preferredHeight: 32; size: "s"
                                from: 0; to: 5000; stepSize: 100
                                value: HyprlandConfig.hyprLockdeadScreenDelay
                                showToolTip: false; scrollEnabled: false
                                onUserMoved: function(v) { HyprlandConfig.hyprLockdeadScreenDelay = Math.round(v) }
                                onUserReleased: function(v) {
                                    let d = Math.round(v)
                                    HyprlandConfig.hyprLockdeadScreenDelay = d
                                    tabRoot.controller.hypr("misc:lockdead_screen_delay", d)
                                }
                            }
                        }
                    }
                }
            }

            // =================================================================
            // 5) البدء، المظهر العام، واستقرار التطبيقات (Startup & ANR)
            // =================================================================
            ContentCard {
                cardTitle: "البدء والمظهر العام واستقرار التطبيقات"
                cardSubtitle: "شعار البداية، التحميل التلقائي، وتنبيهات تجمّد التطبيقات (ANR)"
                cardIcon: "tune"
                accentColor: Theme.m3_secondary
                contentSpacing: 8

                SwitchOption {
                    title: "تعطيل شعار هايبرلاند"
                    description: "misc:disable_hyprland_logo — إخفاء الشعار الافتراضي عند غياب الخلفية"
                    icon: "󰍜"
                    checked: HyprlandConfig.hyprDisableLogo
                    onToggled: function(v) {
                        HyprlandConfig.hyprDisableLogo = v
                        tabRoot.controller.hypr("misc:disable_hyprland_logo", v ? "true" : "false")
                    }
                }

                SwitchOption {
                    title: "تعطيل شاشة البدء (Splash)"
                    description: "misc:disable_splash_rendering — إخفاء العبارات الترحيبية عند التشغيل"
                    icon: "󰸉"
                    checked: HyprlandConfig.hyprDisableSplash
                    onToggled: function(v) {
                        HyprlandConfig.hyprDisableSplash = v
                        tabRoot.controller.hypr("misc:disable_splash_rendering", v ? "true" : "false")
                    }
                }

                SwitchOption {
                    title: "تعطيل إعادة التحميل التلقائي"
                    description: "misc:disable_autoreload — إيقاف المراقبة التلقائية لملف الإعدادات"
                    icon: "󰑓"
                    checked: HyprlandConfig.hyprDisableAutoreload
                    onToggled: function(v) {
                        HyprlandConfig.hyprDisableAutoreload = v
                        tabRoot.controller.hypr("misc:disable_autoreload", v ? "true" : "false")
                    }
                }

                SwitchOption {
                    title: "لون خلفية مخصص"
                    description: "misc:background_color — لون صلب يظهر خلف الخلفية أو عند غيابها"
                    icon: "󰏘"
                    checked: HyprlandConfig.hyprMiscBackgroundColorEnabled
                    onToggled: function(v) {
                        HyprlandConfig.hyprMiscBackgroundColorEnabled = v
                        if (v) tabRoot.controller.hypr("misc:background_color", tabRoot.hexToHyprRgba(HyprlandConfig.hyprMiscBackgroundColor))
                    }
                }

                // ── بطاقة اختيار لون الخلفية المخصص ──
                Rectangle {
                    visible: HyprlandConfig.hyprMiscBackgroundColorEnabled
                    Layout.fillWidth: true
                    Layout.leftMargin: 4; Layout.rightMargin: 4
                    height: 58; radius: 18
                    color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.46)
                    border.color: Qt.alpha(Theme.m3_outlineVariant, 0.28); border.width: 1

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12; anchors.rightMargin: 10
                        spacing: 10

                        Rectangle {
                            width: 38; height: 38; radius: 13
                            color: tabRoot.isValidHex(bgColorField.text) ? bgColorField.text : "#000000"
                            border.color: Qt.alpha(Theme.m3_onSurface, 0.35); border.width: 1.5
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: miscColorPicker.openWith(Qt.color(HyprlandConfig.hyprMiscBackgroundColor))
                            }
                        }

                        M3TextField {
                            id: bgColorField
                            Layout.fillWidth: true
                            placeholderText: "#RRGGBB"
                            text: HyprlandConfig.hyprMiscBackgroundColor
                            onEditingFinished: tabRoot.applyMiscBgColor(text)
                        }

                        Rectangle {
                            width: 36; height: 36; radius: 13
                            color: bgPickM.containsMouse ? Theme.m3_secondary : Theme.m3_secondaryContainer
                            Behavior on color { ColorAnimation { duration: Appearance.fast } }

                            MaterialSymbol {
                                anchors.centerIn: parent
                                icon: "colorize"
                                size: 16
                                color: bgPickM.containsMouse ? Theme.m3_onSecondary : Theme.m3_onSecondaryContainer
                            }
                            MouseArea {
                                id: bgPickM
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: miscColorPicker.openWith(Qt.color(HyprlandConfig.hyprMiscBackgroundColor))
                            }
                        }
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

                SwitchOption {
                    title: "تنبيه عدم الاستجابة للتطبيقات (ANR)"
                    description: "misc:enable_anr_dialog — إظهار نافذة تحذير عند تجمّد تطبيق"
                    icon: "󰀦"
                    checked: HyprlandConfig.hyprEnableAnrDialog
                    onToggled: function(v) {
                        HyprlandConfig.hyprEnableAnrDialog = v
                        tabRoot.controller.hypr("misc:enable_anr_dialog", v ? "true" : "false")
                    }
                }

                // ── عتبة تنبيه عدم الاستجابة (تطوى بسلاسة) ──
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 8; Layout.rightMargin: 4
                    Layout.maximumHeight: HyprlandConfig.hyprEnableAnrDialog ? (anrBox.implicitHeight + 8) : 0
                    opacity: HyprlandConfig.hyprEnableAnrDialog ? 1.0 : 0.0
                    clip: true

                    Behavior on Layout.maximumHeight { NumberAnimation { duration: Appearance.normal; easing.type: Easing.OutCubic } }
                    Behavior on opacity            { NumberAnimation { duration: Appearance.normal } }

                    Rectangle {
                        id: anrBox
                        Layout.fillWidth: true
                        height: 68; radius: 18
                        color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.48)
                        border.color: Qt.alpha(Theme.m3_outlineVariant, 0.28); border.width: 1

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 14; anchors.rightMargin: 14
                            spacing: 12

                            Rectangle {
                                width: 36; height: 36; radius: 12
                                color: Qt.alpha(Theme.m3_secondary, 0.14)
                                MaterialSymbol { anchors.centerIn: parent; icon: "notification_important"; size: 18; color: Theme.m3_secondary }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 4
                                RowLayout {
                                    Layout.fillWidth: true
                                    Text { text: "عتبة تنبيه عدم الاستجابة (Missed Pings)"; font.pixelSize: 13; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.fillWidth: true }
                                    Rectangle {
                                        height: 22; implicitWidth: _anrVal.implicitWidth + 12; radius: 11
                                        color: Theme.m3_secondaryContainer
                                        Text { id: _anrVal; anchors.centerIn: parent; text: HyprlandConfig.hyprAnrMissedPings + " محاولة"; font.pixelSize: 11; font.weight: Font.Black; color: Theme.m3_onSecondaryContainer }
                                    }
                                }
                                StyleSlider {
                                    Layout.fillWidth: true; Layout.preferredHeight: 32; size: "s"
                                    from: 1; to: 20; stepSize: 1
                                    value: HyprlandConfig.hyprAnrMissedPings
                                    enabled: HyprlandConfig.hyprEnableAnrDialog
                                    showToolTip: false; scrollEnabled: false
                                    onUserMoved: function(v) { HyprlandConfig.hyprAnrMissedPings = Math.round(v) }
                                    onUserReleased: function(v) {
                                        let p = Math.round(v)
                                        HyprlandConfig.hyprAnrMissedPings = p
                                        tabRoot.controller.hypr("misc:anr_missed_pings", p)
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

    ColorPickerPopup {
        id: miscColorPicker
        onAccepted: function(pickedColor) {
            tabRoot.applyMiscBgColor(tabRoot.qColorToHex(pickedColor))
        }
    }
}