// SettingsWindow.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Effects
import Quickshell
import qs.themes 1.0
import qs.modules
import qs.components.Settings
import qs.components.Settings.Network
import qs.components.Settings.General
import qs.components.Settings.Sound
import qs.components.Settings.Wallpaper
import qs.components.Settings.Hyprland
import qs.components.Settings.AppManager
import qs.components.Settings.BatterySettings
import qs.services

Item {
    id: settingsRoot
    anchors.fill: parent

    property int activeSection: 0
    property string navFilter: ""

    readonly property bool isRtl: Qt.locale().name.indexOf("ar") === 0
    function tr(arText, enText) { return isRtl ? arText : enText }

    // ثوابت فيزياء الحركة (M3 Expressive Spring Tokens)
    readonly property int springFast: 210
    readonly property int springMedium: 360
    readonly property real springOvershoot: 1.35

    readonly property var sections: [
        { icon: "tune",                    label: Translations.t("section_general"),                  groupAr: "المظهر والواجهة",   groupEn: "Appearance & Shell",    tone: "primary" },
        { icon: "toolbar",                 label: Translations.t("section_bar"),                      groupAr: "المظهر والواجهة",   groupEn: "Appearance & Shell",    tone: "secondary" },
        { icon: "notifications_active",    label: Translations.t("section_notifications"),            groupAr: "المظهر والواجهة",   groupEn: "Appearance & Shell",    tone: "tertiary" },
        { icon: "wallpaper",               label: Translations.t("section_wallpaper"),                groupAr: "المظهر والواجهة",   groupEn: "Appearance & Shell",    tone: "primary" },
        { icon: "desktop_windows",         label: Translations.t("section_display"),                  groupAr: "النظام والاتصال",   groupEn: "System & Connectivity", tone: "secondary" },
        { icon: "bolt",                    label: Translations.t("section_power"),                    groupAr: "النظام والاتصال",   groupEn: "System & Connectivity", tone: "tertiary" },
        { icon: "wifi",                    label: Translations.t("section_network"),                  groupAr: "النظام والاتصال",   groupEn: "System & Connectivity", tone: "primary" },
        { icon: "bluetooth",               label: Translations.t("section_bluetooth"),                groupAr: "النظام والاتصال",   groupEn: "System & Connectivity", tone: "secondary" },
        { icon: "volume_up",               label: Translations.t("section_sound"),                    groupAr: "النظام والاتصال",   groupEn: "System & Connectivity", tone: "tertiary" },
        { icon: "space_dashboard",         label: Translations.t("section_hyprland"),                 groupAr: "مساحة العمل",       groupEn: "Workspace & Apps",      tone: "primary" },
        { icon: "apps",                    label: Translations.t("section_launcher"),                 groupAr: "مساحة العمل",       groupEn: "Workspace & Apps",      tone: "secondary" },
        { icon: "dock_to_bottom",          label: Translations.t("section_dock"),                     groupAr: "مساحة العمل",       groupEn: "Workspace & Apps",      tone: "tertiary" },
        { icon: "instant_mix",             label: Translations.t("section_Control"),                  groupAr: "مساحة العمل",       groupEn: "Workspace & Apps",      tone: "primary" },
        { icon: "widgets",                 label: Translations.t("section_desktop"),                  groupAr: "مساحة العمل",       groupEn: "Workspace & Apps",      tone: "secondary" },
        { icon: "inventory_2",             label: Translations.t("section_apps"),                     groupAr: "مساحة العمل",       groupEn: "Workspace & Apps",      tone: "tertiary" },
        { icon: "manage_accounts",         label: Translations.t("section_users"),                    groupAr: "الأمان والحسابات",  groupEn: "Security & Account",    tone: "primary" },
        { icon: "lock_person",             label: Translations.t("section_lockscreen"),               groupAr: "الأمان والحسابات",  groupEn: "Security & Account",    tone: "secondary" },
        { icon: "settings_backup_restore", label: settingsRoot.tr("إدارة الإعدادات", "Settings Control"), groupAr: "الأمان والحسابات",  groupEn: "Security & Account",    tone: "primary" },
        { icon: "info",                    label: Translations.t("section_about"),                    groupAr: "الأمان والحسابات",  groupEn: "Security & Account",    tone: "tertiary" }
    ]

    // تجميع الأقسام المفلترة حسب الفئة بحيث تكون كل فئة قائمة SegmentedList مستقلة
    readonly property var groupedSections: {
        const q = navFilter.trim().toLowerCase()
        let groups = []
        let groupMap = {}

        for (let i = 0; i < sections.length; i++) {
            const s = sections[i]
            if (q !== "" && s.label.toLowerCase().indexOf(q) < 0) continue

            const gTitle = isRtl ? s.groupAr : s.groupEn
            if (!groupMap[gTitle]) {
                groupMap[gTitle] = { title: gTitle, items: [] }
                groups.push(groupMap[gTitle])
            }
            groupMap[gTitle].items.push({
                icon:          s.icon,
                label:         s.label,
                groupAr:       s.groupAr,
                groupEn:       s.groupEn,
                tone:          s.tone,
                originalIndex: i
            })
        }
        return groups
    }

    readonly property var currentSectionObj: (activeSection >= 0 && activeSection < sections.length)
                                             ? sections[activeSection]
                                             : sections[0]

    function toneColor(tone) {
        if (tone === "secondary") return Theme.m3_secondary
        if (tone === "tertiary")  return Theme.m3_tertiary
        return Theme.m3_primary
    }

    function toneContainerColor(tone) {
        if (tone === "secondary") return Theme.m3_secondaryContainer
        if (tone === "tertiary")  return Theme.m3_tertiaryContainer
        return Theme.m3_primaryContainer
    }

    function toneOnContainerColor(tone) {
        if (tone === "secondary") return Theme.m3_onSecondaryContainer
        if (tone === "tertiary")  return Theme.m3_onTertiaryContainer
        return Theme.m3_onPrimaryContainer
    }

    function focusSearch() {
        searchField.forceActiveFocus()
        searchField.selectAll()
    }

    function nextSection() {
        if (activeSection < sections.length - 1) activeSection++
        else activeSection = 0
    }

    function prevSection() {
        if (activeSection > 0) activeSection--
        else activeSection = sections.length - 1
    }

    function scrollNavToActive() {
        if (!navGroupRepeater) return
        for (let g = 0; g < navGroupRepeater.count; g++) {
            const grpItem = navGroupRepeater.itemAt(g)
            if (!grpItem || !grpItem.groupItems) continue
            for (let j = 0; j < grpItem.groupItems.length; j++) {
                if (grpItem.groupItems[j].originalIndex === activeSection) {
                    const itemY = grpItem.y + (j * 50)
                    const viewH = navFlickable.height
                    if (itemY < navFlickable.contentY) {
                        navScrollAnim.to = Math.max(0, itemY - 12)
                        navScrollAnim.restart()
                    } else if (itemY + 56 > navFlickable.contentY + viewH) {
                        navScrollAnim.to = Math.max(0, itemY + 56 - viewH + 12)
                        navScrollAnim.restart()
                    }
                    return
                }
            }
        }
    }

    onActiveSectionChanged: {
        pageTransitionAnim.restart()
        scrollNavToActive()
    }

    // ── حالة إشعارات حفظ/تحديث الإعدادات (M3 Expressive Toast) ──
    property string toastMessage: ""
    property string toastIcon:    "check_circle"
    property string toastTone:    "primary"   // "primary" | "tertiary" | "error"
    property bool   toastVisible: false
    property bool   justSavedPulse: false

    function showToast(msg, iconName, toneName) {
        toastMessage = msg
        toastIcon    = iconName || "check_circle"
        toastTone    = toneName || "primary"
        toastVisible = true
        toastHideTimer.restart()
    }

    Timer {
        id: toastHideTimer
        interval: 2600
        repeat: false
        onTriggered: settingsRoot.toastVisible = false
    }

    Timer {
        id: savedPulseTimer
        interval: 1200
        repeat: false
        onTriggered: settingsRoot.justSavedPulse = false
    }

    Connections {
        target: SettingsManager

        function onSettingsSaved() {
            settingsRoot.justSavedPulse = true
            savedPulseTimer.restart()
        }

        function onSettingsSaveFailed(error) {
            settingsRoot.showToast(
                settingsRoot.tr("تعذر حفظ الإعدادات: " + error, "Failed to save settings: " + error),
                "error",
                "error"
            )
        }

        function onSettingsReloaded() {
            settingsRoot.showToast(
                settingsRoot.tr("تم تحديث الإعدادات من settings.json", "Settings reloaded from settings.json"),
                "sync",
                "primary"
            )
        }

        function onSettingsReset() {
            settingsRoot.showToast(
                settingsRoot.tr("تمت إعادة جميع الإعدادات للافتراضية", "All settings reset to defaults"),
                "restart_alt",
                "tertiary"
            )
        }
    }

    RowLayout {
        anchors.fill: parent
        anchors.margins: 12
        spacing: 12

        // ═════════════════════════════════════════════════════════════════════
        // 1) الشريط الجانبي العائم (M3 Expressive Floating Navigation Card)
        // ═════════════════════════════════════════════════════════════════════
        Rectangle {
            id: sidebarCard
            Layout.preferredWidth: 278
            Layout.fillHeight: true
            radius: 26
            color: Qt.alpha(Theme.m3_surfaceContainerLow, 0.94)
            border.color: Qt.alpha(Theme.m3_outlineVariant, 0.36)
            border.width: 1
            clip: true

            // إطار داخلي زجاجي رفيع (Glass Rim Highlight)
            Rectangle {
                anchors.fill: parent
                anchors.margins: 1
                radius: 25
                color: "transparent"
                border.color: Qt.alpha(Theme.m3_onSurface, 0.05)
                border.width: 1
                z: 1
            }

            ColumnLayout {
                anchors.fill: parent
                spacing: 0

                // ── رأس الـ Sidebar ──
                Item {
                    Layout.fillWidth: true
                    height: 82

                    RowLayout {
                        anchors {
                            fill: parent
                            leftMargin: 16; rightMargin: 16
                            topMargin: 16; bottomMargin: 8
                        }
                        spacing: 12

                        // شارة Squircle تعبيرية للتطبيق
                        Rectangle {
                            id: appBadge
                            width: 46; height: 46
                            radius: badgeHover.containsMouse ? 14 : 18
                            rotation: badgeHover.containsMouse ? -10 : 0
                            color: Theme.m3_primary
                            border.color: Qt.alpha(Theme.m3_onPrimary, 0.22)
                            border.width: 1

                            Behavior on radius   { NumberAnimation { duration: settingsRoot.springFast; easing.type: Easing.OutBack; easing.overshoot: 1.5 } }
                            Behavior on rotation { NumberAnimation { duration: settingsRoot.springFast; easing.type: Easing.OutBack } }

                            MaterialSymbol {
                                anchors.centerIn: parent
                                icon: "settings"
                                size: 24
                                filled: true
                                iconWeight: 600
                                color: Theme.m3_onPrimary
                            }

                            MouseArea {
                                id: badgeHover
                                anchors.fill: parent
                                hoverEnabled: true
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2

                            Text {
                                text: Translations.t("app_name")
                                font.pixelSize: 16
                                font.weight: Font.Black
                                color: Theme.m3_onSurface
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }

                            Text {
                                text: settingsRoot.currentSectionObj.label
                                font.pixelSize: 11
                                font.weight: Font.Bold
                                color: settingsRoot.toneColor(settingsRoot.currentSectionObj.tone)
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }
                        }

                        // شارة عدد الأقسام
                        Rectangle {
                            height: 22
                            implicitWidth: totalSecTxt.implicitWidth + 12
                            radius: 11
                            color: Qt.alpha(Theme.m3_primary, 0.14)
                            Text {
                                id: totalSecTxt
                                anchors.centerIn: parent
                                text: String(settingsRoot.sections.length)
                                font.pixelSize: 10
                                font.weight: Font.Black
                                color: Theme.m3_primary
                            }
                        }
                    }
                }

                // ── شريط البحث السريع في الأقسام ──
                Rectangle {
                    Layout.fillWidth: true
                    Layout.leftMargin: 14
                    Layout.rightMargin: 14
                    Layout.bottomMargin: 10
                    height: 42
                    radius: searchField.activeFocus ? 14 : 21
                    color: searchField.activeFocus
                           ? Theme.m3_surfaceContainerHighest
                           : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.65)
                    border.color: searchField.activeFocus ? Theme.m3_primary : Qt.alpha(Theme.m3_outlineVariant, 0.35)
                    border.width: searchField.activeFocus ? 1.5 : 1

                    Behavior on radius       { NumberAnimation { duration: settingsRoot.springFast; easing.type: Easing.OutBack } }
                    Behavior on border.color { ColorAnimation  { duration: 180 } }
                    Behavior on color        { ColorAnimation  { duration: 180 } }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 8
                        spacing: 8

                        MaterialSymbol {
                            icon: "search"
                            size: 18
                            iconWeight: 500
                            color: searchField.activeFocus ? Theme.m3_primary : Theme.m3_onSurfaceVariant
                        }

                        TextInput {
                            id: searchField
                            Layout.fillWidth: true
                            verticalAlignment: TextInput.AlignVCenter
                            color: Theme.m3_onSurface
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                            text: settingsRoot.navFilter
                            clip: true
                            onTextChanged: settingsRoot.navFilter = text

                            Text {
                                visible: searchField.text.length === 0
                                text: settingsRoot.tr("تصفية الأقسام...", "Filter sections...")
                                color: Qt.alpha(Theme.m3_onSurfaceVariant, 0.6)
                                font.pixelSize: 12
                                anchors.verticalCenter: parent.verticalCenter
                            }
                        }

                        // تلميح اختصار Ctrl+F
                        Rectangle {
                            visible: searchField.text.length === 0 && !searchField.activeFocus
                            height: 20
                            implicitWidth: kbdTxt.implicitWidth + 10
                            radius: 7
                            color: Qt.alpha(Theme.m3_onSurface, 0.06)
                            border.color: Qt.alpha(Theme.m3_outlineVariant, 0.3)
                            border.width: 1
                            Text {
                                id: kbdTxt
                                anchors.centerIn: parent
                                text: "Ctrl+F"
                                font.pixelSize: 9
                                font.family: "monospace"
                                font.weight: Font.Bold
                                color: Theme.m3_onSurfaceVariant
                            }
                        }

                        M3Button {
                            visible: settingsRoot.navFilter.length > 0
                            implicitWidth: 24
                            implicitHeight: 24
                            icon: "close"
                            iconSize: 14
                            size: "xs"
                            variant: "subtle"
                            onClicked: { searchField.text = ""; settingsRoot.navFilter = "" }
                        }
                    }
                }

                // خط فاصل متدرج
                Rectangle {
                    Layout.fillWidth: true
                    Layout.leftMargin: 16; Layout.rightMargin: 16
                    height: 1
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0.0; color: "transparent" }
                        GradientStop { position: 0.2; color: Qt.alpha(Theme.m3_outlineVariant, 0.28) }
                        GradientStop { position: 0.8; color: Qt.alpha(Theme.m3_outlineVariant, 0.28) }
                        GradientStop { position: 1.0; color: "transparent" }
                    }
                }

                // ── قائمة الفئات: كل فئة لها SegmentedList منفصلة ──
                Flickable {
                    id: navFlickable
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    contentHeight: navCol.implicitHeight + 16
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds

                    NumberAnimation {
                        id: navScrollAnim
                        target: navFlickable
                        property: "contentY"
                        duration: 280
                        easing.type: Easing.OutCubic
                    }

                    ScrollBar.vertical: ScrollBar {
                        id: navScrollBar
                        policy: ScrollBar.AsNeeded
                        width: 4
                        anchors.right: parent.right
                        anchors.rightMargin: 4

                        contentItem: Rectangle {
                            implicitWidth: 4
                            radius: 2
                            color: Qt.alpha(Theme.m3_primary, navScrollBar.pressed ? 0.55 : 0.25)
                            Behavior on color { ColorAnimation { duration: 150 } }
                        }

                        background: Rectangle { color: "transparent" }
                    }

                    ColumnLayout {
                        id: navCol
                        width: navFlickable.width
                        anchors { top: parent.top; left: parent.left; right: parent.right }
                        anchors.topMargin: 8
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        spacing: 10

                        Repeater {
                            id: navGroupRepeater
                            model: settingsRoot.groupedSections

                            delegate: ColumnLayout {
                                id: groupWrapper
                                required property var modelData
                                required property int index

                                readonly property var groupItems: modelData.items

                                Layout.fillWidth: true
                                spacing: 6

                                // عنوان الفئة
                                RowLayout {
                                    Layout.fillWidth: true
                                    Layout.topMargin: groupWrapper.index === 0 ? 2 : 4
                                    Layout.leftMargin: 8
                                    Layout.rightMargin: 8
                                    spacing: 8

                                    Text {
                                        text: groupWrapper.modelData.title
                                        font.pixelSize: 10
                                        font.weight: Font.Black
                                        color: Theme.m3_primary
                                        opacity: 0.88
                                    }

                                    Rectangle {
                                        Layout.fillWidth: true
                                        height: 1
                                        color: Qt.alpha(Theme.m3_outlineVariant, 0.25)
                                    }
                                }

                                // قائمة بطاقات منفصلة لهذه الفئة
                                SegmentedList {
                                    id: groupList
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: count * itemHeight + Math.max(0, count - 1) * spacing
                                    boundsBehavior: Flickable.StopAtBounds

                                    model: groupWrapper.groupItems
                                    itemHeight: 48
                                    spacing: 2
                                    animateEntrance: false

                                    isSelectedFn: function(itemData, idx) {
                                        return itemData && itemData.originalIndex === settingsRoot.activeSection
                                    }

                                    customColorFn: function(itemData, idx, isHovered) {
                                        if (!itemData) return undefined
                                        if (itemData.originalIndex === settingsRoot.activeSection) {
                                            return settingsRoot.toneContainerColor(itemData.tone)
                                        }
                                        return undefined
                                    }

                                    customBorderFn: function(itemData, idx, isHovered) {
                                        if (!itemData) return undefined
                                        if (itemData.originalIndex === settingsRoot.activeSection) {
                                            return Qt.alpha(settingsRoot.toneColor(itemData.tone), 0.42)
                                        }
                                        return undefined
                                    }

                                    onItemClicked: (idx, itemData) => {
                                        if (itemData) {
                                            settingsRoot.activeSection = itemData.originalIndex
                                        }
                                    }

                                    itemContent: Component {
                                        Item {
                                            property var itemData: null
                                            property int itemIndex: -1
                                            property bool isSelected: false
                                            property bool isHovered: false

                                            readonly property color itemTone: itemData ? settingsRoot.toneColor(itemData.tone) : Theme.m3_primary
                                            readonly property color itemOnContainer: itemData ? settingsRoot.toneOnContainerColor(itemData.tone) : Theme.m3_onPrimaryContainer

                                            RowLayout {
                                                anchors { fill: parent; leftMargin: 10; rightMargin: 12 }
                                                spacing: 11

                                                // حاوية الأيقونة المتحوّلة (Squircle Morphing Badge)
                                                Rectangle {
                                                    width: 32; height: 32
                                                    radius: isSelected ? 11 : 16
                                                    color: isSelected
                                                           ? itemTone
                                                           : (isHovered ? Qt.alpha(itemTone, 0.14) : "transparent")

                                                    Behavior on radius { NumberAnimation { duration: settingsRoot.springFast; easing.type: Easing.OutBack; easing.overshoot: 1.4 } }
                                                    Behavior on color  { ColorAnimation  { duration: 200 } }

                                                    MaterialSymbol {
                                                        anchors.centerIn: parent
                                                        icon: itemData ? itemData.icon : "tune"
                                                        size: isSelected ? 19 : 18
                                                        filled: isSelected
                                                        iconWeight: isSelected ? 600 : 400
                                                        animateChange: true
                                                        color: isSelected
                                                               ? Theme.m3_onPrimary
                                                               : (isHovered ? itemTone : Theme.m3_onSurfaceVariant)
                                                    }
                                                }

                                                Text {
                                                    Layout.fillWidth: true
                                                    text: itemData ? itemData.label : ""
                                                    font.pixelSize: 13
                                                    font.weight: isSelected ? Font.Black : Font.DemiBold
                                                    color: isSelected ? itemOnContainer : Theme.m3_onSurface
                                                    elide: Text.ElideRight
                                                    Behavior on color { ColorAnimation { duration: 180 } }
                                                }

                                                // كبسولة المؤشر الجانبية التعبيرية
                                                Rectangle {
                                                    width:   isSelected ? 5 : 0
                                                    height:  isSelected ? 16 : 0
                                                    radius:  2.5
                                                    color:   itemTone
                                                    opacity: isSelected ? 1.0 : 0.0
                                                    Behavior on width   { NumberAnimation { duration: 240; easing.type: Easing.OutBack } }
                                                    Behavior on height  { NumberAnimation { duration: 240; easing.type: Easing.OutBack } }
                                                    Behavior on opacity { NumberAnimation { duration: 180 } }
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        Item { Layout.preferredHeight: 8 }
                    }
                }

                // خط فاصل متدرج
                Rectangle {
                    Layout.fillWidth: true
                    Layout.leftMargin: 16; Layout.rightMargin: 16
                    height: 1
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0.0; color: "transparent" }
                        GradientStop { position: 0.2; color: Qt.alpha(Theme.m3_outlineVariant, 0.28) }
                        GradientStop { position: 0.8; color: Qt.alpha(Theme.m3_outlineVariant, 0.28) }
                        GradientStop { position: 1.0; color: "transparent" }
                    }
                }
            }
        }

        // ═════════════════════════════════════════════════════════════════════
        // 2) حاوية المحتوى (M3 Expressive Content Stage)
        // ═════════════════════════════════════════════════════════════════════
        Item {
            id: contentArea
            Layout.fillWidth:  true
            Layout.fillHeight: true

            readonly property int maxContentWidth: 1220

            ColumnLayout {
                id: contentInner
                width: Math.min(contentArea.width, contentArea.maxContentWidth)
                height: contentArea.height
                anchors.centerIn: parent
                spacing: 8

                // ── بطاقة رأس القسم العلوي التعبيري (Expressive Section Header Card) ──
                Rectangle {
                    Layout.fillWidth: true
                    height: 66
                    radius: 22
                    color: Qt.alpha(Theme.m3_surfaceContainerLow, 0.85)
                    border.color: Qt.alpha(Theme.m3_outlineVariant, 0.34)
                    border.width: 1

                    // إطار داخلي زجاجي رفيع
                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: 1
                        radius: 21
                        color: "transparent"
                        border.color: Qt.alpha(Theme.m3_onSurface, 0.05)
                        border.width: 1
                    }

                    RowLayout {
                        anchors.fill: parent
                        // مساحة محجوزة دائماً على اليمين لزر الإغلاق (SettingsPopup)
                        anchors.leftMargin: 18
                        anchors.rightMargin: 64
                        spacing: 12

                        // أيقونة القسم داخل Squircle بلون التمييز
                        Rectangle {
                            width: 42; height: 42; radius: 14
                            color: settingsRoot.toneContainerColor(settingsRoot.currentSectionObj.tone)
                            border.color: Qt.alpha(settingsRoot.toneColor(settingsRoot.currentSectionObj.tone), 0.35)
                            border.width: 1

                            MaterialSymbol {
                                anchors.centerIn: parent
                                icon: settingsRoot.currentSectionObj.icon
                                size: 22
                                filled: true
                                iconWeight: 600
                                animateChange: true
                                color: settingsRoot.toneOnContainerColor(settingsRoot.currentSectionObj.tone)
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2

                            RowLayout {
                                spacing: 6
                                Rectangle {
                                    height: 18
                                    implicitWidth: grpPillTxt.implicitWidth + 10
                                    radius: 9
                                    color: Qt.alpha(settingsRoot.toneColor(settingsRoot.currentSectionObj.tone), 0.16)
                                    Text {
                                        id: grpPillTxt
                                        anchors.centerIn: parent
                                        text: settingsRoot.isRtl
                                              ? settingsRoot.currentSectionObj.groupAr
                                              : settingsRoot.currentSectionObj.groupEn
                                        font.pixelSize: 9
                                        font.weight: Font.Black
                                        color: settingsRoot.toneColor(settingsRoot.currentSectionObj.tone)
                                    }
                                }
                            }

                            Text {
                                Layout.fillWidth: true
                                text: settingsRoot.currentSectionObj.label
                                font.pixelSize: 18
                                font.weight: Font.Black
                                color: Theme.m3_onSurface
                                elide: Text.ElideRight
                            }
                        }

                        // مؤشر الحفظ التلقائي الهادئ + زر إعادة القراءة من settings.json
                        M3Button {
                            implicitWidth: 36
                            implicitHeight: 36
                            icon: settingsRoot.justSavedPulse ? "cloud_done" : "sync"
                            iconSize: 18
                            variant: "tonal"
                            active: settingsRoot.justSavedPulse
                            size: "s"
                            tooltip: settingsRoot.tr("إعادة قراءة settings.json (Ctrl+R)", "Reload settings.json (Ctrl+R)")
                            tooltipBelow: true
                            onClicked: SettingsManager.reloadFromDisk()
                        }

                        // كبسولة التنقل السريع (السابق / الترقيم / التالي)
                        Rectangle {
                            height: 36
                            implicitWidth: stepNavRow.implicitWidth + 10
                            radius: 18
                            color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.78)
                            border.color: Qt.alpha(Theme.m3_outlineVariant, 0.35)
                            border.width: 1

                            RowLayout {
                                id: stepNavRow
                                anchors.centerIn: parent
                                spacing: 4

                                M3Button {
                                    implicitWidth: 28
                                    implicitHeight: 28
                                    icon: settingsRoot.isRtl ? "chevron_right" : "chevron_left"
                                    iconSize: 17
                                    size: "xs"
                                    variant: "ghost"
                                    onClicked: settingsRoot.prevSection()
                                }

                                Text {
                                    text: (settingsRoot.activeSection + 1) + " / " + settingsRoot.sections.length
                                    font.pixelSize: 11
                                    font.weight: Font.Black
                                    color: Theme.m3_onSurface
                                    Layout.leftMargin: 4
                                    Layout.rightMargin: 4
                                }

                                M3Button {
                                    implicitWidth: 28
                                    implicitHeight: 28
                                    icon: settingsRoot.isRtl ? "chevron_left" : "chevron_right"
                                    iconSize: 17
                                    size: "xs"
                                    variant: "ghost"
                                    onClicked: settingsRoot.nextSection()
                                }
                            }
                        }
                    }
                }

                // ── مكدس الصفحات (Lazy Loading StackLayout + Shared-Axis Transition) ──
                StackLayout {
                    id: stack
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    currentIndex: settingsRoot.activeSection

                    SequentialAnimation {
                        id: pageTransitionAnim
                        ScriptAction { script: { stack.opacity = 0.0; stack.scale = 0.988 } }
                        ParallelAnimation {
                            NumberAnimation { target: stack; property: "opacity"; to: 1.0; duration: 280; easing.type: Easing.OutCubic }
                            NumberAnimation { target: stack; property: "scale";   to: 1.0; duration: 320; easing.type: Easing.OutBack; easing.overshoot: 1.05 }
                        }
                    }

                    onCurrentIndexChanged: activateCurrent()
                    Component.onCompleted: activateCurrent()

                    function activateCurrent() {
                        if (currentIndex >= 0 && currentIndex < children.length) {
                            let current = children[currentIndex]
                            if (current && current.hasOwnProperty("active") && !current.active) {
                                current.active = true
                            }
                        }
                    }

                    Loader { active: false; asynchronous: true;  sourceComponent: Component { GeneralSettings {} } }
                    Loader { active: false; asynchronous: true;  sourceComponent: Component { BarSettings {} } }
                    Loader { active: false; asynchronous: true;  sourceComponent: Component { NotifSettings {} } }
                    Loader { active: false; asynchronous: true;  sourceComponent: Component { WallpaperSettings {} } }
                    Loader { active: false; asynchronous: true;  sourceComponent: Component { ScreenConfig {} } }
                    Loader { active: false; asynchronous: true;  sourceComponent: Component { PowerSettings {} } }
                    Loader { active: false; asynchronous: false; sourceComponent: Component { NetworkSettings {} } }
                    Loader { active: false; asynchronous: false; sourceComponent: Component { BluetoothSettings {} } }
                    Loader { active: false; asynchronous: true;  sourceComponent: Component { SoundSettings {} } }
                    Loader { active: false; asynchronous: true;  sourceComponent: Component { HyprlandSettings {} } }
                    Loader { active: false; asynchronous: true;  sourceComponent: Component { LauncherSettings {} } }
                    Loader { active: false; asynchronous: true;  sourceComponent: Component { DockSettings {} } }
                    Loader { active: false; asynchronous: true;  sourceComponent: Component { ControlCenterSettings {} } }
                    Loader { active: false; asynchronous: true;  sourceComponent: Component { DesktopConfig {} } }

                    // قسم التطبيقات
                    Loader {
                        active: false; asynchronous: true
                        sourceComponent: Component {
                            AppManagerSection {
                                anchors.fill: parent
                                anchors.margins: 24
                            }
                        }
                    }

                    Loader { active: false; asynchronous: true; sourceComponent: Component { UserSettings {} } }
                    Loader { active: false; asynchronous: true; sourceComponent: Component { LockScreenSettings {} } }
                    Loader { active: false; asynchronous: true; sourceComponent: Component { SettingsControlSection {} } }
                    Loader { active: false; asynchronous: true; sourceComponent: Component { AboutSettings {} } }
                }
            }
        }
    }

    // ═════════════════════════════════════════════════════════════════════════
    // 3) ديالوج تأكيد إعادة الضبط (Lazy Loading)
    // ═════════════════════════════════════════════════════════════════════════
    Loader {
        id: dialogLoader
        anchors.fill: parent
        z: 99
        active: false
        asynchronous: true

        onLoaded: {
            if (item) item.open()
        }

        sourceComponent: Component {
            Rectangle {
                id: dialogRoot
                anchors.fill: parent
                color:   Qt.rgba(0, 0, 0, 0.56)
                opacity: isOpened ? 1.0 : 0.0
                visible: opacity > 0.01
                Behavior on opacity { NumberAnimation { duration: 240; easing.type: Easing.InOutQuad } }

                property bool isOpened: false
                function open()  { isOpened = true  }
                function close() { isOpened = false }

                MouseArea { anchors.fill: parent; onClicked: dialogRoot.close() }

                Rectangle {
                    anchors.centerIn: parent
                    width: 400
                    height: dialogCol.implicitHeight + 48
                    radius: 30
                    color: Theme.m3_surfaceContainerHighest
                    border.color: Qt.alpha(Theme.m3_error, 0.38)
                    border.width: 1.5
                    scale: dialogRoot.isOpened ? 1.0 : 0.86
                    Behavior on scale {
                        NumberAnimation { duration: 360; easing.type: Easing.OutBack; easing.overshoot: 1.15 }
                    }

                    layer.enabled: true
                    layer.effect: MultiEffect {
                        shadowEnabled: true; shadowBlur: 1.2
                        shadowVerticalOffset: 12; shadowColor: Qt.rgba(0, 0, 0, 0.42)
                    }

                    ColumnLayout {
                        id: dialogCol
                        anchors { top: parent.top; left: parent.left; right: parent.right; margins: 26 }
                        spacing: 18

                        Rectangle {
                            Layout.alignment: Qt.AlignHCenter
                            width: 64; height: 64; radius: 22
                            color: Theme.m3_errorContainer
                            border.color: Qt.alpha(Theme.m3_error, 0.32)
                            border.width: 1

                            MaterialSymbol {
                                anchors.centerIn: parent
                                icon: "restart_alt"
                                size: 32
                                filled: true
                                iconWeight: 600
                                color: Theme.m3_onErrorContainer
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true; spacing: 8
                            Text {
                                Layout.alignment: Qt.AlignHCenter
                                text: Translations.t("reset_confirm_title")
                                font.pixelSize: 19; font.weight: Font.Black
                                color: Theme.m3_onSurface
                            }
                            Text {
                                Layout.fillWidth: true
                                text: Translations.t("reset_confirm_body")
                                font.pixelSize: 13
                                color: Theme.m3_onSurfaceVariant
                                horizontalAlignment: Text.AlignHCenter
                                wrapMode: Text.WordWrap; lineHeight: 1.4
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 10

                            M3Button {
                                Layout.fillWidth: true
                                Layout.preferredWidth: 1
                                implicitHeight: 46
                                label: Translations.t("cancel")
                                variant: "outlined"
                                size: "s"
                                onClicked: dialogRoot.close()
                            }

                            M3Button {
                                Layout.fillWidth: true
                                Layout.preferredWidth: 1
                                implicitHeight: 46
                                label: Translations.t("reset_confirm_btn")
                                variant: "danger"
                                active: true
                                size: "s"
                                onClicked: {
                                    SettingsManager.resetToDefaults()
                                    if (typeof LockSettingsService !== "undefined") {
                                        LockSettingsService.resetToDefaults()
                                    }
                                    dialogRoot.close()
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // ═════════════════════════════════════════════════════════════════════════
    // 4) إشعار الحالة العائم (M3 Expressive Status Toast)
    // ═════════════════════════════════════════════════════════════════════════
    Rectangle {
        id: statusToast
        z: 95
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottomMargin: settingsRoot.toastVisible ? 22 : 6
        height: 44
        width: Math.min(parent.width - 48, toastRow.implicitWidth + 32)
        radius: 22

        readonly property color bgColor: settingsRoot.toastTone === "error"
            ? Theme.m3_errorContainer
            : (settingsRoot.toastTone === "tertiary" ? Theme.m3_tertiaryContainer : Theme.m3_primaryContainer)
        readonly property color fgColor: settingsRoot.toastTone === "error"
            ? Theme.m3_onErrorContainer
            : (settingsRoot.toastTone === "tertiary" ? Theme.m3_onTertiaryContainer : Theme.m3_onPrimaryContainer)
        readonly property color strokeColor: settingsRoot.toastTone === "error"
            ? Theme.m3_error
            : (settingsRoot.toastTone === "tertiary" ? Theme.m3_tertiary : Theme.m3_primary)

        color: bgColor
        border.color: Qt.alpha(strokeColor, 0.38)
        border.width: 1
        opacity: settingsRoot.toastVisible ? 1.0 : 0.0
        scale:   settingsRoot.toastVisible ? 1.0 : 0.92
        visible: opacity > 0.01

        Behavior on opacity              { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
        Behavior on scale                { NumberAnimation { duration: 260; easing.type: Easing.OutBack; easing.overshoot: 1.2 } }
        Behavior on anchors.bottomMargin { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }

        layer.enabled: true
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowBlur: 0.9
            shadowVerticalOffset: 8
            shadowColor: Qt.rgba(0, 0, 0, 0.32)
        }

        RowLayout {
            id: toastRow
            anchors.centerIn: parent
            spacing: 10

            MaterialSymbol {
                icon: settingsRoot.toastIcon
                size: 19
                filled: true
                iconWeight: 600
                color: statusToast.fgColor
            }

            Text {
                text: settingsRoot.toastMessage
                font.pixelSize: 13
                font.weight: Font.Bold
                color: statusToast.fgColor
                elide: Text.ElideRight
            }
        }
    }
}