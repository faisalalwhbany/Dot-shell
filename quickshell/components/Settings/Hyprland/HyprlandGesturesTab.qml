// components/Settings/Hyprland/HyprlandGesturesTab.qml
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

    property var gestureList: []
    property var selectedMods: []
    property int newGestureFingers: 3

    readonly property var directionOptions: ["swipe", "horizontal", "vertical", "left", "right", "up", "down", "pinch", "pinchin", "pinchout"]
    readonly property var actionOptions: ["workspace", "move", "resize", "special", "close", "fullscreen", "float", "cursor_zoom", "scroll_move"]
    readonly property var modOptions: ["SUPER", "ALT", "SHIFT", "CTRL"]

    function loadGestures() {
        try { tabRoot.gestureList = JSON.parse(HyprlandConfig.hyprGesturesJson) } catch (e) { tabRoot.gestureList = [] }
    }

    function saveGestures() {
        HyprlandConfig.hyprGesturesJson = JSON.stringify(tabRoot.gestureList)
    }

    function applyGesture(g) {
        tabRoot.controller.hypr("gesture", JSON.stringify(g))
    }

    function applyAllGestures() {
        for (var i = 0; i < tabRoot.gestureList.length; i++)
            applyGesture(tabRoot.gestureList[i])
    }

    function gestureSummary(g) {
        var s = g.fingers + " أصابع · " + g.direction + " · " + g.action
        if (g.mods) s += " · " + g.mods
        return s
    }

    Component.onCompleted: loadGestures()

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
            // 1) تبديل مساحات العمل بالسحب + استوديو معاينة لوحة اللمس
            // =================================================================
            ContentCard {
                cardTitle: "إيماءات لوحة اللمس والتنقل"
                cardSubtitle: "التحكم في سحب مساحات العمل (Workspace Swipe) وحساسية اللمس"
                cardIcon: "swipe"
                cardBadge: HyprlandConfig.hyprGestures ? (HyprlandConfig.hyprSwipeFingers + " أصابع") : "OFF"
                elevated: true
                accentColor: HyprlandConfig.hyprGestures ? Theme.m3_primary : Theme.m3_outline
                contentSpacing: 10

                // ── استوديو معاينة حية للوحة اللمس (Trackpad Gesture Studio) ──
                Rectangle {
                    id: trackpadStage
                    Layout.fillWidth: true
                    Layout.leftMargin: 4
                    Layout.rightMargin: 4
                    height: 136
                    radius: 22
                    clip: true
                    opacity: HyprlandConfig.hyprGestures ? 1.0 : 0.45
                    Behavior on opacity { NumberAnimation { duration: Appearance.normal } }

                    gradient: Gradient {
                        orientation: Gradient.Vertical
                        GradientStop { position: 0.0; color: Qt.alpha(Theme.m3_primaryContainer, 0.40) }
                        GradientStop { position: 0.6; color: Qt.alpha(Theme.m3_surfaceContainerLow, 0.90) }
                        GradientStop { position: 1.0; color: Qt.alpha(Theme.m3_tertiaryContainer, 0.36) }
                    }
                    border.color: Qt.alpha(Theme.m3_outlineVariant, 0.35)
                    border.width: 1

                    // سطح لوحة اللمس المحاكي
                    Rectangle {
                        id: trackpadSurface
                        width: Math.min(parent.width - 40, 260)
                        height: 92
                        radius: 18
                        anchors.centerIn: parent
                        color: Qt.alpha(Theme.m3_surfaceContainerHigh, 0.78)
                        border.color: Qt.alpha(Theme.m3_primary, 0.38)
                        border.width: 1.5

                        // مسار السحب الأفقي
                        Rectangle {
                            width: parent.width - 56
                            height: 4
                            radius: 2
                            anchors.centerIn: parent
                            color: Qt.alpha(Theme.m3_primary, 0.16)
                        }

                        // أسهم الاتجاه
                        MaterialSymbol {
                            anchors.left: parent.left; anchors.leftMargin: 14
                            anchors.verticalCenter: parent.verticalCenter
                            icon: "chevron_left"
                            size: 18
                            color: Qt.alpha(Theme.m3_primary, 0.55)
                        }
                        MaterialSymbol {
                            anchors.right: parent.right; anchors.rightMargin: 14
                            anchors.verticalCenter: parent.verticalCenter
                            icon: "chevron_right"
                            size: 18
                            color: Qt.alpha(Theme.m3_primary, 0.55)
                        }

                        // نقاط الأصابع المتحركة (تتغير تلقائياً حسب hyprSwipeFingers)
                        Row {
                            id: fingersRow
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 10
                            property real swipeOffset: 0
                            x: (parent.width - width) / 2 + swipeOffset

                            SequentialAnimation on swipeOffset {
                                running: HyprlandConfig.hyprGestures && tabRoot.visible
                                loops: Animation.Infinite
                                NumberAnimation {
                                    from: HyprlandConfig.hyprSwipeInvert ? 36 : -36
                                    to:   HyprlandConfig.hyprSwipeInvert ? -36 : 36
                                    duration: Math.max(600, Math.min(1800, HyprlandConfig.hyprSwipeDistance * 2.5))
                                    easing.type: Easing.InOutCubic
                                }
                                PauseAnimation { duration: 400 }
                                NumberAnimation {
                                    from: HyprlandConfig.hyprSwipeInvert ? -36 : 36
                                    to:   HyprlandConfig.hyprSwipeInvert ? 36 : -36
                                    duration: 550
                                    easing.type: Easing.OutCubic
                                }
                                PauseAnimation { duration: 350 }
                            }

                            Repeater {
                                model: HyprlandConfig.hyprSwipeFingers
                                delegate: Rectangle {
                                    width: 16; height: 26; radius: 8
                                    color: Qt.alpha(Theme.m3_primary, 0.25)
                                    border.color: Theme.m3_primary
                                    border.width: 1.5
                                    y: (index % 2 === 1) ? -5 : 3

                                    Rectangle {
                                        width: 6; height: 6; radius: 3
                                        anchors.centerIn: parent
                                        color: Theme.m3_primary
                                    }
                                }
                            }
                        }
                    }

                    // كبسولة معلومات المسافة والاتجاه
                    Rectangle {
                        anchors.top: parent.top; anchors.right: parent.right; anchors.margins: 8
                        height: 22; radius: 11
                        width: distBadgeTxt.implicitWidth + 14
                        color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.88)
                        border.color: Qt.alpha(Theme.m3_outlineVariant, 0.28); border.width: 1
                        Text {
                            id: distBadgeTxt
                            anchors.centerIn: parent
                            text: HyprlandConfig.hyprSwipeDistance + " px · " + (HyprlandConfig.hyprSwipeInvert ? "معكوس" : "طبيعي")
                            font.pixelSize: 10; font.weight: Font.Black; color: Theme.m3_primary
                        }
                    }
                }

                SwitchOption {
                    title: "Swipe لتغيير مساحة العمل"
                    description: "gestures:workspace_swipe — سحب أفقي بلوحة اللمس للتنقل"
                    icon: "󱕙"
                    checked: HyprlandConfig.hyprGestures
                    onToggled: function(v) {
                        HyprlandConfig.hyprGestures = v
                        tabRoot.controller.hypr("gestures:workspace_swipe", v ? "true" : "false")
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 10
                    opacity: HyprlandConfig.hyprGestures ? 1.0 : 0.38
                    Behavior on opacity { NumberAnimation { duration: Appearance.normal } }

                    // ── عدد الأصابع (Segmented Expressive Cards) ──
                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.leftMargin: 4; Layout.rightMargin: 4
                        spacing: 6

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8
                            MaterialSymbol { icon: "pinch"; size: 17; color: Theme.m3_primary }
                            Text { text: "عدد الأصابع المطلوبة للسحب"; font.pixelSize: 13; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.fillWidth: true }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8
                            Repeater {
                                model: [
                                    { label: "3 أصابع", val: 3 },
                                    { label: "4 أصابع", val: 4 },
                                    { label: "5 أصابع", val: 5 }
                                ]
                                delegate: Rectangle {
                                    required property var modelData
                                    readonly property bool sel: HyprlandConfig.hyprSwipeFingers === modelData.val

                                    Layout.fillWidth: true
                                    Layout.preferredWidth: 1
                                    height: 50
                                    radius: fMouse.containsPress ? 12 : (sel ? 18 : 15)
                                    color: sel ? Theme.m3_primaryContainer
                                               : (fMouse.containsMouse ? Qt.alpha(Theme.m3_surfaceContainerHighest, 0.78)
                                                                       : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.5))
                                    border.color: sel ? Theme.m3_primary : Qt.alpha(Theme.m3_outlineVariant, 0.28)
                                    border.width: sel ? 1.5 : 1
                                    scale: fMouse.containsPress ? 0.96 : 1.0

                                    Behavior on color        { ColorAnimation  { duration: 160 } }
                                    Behavior on border.color { ColorAnimation  { duration: 160 } }
                                    Behavior on radius       { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                                    Behavior on scale        { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                                    RowLayout {
                                        anchors.centerIn: parent
                                        spacing: 6
                                        MaterialSymbol {
                                            icon: "touch_app"
                                            size: 18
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
                                        id: fMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        enabled: HyprlandConfig.hyprGestures
                                        onClicked: {
                                            HyprlandConfig.hyprSwipeFingers = modelData.val
                                            tabRoot.controller.hypr("gestures:workspace_swipe_fingers", modelData.val)
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // ── مسافة السحب ──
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
                                MaterialSymbol { anchors.centerIn: parent; icon: "straighten"; size: 19; filled: true; color: Theme.m3_primary }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 4
                                RowLayout {
                                    Layout.fillWidth: true
                                    Text { text: "مسافة السحب الكاملة"; font.pixelSize: 13; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.fillWidth: true }
                                    Rectangle {
                                        height: 22; implicitWidth: _sdVal.implicitWidth + 12; radius: 11
                                        color: Theme.m3_primaryContainer
                                        Text { id: _sdVal; anchors.centerIn: parent; text: HyprlandConfig.hyprSwipeDistance + " px"; font.pixelSize: 11; font.weight: Font.Black; color: Theme.m3_onPrimaryContainer }
                                    }
                                }
                                StyleSlider {
                                    Layout.fillWidth: true; Layout.preferredHeight: 32; size: "s"
                                    from: 100; to: 1000; stepSize: 10
                                    value: HyprlandConfig.hyprSwipeDistance
                                    enabled: HyprlandConfig.hyprGestures
                                    showToolTip: false; scrollEnabled: false
                                    onUserMoved: function(v) { HyprlandConfig.hyprSwipeDistance = Math.round(v) }
                                    onUserReleased: function(v) {
                                        let d = Math.round(v)
                                        HyprlandConfig.hyprSwipeDistance = d
                                        tabRoot.controller.hypr("gestures:workspace_swipe_distance", d)
                                    }
                                }
                            }
                        }
                    }

                    // ── شبكة ثنائية: أدنى سرعة + نسبة الإتمام ──
                    GridLayout {
                        Layout.fillWidth: true
                        Layout.leftMargin: 4; Layout.rightMargin: 4
                        columns: 2
                        columnSpacing: 8
                        rowSpacing: 8

                        // أدنى سرعة لإجبار التبديل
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
                                    MaterialSymbol { icon: "speed"; size: 16; color: Theme.m3_secondary }
                                    Text { text: "أدنى سرعة"; font.pixelSize: 12; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.fillWidth: true; elide: Text.ElideRight }
                                    Rectangle {
                                        height: 20; implicitWidth: _msVal.implicitWidth + 10; radius: 10
                                        color: Qt.alpha(Theme.m3_secondary, 0.16)
                                        Text { id: _msVal; anchors.centerIn: parent; text: String(HyprlandConfig.hyprSwipeMinSpeed); font.pixelSize: 10; font.weight: Font.Black; color: Theme.m3_secondary }
                                    }
                                }
                                StyleSlider {
                                    Layout.fillWidth: true; Layout.preferredHeight: 32; size: "s"
                                    from: 0; to: 100; stepSize: 1
                                    value: HyprlandConfig.hyprSwipeMinSpeed
                                    enabled: HyprlandConfig.hyprGestures
                                    showToolTip: false; scrollEnabled: false
                                    onUserMoved: function(v) { HyprlandConfig.hyprSwipeMinSpeed = Math.round(v) }
                                    onUserReleased: function(v) {
                                        let s = Math.round(v)
                                        HyprlandConfig.hyprSwipeMinSpeed = s
                                        tabRoot.controller.hypr("gestures:workspace_swipe_min_speed_to_force", s)
                                    }
                                }
                            }
                        }

                        // نسبة الإتمام (Cancel Ratio)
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
                                    MaterialSymbol { icon: "pie_chart"; size: 16; color: Theme.m3_tertiary }
                                    Text { text: "نسبة الإتمام"; font.pixelSize: 12; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.fillWidth: true; elide: Text.ElideRight }
                                    Rectangle {
                                        height: 20; implicitWidth: _crVal.implicitWidth + 10; radius: 10
                                        color: Qt.alpha(Theme.m3_tertiary, 0.16)
                                        Text { id: _crVal; anchors.centerIn: parent; text: Math.round(HyprlandConfig.hyprSwipeCancelRatio * 100) + "%"; font.pixelSize: 10; font.weight: Font.Black; color: Theme.m3_tertiary }
                                    }
                                }
                                StyleSlider {
                                    Layout.fillWidth: true; Layout.preferredHeight: 32; size: "s"
                                    from: 0; to: 100; stepSize: 1
                                    value: HyprlandConfig.hyprSwipeCancelRatio * 100
                                    enabled: HyprlandConfig.hyprGestures
                                    showToolTip: false; scrollEnabled: false
                                    onUserMoved: function(v) { HyprlandConfig.hyprSwipeCancelRatio = parseFloat((v/100).toFixed(2)) }
                                    onUserReleased: function(v) {
                                        let r = parseFloat((v/100).toFixed(2))
                                        HyprlandConfig.hyprSwipeCancelRatio = r
                                        tabRoot.controller.hypr("gestures:workspace_swipe_cancel_ratio", r)
                                    }
                                }
                            }
                        }
                    }

                    // ── خيارات سلوك السحب المتقدمة ──
                    ExpandableCard {
                        Layout.leftMargin: 4
                        Layout.rightMargin: 4
                        headerIcon: "󰒓"
                        headerTitle: "خيارات سلوك السحب المتقدمة"
                        headerSubtitle: "الاتجاه · اللمس · التمرير المستمر · قفل المحور"

                        Item { height: 4 }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 6

                            SwitchOption {
                                title: "عكس اتجاه السحب"
                                description: "workspace_swipe_invert — التمرير الطبيعي (Natural Scrolling)"
                                icon: "󰛗"
                                checked: HyprlandConfig.hyprSwipeInvert
                                enabled: HyprlandConfig.hyprGestures
                                onToggled: function(v) {
                                    HyprlandConfig.hyprSwipeInvert = v
                                    tabRoot.controller.hypr("gestures:workspace_swipe_invert", v ? "true" : "false")
                                }
                            }

                            SwitchOption {
                                title: "إيماءات الشاشة اللمسية"
                                description: "workspace_swipe_touch — سحب من حافة شاشة تعمل باللمس"
                                icon: "󰄄"
                                checked: HyprlandConfig.hyprSwipeTouch
                                enabled: HyprlandConfig.hyprGestures
                                onToggled: function(v) {
                                    HyprlandConfig.hyprSwipeTouch = v
                                    tabRoot.controller.hypr("gestures:workspace_swipe_touch", v ? "true" : "false")
                                }
                            }

                            SwitchOption {
                                title: "إنشاء مساحة عمل جديدة تلقائياً"
                                description: "workspace_swipe_create_new — عند السحب بعد آخر مساحة عمل"
                                icon: "󰐕"
                                checked: HyprlandConfig.hyprSwipeCreateNew
                                enabled: HyprlandConfig.hyprGestures
                                onToggled: function(v) {
                                    HyprlandConfig.hyprSwipeCreateNew = v
                                    tabRoot.controller.hypr("gestures:workspace_swipe_create_new", v ? "true" : "false")
                                }
                            }

                            SwitchOption {
                                title: "استمرار السحب بلا حدود"
                                description: "workspace_swipe_forever — لا يتوقف عند مساحة العمل المجاورة فقط"
                                icon: "󰑖"
                                checked: HyprlandConfig.hyprSwipeForever
                                enabled: HyprlandConfig.hyprGestures
                                onToggled: function(v) {
                                    HyprlandConfig.hyprSwipeForever = v
                                    tabRoot.controller.hypr("gestures:workspace_swipe_forever", v ? "true" : "false")
                                }
                            }

                            SwitchOption {
                                title: "قفل الاتجاه الأفقي"
                                description: "workspace_swipe_direction_lock — يمنع الانحراف العمودي بعد بدء السحب"
                                icon: "󰌐"
                                checked: HyprlandConfig.hyprSwipeDirectionLock
                                enabled: HyprlandConfig.hyprGestures
                                onToggled: function(v) {
                                    HyprlandConfig.hyprSwipeDirectionLock = v
                                    tabRoot.controller.hypr("gestures:workspace_swipe_direction_lock", v ? "true" : "false")
                                }
                            }

                            // شريط عتبة قفل الاتجاه (يطوى بسلاسة)
                            ColumnLayout {
                                Layout.fillWidth: true
                                Layout.leftMargin: 8; Layout.rightMargin: 4
                                Layout.maximumHeight: HyprlandConfig.hyprSwipeDirectionLock ? (lockThreshBox.implicitHeight + 8) : 0
                                opacity: HyprlandConfig.hyprSwipeDirectionLock ? 1.0 : 0.0
                                clip: true

                                Behavior on Layout.maximumHeight { NumberAnimation { duration: Appearance.normal; easing.type: Easing.OutCubic } }
                                Behavior on opacity            { NumberAnimation { duration: Appearance.normal } }

                                Rectangle {
                                    id: lockThreshBox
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
                                            color: Qt.alpha(Theme.m3_primary, 0.14)
                                            MaterialSymbol { anchors.centerIn: parent; icon: "lock"; size: 18; color: Theme.m3_primary }
                                        }

                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            spacing: 4
                                            RowLayout {
                                                Layout.fillWidth: true
                                                Text { text: "عتبة قفل الاتجاه"; font.pixelSize: 13; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.fillWidth: true }
                                                Rectangle {
                                                    height: 22; implicitWidth: _ltVal.implicitWidth + 12; radius: 11
                                                    color: Theme.m3_primaryContainer
                                                    Text { id: _ltVal; anchors.centerIn: parent; text: HyprlandConfig.hyprSwipeDirectionLockThreshold + " px"; font.pixelSize: 11; font.weight: Font.Black; color: Theme.m3_onPrimaryContainer }
                                                }
                                            }
                                            StyleSlider {
                                                Layout.fillWidth: true; Layout.preferredHeight: 32; size: "s"
                                                from: 1; to: 60; stepSize: 1
                                                value: HyprlandConfig.hyprSwipeDirectionLockThreshold
                                                enabled: HyprlandConfig.hyprGestures && HyprlandConfig.hyprSwipeDirectionLock
                                                showToolTip: false; scrollEnabled: false
                                                onUserMoved: function(v) { HyprlandConfig.hyprSwipeDirectionLockThreshold = Math.round(v) }
                                                onUserReleased: function(v) {
                                                    let t = Math.round(v)
                                                    HyprlandConfig.hyprSwipeDirectionLockThreshold = t
                                                    tabRoot.controller.hypr("gestures:workspace_swipe_direction_lock_threshold", t)
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                SwitchOption {
                    title: "التمرير فوق الشريط العلوي (Bar)"
                    description: "مرّر بعجلة الفأرة فوق الشريط للتنقل السريع بين مساحات العمل"
                    icon: "󰒮"
                    checked: HyprlandConfig.hyprScrollWorkspace
                    onToggled: function(v) { HyprlandConfig.hyprScrollWorkspace = v }
                }
            }

            // =================================================================
            // 2) الإيماءات المخصصة (Custom 1:1 Gestures)
            // =================================================================
            ContentCard {
                cardTitle: "الإيماءات المخصصة (نظام 1:1)"
                cardSubtitle: "اربط عدد الأصابع والاتجاه بأي إجراء مخصص في Hyprland"
                cardIcon: "gesture"
                cardBadge: tabRoot.gestureList.length + " إيماءة"
                accentColor: Theme.m3_secondary
                contentSpacing: 10

                // ── بانر مزامنة كل الإيماءات ──
                Rectangle {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4
                    Layout.rightMargin: 4
                    implicitHeight: syncGestRow.implicitHeight + 20
                    radius: 20
                    color: Qt.alpha(Theme.m3_secondaryContainer, 0.42)
                    border.color: Qt.alpha(Theme.m3_secondary, 0.32)
                    border.width: 1

                    RowLayout {
                        id: syncGestRow
                        anchors.fill: parent
                        anchors.leftMargin: 14
                        anchors.rightMargin: 14
                        anchors.topMargin: 10
                        anchors.bottomMargin: 10
                        spacing: 12

                        Rectangle {
                            width: 40; height: 40; radius: 14
                            color: Qt.alpha(Theme.m3_secondary, 0.16)
                            border.color: Qt.alpha(Theme.m3_secondary, 0.28)
                            border.width: 1

                            MaterialSymbol {
                                anchors.centerIn: parent
                                icon: "sync"
                                size: 20
                                filled: true
                                color: Theme.m3_secondary
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2

                            Text {
                                text: "نظام الإيماءات التفاعلي 1:1"
                                font.pixelSize: 13
                                font.weight: Font.Black
                                color: Theme.m3_onSurface
                            }

                            Text {
                                text: "اربط أي عدد أصابع واتجاه بحركة فورية مثل تحريك النوافذ، التكبير، أو الإغلاق"
                                font.pixelSize: 10
                                font.weight: Font.Medium
                                color: Theme.m3_onSurfaceVariant
                                Layout.fillWidth: true
                                wrapMode: Text.WordWrap
                            }
                        }

                        Rectangle {
                            height: 38
                            radius: applyAllGM.pressed ? 12 : 19
                            width: applyAllGRow.implicitWidth + 24
                            color: applyAllGM.pressed
                                   ? Qt.alpha(Theme.m3_secondary, 0.85)
                                   : Theme.m3_secondary
                            scale: applyAllGM.pressed ? 0.94 : 1.0

                            Behavior on color  { ColorAnimation  { duration: 150 } }
                            Behavior on radius { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                            Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                            RowLayout {
                                id: applyAllGRow
                                anchors.centerIn: parent
                                spacing: 5

                                MaterialSymbol {
                                    icon: "done_all"
                                    size: 16
                                    iconWeight: 700
                                    color: Theme.m3_onSecondary
                                }

                                Text {
                                    text: "تطبيق الكل"
                                    font.pixelSize: 12
                                    font.weight: Font.Black
                                    color: Theme.m3_onSecondary
                                }
                            }

                            MouseArea {
                                id: applyAllGM
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: tabRoot.applyAllGestures()
                            }
                        }
                    }
                }

                // ── قائمة الإيماءات المضافة ──
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4
                    Layout.rightMargin: 4
                    spacing: 6
                    visible: tabRoot.gestureList.length > 0

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6
                        MaterialSymbol { icon: "checklist"; size: 16; color: Theme.m3_secondary }
                        Text {
                            text: "الإيماءات المضافة"
                            font.pixelSize: 12
                            font.weight: Font.Black
                            color: Theme.m3_secondary
                        }
                    }

                    Repeater {
                        model: tabRoot.gestureList
                        delegate: Rectangle {
                            required property var modelData
                            required property int index
                            Layout.fillWidth: true
                            height: 48
                            radius: 16
                            color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.52)
                            border.color: Qt.alpha(Theme.m3_outlineVariant, 0.28)
                            border.width: 1

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 12
                                anchors.rightMargin: 10
                                spacing: 10

                                Rectangle {
                                    width: 28; height: 28; radius: 10
                                    color: Qt.alpha(Theme.m3_secondary, 0.14)
                                    MaterialSymbol {
                                        anchors.centerIn: parent
                                        icon: "pan_tool_alt"
                                        size: 16
                                        color: Theme.m3_secondary
                                    }
                                }

                                Text {
                                    text: tabRoot.gestureSummary(modelData)
                                    font.pixelSize: 12
                                    font.weight: Font.Bold
                                    color: Theme.m3_onSurface
                                    Layout.fillWidth: true
                                    elide: Text.ElideRight
                                }

                                Rectangle {
                                    width: 30; height: 30; radius: 15
                                    color: delM.containsMouse ? Qt.alpha(Theme.m3_error, 0.25) : Qt.alpha(Theme.m3_errorContainer, 0.75)
                                    Behavior on color { ColorAnimation { duration: Appearance.fast } }
                                    MaterialSymbol {
                                        anchors.centerIn: parent
                                        icon: "delete"
                                        size: 15
                                        color: Theme.m3_onErrorContainer
                                    }
                                    MouseArea {
                                        id: delM
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            var arr = tabRoot.gestureList.slice()
                                            arr.splice(index, 1)
                                            tabRoot.gestureList = arr
                                            tabRoot.saveGestures()
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // ── نموذج إضافة إيماءة جديدة ──
                ExpandableCard {
                    Layout.leftMargin: 4
                    Layout.rightMargin: 4
                    headerIcon: "󰐕"
                    headerTitle: "إضافة إيماءة جديدة"
                    headerSubtitle: tabRoot.newGestureFingers + " أصابع · " + newDirection.current + " · " + newAction.current

                    Item { height: 4 }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 10

                        // عدد الأصابع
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
                                    color: Qt.alpha(Theme.m3_secondary, 0.14)
                                    MaterialSymbol { anchors.centerIn: parent; icon: "touch_app"; size: 18; filled: true; color: Theme.m3_secondary }
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 4
                                    RowLayout {
                                        Layout.fillWidth: true
                                        Text { text: "عدد الأصابع"; font.pixelSize: 13; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.fillWidth: true }
                                        Rectangle {
                                            height: 22; implicitWidth: _ngfVal.implicitWidth + 12; radius: 11
                                            color: Theme.m3_secondaryContainer
                                            Text { id: _ngfVal; anchors.centerIn: parent; text: tabRoot.newGestureFingers + " أصابع"; font.pixelSize: 11; font.weight: Font.Black; color: Theme.m3_onSecondaryContainer }
                                        }
                                    }
                                    StyleSlider {
                                        Layout.fillWidth: true; Layout.preferredHeight: 32; size: "s"
                                        from: 2; to: 9; stepSize: 1
                                        value: tabRoot.newGestureFingers
                                        showToolTip: false; scrollEnabled: false
                                        onUserMoved: function(v) { tabRoot.newGestureFingers = Math.round(v) }
                                        onUserReleased: function(v) { tabRoot.newGestureFingers = Math.round(v) }
                                    }
                                }
                            }
                        }

                        VerticalOptions {
                            id: newDirection
                            title: "الاتجاه (Direction)"
                            icon: "󰈹"
                            options: tabRoot.directionOptions
                            values: tabRoot.directionOptions
                            current: "horizontal"
                        }

                        VerticalOptions {
                            id: newAction
                            title: "الإجراء (Action)"
                            icon: "󰆾"
                            options: tabRoot.actionOptions
                            values: tabRoot.actionOptions
                            current: "workspace"
                        }

                        // المفاتيح المُعدِّلة
                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: modsCol.implicitHeight + 20
                            radius: 20
                            color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.36)
                            border.color: Qt.alpha(Theme.m3_outlineVariant, 0.24); border.width: 1

                            ColumnLayout {
                                id: modsCol
                                anchors.fill: parent
                                anchors.margins: 10
                                spacing: 8

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 6
                                    MaterialSymbol { icon: "keyboard"; size: 16; color: Theme.m3_secondary }
                                    Text {
                                        text: "المفاتيح المُعدِّلة (اختياري)"
                                        font.pixelSize: 12; font.weight: Font.Bold; color: Theme.m3_onSurface
                                        Layout.fillWidth: true
                                    }
                                }

                                Flow {
                                    Layout.fillWidth: true
                                    spacing: 6
                                    Repeater {
                                        model: tabRoot.modOptions
                                        delegate: Rectangle {
                                            required property string modelData
                                            readonly property bool sel: tabRoot.selectedMods.indexOf(modelData) !== -1

                                            height: 32
                                            radius: modM.containsPress ? 10 : (sel ? 16 : 13)
                                            width: modRow.implicitWidth + 22
                                            color: sel ? Theme.m3_secondaryContainer
                                                       : (modM.containsMouse ? Qt.alpha(Theme.m3_surfaceContainerHighest, 0.78)
                                                                             : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.55))
                                            border.color: sel ? Theme.m3_secondary : Qt.alpha(Theme.m3_outlineVariant, 0.25)
                                            border.width: sel ? 1.5 : 1
                                            scale: modM.containsPress ? 0.95 : 1.0

                                            Behavior on color        { ColorAnimation  { duration: 150 } }
                                            Behavior on border.color { ColorAnimation  { duration: 150 } }
                                            Behavior on radius       { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                                            Behavior on scale        { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                                            RowLayout {
                                                id: modRow
                                                anchors.centerIn: parent
                                                spacing: 5
                                                MaterialSymbol {
                                                    visible: sel
                                                    icon: "check"
                                                    size: 14
                                                    iconWeight: 700
                                                    color: Theme.m3_onSecondaryContainer
                                                }
                                                Text {
                                                    text: modelData
                                                    font.pixelSize: 11
                                                    font.weight: sel ? Font.Black : Font.DemiBold
                                                    color: sel ? Theme.m3_onSecondaryContainer : Theme.m3_onSurfaceVariant
                                                }
                                            }

                                            MouseArea {
                                                id: modM
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: {
                                                    var arr = tabRoot.selectedMods.slice()
                                                    var idx = arr.indexOf(modelData)
                                                    if (idx === -1) arr.push(modelData); else arr.splice(idx, 1)
                                                    tabRoot.selectedMods = arr
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        // خيارات إضافية ديناميكية حسب نوع الإجراء
                        M3TextField {
                            id: newWorkspaceName
                            visible: newAction.current === "special"
                            Layout.fillWidth: true
                            placeholderText: "اسم مساحة العمل الخاصة (مثال: scratchpad)"
                        }

                        VerticalOptions {
                            id: newFullscreenMode
                            visible: newAction.current === "fullscreen"
                            title: "نمط ملء الشاشة"
                            icon: "󰊓"
                            options: ["fullscreen", "maximize"]
                            values: ["fullscreen", "maximize"]
                            current: "fullscreen"
                        }

                        VerticalOptions {
                            id: newFloatMode
                            visible: newAction.current === "float"
                            title: "نمط التعويم"
                            icon: "󰖲"
                            options: ["float", "tile"]
                            values: ["float", "tile"]
                            current: "float"
                        }

                        M3TextField {
                            id: newZoomLevel
                            visible: newAction.current === "cursor_zoom"
                            Layout.fillWidth: true
                            placeholderText: "مستوى التكبير (مثال: 2.0)"
                        }

                        VerticalOptions {
                            id: newZoomMode
                            visible: newAction.current === "cursor_zoom"
                            title: "طريقة التكبير"
                            icon: "󰍽"
                            options: ["toggle", "mult", "live"]
                            values: ["toggle", "mult", "live"]
                            current: "toggle"
                        }

                        ActionButton {
                            label: "إضافة الإيماءة"
                            icon: "󰐕"
                            colorRole: "primary"
                            onClicked: {
                                var extra = {}
                                if (newAction.current === "special") extra.workspace_name = newWorkspaceName.text || "scratchpad"
                                if (newAction.current === "fullscreen") extra.mode = newFullscreenMode.current
                                if (newAction.current === "float") extra.mode = newFloatMode.current
                                if (newAction.current === "cursor_zoom") {
                                    extra.zoom_level = parseFloat(newZoomLevel.text) || 2.0
                                    if (newZoomMode.current !== "toggle") extra.mode = newZoomMode.current
                                }

                                var g = {
                                    fingers: tabRoot.newGestureFingers,
                                    direction: newDirection.current,
                                    action: newAction.current,
                                    mods: tabRoot.selectedMods.join(" "),
                                    extra: extra,
                                    disableInhibit: false
                                }

                                var arr = tabRoot.gestureList.slice()
                                arr.push(g)
                                tabRoot.gestureList = arr
                                tabRoot.saveGestures()
                                tabRoot.applyGesture(g)

                                newWorkspaceName.text = ""
                                newZoomLevel.text = ""
                                tabRoot.selectedMods = []
                            }
                        }
                    }
                }
            }

            Item { height: 22 }
        }
    }
}