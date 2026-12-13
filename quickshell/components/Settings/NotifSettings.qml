// components/Settings/NotifSettings.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import qs.themes 1.0
import qs.services
import qs.modules

Item {
    id: root
    Layout.fillWidth:  true
    Layout.fillHeight: true

    readonly property bool isAr: Qt.locale().name.indexOf("ar") === 0
    function tr(arText, enText) { return isAr ? arText : enText }

    property int previewTab: 0          // 0 = Notification Preview, 1 = OSD Preview
    property real demoOsdValue: 0.68
    property int activeNavIndex: 0
    property bool isAutoScrolling: false

    readonly property var navCategories: [
        { ar: "المعاينة",     en: "Preview",  icon: "visibility",          targetItem: studioCard },
        { ar: "الإشعارات",   en: "Alerts",   icon: "notifications",       targetItem: notifSecHeader },
        { ar: "عدم الإزعاج", en: "DND",      icon: "do_not_disturb_on",   targetItem: dndCard },
        { ar: "المحفوظات",   en: "History",  icon: "history",             targetItem: historyCard },
        { ar: "مؤشرات OSD",  en: "OSD",      icon: "tune",                targetItem: osdSecHeader }
    ]

    NumberAnimation {
        id: scrollAnim
        target: scrollArea
        property: "contentY"
        duration: 400
        easing.type: Easing.OutCubic
        onStopped: root.isAutoScrolling = false
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        // =====================================================================
        // شريط التنقل السريع العائم (Expressive Pill Navigation Bar)
        // =====================================================================
        Item {
            Layout.fillWidth: true
            height: 62
            z: 5

            Rectangle {
                anchors.fill: parent
                anchors.leftMargin: 60
                anchors.rightMargin: 60
                anchors.topMargin: 8
                anchors.bottomMargin: 6
                radius: 24
                color: Qt.alpha(Theme.m3_surfaceContainer, 0.92)
                border.color: Qt.alpha(Theme.m3_outlineVariant, 0.35)
                border.width: 1

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: 5
                    spacing: 4

                    Repeater {
                        model: root.navCategories
                        delegate: Rectangle {
                            id: navChip
                            required property var modelData
                            required property int index
                            readonly property bool active: root.activeNavIndex === index

                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            radius: navMouse.containsPress ? 12 : 19
                            scale: navMouse.containsPress ? 0.95 : 1.0
                            color: active
                                   ? Theme.m3_primaryContainer
                                   : (navMouse.containsMouse ? Qt.alpha(Theme.m3_surfaceContainerHighest, 0.75) : "transparent")
                            border.color: active ? Qt.alpha(Theme.m3_primary, 0.4) : "transparent"
                            border.width: 1

                            Behavior on color  { ColorAnimation  { duration: 160 } }
                            Behavior on radius { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                            Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                            RowLayout {
                                anchors.centerIn: parent
                                spacing: 6

                                MaterialSymbol {
                                    icon: navChip.modelData.icon
                                    size: 16
                                    filled: navChip.active
                                    iconWeight: navChip.active ? 600 : 400
                                    color: navChip.active ? Theme.m3_onPrimaryContainer : Theme.m3_onSurfaceVariant
                                }

                                Text {
                                    text: root.isAr ? navChip.modelData.ar : navChip.modelData.en
                                    font.pixelSize: 11
                                    font.weight: navChip.active ? Font.Black : Font.DemiBold
                                    color: navChip.active ? Theme.m3_onPrimaryContainer : Theme.m3_onSurfaceVariant
                                    elide: Text.ElideRight
                                }
                            }

                            MouseArea {
                                id: navMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    root.activeNavIndex = navChip.index
                                    root.isAutoScrolling = true
                                    const maxScroll = Math.max(0, scrollArea.contentHeight - scrollArea.height)
                                    const targetPos = navChip.modelData.targetItem ? Math.max(0, navChip.modelData.targetItem.y - 10) : 0
                                    scrollAnim.to = Math.min(maxScroll, targetPos)
                                    scrollAnim.restart()
                                }
                            }
                        }
                    }
                }
            }
        }

        // =====================================================================
        // منطقة التمرير الرئيسية
        // =====================================================================
        Flickable {
            id:                 scrollArea
            Layout.fillWidth:   true
            Layout.fillHeight:  true
            contentWidth:       width
            contentHeight:      mainCol.implicitHeight
            clip:               true
            boundsBehavior:     Flickable.StopAtBounds
            flickableDirection: Flickable.VerticalFlick

            onContentYChanged: {
                if (root.isAutoScrolling) return
                const currentY = contentY + 80
                let foundIdx = 0
                for (let i = root.navCategories.length - 1; i >= 0; i--) {
                    const item = root.navCategories[i].targetItem
                    if (item && currentY >= item.y) {
                        foundIdx = i
                        break
                    }
                }
                if (root.activeNavIndex !== foundIdx) {
                    root.activeNavIndex = foundIdx
                }
            }

            ScrollBar.vertical: ScrollBar {
                id: vBar; policy: ScrollBar.AsNeeded; width: 6
                contentItem: Rectangle {
                    radius: 3
                    color: Qt.alpha(Theme.m3_primary, vBar.pressed ? 0.65 : (vBar.hovered ? 0.42 : 0.22))
                    Behavior on color { ColorAnimation { duration: 150 } }
                }
                background: Rectangle { color: "transparent" }
            }

            ColumnLayout {
                id:      mainCol
                width:   scrollArea.width
                spacing: 12

                Item { height: 2 }

                // =============================================================
                // 0) استوديو المعاينة الحية (Live Notification & OSD Studio)
                // =============================================================
                ContentCard {
                    id: studioCard
                    cardTitle: root.tr("استوديو المعاينة الحية", "Live Alert & OSD Studio")
                    cardSubtitle: root.tr("معاينة فورية لشكل الإشعارات ومؤشرات الصوت والسطوع", "Real-time preview of notification cards and OSD indicators")
                    cardIcon: "preview"
                    cardBadge: root.previewTab === 0 ? (SettingsManager.notifWidth + "px") : (SettingsManager.osdWidth + "px")
                    elevated: true
                    accentColor: root.previewTab === 0 ? Theme.m3_primary : Theme.m3_tertiary
                    contentSpacing: 10

                    // شريط التبديل بين معاينة الإشعارات و OSD + زر إرسال إشعار تجريبي
                    RowLayout {
                        Layout.fillWidth: true
                        Layout.leftMargin: 4
                        Layout.rightMargin: 4
                        spacing: 8

                        // مبدل التبويب (Notification / OSD)
                        Rectangle {
                            Layout.preferredWidth: 230
                            height: 38
                            radius: 19
                            color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.7)
                            border.color: Qt.alpha(Theme.m3_outlineVariant, 0.3)
                            border.width: 1

                            Rectangle {
                                width: (parent.width - 8) / 2
                                height: parent.height - 6
                                radius: 16
                                color: root.previewTab === 0 ? Theme.m3_primaryContainer : Theme.m3_tertiaryContainer
                                border.color: root.previewTab === 0 ? Qt.alpha(Theme.m3_primary, 0.4) : Qt.alpha(Theme.m3_tertiary, 0.4)
                                border.width: 1
                                x: root.previewTab === 0 ? 3 : (parent.width - width - 3)
                                anchors.verticalCenter: parent.verticalCenter
                                Behavior on x { NumberAnimation { duration: 300; easing.type: Easing.OutBack; easing.overshoot: 0.45 } }
                                Behavior on color { ColorAnimation { duration: 200 } }
                            }

                            RowLayout {
                                anchors.fill: parent
                                anchors.margins: 3
                                spacing: 2

                                Repeater {
                                    model: [
                                        { ar: "الإشعارات", en: "Notification", icon: "notifications", idx: 0 },
                                        { ar: "مؤشر OSD",  en: "OSD Bar",      icon: "tune",          idx: 1 }
                                    ]
                                    delegate: Item {
                                        required property var modelData
                                        readonly property bool active: root.previewTab === modelData.idx
                                        Layout.fillWidth: true
                                        Layout.fillHeight: true

                                        RowLayout {
                                            anchors.centerIn: parent
                                            spacing: 5
                                            MaterialSymbol {
                                                icon: modelData.icon
                                                size: 15
                                                filled: active
                                                color: active
                                                       ? (modelData.idx === 0 ? Theme.m3_onPrimaryContainer : Theme.m3_onTertiaryContainer)
                                                       : Theme.m3_onSurfaceVariant
                                            }
                                            Text {
                                                text: root.isAr ? modelData.ar : modelData.en
                                                font.pixelSize: 11
                                                font.weight: active ? Font.Black : Font.DemiBold
                                                color: active
                                                       ? (modelData.idx === 0 ? Theme.m3_onPrimaryContainer : Theme.m3_onTertiaryContainer)
                                                       : Theme.m3_onSurfaceVariant
                                            }
                                        }

                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: root.previewTab = modelData.idx
                                        }
                                    }
                                }
                            }
                        }

                        Item { Layout.fillWidth: true }

                        // زر إرسال إشعار تجريبي فعلي على النظام
                        Rectangle {
                            height: 38
                            implicitWidth: testAlertRow.implicitWidth + 24
                            radius: testAlertMouse.containsPress ? 11 : 19
                            scale: testAlertMouse.containsPress ? 0.94 : 1.0
                            color: testAlertMouse.containsMouse ? Theme.m3_primary : Theme.m3_primaryContainer
                            border.color: Qt.alpha(Theme.m3_primary, 0.4)
                            border.width: 1

                            Behavior on color  { ColorAnimation  { duration: 150 } }
                            Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                            Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                            RowLayout {
                                id: testAlertRow
                                anchors.centerIn: parent
                                spacing: 6

                                MaterialSymbol {
                                    icon: "send"
                                    size: 15
                                    filled: true
                                    color: testAlertMouse.containsMouse ? Theme.m3_onPrimary : Theme.m3_onPrimaryContainer
                                }

                                Text {
                                    text: root.tr("إشعار تجريبي", "Test Notification")
                                    font.pixelSize: 11
                                    font.weight: Font.Black
                                    color: testAlertMouse.containsMouse ? Theme.m3_onPrimary : Theme.m3_onPrimaryContainer
                                }
                            }

                            MouseArea {
                                id: testAlertMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: Quickshell.execDetached([
                                    "notify-send",
                                    "-a", "Quickshell",
                                    "-i", "preferences-desktop-notification-bell",
                                    root.tr("معاينة الإشعارات", "Notification Preview"),
                                    root.tr("هكذا ستظهر الإشعارات بالتصميم والأبعاد الحالية.", "This is how your notifications look with current settings.")
                                ])
                            }
                        }
                    }

                    // مسرح المعاينة التفاعلية
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.leftMargin: 4
                        Layout.rightMargin: 4
                        height: 156
                        radius: 22
                        clip: true

                        gradient: Gradient {
                            orientation: Gradient.Vertical
                            GradientStop { position: 0.0; color: Qt.alpha(Theme.m3_primaryContainer, 0.42) }
                            GradientStop { position: 0.5; color: Qt.alpha(Theme.m3_tertiaryContainer, 0.30) }
                            GradientStop { position: 1.0; color: Qt.alpha(Theme.m3_secondaryContainer, 0.42) }
                        }
                        border.color: Qt.alpha(Theme.m3_outlineVariant, 0.35)
                        border.width: 1

                        // هالات ضوئية خلفية
                        Rectangle {
                            width: 150; height: 150; radius: 75
                            x: 24; y: -30
                            color: Qt.alpha(Theme.m3_primary, 0.25)
                        }
                        Rectangle {
                            width: 130; height: 130; radius: 65
                            anchors.right: parent.right; anchors.rightMargin: 30; y: 40
                            color: Qt.alpha(Theme.m3_tertiary, 0.25)
                        }

                        // ─── 1. معاينة بطاقة الإشعار ───
                        Rectangle {
                            visible: root.previewTab === 0
                            anchors.centerIn: parent
                            width: Math.min(parent.width - 32, SettingsManager.notifWidth * 0.88)
                            height: 98
                            radius: SettingsManager.notifRadius
                            clip: true
                            opacity: SettingsManager.notifEnabled ? 1.0 : 0.45
                            color: Qt.alpha(Theme.m3_surfaceContainerHigh, 0.94)
                            border.color: Qt.alpha(Theme.m3_primary, 0.38)
                            border.width: 1.5

                            Behavior on radius { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                            Behavior on width  { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

                            ColumnLayout {
                                anchors.fill: parent
                                anchors.margins: 14
                                spacing: 8

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 12

                                    // أيقونة التطبيق
                                    Rectangle {
                                        visible: SettingsManager.notifShowIcon
                                        width: 42; height: 42; radius: 14
                                        color: Theme.m3_primaryContainer
                                        border.color: Qt.alpha(Theme.m3_primary, 0.3)
                                        border.width: 1

                                        MaterialSymbol {
                                            anchors.centerIn: parent
                                            icon: "notifications_active"
                                            size: 20
                                            filled: true
                                            color: Theme.m3_onPrimaryContainer
                                        }
                                    }

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 2

                                        RowLayout {
                                            Layout.fillWidth: true
                                            spacing: 6
                                            Text {
                                                Layout.fillWidth: true
                                                text: root.tr("رسالة جديدة • Quickshell", "New Alert • Quickshell")
                                                font.pixelSize: 12
                                                font.weight: Font.Black
                                                color: Theme.m3_onSurface
                                                elide: Text.ElideRight
                                            }
                                            Text {
                                                visible: SettingsManager.notifShowTime
                                                text: root.tr("الآن", "Now")
                                                font.pixelSize: 10
                                                font.weight: Font.Bold
                                                color: Theme.m3_primary
                                            }
                                        }

                                        Text {
                                            Layout.fillWidth: true
                                            text: root.tr("معاينة فورية للاستدارة والعرض وشريط الوقت المتبقي.", "Live preview of radius, width, and remaining timeout bar.")
                                            font.pixelSize: 11
                                            color: Theme.m3_onSurfaceVariant
                                            elide: Text.ElideRight
                                        }
                                    }
                                }

                                // شريط التقدم الزمني
                                Rectangle {
                                    visible: SettingsManager.notifShowProgress
                                    Layout.fillWidth: true
                                    height: 4
                                    radius: 2
                                    color: Qt.alpha(Theme.m3_primary, 0.16)

                                    Rectangle {
                                        width: parent.width * 0.65
                                        height: parent.height
                                        radius: 2
                                        color: Theme.m3_primary
                                    }
                                }
                            }
                        }

                        // ─── 2. معاينة مؤشر الشاشة OSD ───
                        Rectangle {
                            visible: root.previewTab === 1
                            anchors.centerIn: parent
                            width: Math.min(parent.width - 32, SettingsManager.osdWidth * 0.92)
                            height: 64
                            radius: SettingsManager.osdRadius
                            opacity: SettingsManager.osdEnabled ? 1.0 : 0.45
                            color: Qt.alpha(Theme.m3_surfaceContainerHigh, 0.94)
                            border.color: Qt.alpha(Theme.m3_tertiary, 0.42)
                            border.width: 1.5

                            Behavior on radius { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                            Behavior on width  { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 16
                                anchors.rightMargin: 16
                                spacing: 12

                                Rectangle {
                                    visible: SettingsManager.osdShowIcon
                                    width: 36; height: 36; radius: 12
                                    color: Theme.m3_tertiaryContainer
                                    MaterialSymbol {
                                        anchors.centerIn: parent
                                        icon: "volume_up"
                                        size: 19
                                        filled: true
                                        color: Theme.m3_onTertiaryContainer
                                    }
                                }

                                // شريط مستوى OSD تفاعلي
                                Rectangle {
                                    Layout.fillWidth: true
                                    height: 12
                                    radius: 6
                                    color: Qt.alpha(Theme.m3_tertiary, 0.16)

                                    Rectangle {
                                        width: parent.width * root.demoOsdValue
                                        height: parent.height
                                        radius: 6
                                        color: Theme.m3_tertiary
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: (mouse) => root.demoOsdValue = Math.max(0.1, Math.min(1.0, mouse.x / width))
                                        onPositionChanged: (mouse) => {
                                            if (pressed) root.demoOsdValue = Math.max(0.1, Math.min(1.0, mouse.x / width))
                                        }
                                    }
                                }

                                Text {
                                    visible: SettingsManager.osdShowPercent
                                    text: Math.round(root.demoOsdValue * 100) + "%"
                                    font.pixelSize: 12
                                    font.weight: Font.Black
                                    color: Theme.m3_tertiary
                                    Layout.preferredWidth: 38
                                    horizontalAlignment: Text.AlignRight
                                }
                            }
                        }
                    }
                }

                // =============================================================
                // 1) قسم الإشعارات (Notifications)
                // =============================================================
                RowLayout {
                    id: notifSecHeader
                    Layout.fillWidth: true
                    Layout.leftMargin: 64
                    Layout.rightMargin: 64
                    Layout.topMargin: 10
                    spacing: 10

                    Rectangle {
                        width: 28; height: 28; radius: 10
                        color: Qt.alpha(Theme.m3_primary, 0.14)
                        border.color: Qt.alpha(Theme.m3_primary, 0.25)
                        border.width: 1

                        MaterialSymbol {
                            anchors.centerIn: parent
                            icon: "notifications"
                            size: 16
                            filled: true
                            iconWeight: 600
                            color: Theme.m3_primary
                        }
                    }

                    Text {
                        text: Translations.t("notif_section")
                        font.pixelSize: 13
                        font.weight: Font.Black
                        color: Theme.m3_primary
                    }

                    Rectangle {
                        height: 22
                        implicitWidth: notifBdgTxt.implicitWidth + 14
                        radius: 11
                        color: Qt.alpha(Theme.m3_primary, 0.14)
                        Text {
                            id: notifBdgTxt
                            anchors.centerIn: parent
                            text: SettingsManager.notifEnabled ? "ON" : "OFF"
                            font.pixelSize: 10
                            font.weight: Font.Black
                            color: Theme.m3_primary
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        height: 1
                        gradient: Gradient {
                            orientation: Gradient.Horizontal
                            GradientStop { position: 0.0; color: Qt.alpha(Theme.m3_primary, 0.28) }
                            GradientStop { position: 1.0; color: "transparent" }
                        }
                    }
                }

                // ─── السلوك والتوقيت ───
                ContentCard {
                    cardTitle: Translations.t("notif_behavior")
                    cardIcon: "notifications_active"
                    cardBadge: (SettingsManager.notifTimeout / 1000).toFixed(0) + "s"
                    accentColor: Theme.m3_primary
                    contentSpacing: 8

                    SwitchOption {
                        title:       Translations.t("notif_enable")
                        description: Translations.t("notif_enable_desc")
                        icon:        "󰂚"
                        checked:     SettingsManager.notifEnabled
                        onToggled:   function(v) { SettingsManager.notifEnabled = v }
                    }

                    SwitchOption {
                        title:       Translations.t("notif_sound")
                        description: Translations.t("notif_sound_desc")
                        icon:        "󰕾"
                        checked:     SettingsManager.notifSound
                        enabled:     SettingsManager.notifEnabled
                        onToggled:   function(v) { SettingsManager.notifSound = v }
                    }

                    SwitchOption {
                        title:       Translations.t("notif_progress")
                        description: Translations.t("notif_progress_desc")
                        icon:        "󰞌"
                        checked:     SettingsManager.notifShowProgress
                        enabled:     SettingsManager.notifEnabled
                        onToggled:   function(v) { SettingsManager.notifShowProgress = v }
                    }

                    // مدة بقاء الإشعار
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.leftMargin: 4; Layout.rightMargin: 4
                        height: 70; radius: 20
                        opacity: SettingsManager.notifEnabled ? 1.0 : 0.4
                        Behavior on opacity { NumberAnimation { duration: 200 } }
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
                                MaterialSymbol { anchors.centerIn: parent; icon: "timer"; size: 19; filled: true; color: Theme.m3_primary }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 4
                                RowLayout {
                                    Layout.fillWidth: true
                                    Text { text: Translations.t("notif_timeout"); font.pixelSize: 13; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.fillWidth: true }
                                    Rectangle {
                                        height: 22; implicitWidth: _toVal.implicitWidth + 12; radius: 11
                                        color: Theme.m3_primaryContainer
                                        Text { id: _toVal; anchors.centerIn: parent; text: (SettingsManager.notifTimeout / 1000).toFixed(0) + "s"; font.pixelSize: 11; font.weight: Font.Black; color: Theme.m3_onPrimaryContainer }
                                    }
                                }
                                StyleSlider {
                                    id: timeoutSlider; Layout.fillWidth: true; Layout.preferredHeight: 32; size: "s"
                                    from: 0; to: 100; stepSize: 1
                                    value: (SettingsManager.notifTimeout - 2000) / 13000 * 100
                                    enabled: SettingsManager.notifEnabled
                                    showToolTip: false; scrollEnabled: false
                                    onUserMoved:    function(v) { SettingsManager.notifTimeout = Math.round(2000 + (v / 100) * 13000) }
                                    onUserReleased: function(v) { SettingsManager.notifTimeout = Math.round(2000 + (v / 100) * 13000) }
                                }
                            }
                        }
                    }
                }

                // ─── عدم الإزعاج (Do Not Disturb) ───
                ContentCard {
                    id: dndCard
                    cardTitle: Translations.t("notif_dnd_section")
                    cardIcon: NotificationService.isSilent ? "do_not_disturb_on" : "do_not_disturb_off"
                    cardBadge: NotificationService.isSilent ? "ACTIVE" : ""
                    accentColor: NotificationService.isSilent ? Theme.m3_error : Theme.m3_primary
                    contentSpacing: 6

                    SwitchOption {
                        title:       Translations.t("notif_dnd")
                        description: Translations.t("notif_dnd_desc")
                        icon:        "󰂛"
                        checked:     NotificationService.isSilent
                        onToggled:   function(v) { NotificationService.isSilent = v }
                    }
                    SwitchOption {
                        title:       Translations.t("notif_dnd_critical")
                        description: Translations.t("notif_dnd_critical_desc")
                        icon:        "󰂜"
                        checked:     SettingsManager.notifDndCritical
                        enabled:     NotificationService.isSilent
                        onToggled:   function(v) { SettingsManager.notifDndCritical = v }
                    }
                }

                // ─── موضع الإشعارات والهوامش ───
                ContentCard {
                    cardTitle: Translations.t("notif_position_section")
                    cardIcon: "pip"
                    accentColor: Theme.m3_primary
                    collapsible: true
                    contentSpacing: 8

                    OptionsOption {
                        title:   Translations.t("notif_position")
                        icon:    "󰍹"
                        options: [
                            Translations.t("pos_top_right"),
                            Translations.t("pos_top_left"),
                            Translations.t("pos_bottom_right"),
                            Translations.t("pos_bottom_left")
                        ]
                        values:  ["top-right", "top-left", "bottom-right", "bottom-left"]
                        current: SettingsManager.notifPosition
                        onPicked: function(v) { SettingsManager.notifPosition = v }
                    }

                    // شبكة ثنائية للهوامش الرأسية والأفقية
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
                                    MaterialSymbol { icon: "swap_vert"; size: 16; color: Theme.m3_primary }
                                    Text { text: Translations.t("notif_margin_y"); font.pixelSize: 12; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.fillWidth: true; elide: Text.ElideRight }
                                    Rectangle {
                                        height: 20; implicitWidth: _myVal.implicitWidth + 10; radius: 10
                                        color: Qt.alpha(Theme.m3_primary, 0.14)
                                        Text { id: _myVal; anchors.centerIn: parent; text: SettingsManager.notifMarginY + "px"; font.pixelSize: 10; font.weight: Font.Black; color: Theme.m3_primary }
                                    }
                                }
                                StyleSlider {
                                    id: marginYSlider; Layout.fillWidth: true; Layout.preferredHeight: 32; size: "s"
                                    from: 0; to: 100; stepSize: 1
                                    value: (SettingsManager.notifMarginY - 10) / 90 * 100
                                    showToolTip: false; scrollEnabled: false
                                    onUserMoved:    function(v) { SettingsManager.notifMarginY = Math.round(10 + (v / 100) * 90) }
                                    onUserReleased: function(v) { SettingsManager.notifMarginY = Math.round(10 + (v / 100) * 90) }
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
                                    MaterialSymbol { icon: "swap_horiz"; size: 16; color: Theme.m3_primary }
                                    Text { text: Translations.t("notif_margin_x"); font.pixelSize: 12; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.fillWidth: true; elide: Text.ElideRight }
                                    Rectangle {
                                        height: 20; implicitWidth: _mxVal.implicitWidth + 10; radius: 10
                                        color: Qt.alpha(Theme.m3_primary, 0.14)
                                        Text { id: _mxVal; anchors.centerIn: parent; text: SettingsManager.notifMarginX + "px"; font.pixelSize: 10; font.weight: Font.Black; color: Theme.m3_primary }
                                    }
                                }
                                StyleSlider {
                                    id: marginXSlider; Layout.fillWidth: true; Layout.preferredHeight: 32; size: "s"
                                    from: 0; to: 100; stepSize: 1
                                    value: (SettingsManager.notifMarginX - 5) / 55 * 100
                                    showToolTip: false; scrollEnabled: false
                                    onUserMoved:    function(v) { SettingsManager.notifMarginX = Math.round(5 + (v / 100) * 55) }
                                    onUserReleased: function(v) { SettingsManager.notifMarginX = Math.round(5 + (v / 100) * 55) }
                                }
                            }
                        }
                    }
                }

                // ─── تصميم بطاقة الإشعار ───
                ContentCard {
                    cardTitle: Translations.t("design")
                    cardIcon: "palette"
                    accentColor: Theme.m3_primary
                    collapsible: true
                    contentSpacing: 8

                    // شبكة ثنائية للعرض واستدارة الحواف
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
                                    MaterialSymbol { icon: "width"; size: 16; color: Theme.m3_primary }
                                    Text { text: Translations.t("notif_width"); font.pixelSize: 12; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.fillWidth: true; elide: Text.ElideRight }
                                    Rectangle {
                                        height: 20; implicitWidth: _nwVal.implicitWidth + 10; radius: 10
                                        color: Qt.alpha(Theme.m3_primary, 0.14)
                                        Text { id: _nwVal; anchors.centerIn: parent; text: SettingsManager.notifWidth + "px"; font.pixelSize: 10; font.weight: Font.Black; color: Theme.m3_primary }
                                    }
                                }
                                StyleSlider {
                                    id: widthSlider; Layout.fillWidth: true; Layout.preferredHeight: 32; size: "s"
                                    from: 0; to: 100; stepSize: 1
                                    value: (SettingsManager.notifWidth - 280) / 220 * 100
                                    showToolTip: false; scrollEnabled: false
                                    onUserMoved:    function(v) { SettingsManager.notifWidth = Math.round(280 + (v / 100) * 220) }
                                    onUserReleased: function(v) { SettingsManager.notifWidth = Math.round(280 + (v / 100) * 220) }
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
                                    MaterialSymbol { icon: "rounded_corner"; size: 16; color: Theme.m3_primary }
                                    Text { text: Translations.t("border_radius"); font.pixelSize: 12; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.fillWidth: true; elide: Text.ElideRight }
                                    Rectangle {
                                        height: 20; implicitWidth: _nrVal.implicitWidth + 10; radius: 10
                                        color: Qt.alpha(Theme.m3_primary, 0.14)
                                        Text { id: _nrVal; anchors.centerIn: parent; text: SettingsManager.notifRadius + "px"; font.pixelSize: 10; font.weight: Font.Black; color: Theme.m3_primary }
                                    }
                                }
                                StyleSlider {
                                    id: radiusSlider; Layout.fillWidth: true; Layout.preferredHeight: 32; size: "s"
                                    from: 0; to: 100; stepSize: 1
                                    value: (SettingsManager.notifRadius - 8) / 24 * 100
                                    showToolTip: false; scrollEnabled: false
                                    onUserMoved:    function(v) { SettingsManager.notifRadius = Math.round(8 + (v / 100) * 24) }
                                    onUserReleased: function(v) { SettingsManager.notifRadius = Math.round(8 + (v / 100) * 24) }
                                }
                            }
                        }
                    }

                    SwitchOption {
                        title:       Translations.t("show_icon")
                        description: Translations.t("notif_show_icon_desc")
                        icon:        "󰺴"
                        checked:     SettingsManager.notifShowIcon
                        onToggled:   function(v) { SettingsManager.notifShowIcon = v }
                    }
                    SwitchOption {
                        title:       Translations.t("show_time")
                        description: Translations.t("notif_show_time_desc")
                        icon:        "󰥔"
                        checked:     SettingsManager.notifShowTime
                        onToggled:   function(v) { SettingsManager.notifShowTime = v }
                    }
                }

                // ─── المحفوظات والسجل ───
                ContentCard {
                    id: historyCard
                    cardTitle: Translations.t("notif_history_section")
                    cardIcon: "history"
                    cardBadge: String(NotificationService.notifCount)
                    accentColor: Theme.m3_secondary
                    collapsible: true
                    contentSpacing: 8

                    // بانر عدد الإشعارات المحفوظة حالياً
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.leftMargin: 4; Layout.rightMargin: 4
                        height: 54; radius: 18
                        color: Qt.alpha(Theme.m3_secondaryContainer, 0.45)
                        border.color: Qt.alpha(Theme.m3_secondary, 0.28)
                        border.width: 1

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 14; anchors.rightMargin: 14
                            spacing: 12

                            Rectangle {
                                width: 34; height: 34; radius: 11
                                color: Theme.m3_secondary
                                MaterialSymbol {
                                    anchors.centerIn: parent
                                    icon: "inbox"
                                    size: 18
                                    filled: true
                                    color: Theme.m3_onSecondary
                                }
                            }

                            Text {
                                Layout.fillWidth: true
                                text: Translations.t("notif_center_current")
                                font.pixelSize: 13
                                font.weight: Font.Bold
                                color: Theme.m3_onSecondaryContainer
                            }

                            Rectangle {
                                height: 26
                                implicitWidth: cntSuffixTxt.implicitWidth + 16
                                radius: 13
                                color: Theme.m3_secondary
                                Text {
                                    id: cntSuffixTxt
                                    anchors.centerIn: parent
                                    text: NotificationService.notifCount + " " + Translations.t("notif_count_suffix")
                                    font.pixelSize: 11
                                    font.weight: Font.Black
                                    color: Theme.m3_onSecondary
                                }
                            }
                        }
                    }

                    SwitchOption {
                        title:       Translations.t("notif_persist")
                        description: Translations.t("notif_persist_desc")
                        icon:        "󰂞"
                        checked:     SettingsManager.notifPersist
                        onToggled:   function(v) { SettingsManager.notifPersist = v }
                    }

                    // الحد الأقصى للإشعارات المحفوظة
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.leftMargin: 4; Layout.rightMargin: 4
                        height: 70; radius: 20
                        opacity: SettingsManager.notifPersist ? 1.0 : 0.42
                        Behavior on opacity { NumberAnimation { duration: 200 } }
                        color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.48)
                        border.color: Qt.alpha(Theme.m3_outlineVariant, 0.28); border.width: 1

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 14; anchors.rightMargin: 14
                            spacing: 12

                            Rectangle {
                                width: 38; height: 38; radius: 13
                                color: Qt.alpha(Theme.m3_secondary, 0.14)
                                MaterialSymbol { anchors.centerIn: parent; icon: "storage"; size: 19; filled: true; color: Theme.m3_secondary }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 4
                                RowLayout {
                                    Layout.fillWidth: true
                                    Text { text: Translations.t("notif_max_stored"); font.pixelSize: 13; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.fillWidth: true }
                                    Rectangle {
                                        height: 22; implicitWidth: _msVal.implicitWidth + 12; radius: 11
                                        color: Theme.m3_secondaryContainer
                                        Text { id: _msVal; anchors.centerIn: parent; text: String(SettingsManager.notifMaxStored); font.pixelSize: 11; font.weight: Font.Black; color: Theme.m3_onSecondaryContainer }
                                    }
                                }
                                StyleSlider {
                                    id: maxStoredSlider; Layout.fillWidth: true; Layout.preferredHeight: 32; size: "s"
                                    from: 0; to: 100; stepSize: 1
                                    value: (SettingsManager.notifMaxStored - 10) / 90 * 100
                                    enabled: SettingsManager.notifPersist
                                    showToolTip: false; scrollEnabled: false
                                    onUserMoved:    function(v) { SettingsManager.notifMaxStored = Math.round(10 + (v / 100) * 90) }
                                    onUserReleased: function(v) { SettingsManager.notifMaxStored = Math.round(10 + (v / 100) * 90) }
                                }
                            }
                        }
                    }

                    // زر مسح جميع الإشعارات
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.leftMargin: 4; Layout.rightMargin: 4
                        height: 46
                        radius: clearMouse.containsPress ? 12 : 23
                        scale: clearMouse.containsPress ? 0.97 : 1.0
                        color: clearMouse.containsMouse ? Theme.m3_error : Qt.alpha(Theme.m3_error, 0.12)
                        border.color: Qt.alpha(Theme.m3_error, 0.35)
                        border.width: 1

                        Behavior on color  { ColorAnimation  { duration: 160 } }
                        Behavior on radius { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                        Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                        RowLayout {
                            anchors.centerIn: parent
                            spacing: 8
                            MaterialSymbol {
                                icon: "delete_sweep"
                                size: 18
                                color: clearMouse.containsMouse ? Theme.m3_onError : Theme.m3_error
                            }
                            Text {
                                text: Translations.t("notif_clear_all")
                                font.pixelSize: 13
                                font.weight: Font.Black
                                color: clearMouse.containsMouse ? Theme.m3_onError : Theme.m3_error
                            }
                        }
                        MouseArea {
                            id: clearMouse; anchors.fill: parent
                            hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: NotificationService.clearAll()
                        }
                    }
                }

                // =============================================================
                // 2) قسم مؤشرات الشاشة (OSD)
                // =============================================================
                RowLayout {
                    id: osdSecHeader
                    Layout.fillWidth: true
                    Layout.leftMargin: 64
                    Layout.rightMargin: 64
                    Layout.topMargin: 10
                    spacing: 10

                    Rectangle {
                        width: 28; height: 28; radius: 10
                        color: Qt.alpha(Theme.m3_tertiary, 0.14)
                        border.color: Qt.alpha(Theme.m3_tertiary, 0.25)
                        border.width: 1

                        MaterialSymbol {
                            anchors.centerIn: parent
                            icon: "tune"
                            size: 16
                            filled: true
                            iconWeight: 600
                            color: Theme.m3_tertiary
                        }
                    }

                    Text {
                        text: "OSD"
                        font.pixelSize: 13
                        font.weight: Font.Black
                        color: Theme.m3_tertiary
                    }

                    Rectangle {
                        height: 22
                        implicitWidth: osdBdgTxt.implicitWidth + 14
                        radius: 11
                        color: Qt.alpha(Theme.m3_tertiary, 0.14)
                        Text {
                            id: osdBdgTxt
                            anchors.centerIn: parent
                            text: SettingsManager.osdEnabled ? "ON" : "OFF"
                            font.pixelSize: 10
                            font.weight: Font.Black
                            color: Theme.m3_tertiary
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        height: 1
                        gradient: Gradient {
                            orientation: Gradient.Horizontal
                            GradientStop { position: 0.0; color: Qt.alpha(Theme.m3_tertiary, 0.28) }
                            GradientStop { position: 1.0; color: "transparent" }
                        }
                    }
                }

                // ─── OSD العام ───
                ContentCard {
                    cardTitle: Translations.t("general")
                    cardIcon: "sliders"
                    cardBadge: (SettingsManager.osdTimeout / 1000).toFixed(1) + "s"
                    accentColor: Theme.m3_tertiary
                    contentSpacing: 8

                    SwitchOption {
                        title:       Translations.t("osd_enable")
                        description: Translations.t("osd_enable_desc")
                        icon:        "󰃞"
                        checked:     SettingsManager.osdEnabled
                        onToggled:   function(v) { SettingsManager.osdEnabled = v }
                    }
                    SwitchOption {
                        title:       Translations.t("osd_show_percent")
                        description: Translations.t("osd_show_percent_desc")
                        icon:        "󰏰"
                        enabled:     SettingsManager.osdEnabled
                        checked:     SettingsManager.osdShowPercent
                        onToggled:   function(v) { SettingsManager.osdShowPercent = v }
                    }
                    SwitchOption {
                        title:       Translations.t("show_icon")
                        description: Translations.t("osd_show_icon_desc")
                        icon:        "󰺴"
                        enabled:     SettingsManager.osdEnabled
                        checked:     SettingsManager.osdShowIcon
                        onToggled:   function(v) { SettingsManager.osdShowIcon = v }
                    }

                    // مدة ظهور OSD
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.leftMargin: 4; Layout.rightMargin: 4
                        height: 70; radius: 20
                        opacity: SettingsManager.osdEnabled ? 1.0 : 0.4
                        Behavior on opacity { NumberAnimation { duration: 200 } }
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
                                    Text { text: Translations.t("osd_timeout"); font.pixelSize: 13; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.fillWidth: true }
                                    Rectangle {
                                        height: 22; implicitWidth: _otVal.implicitWidth + 12; radius: 11
                                        color: Theme.m3_tertiaryContainer
                                        Text { id: _otVal; anchors.centerIn: parent; text: (SettingsManager.osdTimeout / 1000).toFixed(1) + "s"; font.pixelSize: 11; font.weight: Font.Black; color: Theme.m3_onTertiaryContainer }
                                    }
                                }
                                StyleSlider {
                                    id: osdTimeoutSlider; Layout.fillWidth: true; Layout.preferredHeight: 32; size: "s"
                                    from: 0; to: 100; stepSize: 1
                                    value: (SettingsManager.osdTimeout - 500) / 4500 * 100
                                    enabled: SettingsManager.osdEnabled
                                    showToolTip: false; scrollEnabled: false
                                    onUserMoved:    function(v) { SettingsManager.osdTimeout = Math.round(500 + (v / 100) * 4500) }
                                    onUserReleased: function(v) { SettingsManager.osdTimeout = Math.round(500 + (v / 100) * 4500) }
                                }
                            }
                        }
                    }
                }

                // ─── OSD الموضع والتصميم ───
                ContentCard {
                    cardTitle: Translations.t("notif_position_section") + " & " + Translations.t("design")
                    cardIcon: "aspect_ratio"
                    accentColor: Theme.m3_tertiary
                    collapsible: true
                    contentSpacing: 8

                    OptionsOption {
                        title:   Translations.t("osd_position")
                        icon:    "󰍹"
                        enabled: SettingsManager.osdEnabled
                        options: [
                            Translations.t("osd_pos_bottom_center"),
                            Translations.t("osd_pos_top_center"),
                            Translations.t("osd_pos_center_right"),
                            Translations.t("osd_pos_center_left"),
                            Translations.t("osd_pos_center")
                        ]
                        values:  ["bottom", "top", "right", "left", "center"]
                        current: SettingsManager.osdPosition
                        onPicked: function(v) { SettingsManager.osdPosition = v }
                    }

                    // هامش الحافة لمؤشر OSD
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.leftMargin: 4; Layout.rightMargin: 4
                        height: 70; radius: 20
                        opacity: SettingsManager.osdEnabled ? 1.0 : 0.4
                        Behavior on opacity { NumberAnimation { duration: 200 } }
                        color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.48)
                        border.color: Qt.alpha(Theme.m3_outlineVariant, 0.28); border.width: 1

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 14; anchors.rightMargin: 14
                            spacing: 12

                            Rectangle {
                                width: 38; height: 38; radius: 13
                                color: Qt.alpha(Theme.m3_tertiary, 0.14)
                                MaterialSymbol { anchors.centerIn: parent; icon: "margin"; size: 19; filled: true; color: Theme.m3_tertiary }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 4
                                RowLayout {
                                    Layout.fillWidth: true
                                    Text { text: Translations.t("osd_edge_margin"); font.pixelSize: 13; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.fillWidth: true }
                                    Rectangle {
                                        height: 22; implicitWidth: _omVal.implicitWidth + 12; radius: 11
                                        color: Theme.m3_tertiaryContainer
                                        Text { id: _omVal; anchors.centerIn: parent; text: SettingsManager.osdMargin + "px"; font.pixelSize: 11; font.weight: Font.Black; color: Theme.m3_onTertiaryContainer }
                                    }
                                }
                                StyleSlider {
                                    id: osdMarginSlider; Layout.fillWidth: true; Layout.preferredHeight: 32; size: "s"
                                    from: 0; to: 100; stepSize: 1
                                    value: (SettingsManager.osdMargin - 8) / 92 * 100
                                    enabled: SettingsManager.osdEnabled
                                    showToolTip: false; scrollEnabled: false
                                    onUserMoved:    function(v) { SettingsManager.osdMargin = Math.round(8 + (v / 100) * 92) }
                                    onUserReleased: function(v) { SettingsManager.osdMargin = Math.round(8 + (v / 100) * 92) }
                                }
                            }
                        }
                    }

                    // شبكة ثنائية لعرض واستدارة حواف OSD
                    GridLayout {
                        Layout.fillWidth: true
                        Layout.leftMargin: 4; Layout.rightMargin: 4
                        columns: 2
                        columnSpacing: 8
                        rowSpacing: 8
                        opacity: SettingsManager.osdEnabled ? 1.0 : 0.4
                        Behavior on opacity { NumberAnimation { duration: 200 } }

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
                                    MaterialSymbol { icon: "width"; size: 16; color: Theme.m3_tertiary }
                                    Text { text: Translations.t("osd_width"); font.pixelSize: 12; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.fillWidth: true; elide: Text.ElideRight }
                                    Rectangle {
                                        height: 20; implicitWidth: _owVal.implicitWidth + 10; radius: 10
                                        color: Qt.alpha(Theme.m3_tertiary, 0.16)
                                        Text { id: _owVal; anchors.centerIn: parent; text: SettingsManager.osdWidth + "px"; font.pixelSize: 10; font.weight: Font.Black; color: Theme.m3_tertiary }
                                    }
                                }
                                StyleSlider {
                                    id: osdWidthSlider; Layout.fillWidth: true; Layout.preferredHeight: 32; size: "s"
                                    from: 0; to: 100; stepSize: 1
                                    value: (SettingsManager.osdWidth - 200) / 300 * 100
                                    enabled: SettingsManager.osdEnabled
                                    showToolTip: false; scrollEnabled: false
                                    onUserMoved:    function(v) { SettingsManager.osdWidth = Math.round(200 + (v / 100) * 300) }
                                    onUserReleased: function(v) { SettingsManager.osdWidth = Math.round(200 + (v / 100) * 300) }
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
                                    MaterialSymbol { icon: "rounded_corner"; size: 16; color: Theme.m3_tertiary }
                                    Text { text: Translations.t("border_radius"); font.pixelSize: 12; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.fillWidth: true; elide: Text.ElideRight }
                                    Rectangle {
                                        height: 20; implicitWidth: _orVal.implicitWidth + 10; radius: 10
                                        color: Qt.alpha(Theme.m3_tertiary, 0.16)
                                        Text { id: _orVal; anchors.centerIn: parent; text: SettingsManager.osdRadius + "px"; font.pixelSize: 10; font.weight: Font.Black; color: Theme.m3_tertiary }
                                    }
                                }
                                StyleSlider {
                                    id: osdRadiusSlider; Layout.fillWidth: true; Layout.preferredHeight: 32; size: "s"
                                    from: 0; to: 100; stepSize: 1
                                    value: (SettingsManager.osdRadius - 8) / 28 * 100
                                    enabled: SettingsManager.osdEnabled
                                    showToolTip: false; scrollEnabled: false
                                    onUserMoved:    function(v) { SettingsManager.osdRadius = Math.round(8 + (v / 100) * 28) }
                                    onUserReleased: function(v) { SettingsManager.osdRadius = Math.round(8 + (v / 100) * 28) }
                                }
                            }
                        }
                    }
                }

                Item { height: 22 }
            }
        }
    }
}