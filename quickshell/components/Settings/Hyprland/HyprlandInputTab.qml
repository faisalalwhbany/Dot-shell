// components/Settings/Hyprland/HyprlandInputTab.qml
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
            // 1) الماوس وتتبع التركيز (Mouse & Focus Behavior)
            // =================================================================
            ContentCard {
                cardTitle: "الماوس وتتبع التركيز"
                cardSubtitle: "ضبط حساسية المؤشر، التسارع، وسلوك انتقال التركيز بين النوافذ"
                cardIcon: "mouse"
                cardBadge: (HyprlandConfig.hyprMouseSensitivity >= 0 ? "+" : "") + HyprlandConfig.hyprMouseSensitivity.toFixed(1)
                elevated: true
                accentColor: Theme.m3_primary
                contentSpacing: 10

                // ── حساسية الماوس ──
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
                            MaterialSymbol { anchors.centerIn: parent; icon: "speed"; size: 19; filled: true; color: Theme.m3_primary }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 4
                            RowLayout {
                                Layout.fillWidth: true
                                Text { text: "حساسية الماوس (−1.0 → +1.0)"; font.pixelSize: 13; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.fillWidth: true }
                                Rectangle {
                                    height: 22; implicitWidth: _msensVal.implicitWidth + 12; radius: 11
                                    color: Theme.m3_primaryContainer
                                    Text {
                                        id: _msensVal
                                        anchors.centerIn: parent
                                        text: (HyprlandConfig.hyprMouseSensitivity >= 0 ? "+" : "") + HyprlandConfig.hyprMouseSensitivity.toFixed(1)
                                        font.pixelSize: 11; font.weight: Font.Black; color: Theme.m3_onPrimaryContainer
                                    }
                                }
                            }
                            StyleSlider {
                                Layout.fillWidth: true; Layout.preferredHeight: 32; size: "s"
                                from: 0; to: 100; stepSize: 1
                                value: (HyprlandConfig.hyprMouseSensitivity + 1) / 2 * 100
                                showToolTip: false; scrollEnabled: false
                                onUserMoved: function(v) { HyprlandConfig.hyprMouseSensitivity = parseFloat((-1 + v/100*2).toFixed(1)) }
                                onUserReleased: function(v) {
                                    let s = parseFloat((-1 + v/100*2).toFixed(1))
                                    HyprlandConfig.hyprMouseSensitivity = s
                                    tabRoot.controller.hypr("input:sensitivity", s)
                                }
                            }
                        }
                    }
                }

                // ── منحنى التسارع (Segmented Expressive Cards) ──
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4; Layout.rightMargin: 4
                    spacing: 6

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        MaterialSymbol { icon: "trending_up"; size: 17; color: Theme.m3_primary }
                        Text { text: "منحنى التسارع (Accel Profile)"; font.pixelSize: 13; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.fillWidth: true }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        Repeater {
                            model: [
                                { label: "افتراضي",  icon: "auto_awesome", val: ""         },
                                { label: "Adaptive", icon: "show_chart",   val: "adaptive" },
                                { label: "Flat",     icon: "horizontal_rule", val: "flat"  }
                            ]
                            delegate: Rectangle {
                                required property var modelData
                                readonly property bool sel: HyprlandConfig.hyprAccelProfile === modelData.val

                                Layout.fillWidth: true
                                Layout.preferredWidth: 1
                                height: 50
                                radius: apMouse.containsPress ? 12 : (sel ? 18 : 15)
                                color: sel ? Theme.m3_primaryContainer
                                           : (apMouse.containsMouse ? Qt.alpha(Theme.m3_surfaceContainerHighest, 0.78)
                                                                    : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.5))
                                border.color: sel ? Theme.m3_primary : Qt.alpha(Theme.m3_outlineVariant, 0.28)
                                border.width: sel ? 1.5 : 1
                                scale: apMouse.containsPress ? 0.96 : 1.0

                                Behavior on color        { ColorAnimation  { duration: 160 } }
                                Behavior on border.color { ColorAnimation  { duration: 160 } }
                                Behavior on radius       { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                                Behavior on scale        { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                                RowLayout {
                                    anchors.centerIn: parent
                                    spacing: 6
                                    MaterialSymbol {
                                        icon: modelData.icon
                                        size: 17
                                        filled: sel
                                        color: sel ? Theme.m3_onPrimaryContainer : Theme.m3_onSurfaceVariant
                                    }
                                    Text {
                                        text: modelData.label
                                        font.pixelSize: 12
                                        font.weight: sel ? Font.Black : Font.DemiBold
                                        color: sel ? Theme.m3_onPrimaryContainer : Theme.m3_onSurfaceVariant
                                    }
                                }

                                MouseArea {
                                    id: apMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        HyprlandConfig.hyprAccelProfile = modelData.val
                                        tabRoot.controller.hypr("input:accel_profile", modelData.val)
                                    }
                                }
                            }
                        }
                    }
                }

                SwitchOption {
                    title: "تعطيل تسارع المؤشر بالكامل"
                    description: "input:force_no_accel — سرعة خام 1:1 بلا أي منحنى تسارع"
                    icon: "󰓪"
                    checked: HyprlandConfig.hyprForceNoAccel
                    onToggled: function(v) {
                        HyprlandConfig.hyprForceNoAccel = v
                        tabRoot.controller.hypr("input:force_no_accel", v ? "true" : "false")
                    }
                }

                SwitchOption {
                    title: "التمرير الطبيعي (Natural Scroll)"
                    description: "input:natural_scroll — عكس اتجاه التمرير للماوس ولوحة اللمس معاً"
                    icon: "󰸽"
                    checked: HyprlandConfig.hyprNaturalScroll
                    onToggled: function(v) {
                        HyprlandConfig.hyprNaturalScroll = v
                        tabRoot.controller.hypr("input:natural_scroll", v ? "true" : "false")
                    }
                }

                SwitchOption {
                    title: "استخدام اليد اليسرى"
                    description: "input:left_handed — يعكس أزرار الماوس الأساسية"
                    icon: "󰹆"
                    checked: HyprlandConfig.hyprLeftHanded
                    onToggled: function(v) {
                        HyprlandConfig.hyprLeftHanded = v
                        tabRoot.controller.hypr("input:left_handed", v ? "true" : "false")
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
                    title: "التركيز يتبع الماوس"
                    description: "input:follow_mouse — النافذة تحت المؤشر تصبح نشطة تلقائياً"
                    icon: "󰇀"
                    checked: HyprlandConfig.hyprFollowMouse
                    onToggled: function(v) {
                        HyprlandConfig.hyprFollowMouse = v
                        tabRoot.controller.hypr("input:follow_mouse", v ? "1" : "0")
                    }
                }

                ExpandableCard {
                    Layout.leftMargin: 4
                    Layout.rightMargin: 4
                    headerIcon: "󰗣"
                    headerTitle: "تفاصيل تتبّع التركيز"
                    headerSubtitle: "نمط " + HyprlandConfig.hyprFollowMouseMode + " · عتبة " + HyprlandConfig.hyprFollowMouseThreshold.toFixed(1)
                    opacity: HyprlandConfig.hyprFollowMouse ? 1.0 : 0.38
                    Behavior on opacity { NumberAnimation { duration: Appearance.normal } }

                    Item { height: 4 }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 10

                        // طريقة تتبع التركيز (Segmented Cards)
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 6
                            Text { text: "طريقة تتبّع التركيز"; font.pixelSize: 12; font.weight: Font.Bold; color: Theme.m3_onSurface }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 6
                                Repeater {
                                    model: [
                                        { label: "تتبّع كامل", val: 0 },
                                        { label: "تتبّع مرن", val: 1 },
                                        { label: "بلا تلقائي", val: 2 },
                                        { label: "معطّل",      val: 3 }
                                    ]
                                    delegate: Rectangle {
                                        required property var modelData
                                        readonly property bool sel: HyprlandConfig.hyprFollowMouseMode === modelData.val

                                        Layout.fillWidth: true
                                        Layout.preferredWidth: 1
                                        height: 46
                                        radius: fmMouse.containsPress ? 11 : (sel ? 16 : 13)
                                        color: sel ? Theme.m3_primaryContainer
                                                   : (fmMouse.containsMouse ? Qt.alpha(Theme.m3_surfaceContainerHighest, 0.78)
                                                                            : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.5))
                                        border.color: sel ? Theme.m3_primary : Qt.alpha(Theme.m3_outlineVariant, 0.28)
                                        border.width: sel ? 1.5 : 1

                                        Behavior on color  { ColorAnimation  { duration: 150 } }
                                        Behavior on radius { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }

                                        ColumnLayout {
                                            anchors.centerIn: parent
                                            spacing: 1
                                            Text {
                                                Layout.alignment: Qt.AlignHCenter
                                                text: String(modelData.val)
                                                font.pixelSize: 11; font.weight: Font.Black
                                                color: sel ? Theme.m3_onPrimaryContainer : Theme.m3_primary
                                            }
                                            Text {
                                                Layout.alignment: Qt.AlignHCenter
                                                text: modelData.label
                                                font.pixelSize: 10; font.weight: sel ? Font.Bold : Font.Medium
                                                color: sel ? Theme.m3_onPrimaryContainer : Theme.m3_onSurfaceVariant
                                            }
                                        }

                                        MouseArea {
                                            id: fmMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            enabled: HyprlandConfig.hyprFollowMouse
                                            onClicked: {
                                                HyprlandConfig.hyprFollowMouseMode = modelData.val
                                                tabRoot.controller.hypr("input:follow_mouse", modelData.val)
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        // عتبة الحركة لتفعيل التتبع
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
                                    color: Qt.alpha(Theme.m3_primary, 0.14)
                                    MaterialSymbol { anchors.centerIn: parent; icon: "near_me"; size: 18; color: Theme.m3_primary }
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 4
                                    RowLayout {
                                        Layout.fillWidth: true
                                        Text { text: "عتبة الحركة لتفعيل التتبّع"; font.pixelSize: 13; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.fillWidth: true }
                                        Rectangle {
                                            height: 22; implicitWidth: _fmtVal.implicitWidth + 12; radius: 11
                                            color: Theme.m3_primaryContainer
                                            Text { id: _fmtVal; anchors.centerIn: parent; text: HyprlandConfig.hyprFollowMouseThreshold.toFixed(1); font.pixelSize: 11; font.weight: Font.Black; color: Theme.m3_onPrimaryContainer }
                                        }
                                    }
                                    StyleSlider {
                                        Layout.fillWidth: true; Layout.preferredHeight: 32; size: "s"
                                        from: 0; to: 20; stepSize: 0.5
                                        value: HyprlandConfig.hyprFollowMouseThreshold
                                        enabled: HyprlandConfig.hyprFollowMouse
                                        showToolTip: false; scrollEnabled: false
                                        onUserMoved: function(v) { HyprlandConfig.hyprFollowMouseThreshold = parseFloat(v.toFixed(1)) }
                                        onUserReleased: function(v) {
                                            let t = parseFloat(v.toFixed(1))
                                            HyprlandConfig.hyprFollowMouseThreshold = t
                                            tabRoot.controller.hypr("input:follow_mouse_threshold", t)
                                        }
                                    }
                                }
                            }
                        }

                        SwitchOption {
                            title: "إعادة التركيز عند تحريك النافذة"
                            description: "input:mouse_refocus"
                            icon: "󰆾"
                            checked: HyprlandConfig.hyprMouseRefocus
                            enabled: HyprlandConfig.hyprFollowMouse
                            onToggled: function(v) {
                                HyprlandConfig.hyprMouseRefocus = v
                                tabRoot.controller.hypr("input:mouse_refocus", v ? "true" : "false")
                            }
                        }
                    }
                }

                VerticalOptions {
                    title: "التركيز عند التبديل من نافذة عائمة"
                    icon: "󰖲"
                    options: ["0 — تعطيل", "1 — تركيز افتراضي", "2 — تركيز إجباري"]
                    values: [0, 1, 2]
                    current: HyprlandConfig.hyprFloatSwitchOverrideFocus
                    onPicked: function(v) {
                        HyprlandConfig.hyprFloatSwitchOverrideFocus = v
                        tabRoot.controller.hypr("input:float_switch_override_focus", v)
                    }
                }

                SwitchOption {
                    title: "تجاوز مساحة العمل الخاصة"
                    description: "special_fallthrough — يسمح بالتركيز على النوافذ خلف مساحة العمل الخاصة"
                    icon: "󰝤"
                    checked: HyprlandConfig.hyprSpecialFallthrough
                    onToggled: function(v) {
                        HyprlandConfig.hyprSpecialFallthrough = v
                        tabRoot.controller.hypr("input:special_fallthrough", v ? "true" : "false")
                    }
                }

                VerticalOptions {
                    title: "أحداث التمرير خارج النافذة"
                    icon: "󰕹"
                    options: ["0 — تجاهل", "1 — إرسال للنافذة السفلية", "2 — إرسال دائماً", "3 — إرسال للطبقات فقط"]
                    values: [0, 1, 2, 3]
                    current: HyprlandConfig.hyprOffWindowAxisEvents
                    onPicked: function(v) {
                        HyprlandConfig.hyprOffWindowAxisEvents = v
                        tabRoot.controller.hypr("input:off_window_axis_events", v)
                    }
                }
            }

            // =================================================================
            // 2) لوحة اللمس (Touchpad)
            // =================================================================
            ContentCard {
                cardTitle: "لوحة اللمس (Touchpad)"
                cardSubtitle: "تخصيص النقر، السحب، التمرير الطبيعي، وحماية الكتابة"
                cardIcon: "touch_app"
                cardBadge: HyprlandConfig.hyprScrollFactor.toFixed(1) + "×"
                accentColor: Theme.m3_secondary
                contentSpacing: 8

                // ── معامل سرعة التمرير ──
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
                            MaterialSymbol { anchors.centerIn: parent; icon: "unfold_more"; size: 19; color: Theme.m3_secondary }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 4
                            RowLayout {
                                Layout.fillWidth: true
                                Text { text: "معامل سرعة التمرير (Scroll Factor)"; font.pixelSize: 13; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.fillWidth: true }
                                Rectangle {
                                    height: 22; implicitWidth: _sfVal.implicitWidth + 12; radius: 11
                                    color: Theme.m3_secondaryContainer
                                    Text { id: _sfVal; anchors.centerIn: parent; text: HyprlandConfig.hyprScrollFactor.toFixed(1) + "×"; font.pixelSize: 11; font.weight: Font.Black; color: Theme.m3_onSecondaryContainer }
                                }
                            }
                            StyleSlider {
                                Layout.fillWidth: true; Layout.preferredHeight: 32; size: "s"
                                from: 0; to: 100; stepSize: 1
                                value: HyprlandConfig.hyprScrollFactor / 3 * 100
                                showToolTip: false; scrollEnabled: false
                                onUserMoved: function(v) { HyprlandConfig.hyprScrollFactor = parseFloat((v/100*3).toFixed(1)) }
                                onUserReleased: function(v) {
                                    let f = parseFloat((v/100*3).toFixed(1))
                                    HyprlandConfig.hyprScrollFactor = f
                                    tabRoot.controller.hypr("input:touchpad:scroll_factor", f)
                                }
                            }
                        }
                    }
                }

                SwitchOption {
                    title: "تعطيل لوحة اللمس عند الكتابة"
                    description: "touchpad:disable_while_typing — منع اللمس غير المقصود أثناء الطباعة"
                    icon: "󰌌"
                    checked: HyprlandConfig.hyprDisableWhileTyping
                    onToggled: function(v) {
                        HyprlandConfig.hyprDisableWhileTyping = v
                        tabRoot.controller.hypr("input:touchpad:disable_while_typing", v ? "true" : "false")
                    }
                }

                SwitchOption {
                    title: "التمرير الطبيعي (لوحة اللمس فقط)"
                    description: "touchpad:natural_scroll — مستقل عن إعداد الماوس أعلاه"
                    icon: "󰸽"
                    checked: HyprlandConfig.hyprTouchpadNaturalScroll
                    onToggled: function(v) {
                        HyprlandConfig.hyprTouchpadNaturalScroll = v
                        tabRoot.controller.hypr("input:touchpad:natural_scroll", v ? "true" : "false")
                    }
                }

                SwitchOption {
                    title: "النقر للضغط (Tap to Click)"
                    description: "touchpad:tap-to-click — لمسة خفيفة تعمل كزر أيسر"
                    icon: "󰆱"
                    checked: HyprlandConfig.hyprTapToClick
                    onToggled: function(v) {
                        HyprlandConfig.hyprTapToClick = v
                        tabRoot.controller.hypr("input:touchpad:tap-to-click", v ? "true" : "false")
                    }
                }

                SwitchOption {
                    title: "النقر والسحب (Tap and Drag)"
                    description: "touchpad:tap-and-drag — نقرة مزدوجة مع السحب لتحريك العناصر"
                    icon: "󰆽"
                    checked: HyprlandConfig.hyprTapAndDrag
                    onToggled: function(v) {
                        HyprlandConfig.hyprTapAndDrag = v
                        tabRoot.controller.hypr("input:touchpad:tap-and-drag", v ? "true" : "false")
                    }
                }

                SwitchOption {
                    title: "قفل السحب (Drag Lock)"
                    description: "touchpad:drag_lock — يبقي السحب فعّالاً بعد رفع الإصبع لحظياً"
                    icon: "󰌾"
                    checked: HyprlandConfig.hyprDragLock
                    onToggled: function(v) {
                        HyprlandConfig.hyprDragLock = v
                        tabRoot.controller.hypr("input:touchpad:drag_lock", v ? "true" : "false")
                    }
                }

                SwitchOption {
                    title: "نقر بعدة أصابع كأزرار"
                    description: "clickfinger_behavior — نقرة بإصبعين = زر يمين، بثلاثة = زر أوسط"
                    icon: "󰅶"
                    checked: HyprlandConfig.hyprClickfingerBehavior
                    onToggled: function(v) {
                        HyprlandConfig.hyprClickfingerBehavior = v
                        tabRoot.controller.hypr("input:touchpad:clickfinger_behavior", v ? "true" : "false")
                    }
                }

                SwitchOption {
                    title: "محاكاة الزر الأوسط"
                    description: "middle_button_emulation — نقر الزرين معاً يُحاكي الزر الأوسط"
                    icon: "󰍽"
                    checked: HyprlandConfig.hyprMiddleButtonEmulation
                    onToggled: function(v) {
                        HyprlandConfig.hyprMiddleButtonEmulation = v
                        tabRoot.controller.hypr("input:touchpad:middle_button_emulation", v ? "true" : "false")
                    }
                }
            }

            // =================================================================
            // 3) المؤشر (Cursor)
            // =================================================================
            ContentCard {
                cardTitle: "المؤشر (Cursor)"
                cardSubtitle: "سلوك المؤشر مع اللمس والكتابة، التكبير، ومعدل التحديث"
                cardIcon: "arrow_selector_tool"
                cardBadge: HyprlandConfig.hyprCursorZoomFactor.toFixed(1) + "×"
                accentColor: Theme.m3_tertiary
                contentSpacing: 8

                // ── شبكة ثنائية: تكبير المؤشر + أدنى معدل تحديث ──
                GridLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4; Layout.rightMargin: 4
                    columns: 2
                    columnSpacing: 8
                    rowSpacing: 8

                    // تكبير المؤشر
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
                                MaterialSymbol { icon: "zoom_in"; size: 16; color: Theme.m3_tertiary }
                                Text { text: "تكبير المؤشر"; font.pixelSize: 12; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.fillWidth: true; elide: Text.ElideRight }
                                Rectangle {
                                    height: 20; implicitWidth: _czVal.implicitWidth + 10; radius: 10
                                    color: Qt.alpha(Theme.m3_tertiary, 0.16)
                                    Text { id: _czVal; anchors.centerIn: parent; text: HyprlandConfig.hyprCursorZoomFactor.toFixed(1) + "×"; font.pixelSize: 10; font.weight: Font.Black; color: Theme.m3_tertiary }
                                }
                            }
                            StyleSlider {
                                Layout.fillWidth: true; Layout.preferredHeight: 32; size: "s"
                                from: 0; to: 100; stepSize: 1
                                value: (HyprlandConfig.hyprCursorZoomFactor - 1) / 4 * 100
                                showToolTip: false; scrollEnabled: false
                                onUserMoved: function(v) { HyprlandConfig.hyprCursorZoomFactor = parseFloat((1 + v/100*4).toFixed(1)) }
                                onUserReleased: function(v) {
                                    let z = parseFloat((1 + v/100*4).toFixed(1))
                                    HyprlandConfig.hyprCursorZoomFactor = z
                                    tabRoot.controller.hypr("cursor:zoom_factor", z)
                                }
                            }
                        }
                    }

                    // أدنى معدل تحديث لحركة المؤشر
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
                                MaterialSymbol { icon: "refresh"; size: 16; color: Theme.m3_secondary }
                                Text { text: "معدل التحديث"; font.pixelSize: 12; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.fillWidth: true; elide: Text.ElideRight }
                                Rectangle {
                                    height: 20; implicitWidth: _cmrVal.implicitWidth + 10; radius: 10
                                    color: Qt.alpha(Theme.m3_secondary, 0.16)
                                    Text { id: _cmrVal; anchors.centerIn: parent; text: HyprlandConfig.hyprCursorMinRefreshRate + "Hz"; font.pixelSize: 10; font.weight: Font.Black; color: Theme.m3_secondary }
                                }
                            }
                            StyleSlider {
                                Layout.fillWidth: true; Layout.preferredHeight: 32; size: "s"
                                from: 0; to: 240; stepSize: 1
                                value: HyprlandConfig.hyprCursorMinRefreshRate
                                showToolTip: false; scrollEnabled: false
                                onUserMoved: function(v) { HyprlandConfig.hyprCursorMinRefreshRate = Math.round(v) }
                                onUserReleased: function(v) {
                                    let r = Math.round(v)
                                    HyprlandConfig.hyprCursorMinRefreshRate = r
                                    tabRoot.controller.hypr("cursor:min_refresh_rate", r)
                                }
                            }
                        }
                    }
                }

                // ── مؤقت إخفاء المؤشر عند عدم النشاط ──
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
                            MaterialSymbol { anchors.centerIn: parent; icon: "timer"; size: 19; filled: true; color: Theme.m3_tertiary }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 4
                            RowLayout {
                                Layout.fillWidth: true
                                Text { text: "إخفاء المؤشر عند عدم النشاط"; font.pixelSize: 13; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.fillWidth: true }
                                Rectangle {
                                    height: 22; implicitWidth: _citVal.implicitWidth + 12; radius: 11
                                    color: Theme.m3_tertiaryContainer
                                    Text {
                                        id: _citVal
                                        anchors.centerIn: parent
                                        text: HyprlandConfig.hyprCursorInactiveTimeout === 0 ? "معطّل" : (HyprlandConfig.hyprCursorInactiveTimeout + " ث")
                                        font.pixelSize: 11; font.weight: Font.Black; color: Theme.m3_onTertiaryContainer
                                    }
                                }
                            }
                            StyleSlider {
                                Layout.fillWidth: true; Layout.preferredHeight: 32; size: "s"
                                from: 0; to: 60; stepSize: 1
                                value: HyprlandConfig.hyprCursorInactiveTimeout
                                showToolTip: false; scrollEnabled: false
                                onUserMoved: function(v) { HyprlandConfig.hyprCursorInactiveTimeout = Math.round(v) }
                                onUserReleased: function(v) {
                                    let t = Math.round(v)
                                    HyprlandConfig.hyprCursorInactiveTimeout = t
                                    tabRoot.controller.hypr("cursor:inactive_timeout", t)
                                }
                            }
                        }
                    }
                }

                SwitchOption {
                    title: "إخفاء المؤشر عند الكتابة"
                    description: "cursor:hide_on_key_press — يختفي المؤشر لحظة ضغط أي مفتاح"
                    icon: "󰇥"
                    checked: HyprlandConfig.hyprHideCursor
                    onToggled: function(v) {
                        HyprlandConfig.hyprHideCursor = v
                        tabRoot.controller.hypr("cursor:hide_on_key_press", v ? "true" : "false")
                    }
                }

                SwitchOption {
                    title: "إخفاء المؤشر عند اللمس"
                    description: "cursor:hide_on_touch — يختفي مؤشر الماوس تلقائياً عند استخدام شاشة اللمس"
                    icon: "󰈲"
                    checked: HyprlandConfig.hyprCursorHideOnTouch
                    onToggled: function(v) {
                        HyprlandConfig.hyprCursorHideOnTouch = v
                        tabRoot.controller.hypr("cursor:hide_on_touch", v ? "true" : "false")
                    }
                }

                SwitchOption {
                    title: "منع قفزات المؤشر"
                    description: "cursor:no_warps — منع نقل المؤشر تلقائياً عند تبديل التركيز"
                    icon: "󰇀"
                    checked: HyprlandConfig.hyprCursorNoWarps
                    onToggled: function(v) {
                        HyprlandConfig.hyprCursorNoWarps = v
                        tabRoot.controller.hypr("cursor:no_warps", v ? "true" : "false")
                    }
                }

                SwitchOption {
                    title: "الاحتفاظ بموضع المؤشر النسبي"
                    description: "persistent_warps — يبقي المؤشر في موضعه النسبي داخل النافذة بدل المنتصف"
                    icon: "󰆾"
                    checked: HyprlandConfig.hyprCursorPersistentWarps
                    onToggled: function(v) {
                        HyprlandConfig.hyprCursorPersistentWarps = v
                        tabRoot.controller.hypr("cursor:persistent_warps", v ? "true" : "false")
                    }
                }

                SwitchOption {
                    title: "نقل المؤشر عند تبديل مساحة العمل"
                    description: "warp_on_change_workspace — ينقل المؤشر لمركز الشاشة عند التبديل"
                    icon: "󰡓"
                    checked: HyprlandConfig.hyprCursorWarpOnWorkspaceChange
                    onToggled: function(v) {
                        HyprlandConfig.hyprCursorWarpOnWorkspaceChange = v
                        tabRoot.controller.hypr("cursor:warp_on_change_workspace", v ? "true" : "false")
                    }
                }

                SwitchOption {
                    title: "عدم كسر تزامن VRR"
                    description: "no_break_fs_vrr — يمنع حركة المؤشر من كسر معدل التحديث المتكيف"
                    icon: "󰍹"
                    checked: HyprlandConfig.hyprCursorNoBreakFsVrr
                    onToggled: function(v) {
                        HyprlandConfig.hyprCursorNoBreakFsVrr = v
                        tabRoot.controller.hypr("cursor:no_break_fs_vrr", v ? "true" : "false")
                    }
                }

                SwitchOption {
                    title: "تعطيل تسريع المؤشر بالعتاد"
                    description: "cursor:no_hardware_cursors — يحل مشاكل اختفاء أو تشوه المؤشر"
                    icon: "󰇀"
                    checked: HyprlandConfig.hyprCursorNoHardware
                    onToggled: function(v) {
                        HyprlandConfig.hyprCursorNoHardware = v
                        tabRoot.controller.hypr("cursor:no_hardware_cursors", v ? "true" : "false")
                    }
                }
            }

            // =================================================================
            // 4) توافق XWayland
            // =================================================================
            ContentCard {
                cardTitle: "توافق XWayland"
                cardSubtitle: "تحسين وضوح وتكبير تطبيقات X11 القديمة على شاشات Wayland"
                cardIcon: "desktop_windows"
                accentColor: Theme.m3_primary
                contentSpacing: 8

                SwitchOption {
                    title: "إجبار مقياس 1x لتطبيقات XWayland"
                    description: "xwayland:force_zero_scaling — يمنع ضبابية تطبيقات X11 على الشاشات عالية الكثافة"
                    icon: "󰍺"
                    checked: HyprlandConfig.hyprXwaylandForceZeroScaling
                    onToggled: function(v) {
                        HyprlandConfig.hyprXwaylandForceZeroScaling = v
                        tabRoot.controller.hypr("xwayland:force_zero_scaling", v ? "true" : "false")
                    }
                }

                SwitchOption {
                    title: "تنعيم Nearest Neighbor لتطبيقات XWayland"
                    description: "xwayland:use_nearest_neighbor — عرض حاد للبكسل عند تكبير النوافذ"
                    icon: "󰹑"
                    checked: HyprlandConfig.hyprXwaylandNearestNeighbor
                    onToggled: function(v) {
                        HyprlandConfig.hyprXwaylandNearestNeighbor = v
                        tabRoot.controller.hypr("xwayland:use_nearest_neighbor", v ? "true" : "false")
                    }
                }
            }

            Item { height: 22 }
        }
    }
}