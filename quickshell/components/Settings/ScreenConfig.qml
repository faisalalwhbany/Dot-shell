// ScreenConfig.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import qs.themes 1.0
import qs.services
import qs.modules

Item {
    id: screenRoot
    Layout.fillWidth:  true
    Layout.fillHeight: true

    readonly property bool isRtl: Qt.locale().name.indexOf("ar") === 0
    function tr(arText, enText) { return isRtl ? arText : enText }

    property int activeNavIndex: 0
    property bool isAutoScrolling: false

    readonly property color statusAccent:
        IdleService.inhibited ? Theme.m3_tertiary :
        IdleService.locked    ? Theme.m3_error    :
        IdleService.screenOff ? Theme.m3_outline  :
        IdleService.dimmed    ? Theme.m3_secondary :
                                Theme.m3_primary

    readonly property var navCategories: [
        { ar: "الحالة",        en: "Status",    icon: "monitor",          targetItem: statusCard },
        { ar: "الوضع الليلي",  en: "Night",     icon: "bedtime",          targetItem: nightCard },
        { ar: "الشاشات",       en: "Displays",  icon: "desktop_windows",  targetItem: monitorSec },
        { ar: "الخمول",        en: "Idle",      icon: "timer",            targetItem: idleCard }
    ]

    NumberAnimation {
        id: scrollAnim
        target: scrollArea
        property: "contentY"
        duration: 380
        easing.type: Easing.OutCubic
        onStopped: screenRoot.isAutoScrolling = false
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
                        model: screenRoot.navCategories
                        delegate: Rectangle {
                            id: navChip
                            required property var modelData
                            required property int index
                            readonly property bool active: screenRoot.activeNavIndex === index

                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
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
                                    text: screenRoot.isRtl ? navChip.modelData.ar : navChip.modelData.en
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
                                    screenRoot.activeNavIndex = navChip.index
                                    screenRoot.isAutoScrolling = true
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
            id: scrollArea
            Layout.fillWidth: true
            Layout.fillHeight: true
            contentWidth: width
            contentHeight: mainCol.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            flickableDirection: Flickable.VerticalFlick

            onContentYChanged: {
                if (screenRoot.isAutoScrolling) return
                const currentY = contentY + 80
                let foundIdx = 0
                for (let i = screenRoot.navCategories.length - 1; i >= 0; i--) {
                    const item = screenRoot.navCategories[i].targetItem
                    if (item && currentY >= item.y) {
                        foundIdx = i
                        break
                    }
                }
                if (screenRoot.activeNavIndex !== foundIdx) {
                    screenRoot.activeNavIndex = foundIdx
                }
            }

            ScrollBar.vertical: ScrollBar {
                id: vBar
                policy: ScrollBar.AsNeeded
                width: 6
                contentItem: Rectangle {
                    radius: 3
                    color: Qt.alpha(Theme.m3_primary, vBar.pressed ? 0.65 : (vBar.hovered ? 0.42 : 0.22))
                    Behavior on color { ColorAnimation { duration: 150 } }
                }
                background: Rectangle { color: "transparent" }
            }

            ColumnLayout {
                id: mainCol
                width: scrollArea.width
                spacing: 12

                Item { height: 2 }

                // =============================================================
                // 1) بطاقة حالة الشاشة والإجراءات السريعة (Hero Status Card)
                // =============================================================
                ContentCard {
                    id: statusCard
                    cardTitle: Translations.t("screen_status_title")
                    cardIcon: "monitor"
                    cardBadge: IdleService.inhibited ? "INHIBITED"
                             : IdleService.locked    ? "LOCKED"
                             : IdleService.screenOff ? "OFF"
                             : IdleService.dimmed    ? "DIM" : "ACTIVE"
                    elevated: true
                    accentColor: screenRoot.statusAccent
                    contentSpacing: 10

                    // بانر الحالة الحالية للشاشة
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.leftMargin: 4; Layout.rightMargin: 4
                        height: 64
                        radius: 20
                        color: Qt.alpha(
                            IdleService.inhibited ? Theme.m3_tertiaryContainer   :
                            IdleService.locked    ? Theme.m3_errorContainer      :
                            IdleService.screenOff ? Theme.m3_surfaceContainerHighest :
                            IdleService.dimmed    ? Theme.m3_secondaryContainer  :
                                                    Theme.m3_primaryContainer,   0.75)
                        border.color: Qt.alpha(screenRoot.statusAccent, 0.35)
                        border.width: 1
                        Behavior on color { ColorAnimation { duration: 250 } }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 14; anchors.rightMargin: 16
                            spacing: 12

                            Rectangle {
                                width: 40; height: 40; radius: 14
                                color: screenRoot.statusAccent
                                MaterialSymbol {
                                    anchors.centerIn: parent
                                    icon: IdleService.inhibited ? "coffee" :
                                          IdleService.locked    ? "lock" :
                                          IdleService.screenOff ? "desktop_access_disabled" :
                                          IdleService.dimmed    ? "brightness_low" : "wb_sunny"
                                    size: 20
                                    filled: true
                                    color: Theme.m3_onPrimary
                                }
                            }

                            Text {
                                Layout.fillWidth: true
                                text: IdleService.inhibited ? Translations.t("screen_status_inhibited") :
                                      IdleService.locked    ? Translations.t("screen_status_locked")    :
                                      IdleService.screenOff ? Translations.t("screen_status_off")       :
                                      IdleService.dimmed    ? Translations.t("screen_status_dimmed")    :
                                                              Translations.t("screen_status_active")
                                font.pixelSize: 14
                                font.weight: Font.Black
                                color: Theme.m3_onSurface
                            }

                            // مؤشر مراقب الخمول الحي
                            Rectangle {
                                width: 10; height: 10; radius: 5
                                color: IdleService.idleMonitorAvailable ? "#4CAF50" : Theme.m3_error
                                SequentialAnimation on scale {
                                    running: IdleService.idleMonitorAvailable && !IdleService.screenOff && !IdleService.locked
                                    loops: Animation.Infinite
                                    NumberAnimation { to: 1.35; duration: 900; easing.type: Easing.InOutSine }
                                    NumberAnimation { to: 1.0;  duration: 900; easing.type: Easing.InOutSine }
                                }
                                ToolTip.visible: dotMouse.containsMouse
                                ToolTip.text: IdleService.idleMonitorAvailable
                                    ? Translations.t("screen_idle_monitor_available")
                                    : Translations.t("screen_idle_monitor_unavailable")
                                MouseArea { id: dotMouse; anchors.fill: parent; hoverEnabled: true }
                            }
                        }
                    }

                    // أزرار التحكم الفوري بالشاشة
                    RowLayout {
                        Layout.fillWidth: true
                        Layout.leftMargin: 4; Layout.rightMargin: 4
                        spacing: 8

                        // قفل الشاشة الآن
                        Rectangle {
                            Layout.fillWidth: true; Layout.preferredWidth: 1
                            height: 46
                            radius: lockMouse.containsPress ? 12 : 23
                            scale: lockMouse.containsPress ? 0.95 : 1.0
                            color: lockMouse.containsMouse ? Theme.m3_error : Qt.alpha(Theme.m3_error, 0.14)
                            border.color: Qt.alpha(Theme.m3_error, 0.35)
                            border.width: 1

                            Behavior on color  { ColorAnimation  { duration: 150 } }
                            Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                            Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                            RowLayout {
                                anchors.centerIn: parent; spacing: 7
                                MaterialSymbol {
                                    icon: "lock"; size: 17; filled: true
                                    color: lockMouse.containsMouse ? Theme.m3_onError : Theme.m3_error
                                }
                                Text {
                                    text: Translations.t("screen_lock_now")
                                    font.pixelSize: 12; font.weight: Font.Black
                                    color: lockMouse.containsMouse ? Theme.m3_onError : Theme.m3_error
                                }
                            }
                            MouseArea {
                                id: lockMouse; anchors.fill: parent; hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor; onClicked: IdleService.lockNow()
                            }
                        }

                        // إطفاء / إيقاظ الشاشة
                        Rectangle {
                            Layout.fillWidth: true; Layout.preferredWidth: 1
                            readonly property bool isOff: IdleService.screenOff
                            height: 46
                            radius: dpmsMouse.containsPress ? 12 : 23
                            scale: dpmsMouse.containsPress ? 0.95 : 1.0
                            color: isOff
                                ? (dpmsMouse.containsMouse ? Theme.m3_primary : Theme.m3_primaryContainer)
                                : (dpmsMouse.containsMouse ? Theme.m3_secondary : Theme.m3_secondaryContainer)
                            border.color: Qt.alpha(isOff ? Theme.m3_primary : Theme.m3_secondary, 0.38)
                            border.width: 1

                            Behavior on color  { ColorAnimation  { duration: 150 } }
                            Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                            Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                            RowLayout {
                                anchors.centerIn: parent; spacing: 7
                                MaterialSymbol {
                                    icon: IdleService.screenOff ? "wb_sunny" : "desktop_access_disabled"
                                    size: 17; filled: true
                                    color: IdleService.screenOff
                                        ? (dpmsMouse.containsMouse ? Theme.m3_onPrimary : Theme.m3_onPrimaryContainer)
                                        : (dpmsMouse.containsMouse ? Theme.m3_onSecondary : Theme.m3_onSecondaryContainer)
                                }
                                Text {
                                    text: IdleService.screenOff ? Translations.t("screen_wake_up") : Translations.t("screen_turn_off")
                                    font.pixelSize: 12; font.weight: Font.Black
                                    color: IdleService.screenOff
                                        ? (dpmsMouse.containsMouse ? Theme.m3_onPrimary : Theme.m3_onPrimaryContainer)
                                        : (dpmsMouse.containsMouse ? Theme.m3_onSecondary : Theme.m3_onSecondaryContainer)
                                }
                            }
                            MouseArea {
                                id: dpmsMouse; anchors.fill: parent; hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: IdleService.screenOff ? IdleService.screenOnNow() : IdleService.screenOffNow()
                            }
                        }

                        // منع الخمول (Caffeine / Inhibit)
                        Rectangle {
                            width: 46; height: 46
                            radius: inhibitMouse.containsPress ? 12 : 23
                            scale: inhibitMouse.containsPress ? 0.92 : 1.0
                            color: IdleService.inhibited
                                ? Theme.m3_tertiary
                                : (inhibitMouse.containsMouse ? Theme.m3_tertiaryContainer : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.7))
                            border.color: Qt.alpha(Theme.m3_tertiary, IdleService.inhibited ? 0.5 : 0.3)
                            border.width: 1

                            Behavior on color  { ColorAnimation  { duration: 150 } }
                            Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                            Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                            MaterialSymbol {
                                anchors.centerIn: parent
                                icon: IdleService.inhibited ? "coffee" : "local_cafe"
                                size: 19; filled: IdleService.inhibited
                                color: IdleService.inhibited ? Theme.m3_onTertiary : Theme.m3_tertiary
                            }
                            ToolTip.visible: inhibitMouse.containsMouse
                            ToolTip.text: IdleService.inhibited
                                ? screenRoot.tr("تعطيل وضع منع الخمول", "Disable Keep Awake")
                                : screenRoot.tr("تفعيل وضع منع الخمول", "Keep Screen Awake")
                            MouseArea {
                                id: inhibitMouse; anchors.fill: parent; hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor; onClicked: IdleService.toggleInhibit()
                            }
                        }
                    }
                }

                // =============================================================
                // 2) الوضع الليلي وحماية العين (Night Light)
                // =============================================================
                ContentCard {
                    id: nightCard
                    cardTitle: Translations.t("screen_night_mode_title")
                    cardIcon: "bedtime"
                    cardBadge: ScreenService.nightModeEnabled ? (ScreenService.nightModeTemp + "K") : "OFF"
                    accentColor: ScreenService.nightModeEnabled ? "#FF8C42" : Theme.m3_primary
                    collapsible: true
                    contentSpacing: 8

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.leftMargin: 4; Layout.rightMargin: 4
                        height: 68
                        radius: 20
                        gradient: Gradient {
                            orientation: Gradient.Horizontal
                            GradientStop {
                                position: 0.0
                                color: ScreenService.nightModeEnabled ? Qt.alpha("#FF6B2B", 0.25) : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.5)
                            }
                            GradientStop {
                                position: 1.0
                                color: ScreenService.nightModeEnabled ? Qt.alpha("#C2185B", 0.16) : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.35)
                            }
                        }
                        border.color: ScreenService.nightModeEnabled ? Qt.alpha("#FF8C42", 0.45) : Qt.alpha(Theme.m3_outlineVariant, 0.28)
                        border.width: 1

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 14; anchors.rightMargin: 14
                            spacing: 12

                            Rectangle {
                                width: 42; height: 42; radius: 14
                                color: ScreenService.nightModeEnabled ? Qt.alpha("#FF8C42", 0.22) : Qt.alpha(Theme.m3_onSurface, 0.08)
                                MaterialSymbol {
                                    anchors.centerIn: parent
                                    icon: ScreenService.nightModeEnabled ? "bedtime" : "wb_sunny"
                                    size: 22; filled: ScreenService.nightModeEnabled
                                    color: ScreenService.nightModeEnabled ? "#FF8C42" : Theme.m3_onSurfaceVariant
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true; spacing: 2
                                Text {
                                    text: ScreenService.nightModeEnabled ? Translations.t("screen_night_on") : Translations.t("screen_night_off")
                                    font.pixelSize: 14; font.weight: Font.Black
                                    color: ScreenService.nightModeEnabled ? "#FF8C42" : Theme.m3_onSurface
                                }
                                Text {
                                    text: ScreenService.nightModeEnabled
                                        ? Translations.t("screen_night_temp_label") + ScreenService.nightModeTemp + "K  •  hyprsunset"
                                        : Translations.t("screen_night_hint")
                                    font.pixelSize: 11
                                    color: ScreenService.nightModeEnabled ? Qt.alpha("#FF8C42", 0.85) : Theme.m3_onSurfaceVariant
                                }
                            }
                        }
                    }

                    SwitchOption {
                        Layout.fillWidth: true; icon: "󰖔"
                        title:       Translations.t("screen_night_enable")
                        description: Translations.t("screen_night_enable_desc")
                        checked:     ScreenService.nightModeEnabled
                        onToggled:   function(v) { ScreenService.nightModeEnabled = v }
                    }

                    OptionsOption {
                        title: Translations.t("screen_color_temp"); icon: "󰔄"
                        options: [Translations.t("screen_temp_candle"), Translations.t("screen_temp_sunset"),
                                  Translations.t("screen_temp_warm"),   Translations.t("screen_temp_neutral"),
                                  Translations.t("screen_temp_cool"),   Translations.t("screen_temp_daylight")]
                        values:  ["1800", "2700", "3200", "4000", "5500", "6500"]
                        current: {
                            const t = ScreenService.nightModeTemp
                            if (t <= 2000) return "1800"
                            if (t <= 2900) return "2700"
                            if (t <= 3600) return "3200"
                            if (t <= 4700) return "4000"
                            if (t <= 6000) return "5500"
                            return "6500"
                        }
                        onPicked: function(v) { ScreenService.nightModeTemp = parseInt(v) }
                    }

                    SwitchOption {
                        title: Translations.t("screen_schedule_enable"); description: Translations.t("screen_schedule_enable_desc")
                        icon: "󰀠"; checked: ScreenService.nightModeScheduled
                        onToggled: function(v) { ScreenService.nightModeScheduled = v }
                    }

                    // حاوية الجدول الزمني للوضع الليلي
                    Rectangle {
                        visible: ScreenService.nightModeScheduled
                        Layout.fillWidth: true
                        Layout.leftMargin: 4; Layout.rightMargin: 4
                        implicitHeight: schedCol.implicitHeight + 22
                        radius: 20
                        color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.48)
                        border.color: Qt.alpha("#FF8C42", 0.3)
                        border.width: 1

                        ColumnLayout {
                            id: schedCol
                            anchors.top: parent.top; anchors.left: parent.left; anchors.right: parent.right
                            anchors.margins: 12
                            spacing: 10

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 10

                                ColumnLayout {
                                    Layout.fillWidth: true; spacing: 5
                                    RowLayout {
                                        spacing: 6
                                        MaterialSymbol { icon: "bedtime"; size: 15; color: "#FF8C42" }
                                        Text {
                                            text: Translations.t("screen_schedule_start")
                                            font.pixelSize: 12; font.weight: Font.Bold; color: Theme.m3_onSurface
                                        }
                                    }
                                    Rectangle {
                                        Layout.fillWidth: true; height: 44; radius: 14
                                        color: Theme.m3_surfaceContainerHigh
                                        border.color: startInput.activeFocus ? "#FF8C42" : Qt.alpha(Theme.m3_outlineVariant, 0.4)
                                        border.width: startInput.activeFocus ? 1.5 : 1
                                        RowLayout {
                                            anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12; spacing: 8
                                            MaterialSymbol { icon: "schedule"; size: 16; color: "#FF8C42" }
                                            TextInput {
                                                id: startInput; Layout.fillWidth: true
                                                text: ScreenService.nightModeStartTime
                                                font.pixelSize: 14; font.weight: Font.Black; font.family: "monospace"; color: Theme.m3_onSurface
                                                verticalAlignment: TextInput.AlignVCenter; inputMask: "99:99"
                                                selectionColor: Qt.alpha("#FF8C42", 0.3)
                                                onEditingFinished: ScreenService.nightModeStartTime = text
                                            }
                                        }
                                    }
                                }

                                MaterialSymbol {
                                    icon: screenRoot.isRtl ? "arrow_back" : "arrow_forward"
                                    size: 18
                                    color: "#FF8C42"
                                    Layout.alignment: Qt.AlignBottom
                                    Layout.bottomMargin: 13
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true; spacing: 5
                                    RowLayout {
                                        spacing: 6
                                        MaterialSymbol { icon: "wb_sunny"; size: 15; color: Theme.m3_primary }
                                        Text {
                                            text: Translations.t("screen_schedule_end")
                                            font.pixelSize: 12; font.weight: Font.Bold; color: Theme.m3_onSurface
                                        }
                                    }
                                    Rectangle {
                                        Layout.fillWidth: true; height: 44; radius: 14
                                        color: Theme.m3_surfaceContainerHigh
                                        border.color: endInput.activeFocus ? Theme.m3_primary : Qt.alpha(Theme.m3_outlineVariant, 0.4)
                                        border.width: endInput.activeFocus ? 1.5 : 1
                                        RowLayout {
                                            anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12; spacing: 8
                                            MaterialSymbol { icon: "schedule"; size: 16; color: Theme.m3_primary }
                                            TextInput {
                                                id: endInput; Layout.fillWidth: true
                                                text: ScreenService.nightModeEndTime
                                                font.pixelSize: 14; font.weight: Font.Black; font.family: "monospace"; color: Theme.m3_onSurface
                                                verticalAlignment: TextInput.AlignVCenter; inputMask: "99:99"
                                                selectionColor: Qt.alpha(Theme.m3_primary, 0.3)
                                                onEditingFinished: ScreenService.nightModeEndTime = text
                                            }
                                        }
                                    }
                                }
                            }

                            Rectangle {
                                Layout.fillWidth: true; height: 34; radius: 12
                                color: Qt.alpha(ScreenService.isNightTime ? "#FF6B2B" : Theme.m3_primaryContainer, 0.28)
                                border.color: Qt.alpha(ScreenService.isNightTime ? "#FF8C42" : Theme.m3_primary, 0.32)
                                border.width: 1
                                RowLayout {
                                    anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12; spacing: 8
                                    MaterialSymbol {
                                        icon: ScreenService.isNightTime ? "bedtime" : "wb_sunny"
                                        size: 15; filled: true
                                        color: ScreenService.isNightTime ? "#FF8C42" : Theme.m3_primary
                                    }
                                    Text {
                                        Layout.fillWidth: true
                                        text: Translations.t("screen_now") + " (" + ScreenService.currentTime + ")  •  " +
                                            (ScreenService.isNightTime
                                                ? Translations.t("screen_night_time_active")
                                                : Translations.t("screen_night_time_inactive"))
                                        font.pixelSize: 11; font.weight: Font.Bold
                                        color: ScreenService.isNightTime ? "#FF8C42" : Theme.m3_primary
                                    }
                                }
                            }
                        }
                    }
                }

                // =============================================================
                // 3) وضع القراءة (Reading Mode)
                // =============================================================
                ContentCard {
                    cardTitle: Translations.t("screen_reading_title")
                    cardIcon: "menu_book"
                    cardBadge: ScreenService.readingModeEnabled ? "ON" : ""
                    accentColor: Theme.m3_secondary
                    collapsible: true
                    contentSpacing: 8

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.leftMargin: 4; Layout.rightMargin: 4
                        height: 66
                        radius: 20
                        gradient: Gradient {
                            orientation: Gradient.Horizontal
                            GradientStop {
                                position: 0.0
                                color: ScreenService.readingModeEnabled ? Qt.alpha(Theme.m3_secondaryContainer, 0.8) : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.5)
                            }
                            GradientStop {
                                position: 1.0
                                color: ScreenService.readingModeEnabled ? Qt.alpha(Theme.m3_tertiaryContainer, 0.5) : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.35)
                            }
                        }
                        border.color: ScreenService.readingModeEnabled ? Qt.alpha(Theme.m3_secondary, 0.45) : Qt.alpha(Theme.m3_outlineVariant, 0.28)
                        border.width: 1

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 14; anchors.rightMargin: 14
                            spacing: 12

                            Rectangle {
                                width: 42; height: 42; radius: 14
                                color: ScreenService.readingModeEnabled ? Theme.m3_secondary : Qt.alpha(Theme.m3_onSurface, 0.08)
                                MaterialSymbol {
                                    anchors.centerIn: parent
                                    icon: "menu_book"; size: 22; filled: ScreenService.readingModeEnabled
                                    color: ScreenService.readingModeEnabled ? Theme.m3_onSecondary : Theme.m3_onSurfaceVariant
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true; spacing: 2
                                Text {
                                    text: ScreenService.readingModeEnabled ? Translations.t("screen_reading_on") : Translations.t("screen_reading_off")
                                    font.pixelSize: 14; font.weight: Font.Black
                                    color: ScreenService.readingModeEnabled ? Theme.m3_onSecondaryContainer : Theme.m3_onSurface
                                }
                                Text {
                                    text: ScreenService.readingModeEnabled ? Translations.t("screen_reading_active_desc") : Translations.t("screen_reading_desc")
                                    font.pixelSize: 11
                                    color: ScreenService.readingModeEnabled ? Qt.alpha(Theme.m3_onSecondaryContainer, 0.85) : Theme.m3_onSurfaceVariant
                                    elide: Text.ElideRight; Layout.fillWidth: true
                                }
                            }
                        }
                    }

                    SwitchOption {
                        Layout.fillWidth: true; icon: "󰸱"
                        title:       Translations.t("screen_reading_enable")
                        description: Translations.t("screen_reading_desc")
                        checked:     ScreenService.readingModeEnabled
                        onToggled:   function(v) { ScreenService.readingModeEnabled = v }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.leftMargin: 4; Layout.rightMargin: 4
                        implicitHeight: shaderInfoRow.implicitHeight + 16
                        radius: 14
                        color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.42)
                        border.color: Qt.alpha(Theme.m3_outlineVariant, 0.25); border.width: 1

                        RowLayout {
                            id: shaderInfoRow
                            anchors.fill: parent; anchors.margins: 10; spacing: 8
                            MaterialSymbol { icon: "info"; size: 15; color: Theme.m3_secondary }
                            Text {
                                Layout.fillWidth: true
                                text: Translations.t("screen_shader_info")
                                font.pixelSize: 11; color: Theme.m3_onSurfaceVariant
                                wrapMode: Text.WordWrap; lineHeight: 1.35
                            }
                        }
                    }
                }

                // =============================================================
                // 4) الشاشات وإعدادات العرض المتصلة
                // =============================================================
                ScreenMonitorSection {
                    id: monitorSec
                    Layout.fillWidth: true
                }
                DisplayOutputsSection {
                    Layout.fillWidth: true
                }

                // =============================================================
                // 5) الخمول ومهلة إطفاء الشاشة (Idle & Timeout)
                // =============================================================
                ContentCard {
                    id: idleCard
                    cardTitle: Translations.t("screen_idle_title")
                    cardIcon: "timer"
                    cardBadge: {
                        const s = SettingsManager.screenTimeout
                        return s >= 3600
                            ? (s / 3600).toFixed(0) + " " + Translations.t("screen_hour")
                            : (s / 60).toFixed(0)   + " " + Translations.t("screen_minute")
                    }
                    accentColor: Theme.m3_tertiary
                    collapsible: true
                    contentSpacing: 8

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
                                color: Qt.alpha(Theme.m3_tertiary, 0.15)
                                MaterialSymbol { anchors.centerIn: parent; icon: "timer"; size: 19; filled: true; color: Theme.m3_tertiary }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true; spacing: 4
                                RowLayout {
                                    Layout.fillWidth: true
                                    Text {
                                        text: Translations.t("screen_screen_timeout")
                                        font.pixelSize: 13; font.weight: Font.Bold; color: Theme.m3_onSurface
                                        Layout.fillWidth: true
                                    }
                                    Rectangle {
                                        height: 22; implicitWidth: _stVal.implicitWidth + 12; radius: 11
                                        color: Theme.m3_tertiaryContainer
                                        Text {
                                            id: _stVal; anchors.centerIn: parent
                                            text: {
                                                const s = SettingsManager.screenTimeout
                                                return s >= 3600
                                                    ? (s / 3600).toFixed(0) + " " + Translations.t("screen_hour")
                                                    : (s / 60).toFixed(0)   + " " + Translations.t("screen_minute")
                                            }
                                            font.pixelSize: 11; font.weight: Font.Black; color: Theme.m3_onTertiaryContainer
                                        }
                                    }
                                }
                                StyleSlider {
                                    Layout.fillWidth: true; Layout.preferredHeight: 32; size: "s"
                                    from: 0; to: 100; stepSize: 1
                                    value: (SettingsManager.screenTimeout - 60) / (3600 - 60) * 100
                                    showToolTip: false; scrollEnabled: false
                                    onUserMoved:    function(v) { SettingsManager.screenTimeout = Math.round(60 + (v / 100) * (3600 - 60)) }
                                    onUserReleased: function(v) { SettingsManager.screenTimeout = Math.round(60 + (v / 100) * (3600 - 60)) }
                                }
                            }
                        }
                    }

                    SwitchOption {
                        title: Translations.t("screen_dim_idle"); description: Translations.t("screen_dim_idle_desc")
                        icon: "󰃞"; checked: SettingsManager.dimOnIdle
                        onToggled: function(v) { SettingsManager.dimOnIdle = v }
                    }

                    SwitchOption {
                        title: Translations.t("screen_lock_sleep"); description: Translations.t("screen_lock_sleep_desc")
                        icon: "󰌾"; checked: SettingsManager.lockOnSleep
                        onToggled: function(v) { SettingsManager.lockOnSleep = v }
                    }
                }

                // =============================================================
                // 6) زر تحديث الشاشات
                // =============================================================
                Rectangle {
                    Layout.fillWidth: true
                    Layout.leftMargin: 64; Layout.rightMargin: 64
                    height: 48
                    radius: refreshMouse.containsPress ? 13 : 24
                    scale: refreshMouse.containsPress ? 0.96 : 1.0
                    color: refreshMouse.containsMouse ? Theme.m3_primary : Theme.m3_primaryContainer
                    border.color: Qt.alpha(Theme.m3_primary, 0.4); border.width: 1

                    Behavior on color  { ColorAnimation  { duration: 150 } }
                    Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                    Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                    RowLayout {
                        anchors.centerIn: parent; spacing: 8
                        MaterialSymbol {
                            icon: "refresh"; size: 18; iconWeight: 600
                            color: refreshMouse.containsMouse ? Theme.m3_onPrimary : Theme.m3_onPrimaryContainer
                            RotationAnimator on rotation {
                                running: ScreenService.monitors.length === 0; loops: Animation.Infinite
                                from: 0; to: 360; duration: 900; easing.type: Easing.Linear
                            }
                        }
                        Text {
                            text: Translations.t("screen_refresh_monitors")
                            font.pixelSize: 13; font.weight: Font.Black
                            color: refreshMouse.containsMouse ? Theme.m3_onPrimary : Theme.m3_onPrimaryContainer
                        }
                    }

                    MouseArea {
                        id: refreshMouse; anchors.fill: parent; hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor; onClicked: ScreenService.fetchMonitors()
                    }
                }

                Item { height: 24 }
            }
        }
    }
}