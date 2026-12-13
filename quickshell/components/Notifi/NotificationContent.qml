// NotificationContent.qml
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import qs.themes 1.0
import qs.services
import qs.modules

Item {
    id: root

    // خاصية للتحكم في تفعيل التحديثات والمؤقتات (اربطها بحالة ظهور الحاوية أو النافذة)
    property bool active: true

    property bool   showHistoryView: false
    property bool   searchOpen:      false
    property bool   dndMenuOpen:     false
    property bool   settingsOpen:    false
    property string searchQuery:     ""
    property string selectedFilter:  "all"     // الحالية: all|priority|silent|pinned|critical — السجل: all|critical|unread

    readonly property string dndMode:          NotificationService.dndMode
    readonly property bool   isSilent:         NotificationService.effectiveDnd
    readonly property bool   soundEnabled:     NotificationService.soundEnabled
    readonly property int    activeCount:      NotificationService.notifCount
    readonly property int    logCount:         NotificationService.logCount
    readonly property int    unreadCount:      NotificationService.unreadCount
    readonly property int    pinnedCount:      NotificationService.pinnedCount || 0
    readonly property int    snoozedCount:     NotificationService.snoozedCount || 0
    readonly property int    currentListCount: showHistoryView ? logCount : activeCount

    property double liveTime: Date.now()

    // تعريف الفلاتر حسب العرض (الحالية / السجل)
    readonly property var filterDefs: showHistoryView
        ? [
            { key: "all",      label: qsTr("الكل"),      icon: "apps" },
            { key: "critical", label: qsTr("الحرجة"),    icon: "priority_high" },
            { key: "unread",   label: qsTr("غير مقروء"), icon: "mark_email_unread" }
          ]
        : [
            { key: "all",      label: qsTr("الكل"),      icon: "apps" },
            { key: "priority", label: qsTr("المحادثات"), icon: "forum" },
            { key: "silent",   label: qsTr("صامتة"),     icon: "notifications_paused" },
            { key: "pinned",   label: qsTr("المثبتة"),   icon: "keep" },
            { key: "critical", label: qsTr("الحرجة"),    icon: "priority_high" }
          ]

    function dndLabel() {
        if (NotificationService.dndRemainingText && NotificationService.dndRemainingText !== "")
            return NotificationService.dndRemainingText
        if (dndMode === "priority") return qsTr("الأهم فقط")
        if (dndMode === "all")      return qsTr("مكتوم")
        if (NotificationService.scheduleActive) return qsTr("مجدول")
        return ""
    }

    function switchView() {
        showHistoryView = !showHistoryView
        selectedFilter = "all"
    }

    function resetState() {
        searchOpen = false
        dndMenuOpen = false
        settingsOpen = false
        searchQuery = ""
        selectedFilter = "all"
    }

    Timer {
        interval: 15000
        running: root.active
        repeat: true
        onTriggered: root.liveTime = Date.now()
    }

    onActiveChanged: {
        if (active) {
            liveTime = Date.now()
        } else {
            resetState()
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 10

        // ==================== الشريط العلوي التعبيري (M3 Expressive Hero Header) ====================
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 54
            radius: 24
            color: Theme.m3_surfaceContainerLow || Theme.m3_surfaceContainer
            border.width: 1
            border.color: Qt.alpha(Theme.m3_outlineVariant || Theme.m3_outline, 0.16)

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 10
                anchors.rightMargin: 12
                layoutDirection: Qt.RightToLeft
                spacing: 10

                // كبسولة الأيقونة التعبيرية (تتشكل حسب الحالة)
                Rectangle {
                    Layout.preferredWidth: 36
                    Layout.preferredHeight: 36
                    radius: root.showHistoryView ? 12 : (root.isSilent ? 10 : 18)
                    color: root.isSilent && !root.showHistoryView
                           ? Theme.m3_errorContainer
                           : (root.showHistoryView ? Theme.m3_tertiaryContainer : Theme.m3_primaryContainer)

                    Behavior on radius { SpringAnimation { spring: 4.0; damping: 0.46; epsilon: 0.05 } }
                    Behavior on color  { ColorAnimation  { duration: 200; easing.type: Easing.OutCubic } }

                    MaterialSymbol {
                        anchors.centerIn: parent
                        icon: root.showHistoryView ? "history" : (root.isSilent ? "notifications_off" : "notifications_active")
                        size: 20
                        filled: true
                        animateChange: true
                        color: root.isSilent && !root.showHistoryView
                               ? Theme.m3_onErrorContainer
                               : (root.showHistoryView ? Theme.m3_onTertiaryContainer : Theme.m3_onPrimaryContainer)
                    }
                }

                // العنوان والوصف الفرعي
                ColumnLayout {
                    spacing: 1
                    Layout.alignment: Qt.AlignVCenter

                    RowLayout {
                        layoutDirection: Qt.RightToLeft
                        spacing: 6

                        Text {
                            text: root.showHistoryView ? qsTr("سجل الإشعارات")
                                  : (root.isSilent ? qsTr("الإشعارات الصامتة") : qsTr("مركز الإشعارات"))
                            font.pixelSize: 15
                            font.weight: Font.ExtraBold
                            color: Theme.m3_onSurface
                        }

                        // شارة العدد
                        Rectangle {
                            visible: root.currentListCount > 0
                            Layout.preferredHeight: 20
                            Layout.preferredWidth: Math.max(20, countTxt.implicitWidth + 12)
                            radius: 10
                            color: root.showHistoryView ? Theme.m3_tertiaryContainer : Theme.m3_primaryContainer
                            scale: root.currentListCount > 0 ? 1.0 : 0.6
                            Behavior on scale { SpringAnimation { spring: 4.5; damping: 0.45; epsilon: 0.002 } }

                            Text {
                                id: countTxt
                                anchors.centerIn: parent
                                text: root.currentListCount
                                font.pixelSize: 10
                                font.weight: Font.ExtraBold
                                color: root.showHistoryView ? Theme.m3_onTertiaryContainer : Theme.m3_onPrimaryContainer
                            }
                        }

                        // شارة المؤجلة
                        Rectangle {
                            visible: root.snoozedCount > 0 && !root.showHistoryView
                            Layout.preferredHeight: 20
                            Layout.preferredWidth: snoozeRow.implicitWidth + 10
                            radius: 10
                            color: Theme.m3_secondaryContainer
                            RowLayout {
                                id: snoozeRow
                                anchors.centerIn: parent
                                spacing: 3
                                MaterialSymbol { icon: "snooze"; size: 12; color: Theme.m3_onSecondaryContainer }
                                Text {
                                    text: root.snoozedCount
                                    font.pixelSize: 10
                                    font.weight: Font.Bold
                                    color: Theme.m3_onSecondaryContainer
                                }
                            }
                        }
                    }

                    Text {
                        visible: root.isSilent && !root.showHistoryView
                        text: root.dndLabel()
                        font.pixelSize: 10
                        font.weight: Font.Bold
                        color: Theme.m3_error
                        horizontalAlignment: Text.AlignRight
                    }
                }

                Item { Layout.fillWidth: true }

                // شارة وضع عدم الإزعاج التفاعلية السريعة
                Rectangle {
                    visible: root.isSilent && !root.showHistoryView
                    Layout.preferredHeight: 28
                    Layout.preferredWidth: dndRow.implicitWidth + 16
                    clip: true
                    radius: dndChipMouse.pressed ? 8 : 14
                    scale: dndChipMouse.pressed ? 0.94 : (dndChipMouse.containsMouse ? 1.03 : 1.0)
                    color: dndChipMouse.containsMouse ? Theme.m3_error : Theme.m3_errorContainer
                    Behavior on radius { SpringAnimation { spring: 4.4; damping: 0.48; epsilon: 0.05 } }
                    Behavior on scale  { SpringAnimation { spring: 4.8; damping: 0.44; epsilon: 0.002 } }
                    Behavior on color  { ColorAnimation  { duration: 150 } }

                    M3Ripple {
                        id: dndChipRipple
                        color: dndChipMouse.containsMouse ? Theme.m3_onError : Theme.m3_onErrorContainer
                        duration: 320
                    }

                    RowLayout {
                        id: dndRow
                        anchors.centerIn: parent
                        layoutDirection: Qt.RightToLeft
                        spacing: 4
                        MaterialSymbol {
                            icon: "do_not_disturb_on"
                            size: 14
                            filled: true
                            color: dndChipMouse.containsMouse ? Theme.m3_onError : Theme.m3_onErrorContainer
                        }
                        Text {
                            text: qsTr("مكتوم")
                            font.pixelSize: 10
                            font.weight: Font.ExtraBold
                            color: dndChipMouse.containsMouse ? Theme.m3_onError : Theme.m3_onErrorContainer
                        }
                    }
                    MouseArea {
                        id: dndChipMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onPressed: (m) => dndChipRipple.trigger(m.x, m.y)
                        onClicked: root.dndMenuOpen = !root.dndMenuOpen
                    }
                }

                // كبسولة أزرار الأدوات العلوية (M3 Split Action Pill)
                Rectangle {
                    Layout.preferredHeight: 36
                    Layout.preferredWidth: topActionsRow.implicitWidth + 8
                    radius: 18
                    color: Qt.alpha(Theme.m3_onSurface, 0.05)

                    RowLayout {
                        id: topActionsRow
                        anchors.centerIn: parent
                        layoutDirection: Qt.RightToLeft
                        spacing: 4

                        M3Button {
                            Layout.preferredWidth: 30
                            Layout.preferredHeight: 30
                            variant: "ghost"
                            icon: root.searchOpen ? "manage_search" : "search"
                            iconSize: 17
                            tooltip: qsTr("بحث وتصفية")
                            active: root.searchOpen || root.searchQuery !== ""
                                    || root.selectedFilter !== "all"
                            activeBgOverride: Theme.m3_primaryContainer
                            activeFgOverride: Theme.m3_onPrimaryContainer
                            onClicked: {
                                root.searchOpen = !root.searchOpen
                                if (root.searchOpen) {
                                    Qt.callLater(() => searchInput.forceActiveFocus())
                                } else {
                                    root.searchQuery = ""
                                    root.selectedFilter = "all"
                                }
                            }
                        }

                        M3Button {
                            Layout.preferredWidth: 30
                            Layout.preferredHeight: 30
                            variant: "ghost"
                            icon: "tune"
                            iconSize: 17
                            tooltip: qsTr("إعدادات الإشعارات")
                            active: root.settingsOpen
                            activeBgOverride: Theme.m3_secondaryContainer
                            activeFgOverride: Theme.m3_onSecondaryContainer
                            onClicked: root.settingsOpen = !root.settingsOpen
                        }
                    }
                }
            }
        }

        // ==================== البحث والفلاتر (انزلاق تعبيري ناعم) ====================
        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: root.searchOpen ? searchSection.implicitHeight : 0
            visible: Layout.preferredHeight > 0
            clip: true

            Behavior on Layout.preferredHeight {
                NumberAnimation { duration: 280; easing.type: Easing.OutQuint }
            }

            ColumnLayout {
                id: searchSection
                width: parent.width
                spacing: 8
                opacity: root.searchOpen ? 1.0 : 0.0
                Behavior on opacity { NumberAnimation { duration: 200 } }

                // حقل إدخال البحث
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 42
                    radius: searchInput.activeFocus ? 14 : 21
                    color: Theme.m3_surfaceContainerHigh
                    border.width: searchInput.activeFocus ? 1.5 : 1
                    border.color: searchInput.activeFocus ? Theme.m3_primary
                                  : Qt.alpha(Theme.m3_outlineVariant || Theme.m3_outline, 0.25)
                    Behavior on radius { SpringAnimation { spring: 4.2; damping: 0.48; epsilon: 0.05 } }
                    Behavior on border.color { ColorAnimation { duration: 160 } }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 14
                        layoutDirection: Qt.RightToLeft
                        spacing: 8

                        MaterialSymbol {
                            icon: "search"
                            size: 18
                            color: searchInput.activeFocus ? Theme.m3_primary : Qt.alpha(Theme.m3_onSurface, 0.55)
                        }

                        TextInput {
                            id: searchInput
                            Layout.fillWidth: true
                            font.pixelSize: 13
                            color: Theme.m3_onSurface
                            horizontalAlignment: TextInput.AlignRight
                            clip: true
                            text: root.searchQuery
                            onTextChanged: root.searchQuery = text

                            Text {
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                visible: !searchInput.text && !searchInput.activeFocus
                                text: qsTr("ابحث في العنوان أو المحتوى أو التطبيق...")
                                font.pixelSize: 12
                                color: Qt.alpha(Theme.m3_onSurface, 0.45)
                            }
                        }

                        M3Button {
                            visible: searchInput.text !== ""
                            Layout.preferredWidth: 26
                            Layout.preferredHeight: 26
                            variant: "subtle"
                            icon: "close"
                            iconSize: 14
                            onClicked: {
                                searchInput.text = ""
                                root.searchQuery = ""
                            }
                        }
                    }
                }

                // فلاتر التصنيف السريعة
                VerticalOptions {
                    id: filterOptions
                    Layout.fillWidth: true
                    Layout.leftMargin: -14
                    Layout.rightMargin: -14
                    pillHeight: 34
                    iconSize: 16
                    showCheck: false

                    options: root.filterDefs.map(f => f.label)
                    values:  root.filterDefs.map(f => f.key)
                    icons:   root.filterDefs.map(f => f.icon)
                    current: root.selectedFilter

                    onPicked: function(value) {
                        root.selectedFilter =
                            (root.selectedFilter === value) ? "all" : value
                    }
                }
            }
        }

        // ==================== منطقة العرض ====================
        Loader {
            id: viewLoader
            Layout.fillWidth: true
            Layout.fillHeight: true
            active: root.active
            sourceComponent: root.showHistoryView ? historyComp : activeComp

            onLoaded: {
                if (item) {
                    item.opacity = 0
                    item.scale = 0.98
                    viewFadeIn.restart()
                }
            }

            ParallelAnimation {
                id: viewFadeIn
                NumberAnimation { target: viewLoader.item; property: "opacity"; from: 0; to: 1; duration: 220; easing.type: Easing.OutCubic }
                NumberAnimation { target: viewLoader.item; property: "scale"; from: 0.98; to: 1.0; duration: 260; easing.type: Easing.OutQuint }
            }
        }

        Component {
            id: activeComp
            ActiveNotificationsView {
                searchQuery:    root.searchQuery
                selectedFilter: root.selectedFilter
                liveTime:       root.liveTime
                dndActive:      root.isSilent
            }
        }

        Component {
            id: historyComp
            HistoryView {
                searchQuery:    root.searchQuery
                selectedFilter: root.selectedFilter
                liveTime:       root.liveTime
            }
        }

        // ==================== شريط الكتم المؤقت (M3 Expressive DND Bar) ====================
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: root.dndMenuOpen ? 46 : 0
            visible: height > 0
            clip: true
            radius: 23
            color: Theme.m3_surfaceContainerHigh
            border.width: 1
            border.color: Qt.alpha(Theme.m3_outlineVariant || Theme.m3_outline, 0.25)
            Behavior on Layout.preferredHeight { SpringAnimation { spring: 4.0; damping: 0.52; epsilon: 0.05 } }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 10
                anchors.rightMargin: 14
                layoutDirection: Qt.RightToLeft
                spacing: 6

                MaterialSymbol { icon: "schedule"; size: 17; color: Theme.m3_primary }

                Repeater {
                    model: [
                        { label: qsTr("الأهم"), mode: "priority", mins: 0 },
                        { label: qsTr("30 د"),  mode: "",         mins: 30 },
                        { label: qsTr("1 س"),   mode: "",         mins: 60 },
                        { label: qsTr("2 س"),   mode: "",         mins: 120 }
                    ]
                    delegate: Rectangle {
                        required property var modelData
                        readonly property bool sel: modelData.mode === "priority" && root.dndMode === "priority"
                        height: 30
                        width: optTxt.implicitWidth + 20
                        clip: true
                        radius: dndOptMouse.pressed ? 8 : (sel ? 10 : 15)
                        scale: dndOptMouse.pressed ? 0.93 : (dndOptMouse.containsMouse ? 1.03 : 1.0)
                        color: sel ? Theme.m3_errorContainer
                                   : (dndOptMouse.containsMouse ? Qt.alpha(Theme.m3_onSurface, 0.14) : Qt.alpha(Theme.m3_onSurface, 0.08))
                        Behavior on radius { SpringAnimation { spring: 4.4; damping: 0.48; epsilon: 0.05 } }
                        Behavior on scale  { SpringAnimation { spring: 4.8; damping: 0.44; epsilon: 0.002 } }
                        Behavior on color  { ColorAnimation  { duration: 140 } }

                        M3Ripple {
                            id: optRipple
                            color: sel ? Theme.m3_onErrorContainer : Theme.m3_onSurface
                            duration: 320
                        }

                        Text {
                            id: optTxt
                            anchors.centerIn: parent
                            text: modelData.label
                            font.pixelSize: 11
                            font.weight: Font.Bold
                            color: sel ? Theme.m3_onErrorContainer : Theme.m3_onSurface
                        }
                        MouseArea {
                            id: dndOptMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onPressed: (m) => optRipple.trigger(m.x, m.y)
                            onClicked: {
                                if (modelData.mode === "priority") NotificationService.cycleDnd()
                                else NotificationService.setTimedDnd(modelData.mins)
                                root.dndMenuOpen = false
                            }
                        }
                    }
                }

                Item { Layout.fillWidth: true }

                M3Button {
                    Layout.preferredWidth: 32
                    Layout.preferredHeight: 32
                    variant: "subtle"
                    icon: root.soundEnabled ? "volume_up" : "volume_off"
                    iconSize: 17
                    tooltip: root.soundEnabled ? qsTr("كتم صوت الإشعارات") : qsTr("تفعيل صوت الإشعارات")
                    active: root.soundEnabled
                    activeBgOverride: Theme.m3_secondaryContainer
                    activeFgOverride: Theme.m3_onSecondaryContainer
                    onClicked: NotificationService.toggleSound()
                }
            }
        }

        // ==================== الشريط السفلي العائم (M3 Expressive Bottom Dock) ====================
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 56
            radius: 28
            color: "transparent"

            RowLayout {
                anchors.fill: parent
                anchors.margins: 5
                spacing: 8
                layoutDirection: Qt.RightToLeft

                // زر السجل / العودة
                M3Button {
                    Layout.preferredWidth: 54
                    Layout.preferredHeight: 46
                    variant: "tonal"
                    icon: root.showHistoryView ? "notifications" : "history"
                    iconSize: 21
                    tooltip: root.showHistoryView ? qsTr("العودة للإشعارات الحالية") : qsTr("سجل الإشعارات")
                    filledIcon: root.showHistoryView
                    active: root.showHistoryView
                    activeBgOverride: Theme.m3_tertiaryContainer
                    activeFgOverride: Theme.m3_onTertiaryContainer
                    onClicked: root.switchView()

                    Rectangle {
                        visible: !root.showHistoryView && root.unreadCount > 0
                        anchors.top: parent.top
                        anchors.right: parent.right
                        anchors.topMargin: 4
                        anchors.rightMargin: 5
                        height: 16
                        width: Math.max(16, unreadTxt.implicitWidth + 8)
                        radius: 8
                        color: Theme.m3_primary
                        Text {
                            id: unreadTxt
                            anchors.centerIn: parent
                            text: root.unreadCount > 99 ? "99+" : root.unreadCount
                            font.pixelSize: 9
                            font.weight: Font.ExtraBold
                            color: Theme.m3_onPrimary
                        }
                    }
                }

                // زر المسح الرئيسي
                M3Button {
                    id: clearBtn
                    Layout.fillWidth: true
                    Layout.preferredHeight: 46
                    enabled: root.currentListCount > 0
                    variant: "tonal"
                    icon: root.showHistoryView ? "delete_sweep" : "clear_all"
                    iconSize: 20
                    label: root.showHistoryView ? qsTr("مسح السجل")
                           : (root.pinnedCount > 0 ? qsTr("مسح غير المثبت") : qsTr("مسح الكل"))
                    onClicked: {
                        if (root.showHistoryView) NotificationService.clearHistoryLog()
                        else NotificationService.clearAll(false)
                    }
                }

                // زر عدم الإزعاج متعدد النقرات
                M3Button {
                    Layout.preferredWidth: 54
                    Layout.preferredHeight: 46
                    variant: "tonal"
                    icon: root.isSilent ? "notifications_off" : "notifications"
                    iconSize: 21
                    tooltip: qsTr("نقر أيسر: كتم | نقر أيمن: مؤقت الكتم | نقر أوسط: الأهم فقط")
                    filledIcon: root.isSilent
                    active: root.isSilent
                    activeBgOverride: Theme.m3_errorContainer
                    activeFgOverride: Theme.m3_onErrorContainer
                    buttons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                    onClicked: function(mouse) {
                        if (mouse.button === Qt.LeftButton) NotificationService.toggleDnd()
                        else if (mouse.button === Qt.RightButton) root.dndMenuOpen = !root.dndMenuOpen
                        else NotificationService.cycleDnd()
                    }

                    Rectangle {
                        visible: root.dndMode === "priority"
                        anchors.top: parent.top
                        anchors.right: parent.right
                        anchors.topMargin: 5
                        anchors.rightMargin: 7
                        width: 14; height: 14; radius: 7
                        color: Theme.m3_error
                        Text {
                            anchors.centerIn: parent
                            text: "!"
                            font.pixelSize: 9
                            font.weight: Font.ExtraBold
                            color: Theme.m3_onError
                        }
                    }
                }
            }
        }
    }

    // ==================== لوحة الإعدادات السريعة ====================
    NotificationQuickSettings {
        anchors.fill: parent
        anchors.margins: -6 // لتغطي هوامش الحاوية الخارجية إن وجدت
        z: 20
        open: root.settingsOpen
        onCloseRequested: root.settingsOpen = false
    }
}