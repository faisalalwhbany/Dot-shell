// components/Settings/LockScreenSettings.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Effects
import QtQuick.Dialogs
import Quickshell
import Quickshell.Io
import qs.themes 1.0
import qs.components.lockscreen
import qs.modules

Item {
    id: root
    Layout.fillWidth: true
    Layout.fillHeight: true

    readonly property bool isAr: Qt.locale().name.indexOf("ar") === 0
    function tr(arText, enText) { return isAr ? arText : enText }

    property bool previewBouncer: false
    property var previewDate: new Date()
    property string detectedDesktopWp: ""
    property string clockSearchFilter: ""
    property string clockCategoryFilter: "all"
    property int activeNavIndex: 0
    property bool copiedFeedback: false
    property bool isAutoScrolling: false

    readonly property color effectiveClockColor: {
        switch (LockSettingsService.clockColorMode) {
            case "tertiary":  return Theme.m3_tertiary
            case "onSurface": return Theme.m3_onSurface
            case "white":     return "#FFFFFF"
            default:          return Theme.m3_primary
        }
    }

    readonly property int effectiveClockWeight: {
        switch (LockSettingsService.clockWeight) {
            case "normal": return Font.Normal
            case "bold":   return Font.Bold
            default:       return Font.Black
        }
    }

    readonly property url previewWallpaperUrl: {
        if (LockSettingsService.wallpaperMode === "gradient") return ""
        if (LockSettingsService.wallpaperMode === "custom") {
            const p = LockSettingsService.customWallpaper.trim()
            if (p === "") return ""
            return p.indexOf("file://") === 0 ? p : "file://" + p
        }
        if (root.detectedDesktopWp !== "") {
            return root.detectedDesktopWp.indexOf("file://") === 0
                   ? root.detectedDesktopWp
                   : "file://" + root.detectedDesktopWp
        }
        return ""
    }

    // جلب خلفية سطح المكتب لعرضها في المعاينة الحية
    Process {
        id: previewWpProc
        running: true
        command: [
            "bash", "-c",
            "WP=''; " +
            "if command -v swww >/dev/null 2>&1; then " +
            "  WP=$(swww query 2>/dev/null | grep -oP 'image:\\s*\\K.*' | head -n1); " +
            "fi; " +
            "if [ -z \"$WP\" ] && command -v hyprctl >/dev/null 2>&1; then " +
            "  WP=$(hyprctl hyprpaper listactive 2>/dev/null | awk -F' = ' '{print $2}' | head -n1); " +
            "fi; " +
            "if [ -z \"$WP\" ] && [ -f \"$HOME/.cache/swww/eDP-1\" ]; then " +
            "  WP=$(strings \"$HOME/.cache/swww/eDP-1\" 2>/dev/null | grep -E '^/' | head -n1); " +
            "fi; " +
            "if [ -z \"$WP\" ] && [ -d \"$HOME/.config/quickshell/wall\" ]; then " +
            "  WP=$(ls -t \"$HOME/.config/quickshell/wall\"/*.{jpg,jpeg,png,webp} 2>/dev/null | head -n1); " +
            "fi; " +
            "printf '%s' \"$WP\""
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                const p = this.text.trim()
                if (p !== "") root.detectedDesktopWp = p
            }
        }
    }

    // منتقي الملفات لاختيار صورة مخصصة لشاشة القفل
    FileDialog {
        id: wallpaperPicker
        title: root.tr("اختر صورة خلفية لشاشة القفل", "Select Lockscreen Wallpaper")
        currentFolder: "file://" + Quickshell.env("HOME") + "/.config/quickshell/wall"
        nameFilters: [
            root.tr("ملفات الصور (*.png *.jpg *.jpeg *.webp)", "Image files (*.png *.jpg *.jpeg *.webp)"),
            root.tr("جميع الملفات (*)", "All files (*)")
        ]
        onAccepted: {
            const path = selectedFile.toString().replace(/^file:\/\//, "")
            if (path !== "") {
                LockSettingsService.customWallpaper = decodeURIComponent(path)
                LockSettingsService.wallpaperMode = "custom"
            }
        }
    }

    Timer {
        running: root.visible
        repeat: true
        interval: 1000
        onTriggered: root.previewDate = new Date()
    }

    Timer {
        id: copyFeedbackTimer
        interval: 1600
        onTriggered: root.copiedFeedback = false
    }

    readonly property var navCategories: [
        { ar: "المعاينة",   en: "Preview",   icon: "visibility",    targetItem: studioCard },
        { ar: "الساعة",     en: "Clock",     icon: "schedule",      targetItem: clockSecHeader },
        { ar: "الخلفية",    en: "Backdrop",  icon: "wallpaper",     targetItem: backdropSecHeader },
        { ar: "الأمان",     en: "Security",  icon: "verified_user", targetItem: securitySecHeader },
        { ar: "الويدجتات",  en: "Widgets",   icon: "widgets",       targetItem: widgetsSecHeader },
        { ar: "الطاقة",     en: "Power",     icon: "power_settings_new", targetItem: powerSecHeader }
    ]

    readonly property var clockCategories: [
        { id: "all",     ar: "الكل",     en: "All" },
        { id: "digital", ar: "رقمية",    en: "Digital" },
        { id: "analog",  ar: "تناظرية",  en: "Analog" },
        { id: "art",     ar: "فنية",     en: "Artistic" }
    ]

    readonly property var clockStyleCatalog: [
        { id: "stacked",   ar: "مكدسة",      en: "Stacked",   icon: "view_agenda",       cat: "digital" },
        { id: "editorial", ar: "أفقية",      en: "Editorial", icon: "view_column",       cat: "digital" },
        { id: "split",     ar: "منقسمة",     en: "Split",     icon: "vertical_split",    cat: "digital" },
        { id: "analog",    ar: "تناظرية",    en: "Analog",    icon: "schedule",          cat: "analog" },
        { id: "ornate",    ar: "مزخرفة",     en: "Ornate",    icon: "auto_awesome",      cat: "art" },
        { id: "orbital",   ar: "مدارية",     en: "Orbital",   icon: "orbit",             cat: "art" },
        { id: "bento",     ar: "بطاقات",     en: "Bento",     icon: "dashboard",         cat: "digital" },
        { id: "minimal",   ar: "بسيطة",      en: "Minimal",   icon: "remove",            cat: "digital" },
        { id: "binary",    ar: "ثنائية",     en: "Binary",    icon: "code",              cat: "art" },
        { id: "cookie",    ar: "كوكي",       en: "Cookie",    icon: "cookie",            cat: "art" },
        { id: "rings",     ar: "حلقات",      en: "Rings",     icon: "donut_large",       cat: "art" },
        { id: "flip",      ar: "قلابة",      en: "Flip",      icon: "flip",              cat: "digital" },
        { id: "capsules",  ar: "كبسولات",    en: "Capsules",  icon: "pill",              cat: "digital" },
        { id: "outline",   ar: "مفرغة",      en: "Outline",   icon: "format_shapes",     cat: "art" },
        { id: "datecard",  ar: "مع التاريخ", en: "Date Card", icon: "calendar_today",    cat: "digital" },
        { id: "dots",      ar: "نقاط",       en: "Dots",      icon: "grain",             cat: "art" },
        { id: "desk",      ar: "سطح المكتب", en: "Desktop",   icon: "desk",              cat: "analog" },
        { id: "swiss",     ar: "سويسرية",    en: "Swiss",     icon: "timer",             cat: "analog" }
    ]

    readonly property var filteredClockStyles: {
        const q = clockSearchFilter.trim().toLowerCase()
        const cat = clockCategoryFilter
        return clockStyleCatalog.filter(item => {
            const matchesCat = (cat === "all" || item.cat === cat)
            if (!matchesCat) return false
            if (q === "") return true
            return item.ar.toLowerCase().indexOf(q) >= 0 ||
                   item.en.toLowerCase().indexOf(q) >= 0 ||
                   item.id.toLowerCase().indexOf(q) >= 0
        })
    }

    function digits(s) {
        s = String(s)
        return LockSettingsService.useArabicDigits
               ? s.replace(/\d/g, d => "٠١٢٣٤٥٦٧٨٩"[d])
               : s
    }

    function formattedHour() {
        const h = previewDate.getHours()
        const val = LockSettingsService.use24h ? h : (h % 12 === 0 ? 12 : h % 12)
        return digits(val < 10 ? "0" + val : "" + val)
    }

    function formattedMin() {
        const m = previewDate.getMinutes()
        return digits(m < 10 ? "0" + m : "" + m)
    }

    function formattedSec() {
        const s = previewDate.getSeconds()
        return digits(s < 10 ? "0" + s : "" + s)
    }

    // مكون عنوان القسم التعبيري (Expressive Section Divider)
    component SectionHeader: RowLayout {
        property string icon: ""
        property string title: ""
        property string badge: ""
        property color accent: Theme.m3_primary

        Layout.fillWidth: true
        Layout.leftMargin: 64
        Layout.rightMargin: 64
        Layout.topMargin: 12
        spacing: 10

        Rectangle {
            width: 28
            height: 28
            radius: 10
            color: Qt.alpha(parent.accent, 0.14)
            border.color: Qt.alpha(parent.accent, 0.25)
            border.width: 1

            MaterialSymbol {
                anchors.centerIn: parent
                icon: parent.parent.icon
                size: 16
                filled: true
                iconWeight: 600
                color: parent.parent.accent
            }
        }

        Text {
            text: parent.title
            font.pixelSize: 13
            font.weight: Font.Black
            color: parent.accent
        }

        Rectangle {
            visible: parent.badge !== ""
            height: 22
            implicitWidth: bdgTxt.implicitWidth + 14
            radius: 11
            color: Qt.alpha(parent.accent, 0.14)
            Text {
                id: bdgTxt
                anchors.centerIn: parent
                text: parent.badge
                font.pixelSize: 10
                font.weight: Font.Black
                color: parent.accent
            }
        }

        Rectangle {
            Layout.fillWidth: true
            height: 1
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: Qt.alpha(parent.accent, 0.28) }
                GradientStop { position: 1.0; color: "transparent" }
            }
        }
    }

    NumberAnimation {
        id: scrollAnim
        target: scrollArea
        property: "contentY"
        duration: 420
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

                            Behavior on color  { ColorAnimation { duration: 160 } }
                            Behavior on radius { NumberAnimation { duration: 220; easing.type: Easing.OutBack } }
                            Behavior on scale  { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }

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
            id: scrollArea
            Layout.fillWidth: true
            Layout.fillHeight: true
            contentWidth: width
            contentHeight: mainCol.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            flickableDirection: Flickable.VerticalFlick

            // تحديث المؤشر النشط تلقائياً أثناء التمرير اليدوي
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
                id: vBar
                policy: ScrollBar.AsNeeded
                width: 6
                contentItem: Rectangle {
                    radius: 3
                    color: Qt.alpha(Theme.m3_primary, vBar.pressed ? 0.65 : 0.28)
                    Behavior on color { ColorAnimation { duration: 150 } }
                }
                background: Rectangle { color: "transparent" }
            }

            ColumnLayout {
                id: mainCol
                width: scrollArea.width
                spacing: 10

                Item { height: 2 }

                // =============================================================
                // 0) استوديو المعاينة الحية التفاعلية (Live Interactive Studio)
                // =============================================================
                ContentCard {
                    id: studioCard
                    cardTitle: root.tr("استوديو المعاينة الحية", "Live Lockscreen Studio")
                    cardSubtitle: root.tr("معاينة فورية للساعة والخلفية وبطاقة المصادقة", "Real-time preview of clock, backdrop, and auth bouncer")
                    cardIcon: "desktop_windows"
                    cardBadge: root.previewBouncer ? root.tr("المصادقة", "Auth") : root.tr("الانتظار", "Ambient")
                    elevated: true
                    contentSpacing: 10

                    Item {
                        Layout.fillWidth: true
                        Layout.leftMargin: 4
                        Layout.rightMargin: 4
                        height: 268

                        Item {
                            id: previewMask
                            anchors.fill: parent
                            visible: false
                            layer.enabled: true
                            Rectangle { anchors.fill: parent; radius: 22; color: "white" }
                        }

                        Item {
                            anchors.fill: parent
                            layer.enabled: true
                            layer.effect: MultiEffect {
                                maskEnabled: true
                                maskSource: previewMask
                                maskThresholdMin: 0.5
                                maskSpreadAtMin: 1.0
                            }

                            Rectangle {
                                anchors.fill: parent
                                gradient: Gradient {
                                    orientation: Gradient.Vertical
                                    GradientStop { position: 0.0; color: Qt.darker(Theme.m3_surfaceContainerLowest, 1.18) }
                                    GradientStop { position: 0.5; color: Theme.m3_background }
                                    GradientStop { position: 1.0; color: Qt.darker(Theme.m3_background, 1.42) }
                                }
                            }

                            // صورة الخلفية الحية
                            Image {
                                id: previewBgImg
                                anchors.fill: parent
                                source: root.previewWallpaperUrl
                                visible: false
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                            }
                            MultiEffect {
                                anchors.fill: parent
                                source: previewBgImg
                                visible: previewBgImg.status === Image.Ready && LockSettingsService.wallpaperMode !== "gradient"
                                blurEnabled: true
                                blur: root.previewBouncer ? LockSettingsService.blurBouncer : LockSettingsService.blurAmbient
                                blurMax: 48
                                saturation: LockSettingsService.wallpaperSaturation
                                scale: (root.previewBouncer && LockSettingsService.wallpaperZoomOnAuth) ? 1.08 : 1.0
                                Behavior on blur  { NumberAnimation { duration: 240 } }
                                Behavior on scale { NumberAnimation { duration: 360; easing.type: Easing.OutCubic } }
                            }

                            Rectangle {
                                visible: LockSettingsService.ambientOrbs
                                width: 260; height: 260; radius: 130
                                x: root.previewBouncer ? 60 : -20
                                y: -50
                                color: Qt.alpha(Theme.m3_primary, 0.24)
                                Behavior on x { NumberAnimation { duration: 500; easing.type: Easing.OutExpo } }
                            }
                            Rectangle {
                                visible: LockSettingsService.ambientOrbs
                                width: 220; height: 220; radius: 110
                                x: parent.width - 140
                                y: parent.height - 110
                                color: Qt.alpha(Theme.m3_tertiaryContainer, 0.30)
                            }

                            Rectangle {
                                anchors.fill: parent
                                color: "black"
                                opacity: root.previewBouncer
                                         ? Math.min(0.65, LockSettingsService.backdropDim + 0.18)
                                         : LockSettingsService.backdropDim
                                Behavior on opacity { NumberAnimation { duration: 240 } }
                            }

                            // شريط المعاينة العلوي
                            RowLayout {
                                anchors.top: parent.top
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.margins: 12
                                spacing: 6

                                Rectangle {
                                    visible: LockSettingsService.showUserPill
                                    height: 26
                                    implicitWidth: userPrevRow.implicitWidth + 16
                                    radius: 13
                                    color: Qt.alpha(Theme.m3_secondaryContainer, 0.78)
                                    RowLayout {
                                        id: userPrevRow
                                        anchors.centerIn: parent
                                        spacing: 5
                                        MaterialSymbol {
                                            icon: "person"
                                            size: 13
                                            filled: true
                                            color: Theme.m3_onSecondaryContainer
                                        }
                                        Text {
                                            text: Quickshell.env("USER") || "User"
                                            font.pixelSize: 10
                                            font.weight: Font.Black
                                            color: Theme.m3_onSecondaryContainer
                                        }
                                    }
                                }

                                Item { Layout.fillWidth: true }

                                // زر اختبار القفل الفعلي
                                Rectangle {
                                    height: 28
                                    implicitWidth: lockTestRow.implicitWidth + 16
                                    radius: lockTestMouse.containsPress ? 9 : 14
                                    scale: lockTestMouse.containsPress ? 0.94 : 1.0
                                    color: lockTestMouse.containsMouse ? Theme.m3_tertiary : Qt.alpha(Theme.m3_tertiaryContainer, 0.90)
                                    border.color: Qt.alpha(Theme.m3_tertiary, 0.5)
                                    border.width: 1

                                    Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                                    Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                                    RowLayout {
                                        id: lockTestRow
                                        anchors.centerIn: parent
                                        spacing: 5
                                        MaterialSymbol {
                                            icon: "lock"
                                            size: 13
                                            filled: true
                                            color: lockTestMouse.containsMouse ? Theme.m3_onTertiary : Theme.m3_onTertiaryContainer
                                        }
                                        Text {
                                            text: root.tr("تجربة القفل", "Lock Now")
                                            font.pixelSize: 10
                                            font.weight: Font.Black
                                            color: lockTestMouse.containsMouse ? Theme.m3_onTertiary : Theme.m3_onTertiaryContainer
                                        }
                                    }
                                    MouseArea {
                                        id: lockTestMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: Quickshell.execDetached(["qs", "ipc", "call", "lockscreen", "lock"])
                                    }
                                }

                                // زر تبديل وضع المعاينة (عادي / بطاقة المصادقة)
                                Rectangle {
                                    height: 28
                                    implicitWidth: modeToggleRow.implicitWidth + 18
                                    radius: modeToggleMouse.containsPress ? 9 : 14
                                    scale: modeToggleMouse.containsPress ? 0.94 : 1.0
                                    color: root.previewBouncer ? Theme.m3_primary : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.90)
                                    border.color: Qt.alpha(Theme.m3_primary, 0.45)
                                    border.width: 1

                                    Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                                    Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                                    RowLayout {
                                        id: modeToggleRow
                                        anchors.centerIn: parent
                                        spacing: 5
                                        MaterialSymbol {
                                            icon: root.previewBouncer ? "lock_open" : "schedule"
                                            size: 13
                                            filled: true
                                            color: root.previewBouncer ? Theme.m3_onPrimary : Theme.m3_primary
                                        }
                                        Text {
                                            text: root.previewBouncer
                                                  ? root.tr("وضع المصادقة", "Unlock View")
                                                  : root.tr("وضع الساعة", "Ambient View")
                                            font.pixelSize: 10
                                            font.weight: Font.Bold
                                            color: root.previewBouncer ? Theme.m3_onPrimary : Theme.m3_onSurface
                                        }
                                    }
                                    MouseArea {
                                        id: modeToggleMouse
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: root.previewBouncer = !root.previewBouncer
                                    }
                                }
                            }

                            // بطاقة إشعار مصغرة على الجانب المختار في المعاينة
                            Rectangle {
                                visible: LockSettingsService.showNotifications && !root.previewBouncer
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.right: LockSettingsService.notifSide === "right" ? parent.right : undefined
                                anchors.left: LockSettingsService.notifSide === "left" ? parent.left : undefined
                                anchors.margins: 12
                                width: 112
                                height: 44
                                radius: 14
                                color: Qt.alpha(Theme.m3_surfaceContainerHigh, 0.88)
                                border.color: Qt.alpha(Theme.m3_outlineVariant, 0.35)
                                border.width: 1

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.margins: 7
                                    spacing: 7
                                    Rectangle {
                                        width: 24; height: 24; radius: 8
                                        color: Theme.m3_primaryContainer
                                        MaterialSymbol {
                                            anchors.centerIn: parent
                                            icon: "notifications"
                                            size: 13
                                            filled: true
                                            color: Theme.m3_onPrimaryContainer
                                        }
                                    }
                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 1
                                        Text {
                                            text: root.tr("إشعار جديد", "Message")
                                            font.pixelSize: 9
                                            font.weight: Font.Bold
                                            color: Theme.m3_onSurface
                                            elide: Text.ElideRight
                                        }
                                        Text {
                                            text: LockSettingsService.hideNotifContent ? "••••••" : root.tr("محتوى الرسالة", "Preview text")
                                            font.pixelSize: 8
                                            color: Theme.m3_onSurfaceVariant
                                            elide: Text.ElideRight
                                        }
                                    }
                                }
                            }

                            // محتوى المعاينة المركزي
                            ColumnLayout {
                                anchors.centerIn: parent
                                anchors.verticalCenterOffset: 10
                                spacing: 7

                                Loader {
                                    Layout.alignment: Qt.AlignHCenter
                                    sourceComponent: (!root.previewBouncer && (LockSettingsService.clockStyle === "stacked" || LockSettingsService.clockStyle === "cookie" || LockSettingsService.clockStyle === "orbital"))
                                                     ? stackedPreviewComp
                                                     : horizontalPreviewComp
                                }

                                Component {
                                    id: stackedPreviewComp
                                    ColumnLayout {
                                        spacing: -10
                                        Text {
                                            Layout.alignment: Qt.AlignHCenter
                                            text: root.formattedHour()
                                            font.family: Appearance.fontchang
                                            font.pixelSize: 44
                                            font.weight: root.effectiveClockWeight
                                            color: root.effectiveClockColor
                                        }
                                        Text {
                                            Layout.alignment: Qt.AlignHCenter
                                            text: root.formattedMin()
                                            font.family: Appearance.fontchang
                                            font.pixelSize: 44
                                            font.weight: Font.Bold
                                            color: Theme.m3_tertiary
                                        }
                                    }
                                }

                                Component {
                                    id: horizontalPreviewComp
                                    RowLayout {
                                        spacing: 4
                                        Text {
                                            text: root.formattedHour()
                                            font.family: Appearance.fontchang
                                            font.pixelSize: root.previewBouncer ? 36 : 48
                                            font.weight: root.effectiveClockWeight
                                            color: root.effectiveClockColor
                                        }
                                        Text {
                                            text: ":"
                                            font.family: Appearance.fontchang
                                            font.pixelSize: root.previewBouncer ? 32 : 42
                                            font.weight: Font.Bold
                                            color: Theme.m3_tertiary
                                        }
                                        Text {
                                            text: root.formattedMin()
                                            font.family: Appearance.fontchang
                                            font.pixelSize: root.previewBouncer ? 36 : 48
                                            font.weight: Font.Bold
                                            color: Theme.m3_onSurface
                                        }
                                        Text {
                                            visible: LockSettingsService.showSeconds && !root.previewBouncer
                                            text: ":" + root.formattedSec()
                                            font.family: Appearance.fontchang
                                            font.pixelSize: 22
                                            font.weight: Font.Bold
                                            color: Theme.m3_onSurfaceVariant
                                            Layout.alignment: Qt.AlignBottom
                                            Layout.bottomMargin: 6
                                        }
                                    }
                                }

                                // شريط Smartspace المصغر
                                RowLayout {
                                    Layout.alignment: Qt.AlignHCenter
                                    spacing: 5

                                    Rectangle {
                                        height: 22
                                        implicitWidth: datePrevTxt.implicitWidth + 14
                                        radius: 11
                                        color: Qt.alpha(Theme.m3_surfaceContainerHigh, 0.88)
                                        Text {
                                            id: datePrevTxt
                                            anchors.centerIn: parent
                                            text: root.digits(Qt.locale(root.isAr ? "ar_SA" : "en_US")
                                                  .toString(root.previewDate, root.isAr ? "dddd، d MMM" : "ddd, MMM d"))
                                            font.pixelSize: 10
                                            font.weight: Font.Bold
                                            color: Theme.m3_onSurface
                                        }
                                    }

                                    Rectangle {
                                        visible: LockSettingsService.showWeather && !root.previewBouncer
                                        height: 22
                                        implicitWidth: weatherPrevRow.implicitWidth + 14
                                        radius: 11
                                        color: Qt.alpha(Theme.m3_tertiaryContainer, 0.72)
                                        RowLayout {
                                            id: weatherPrevRow
                                            anchors.centerIn: parent
                                            spacing: 3
                                            MaterialSymbol { icon: "sunny"; size: 12; filled: true; color: Theme.m3_onTertiaryContainer }
                                            Text {
                                                text: root.digits("28°")
                                                font.pixelSize: 10
                                                font.weight: Font.Bold
                                                color: Theme.m3_onTertiaryContainer
                                            }
                                        }
                                    }

                                    Rectangle {
                                        visible: LockSettingsService.showPrayer && !root.previewBouncer
                                        height: 22
                                        implicitWidth: prayerPrevRow.implicitWidth + 14
                                        radius: 11
                                        color: Qt.alpha(Theme.m3_secondaryContainer, 0.72)
                                        RowLayout {
                                            id: prayerPrevRow
                                            anchors.centerIn: parent
                                            spacing: 3
                                            MaterialSymbol { icon: "mosque"; size: 12; filled: true; color: Theme.m3_onSecondaryContainer }
                                            Text {
                                                text: root.tr("العشاء ", "Isha ") + root.digits("08:15")
                                                font.pixelSize: 10
                                                font.weight: Font.Bold
                                                color: Theme.m3_onSecondaryContainer
                                            }
                                        }
                                    }
                                }

                                // رسالة الترحيب المخصصة في المعاينة
                                Text {
                                    visible: LockSettingsService.showGreeting && LockSettingsService.customGreeting.trim() !== "" && !root.previewBouncer
                                    Layout.alignment: Qt.AlignHCenter
                                    text: LockSettingsService.customGreeting
                                    font.pixelSize: 10
                                    font.weight: Font.DemiBold
                                    color: Theme.m3_onSurfaceVariant
                                }

                                // شارة مسح الوجه المصغرة
                                Rectangle {
                                    visible: LockSettingsService.faceEnabled && root.previewBouncer
                                    Layout.alignment: Qt.AlignHCenter
                                    height: 24
                                    implicitWidth: facePrevRow.implicitWidth + 16
                                    radius: 12
                                    color: Qt.alpha(Theme.m3_tertiaryContainer, 0.90)
                                    border.color: Qt.alpha(Theme.m3_tertiary, 0.6)
                                    border.width: 1
                                    RowLayout {
                                        id: facePrevRow
                                        anchors.centerIn: parent
                                        spacing: 5
                                        MaterialSymbol { icon: "face"; size: 13; filled: true; color: Theme.m3_tertiary }
                                        Text {
                                            text: root.tr("جارٍ التعرف على الوجه...", "Scanning face...")
                                            font.pixelSize: 10
                                            font.weight: Font.Bold
                                            color: Theme.m3_onTertiaryContainer
                                        }
                                    }
                                }

                                // كبسولة الفتح / حقل كلمة المرور المصغر
                                Rectangle {
                                    Layout.alignment: Qt.AlignHCenter
                                    width: root.previewBouncer ? 240 : 174
                                    height: root.previewBouncer ? 36 : 30
                                    radius: 18
                                    color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.94)
                                    border.color: root.previewBouncer ? Theme.m3_primary : Qt.alpha(Theme.m3_outlineVariant, 0.5)
                                    border.width: 1
                                    Behavior on width { NumberAnimation { duration: 280; easing.type: Easing.OutBack } }

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: 10
                                        anchors.rightMargin: 8
                                        spacing: 6
                                        MaterialSymbol {
                                            icon: root.previewBouncer ? "password" : "lock"
                                            size: 14
                                            filled: true
                                            color: Theme.m3_primary
                                        }
                                        Text {
                                            Layout.fillWidth: true
                                            text: root.previewBouncer
                                                  ? root.tr("اكتب كلمة المرور...", "Type password...")
                                                  : root.tr("انقر للفتح...", "Click to unlock...")
                                            font.pixelSize: 10
                                            font.weight: Font.Medium
                                            color: Theme.m3_onSurfaceVariant
                                            elide: Text.ElideRight
                                        }
                                        Rectangle {
                                            width: 20; height: 20; radius: 10
                                            color: Theme.m3_primary
                                            MaterialSymbol {
                                                anchors.centerIn: parent
                                                icon: root.isAr ? "arrow_back" : "arrow_forward"
                                                size: 12
                                                iconWeight: 700
                                                color: Theme.m3_onPrimary
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        Rectangle {
                            anchors.fill: parent
                            radius: 22
                            color: "transparent"
                            border.color: Qt.alpha(Theme.m3_primary, 0.35)
                            border.width: 1.5
                        }
                    }

                    // شريط إدارة ملف JSON المستقل
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.leftMargin: 4
                        Layout.rightMargin: 4
                        height: 44
                        radius: 15
                        color: Qt.alpha(Theme.m3_primaryContainer, 0.22)
                        border.color: Qt.alpha(Theme.m3_primary, 0.18)
                        border.width: 1

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 12
                            anchors.rightMargin: 10
                            spacing: 8

                            MaterialSymbol {
                                icon: "data_object"
                                size: 17
                                filled: true
                                color: Theme.m3_primary
                            }

                            Text {
                                Layout.fillWidth: true
                                text: "~/.config/quickshell/lockscreen_settings.json"
                                font.pixelSize: 11
                                font.weight: Font.Medium
                                color: Theme.m3_onSurfaceVariant
                                elide: Text.ElideMiddle
                            }

                            // زر نسخ مسار الملف
                            Rectangle {
                                height: 28
                                implicitWidth: copyBtnRow.implicitWidth + 16
                                radius: copyMouse.containsPress ? 8 : 14
                                scale: copyMouse.containsPress ? 0.94 : 1.0
                                color: root.copiedFeedback ? Theme.m3_primary : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.85)

                                Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                                Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                                RowLayout {
                                    id: copyBtnRow
                                    anchors.centerIn: parent
                                    spacing: 4
                                    MaterialSymbol {
                                        icon: root.copiedFeedback ? "check" : "content_copy"
                                        size: 13
                                        iconWeight: 600
                                        color: root.copiedFeedback ? Theme.m3_onPrimary : Theme.m3_primary
                                    }
                                    Text {
                                        text: root.copiedFeedback ? root.tr("تم النسخ", "Copied") : root.tr("نسخ المسار", "Copy Path")
                                        font.pixelSize: 10
                                        font.weight: Font.Bold
                                        color: root.copiedFeedback ? Theme.m3_onPrimary : Theme.m3_onSurface
                                    }
                                }
                                MouseArea {
                                    id: copyMouse
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        Quickshell.execDetached(["wl-copy", LockSettingsService.configPath])
                                        root.copiedFeedback = true
                                        copyFeedbackTimer.restart()
                                    }
                                }
                            }
                        }
                    }
                }

                // =============================================================
                // 1) الساعة والتنسيق (ExpressiveClock)
                // =============================================================
                SectionHeader {
                    id: clockSecHeader
                    icon: "schedule"
                    title: root.tr("الساعة والتنسيق", "Clock & Formatting")
                    badge: root.digits(root.clockStyleCatalog.length)
                }

                ContentCard {
                    cardTitle: root.tr("معرض أنماط الساعة", "Clock Style Gallery")
                    cardSubtitle: root.tr("اختر من بين 18 تصميماً تفاعلياً للساعة", "Choose from 18 interactive M3 Expressive clock layouts")
                    cardIcon: "watch"
                    collapsible: true
                    collapsed: true
                    cardBadge: root.digits(root.filteredClockStyles.length)
                    contentSpacing: 8

                    // صف البحث وتصفية الفئات
                    RowLayout {
                        Layout.fillWidth: true
                        Layout.leftMargin: 4
                        Layout.rightMargin: 4
                        spacing: 8

                        // شريط البحث
                        Rectangle {
                            Layout.fillWidth: true
                            height: 42
                            radius: 15
                            color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.55)
                            border.color: searchBox.activeFocus ? Theme.m3_primary : Qt.alpha(Theme.m3_outlineVariant, 0.35)
                            border.width: searchBox.activeFocus ? 1.5 : 1

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 12
                                anchors.rightMargin: 10
                                spacing: 8
                                MaterialSymbol { icon: "search"; size: 17; color: Theme.m3_onSurfaceVariant }
                                TextInput {
                                    id: searchBox
                                    Layout.fillWidth: true
                                    verticalAlignment: TextInput.AlignVCenter
                                    color: Theme.m3_onSurface
                                    font.pixelSize: 12
                                    text: root.clockSearchFilter
                                    onTextChanged: root.clockSearchFilter = text
                                    Text {
                                        visible: searchBox.text.length === 0
                                        text: root.tr("بحث في الأنماط...", "Search styles...")
                                        color: Qt.alpha(Theme.m3_onSurfaceVariant, 0.6)
                                        font.pixelSize: 12
                                        anchors.verticalCenter: parent.verticalCenter
                                    }
                                }
                                Rectangle {
                                    visible: root.clockSearchFilter !== ""
                                    width: 24; height: 24; radius: 12
                                    color: Qt.alpha(Theme.m3_onSurface, 0.1)
                                    MaterialSymbol { anchors.centerIn: parent; icon: "close"; size: 14; color: Theme.m3_onSurface }
                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: { searchBox.text = ""; root.clockSearchFilter = "" }
                                    }
                                }
                            }
                        }

                        // شرائح تصفية الفئات (Filter Chips)
                        RowLayout {
                            spacing: 4
                            Repeater {
                                model: root.clockCategories
                                delegate: Rectangle {
                                    id: catChip
                                    required property var modelData
                                    readonly property bool active: root.clockCategoryFilter === modelData.id

                                    height: 42
                                    implicitWidth: catTxt.implicitWidth + 20
                                    radius: catMouse.containsPress ? 11 : 15
                                    scale: catMouse.containsPress ? 0.94 : 1.0
                                    color: active ? Theme.m3_secondaryContainer : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.65)
                                    border.color: active ? Qt.alpha(Theme.m3_secondary, 0.5) : Qt.alpha(Theme.m3_outlineVariant, 0.3)
                                    border.width: 1

                                    Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                                    Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                                    Text {
                                        id: catTxt
                                        anchors.centerIn: parent
                                        text: root.isAr ? catChip.modelData.ar : catChip.modelData.en
                                        font.pixelSize: 11
                                        font.weight: catChip.active ? Font.Black : Font.DemiBold
                                        color: catChip.active ? Theme.m3_onSecondaryContainer : Theme.m3_onSurfaceVariant
                                    }

                                    MouseArea {
                                        id: catMouse
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: root.clockCategoryFilter = catChip.modelData.id
                                    }
                                }
                            }
                        }
                    }

                    GridLayout {
                        Layout.fillWidth: true
                        Layout.leftMargin: 4
                        Layout.rightMargin: 4
                        columns: 3
                        columnSpacing: 8
                        rowSpacing: 8

                        Repeater {
                            model: root.filteredClockStyles
                            delegate: Rectangle {
                                id: styleTile
                                required property var modelData
                                readonly property bool selected: LockSettingsService.clockStyle === modelData.id

                                Layout.fillWidth: true
                                height: 48
                                radius: tileMouse.containsPress ? 11 : (selected ? 18 : 14)
                                scale: tileMouse.containsPress ? 0.95 : 1.0
                                color: selected
                                       ? Theme.m3_primaryContainer
                                       : (tileMouse.containsMouse
                                          ? Qt.alpha(Theme.m3_surfaceContainerHighest, 0.85)
                                          : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.55))
                                border.color: selected
                                              ? Theme.m3_primary
                                              : Qt.alpha(Theme.m3_outlineVariant, 0.35)
                                border.width: selected ? 1.5 : 1

                                Behavior on radius { NumberAnimation { duration: 220; easing.type: Easing.OutBack } }
                                Behavior on scale  { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                                Behavior on color  { ColorAnimation { duration: 160 } }

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 10
                                    anchors.rightMargin: 10
                                    spacing: 8

                                    Rectangle {
                                        width: 28; height: 28; radius: 9
                                        color: styleTile.selected
                                               ? Qt.alpha(Theme.m3_primary, 0.18)
                                               : Qt.alpha(Theme.m3_onSurface, 0.06)

                                        MaterialSymbol {
                                            anchors.centerIn: parent
                                            icon: styleTile.modelData.icon
                                            size: 16
                                            filled: styleTile.selected
                                            iconWeight: styleTile.selected ? 600 : 400
                                            color: styleTile.selected ? Theme.m3_onPrimaryContainer : Theme.m3_primary
                                        }
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        text: root.isAr ? styleTile.modelData.ar : styleTile.modelData.en
                                        font.pixelSize: 12
                                        font.weight: styleTile.selected ? Font.Black : Font.DemiBold
                                        color: styleTile.selected ? Theme.m3_onPrimaryContainer : Theme.m3_onSurface
                                        elide: Text.ElideRight
                                    }

                                    MaterialSymbol {
                                        visible: styleTile.selected
                                        icon: "check_circle"
                                        size: 16
                                        filled: true
                                        color: Theme.m3_primary
                                    }
                                }

                                MouseArea {
                                    id: tileMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: LockSettingsService.clockStyle = styleTile.modelData.id
                                }
                            }
                        }
                    }

                    OptionsOption {
                        title:   root.tr("لون أرقام الساعة", "Clock Accent Tone")
                        icon:    "󰏘"
                        options: [
                            root.tr("اللون الأساسي", "Primary"),
                            root.tr("اللون الثلاثي", "Tertiary"),
                            root.tr("لون السطح", "On Surface"),
                            root.tr("أبيض ناصع", "Pure White")
                        ]
                        values:  ["primary", "tertiary", "onSurface", "white"]
                        current: LockSettingsService.clockColorMode
                        onPicked: function(v) { LockSettingsService.clockColorMode = v }
                    }

                    OptionsOption {
                        title:   root.tr("سُمك خط الساعة", "Clock Font Weight")
                        icon:    "󰙩"
                        options: [
                            root.tr("عادي", "Normal"),
                            root.tr("عريض", "Bold"),
                            root.tr("عريض جداً", "Black")
                        ]
                        values:  ["normal", "bold", "black"]
                        current: LockSettingsService.clockWeight
                        onPicked: function(v) { LockSettingsService.clockWeight = v }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.leftMargin: 4
                        Layout.rightMargin: 4
                        Layout.topMargin: 4
                        spacing: 6

                        RowLayout {
                            Layout.fillWidth: true
                            MaterialSymbol { icon: "format_size"; size: 16; color: Theme.m3_primary }
                            Text {
                                text: root.tr("حجم الساعة المكدسة", "Stacked Clock Scale")
                                font.pixelSize: 13
                                color: Theme.m3_onSurface
                                Layout.fillWidth: true
                            }
                            Text {
                                text: LockSettingsService.clockSize + "px"
                                font.pixelSize: 12
                                font.weight: Font.Bold
                                color: Theme.m3_primary
                            }
                        }
                        StyleSlider {
                            Layout.fillWidth: true
                            size: "s"
                            from: 0; to: 100; stepSize: 1
                            value: (LockSettingsService.clockSize - 180) / 140 * 100
                            showToolTip: false; iconText: "󰘖"; scrollEnabled: false
                            onUserMoved:    function(v) { LockSettingsService.clockSize = Math.round(180 + (v / 100) * 140) }
                            onUserReleased: function(v) { LockSettingsService.clockSize = Math.round(180 + (v / 100) * 140) }
                        }
                    }

                    SwitchOption {
                        title:       root.tr("نظام 24 ساعة", "24-Hour Time Format")
                        description: root.tr("عرض الوقت بصيغة 24 ساعة بدلاً من 12 ساعة (ص/م)", "Display 24-hour clock instead of 12-hour AM/PM")
                        icon:        "󰥔"
                        checked:     LockSettingsService.use24h
                        onToggled:   function(v) { LockSettingsService.use24h = v }
                    }

                    SwitchOption {
                        title:       root.tr("إظهار الثواني في الساعة", "Show Seconds")
                        description: root.tr("عرض مؤشر الثواني في الأنماط الرقمية", "Display seconds indicator on supported digital clock styles")
                        icon:        "󰔛"
                        checked:     LockSettingsService.showSeconds
                        onToggled:   function(v) { LockSettingsService.showSeconds = v }
                    }

                    SwitchOption {
                        title:       root.tr("الأرقام العربية الهندية (٠١٢٣)", "Arabic-Indic Numerals (٠١٢٣)")
                        description: root.tr("تحويل أرقام الساعة والتاريخ والبطارية إلى الأرقام العربية", "Render clock, date, and status digits in Arabic numerals")
                        icon:        "󰎠"
                        checked:     LockSettingsService.useArabicDigits
                        onToggled:   function(v) { LockSettingsService.useArabicDigits = v }
                    }

                    SwitchOption {
                        title:       root.tr("تبديل نمط الساعة بالنقر", "Click Clock to Cycle Styles")
                        description: root.tr("السماح بالتبديل السريع بين أنماط الساعة بالنقر أو عجلة الفأرة", "Cycle through clock styles by clicking or scrolling on the clock")
                        icon:        "󰆾"
                        checked:     LockSettingsService.clockClickCycle
                        onToggled:   function(v) { LockSettingsService.clockClickCycle = v }
                    }
                }

                // =============================================================
                // 2) الخلفية والمظهر البصري
                // =============================================================
                SectionHeader {
                    id: backdropSecHeader
                    icon: "wallpaper"
                    title: root.tr("الخلفية والمظهر البصري", "Wallpaper & Visual Effects")
                    accent: Theme.m3_tertiary
                }

                ContentCard {
                    cardTitle: root.tr("الخلفية والضبابية", "Backdrop & Blur")
                    cardSubtitle: root.tr("تخصيص مصدر الصورة وتأثيرات الضبابية والإضاءة", "Customize wallpaper source, blur intensity, and ambient orbs")
                    cardIcon: "blur_on"
                    accentColor: Theme.m3_tertiary
                    collapsible: true

                    OptionsOption {
                        title:   root.tr("مصدر الخلفية", "Wallpaper Source")
                        icon:    "󰸉"
                        options: [
                            root.tr("خلفية سطح المكتب", "Current Desktop"),
                            root.tr("تدرج السمة الديناميكي", "Theme Gradient"),
                            root.tr("صورة مخصصة", "Custom Image")
                        ]
                        values:  ["desktop", "gradient", "custom"]
                        current: LockSettingsService.wallpaperMode
                        onPicked: function(v) {
                            LockSettingsService.wallpaperMode = v
                            if (v === "desktop") {
                                previewWpProc.running = false
                                previewWpProc.running = true
                            }
                        }
                    }

                    // قسم اختيار الصورة المخصصة عبر منتقي الملفات
                    ColumnLayout {
                        visible: LockSettingsService.wallpaperMode === "custom"
                        Layout.fillWidth: true
                        Layout.leftMargin: 4
                        Layout.rightMargin: 4
                        spacing: 8

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            Rectangle {
                                Layout.fillWidth: true
                                height: 46
                                radius: 15
                                color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.65)
                                border.color: wpInput.activeFocus ? Theme.m3_tertiary : Qt.alpha(Theme.m3_outlineVariant, 0.4)
                                border.width: wpInput.activeFocus ? 2 : 1

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 12
                                    anchors.rightMargin: 12
                                    spacing: 8

                                    MaterialSymbol { icon: "image"; size: 17; color: Theme.m3_tertiary }

                                    TextInput {
                                        id: wpInput
                                        Layout.fillWidth: true
                                        verticalAlignment: TextInput.AlignVCenter
                                        color: Theme.m3_onSurface
                                        font.pixelSize: 12
                                        text: LockSettingsService.customWallpaper
                                        clip: true
                                        onEditingFinished: LockSettingsService.customWallpaper = text.trim()

                                        Text {
                                            visible: wpInput.text.length === 0
                                            text: root.tr("لم يتم اختيار صورة بعد...", "No image selected yet...")
                                            color: Qt.alpha(Theme.m3_onSurfaceVariant, 0.55)
                                            font.pixelSize: 12
                                            anchors.verticalCenter: parent.verticalCenter
                                        }
                                    }

                                    Rectangle {
                                        visible: LockSettingsService.customWallpaper !== ""
                                        width: 26; height: 26; radius: 13
                                        color: clearWpMouse.containsMouse ? Qt.alpha(Theme.m3_error, 0.18) : "transparent"
                                        MaterialSymbol {
                                            anchors.centerIn: parent
                                            icon: "close"
                                            size: 14
                                            color: Theme.m3_onSurfaceVariant
                                        }
                                        MouseArea {
                                            id: clearWpMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: LockSettingsService.customWallpaper = ""
                                        }
                                    }
                                }
                            }

                            Rectangle {
                                height: 46
                                implicitWidth: browseRow.implicitWidth + 26
                                radius: browseMouse.containsPress ? 11 : 15
                                scale: browseMouse.containsPress ? 0.95 : 1.0
                                color: browseMouse.containsMouse ? Theme.m3_tertiary : Theme.m3_tertiaryContainer
                                border.color: Qt.alpha(Theme.m3_tertiary, 0.45)
                                border.width: 1

                                Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                                Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                                Behavior on color  { ColorAnimation { duration: 150 } }

                                RowLayout {
                                    id: browseRow
                                    anchors.centerIn: parent
                                    spacing: 6
                                    MaterialSymbol {
                                        icon: "folder_open"
                                        size: 17
                                        filled: true
                                        color: browseMouse.containsMouse ? Theme.m3_onTertiary : Theme.m3_onTertiaryContainer
                                    }
                                    Text {
                                        text: root.tr("اختيار صورة", "Browse")
                                        font.pixelSize: 12
                                        font.weight: Font.Bold
                                        color: browseMouse.containsMouse ? Theme.m3_onTertiary : Theme.m3_onTertiaryContainer
                                    }
                                }

                                MouseArea {
                                    id: browseMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: wallpaperPicker.open()
                                }
                            }
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true; Layout.leftMargin: 4; Layout.rightMargin: 4; spacing: 6
                        RowLayout {
                            Layout.fillWidth: true
                            MaterialSymbol { icon: "blur_linear"; size: 16; color: Theme.m3_tertiary }
                            Text {
                                text: root.tr("ضبابية الخلفية (الوضع العادي)", "Ambient Wallpaper Blur")
                                font.pixelSize: 13; color: Theme.m3_onSurface; Layout.fillWidth: true
                            }
                            Text {
                                text: Math.round(LockSettingsService.blurAmbient * 100) + "%"
                                font.pixelSize: 12; font.weight: Font.Bold; color: Theme.m3_tertiary
                            }
                        }
                        StyleSlider {
                            Layout.fillWidth: true
                            size: "s"
                            from: 0; to: 100; stepSize: 1
                            value: LockSettingsService.blurAmbient * 100
                            showToolTip: false; iconText: "󰂵"; scrollEnabled: false
                            onUserMoved:    function(v) { LockSettingsService.blurAmbient = Number((v / 100).toFixed(2)) }
                            onUserReleased: function(v) { LockSettingsService.blurAmbient = Number((v / 100).toFixed(2)) }
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true; Layout.leftMargin: 4; Layout.rightMargin: 4; spacing: 6
                        RowLayout {
                            Layout.fillWidth: true
                            MaterialSymbol { icon: "blur_circular"; size: 16; color: Theme.m3_tertiary }
                            Text {
                                text: root.tr("ضبابية الخلفية عند المصادقة", "Unlock Bouncer Blur")
                                font.pixelSize: 13; color: Theme.m3_onSurface; Layout.fillWidth: true
                            }
                            Text {
                                text: Math.round(LockSettingsService.blurBouncer * 100) + "%"
                                font.pixelSize: 12; font.weight: Font.Bold; color: Theme.m3_tertiary
                            }
                        }
                        StyleSlider {
                            Layout.fillWidth: true
                            size: "s"
                            from: 0; to: 100; stepSize: 1
                            value: LockSettingsService.blurBouncer * 100
                            showToolTip: false; iconText: "󰗘"; scrollEnabled: false
                            onUserMoved:    function(v) { LockSettingsService.blurBouncer = Number((v / 100).toFixed(2)) }
                            onUserReleased: function(v) { LockSettingsService.blurBouncer = Number((v / 100).toFixed(2)) }
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true; Layout.leftMargin: 4; Layout.rightMargin: 4; spacing: 6
                        RowLayout {
                            Layout.fillWidth: true
                            MaterialSymbol { icon: "brightness_medium"; size: 16; color: Theme.m3_tertiary }
                            Text {
                                text: root.tr("تعتيم الخلفية لإبراز النص", "Backdrop Dimming")
                                font.pixelSize: 13; color: Theme.m3_onSurface; Layout.fillWidth: true
                            }
                            Text {
                                text: Math.round(LockSettingsService.backdropDim * 100) + "%"
                                font.pixelSize: 12; font.weight: Font.Bold; color: Theme.m3_tertiary
                            }
                        }
                        StyleSlider {
                            Layout.fillWidth: true
                            size: "s"
                            from: 0; to: 75; stepSize: 1
                            value: LockSettingsService.backdropDim * 100
                            showToolTip: false; iconText: "󰃞"; scrollEnabled: false
                            onUserMoved:    function(v) { LockSettingsService.backdropDim = Number((v / 100).toFixed(2)) }
                            onUserReleased: function(v) { LockSettingsService.backdropDim = Number((v / 100).toFixed(2)) }
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true; Layout.leftMargin: 4; Layout.rightMargin: 4; spacing: 6
                        RowLayout {
                            Layout.fillWidth: true
                            MaterialSymbol { icon: "palette"; size: 16; color: Theme.m3_tertiary }
                            Text {
                                text: root.tr("تشبع ألوان الخلفية", "Wallpaper Saturation")
                                font.pixelSize: 13; color: Theme.m3_onSurface; Layout.fillWidth: true
                            }
                            Text {
                                text: Math.round(LockSettingsService.wallpaperSaturation * 100) + "%"
                                font.pixelSize: 12; font.weight: Font.Bold; color: Theme.m3_tertiary
                            }
                        }
                        StyleSlider {
                            Layout.fillWidth: true
                            size: "s"
                            from: 0; to: 100; stepSize: 1
                            value: LockSettingsService.wallpaperSaturation * 100
                            showToolTip: false; iconText: "󰌁"; scrollEnabled: false
                            onUserMoved:    function(v) { LockSettingsService.wallpaperSaturation = Number((v / 100).toFixed(2)) }
                            onUserReleased: function(v) { LockSettingsService.wallpaperSaturation = Number((v / 100).toFixed(2)) }
                        }
                    }

                    SwitchOption {
                        title:       root.tr("تقريب الخلفية عند المصادقة", "Zoom Backdrop on Auth")
                        description: root.tr("إضافة حركة تقريب ناعمة للخلفية عند فتح بطاقة كلمة المرور", "Subtle zoom-in transition when activating password card")
                        icon:        "󰍉"
                        checked:     LockSettingsService.wallpaperZoomOnAuth
                        onToggled:   function(v) { LockSettingsService.wallpaperZoomOnAuth = v }
                    }

                    SwitchOption {
                        title:       root.tr("الهالات الضوئية التعبيرية", "Expressive Ambient Glow Orbs")
                        description: root.tr("إظهار الهالات الضوئية المتدرجة التي تتفاعل مع حالة القفل", "Display dynamic M3 color orbs that react to unlock and error states")
                        icon:        "󰽽"
                        checked:     LockSettingsService.ambientOrbs
                        onToggled:   function(v) { LockSettingsService.ambientOrbs = v }
                    }
                }

                // =============================================================
                // 3) المصادقة والقياسات الحيوية
                // =============================================================
                SectionHeader {
                    id: securitySecHeader
                    icon: "verified_user"
                    title: root.tr("المصادقة والقياسات الحيوية", "Security & Biometrics")
                }

                ContentCard {
                    cardTitle: root.tr("التعرف على الوجه والبصمة", "Face & Fingerprint Unlock")
                    cardSubtitle: root.tr("إعدادات الفتح الحيوي وإدارة الطاقة", "Biometric authentication and battery saving thresholds")
                    cardIcon: "face"
                    cardBadge: LockSettingsService.faceEnabled ? root.tr("مفعّل", "Active") : ""
                    collapsible: true

                    SwitchOption {
                        title:       root.tr("التعرف على الوجه بالأشعة تحت الحمراء", "IR Face Recognition Unlock")
                        description: root.tr("بدء المسح عند النقر لتفعيل شاشة إدخال كلمة المرور", "Scan face via IR camera when activating password bouncer")
                        icon:        "󰱬"
                        checked:     LockSettingsService.faceEnabled
                        onToggled:   function(v) { LockSettingsService.faceEnabled = v }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true; Layout.leftMargin: 4; Layout.rightMargin: 4; spacing: 6
                        opacity: LockSettingsService.faceEnabled ? 1.0 : 0.4
                        Behavior on opacity { NumberAnimation { duration: 200 } }

                        RowLayout {
                            Layout.fillWidth: true
                            MaterialSymbol { icon: "refresh"; size: 16; color: Theme.m3_primary }
                            Text {
                                text: root.tr("الحد الأقصى لمحاولات التعرف على الوجه", "Max Face Scan Retries")
                                font.pixelSize: 13; color: Theme.m3_onSurface; Layout.fillWidth: true
                            }
                            Text {
                                text: root.digits(LockSettingsService.faceRetries)
                                font.pixelSize: 12; font.weight: Font.Bold; color: Theme.m3_primary
                            }
                        }
                        StyleSlider {
                            Layout.fillWidth: true
                            size: "s"
                            from: 1; to: 6; stepSize: 1
                            value: LockSettingsService.faceRetries
                            enabled: LockSettingsService.faceEnabled
                            showToolTip: false; iconText: "󰑓"; scrollEnabled: false
                            onUserMoved:    function(v) { LockSettingsService.faceRetries = Math.round(v) }
                            onUserReleased: function(v) { LockSettingsService.faceRetries = Math.round(v) }
                        }
                    }

                    SwitchOption {
                        title:       root.tr("حفظ الطاقة للوجه عند انخفاض البطارية", "Face Unlock Battery Saver")
                        description: root.tr("إيقاف المسح التلقائي للوجه عندما تنخفض البطارية دون الحد المحدد", "Pause automatic face scanning when battery is low")
                        icon:        "󰁹"
                        checked:     LockSettingsService.faceBatterySave
                        enabled:     LockSettingsService.faceEnabled
                        onToggled:   function(v) { LockSettingsService.faceBatterySave = v }
                    }

                    ColumnLayout {
                        visible: LockSettingsService.faceEnabled && LockSettingsService.faceBatterySave
                        Layout.fillWidth: true; Layout.leftMargin: 4; Layout.rightMargin: 4; spacing: 6

                        RowLayout {
                            Layout.fillWidth: true
                            MaterialSymbol { icon: "battery_alert"; size: 16; color: Theme.m3_primary }
                            Text {
                                text: root.tr("حد إيقاف مسح الوجه التلقائي", "Auto-Pause Battery Threshold")
                                font.pixelSize: 13; color: Theme.m3_onSurface; Layout.fillWidth: true
                            }
                            Text {
                                text: root.digits(LockSettingsService.faceBatteryThreshold) + "%"
                                font.pixelSize: 12; font.weight: Font.Bold; color: Theme.m3_primary
                            }
                        }
                        StyleSlider {
                            Layout.fillWidth: true
                            size: "s"
                            from: 5; to: 40; stepSize: 5
                            value: LockSettingsService.faceBatteryThreshold
                            showToolTip: false; iconText: "󰂃"; scrollEnabled: false
                            onUserMoved:    function(v) { LockSettingsService.faceBatteryThreshold = Math.round(v) }
                            onUserReleased: function(v) { LockSettingsService.faceBatteryThreshold = Math.round(v) }
                        }
                    }

                    SwitchOption {
                        title:       root.tr("فتح القفل بالبصمة", "Fingerprint Authentication")
                        description: root.tr("تفعيل مستشعر البصمة بالتوازي مع كلمة المرور والوجه", "Enable PAM fingerprint authentication alongside password")
                        icon:        "󰈷"
                        checked:     LockSettingsService.fingerprintEnabled
                        onToggled:   function(v) { LockSettingsService.fingerprintEnabled = v }
                    }
                }

                ContentCard {
                    cardTitle: root.tr("بطاقة كلمة المرور ولوحة PIN", "Password & PIN Bouncer")
                    cardSubtitle: root.tr("سلوك بطاقة الإدخال والحركات التعبيرية", "Input card behavior and expressive typing feedback")
                    cardIcon: "pin"
                    collapsible: true

                    SwitchOption {
                        title:       root.tr("فتح لوحة أرقام PIN تلقائياً", "Auto-Open PIN Keypad")
                        description: root.tr("إظهار لوحة المفاتيح الرقمية مباشرة عند الانتقال لبطاقة الإدخال", "Expand on-screen numeric PIN pad automatically when bouncer opens")
                        icon:        "󰇄"
                        checked:     LockSettingsService.autoOpenKeypad
                        onToggled:   function(v) { LockSettingsService.autoOpenKeypad = v }
                    }

                    SwitchOption {
                        title:       root.tr("مؤشرات الكتابة التعبيرية", "Expressive Typing Shapes")
                        description: root.tr("عرض الأشكال الهندسية المتحركة أثناء كتابة كلمة المرور", "Show morphing M3 shapes while typing password")
                        icon:        "󰛩"
                        checked:     LockSettingsService.expressiveShapes
                        onToggled:   function(v) { LockSettingsService.expressiveShapes = v }
                    }

                    SwitchOption {
                        title:       root.tr("اهتزاز البطاقة عند خطأ كلمة المرور", "Shake Bouncer on Wrong Password")
                        description: root.tr("تفعيل حركة اهتزاز تفاعلية عند إدخال كلمة مرور غير صحيحة", "Play horizontal shake animation when authentication fails")
                        icon:        "󰗖"
                        checked:     LockSettingsService.shakeOnError
                        onToggled:   function(v) { LockSettingsService.shakeOnError = v }
                    }
                }

                // =============================================================
                // 4) الويدجتات والخصوصية
                // =============================================================
                SectionHeader {
                    id: widgetsSecHeader
                    icon: "widgets"
                    title: root.tr("الويدجتات والخصوصية", "Widgets & Privacy")
                    accent: Theme.m3_secondary
                }

                ContentCard {
                    cardTitle: root.tr("توقيع شاشة القفل والترحيب", "Owner Note & Greeting")
                    cardIcon: "edit_note"
                    accentColor: Theme.m3_secondary
                    collapsible: true

                    SwitchOption {
                        title:       root.tr("إظهار نص ترحيبي أو توقيع مخصص", "Show Custom Lockscreen Note")
                        description: root.tr("عرض عبارة ترحيبية أو معلومات تواصل للطوارئ أسفل الساعة", "Display a custom greeting or owner contact note under Smartspace")
                        icon:        "󰦨"
                        checked:     LockSettingsService.showGreeting
                        onToggled:   function(v) { LockSettingsService.showGreeting = v }
                    }

                    Rectangle {
                        visible: LockSettingsService.showGreeting
                        Layout.fillWidth: true
                        Layout.leftMargin: 4
                        Layout.rightMargin: 4
                        height: 46
                        radius: 15
                        color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.65)
                        border.color: greetInput.activeFocus ? Theme.m3_secondary : Qt.alpha(Theme.m3_outlineVariant, 0.4)
                        border.width: greetInput.activeFocus ? 2 : 1

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 12
                            anchors.rightMargin: 12
                            spacing: 8
                            MaterialSymbol { icon: "edit"; size: 17; color: Theme.m3_secondary }
                            TextInput {
                                id: greetInput
                                Layout.fillWidth: true
                                verticalAlignment: TextInput.AlignVCenter
                                color: Theme.m3_onSurface
                                font.pixelSize: 12
                                text: LockSettingsService.customGreeting
                                clip: true
                                onTextChanged: LockSettingsService.customGreeting = text
                                Text {
                                    visible: greetInput.text.length === 0
                                    text: root.tr("اكتب عبارة ترحيبية أو اسمك هنا...", "Type custom greeting or owner note...")
                                    color: Qt.alpha(Theme.m3_onSurfaceVariant, 0.55)
                                    font.pixelSize: 12
                                    anchors.verticalCenter: parent.verticalCenter
                                }
                            }
                        }
                    }
                }

                ContentCard {
                    cardTitle: root.tr("إشعارات شاشة القفل", "Lockscreen Notifications")
                    cardIcon: "notifications_active"
                    accentColor: Theme.m3_secondary
                    collapsible: true

                    SwitchOption {
                        title:       root.tr("إظهار لوحة الإشعارات", "Show Notifications Panel")
                        description: root.tr("عرض قائمة الإشعارات التفاعلية القابلة للسحب على شاشة القفل", "Display swipeable notification cards on the lockscreen")
                        icon:        "󰂚"
                        checked:     LockSettingsService.showNotifications
                        onToggled:   function(v) { LockSettingsService.showNotifications = v }
                    }

                    OptionsOption {
                        title:   root.tr("موقع لوحة الإشعارات", "Notification Panel Alignment")
                        icon:    "󰤼"
                        enabled: LockSettingsService.showNotifications
                        options: [
                            root.tr("يمين الشاشة", "Right Side"),
                            root.tr("يسار الشاشة", "Left Side")
                        ]
                        values:  ["right", "left"]
                        current: LockSettingsService.notifSide
                        onPicked: function(v) { LockSettingsService.notifSide = v }
                    }

                    SwitchOption {
                        title:       root.tr("إخفاء محتوى الإشعارات الحساس", "Hide Sensitive Notification Content")
                        description: root.tr("إخفاء نص الرسائل ورموز التحقق (OTP) حتى يتم فتح القفل", "Mask notification text and OTP codes until unlocked")
                        icon:        "󰈉"
                        checked:     LockSettingsService.hideNotifContent
                        enabled:     LockSettingsService.showNotifications
                        onToggled:   function(v) { LockSettingsService.hideNotifContent = v }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true; Layout.leftMargin: 4; Layout.rightMargin: 4; spacing: 6
                        opacity: LockSettingsService.showNotifications ? 1.0 : 0.4
                        Behavior on opacity { NumberAnimation { duration: 200 } }

                        RowLayout {
                            Layout.fillWidth: true
                            MaterialSymbol { icon: "layers"; size: 16; color: Theme.m3_secondary }
                            Text {
                                text: root.tr("الحد الأقصى للإشعارات المعروضة", "Max Visible Notification Cards")
                                font.pixelSize: 13; color: Theme.m3_onSurface; Layout.fillWidth: true
                            }
                            Text {
                                text: root.digits(LockSettingsService.maxNotifs)
                                font.pixelSize: 12; font.weight: Font.Bold; color: Theme.m3_secondary
                            }
                        }
                        StyleSlider {
                            Layout.fillWidth: true
                            size: "s"
                            from: 2; to: 8; stepSize: 1
                            value: LockSettingsService.maxNotifs
                            enabled: LockSettingsService.showNotifications
                            showToolTip: false; iconText: "󰉹"; scrollEnabled: false
                            onUserMoved:    function(v) { LockSettingsService.maxNotifs = Math.round(v) }
                            onUserReleased: function(v) { LockSettingsService.maxNotifs = Math.round(v) }
                        }
                    }
                }

                ContentCard {
                    cardTitle: root.tr("المعلومات الذكية (Smartspace) والوسائط", "Smartspace & Media")
                    cardIcon: "music_note"
                    accentColor: Theme.m3_secondary
                    collapsible: true

                    SwitchOption {
                        title:       root.tr("بطاقة الطقس", "Weather Pill")
                        description: root.tr("إظهار درجة الحرارة وحالة الطقس الحالية أسفل الساعة", "Display current temperature and weather condition under clock")
                        icon:        "󰖙"
                        checked:     LockSettingsService.showWeather
                        onToggled:   function(v) { LockSettingsService.showWeather = v }
                    }

                    Rectangle {
                        visible: LockSettingsService.showWeather
                        Layout.fillWidth: true
                        Layout.leftMargin: 4
                        Layout.rightMargin: 4
                        height: 46
                        radius: 15
                        color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.65)
                        border.color: cityInput.activeFocus ? Theme.m3_secondary : Qt.alpha(Theme.m3_outlineVariant, 0.4)
                        border.width: cityInput.activeFocus ? 2 : 1

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 12
                            anchors.rightMargin: 12
                            spacing: 8
                            MaterialSymbol { icon: "location_on"; size: 17; color: Theme.m3_secondary }
                            Text {
                                text: root.tr("المدينة:", "City:")
                                font.pixelSize: 12
                                font.weight: Font.Bold
                                color: Theme.m3_onSurfaceVariant
                            }
                            TextInput {
                                id: cityInput
                                Layout.fillWidth: true
                                verticalAlignment: TextInput.AlignVCenter
                                color: Theme.m3_onSurface
                                font.pixelSize: 12
                                font.weight: Font.Bold
                                text: LockSettingsService.weatherCity || "Rabigh"
                                clip: true
                                onEditingFinished: LockSettingsService.weatherCity = text.trim() || "Rabigh"
                            }
                        }
                    }

                    SwitchOption {
                        title:       root.tr("كبسولة الصلاة القادمة والإقامة", "Next Prayer & Iqamah Pill")
                        description: root.tr("إظهار موعد الصلاة القادمة والعد التنازلي للإقامة", "Show upcoming prayer time and live Iqamah countdown")
                        icon:        "󰥔"
                        checked:     LockSettingsService.showPrayer
                        onToggled:   function(v) { LockSettingsService.showPrayer = v }
                    }

                    SwitchOption {
                        title:       root.tr("شارة الوقت المتبقي للصلاة", "Prayer Countdown Badge")
                        description: root.tr("إظهار شارة الوقت المتبقي للصلاة القادمة أسفل شريط Smartspace", "Display remaining time badge below Smartspace pills")
                        icon:        "󰔟"
                        enabled:     LockSettingsService.showPrayer
                        checked:     LockSettingsService.showPrayerRem
                        onToggled:   function(v) { LockSettingsService.showPrayerRem = v }
                    }

                    SwitchOption {
                        title:       root.tr("مشغل الوسائط التفاعلي", "Interactive Media Player")
                        description: root.tr("عرض غلاف الألبوم وشريط التقدم الموجي وأزرار التحكم", "Show album art, wave progress bar, and playback controls")
                        icon:        "󰎈"
                        checked:     LockSettingsService.showMedia
                        onToggled:   function(v) { LockSettingsService.showMedia = v }
                    }

                    SwitchOption {
                        title:       root.tr("خلفية ضبابية من غلاف الألبوم", "Blurred Album Art Backdrop")
                        description: root.tr("تلوين خلفية بطاقة المشغل بضبابية غلاف الألبوم الحالي", "Fill media card background with blurred album artwork")
                        icon:        "󰸉"
                        enabled:     LockSettingsService.showMedia
                        checked:     LockSettingsService.mediaBlurBg
                        onToggled:   function(v) { LockSettingsService.mediaBlurBg = v }
                    }

                    SwitchOption {
                        title:       root.tr("شريط التقدم الموجي للموسيقى", "Wave Media Progress Bar")
                        description: root.tr("إظهار شريط التقدم الموجي التفاعلي أسفل أزرار التشغيل", "Show interactive wavy seek bar inside media player widget")
                        icon:        "󰞌"
                        enabled:     LockSettingsService.showMedia
                        checked:     LockSettingsService.mediaWaveProgress
                        onToggled:   function(v) { LockSettingsService.mediaWaveProgress = v }
                    }
                }

                // =============================================================
                // 5) عناصر التحكم والطاقة (AOD)
                // =============================================================
                SectionHeader {
                    id: powerSecHeader
                    icon: "power_settings_new"
                    title: root.tr("عناصر التحكم والشاشة الدائمة (AOD)", "Controls & Always-On Display")
                }

                ContentCard {
                    cardTitle: root.tr("شريط الحالة وأزرار الطاقة", "Status Bar & Power Actions")
                    cardIcon: "tune"

                    SwitchOption {
                        title:       root.tr("كبسولة المستخدم والشبكة", "User & Network Status Pill")
                        description: root.tr("إظهار اسم المستخدم واسم الشبكة في أعلى يسار الشاشة", "Show username and connected network pill in top bar")
                        icon:        "󰀄"
                        checked:     LockSettingsService.showUserPill
                        onToggled:   function(v) { LockSettingsService.showUserPill = v }
                    }

                    SwitchOption {
                        title:       root.tr("التحكم في الصوت وتخطيط لوحة المفاتيح", "Volume & Keyboard Layout Pills")
                        description: root.tr("إظهار كبسولة مستوى الصوت وزر تبديل اللغة في الشريط العلوي", "Show volume control and keyboard layout switcher in top bar")
                        icon:        "󰕾"
                        checked:     LockSettingsService.showTopControls
                        onToggled:   function(v) { LockSettingsService.showTopControls = v }
                    }

                    SwitchOption {
                        title:       root.tr("أزرار الطاقة السريعة", "Quick Power Menu")
                        description: root.tr("السماح بالسكون وإعادة التشغيل وإيقاف التشغيل من شاشة القفل", "Allow sleep, reboot, and power off actions from bottom sheet")
                        icon:        "󰐥"
                        checked:     LockSettingsService.showPowerMenu
                        onToggled:   function(v) { LockSettingsService.showPowerMenu = v }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true; Layout.leftMargin: 4; Layout.rightMargin: 4; spacing: 6
                        RowLayout {
                            Layout.fillWidth: true
                            MaterialSymbol { icon: "timer"; size: 16; color: Theme.m3_primary }
                            Text {
                                text: root.tr("مهلة العودة للساعة عند الخمول", "Bouncer Auto-Collapse Timeout")
                                font.pixelSize: 13; color: Theme.m3_onSurface; Layout.fillWidth: true
                            }
                            Text {
                                text: root.digits(LockSettingsService.bouncerTimeout) + "s"
                                font.pixelSize: 12; font.weight: Font.Bold; color: Theme.m3_primary
                            }
                        }
                        StyleSlider {
                            Layout.fillWidth: true
                            size: "s"
                            from: 10; to: 60; stepSize: 5
                            value: LockSettingsService.bouncerTimeout
                            showToolTip: false; iconText: "󰔟"; scrollEnabled: false
                            onUserMoved:    function(v) { LockSettingsService.bouncerTimeout = Math.round(v) }
                            onUserReleased: function(v) { LockSettingsService.bouncerTimeout = Math.round(v) }
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true; Layout.leftMargin: 4; Layout.rightMargin: 4; spacing: 6
                        RowLayout {
                            Layout.fillWidth: true
                            MaterialSymbol { icon: "bedtime"; size: 16; color: Theme.m3_primary }
                            Text {
                                text: root.tr("مهلة الإخفات التلقائي (AOD)", "Ambient Dimming (AOD) Timeout")
                                font.pixelSize: 13; color: Theme.m3_onSurface; Layout.fillWidth: true
                            }
                            Text {
                                text: root.digits(LockSettingsService.aodTimeout) + "s"
                                font.pixelSize: 12; font.weight: Font.Bold; color: Theme.m3_primary
                            }
                        }
                        StyleSlider {
                            Layout.fillWidth: true
                            size: "s"
                            from: 30; to: 300; stepSize: 15
                            value: LockSettingsService.aodTimeout
                            showToolTip: false; iconText: "󰖔"; scrollEnabled: false
                            onUserMoved:    function(v) { LockSettingsService.aodTimeout = Math.round(v) }
                            onUserReleased: function(v) { LockSettingsService.aodTimeout = Math.round(v) }
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true; Layout.leftMargin: 4; Layout.rightMargin: 4; spacing: 6
                        RowLayout {
                            Layout.fillWidth: true
                            MaterialSymbol { icon: "contrast"; size: 16; color: Theme.m3_primary }
                            Text {
                                text: root.tr("شدة إخفات الشاشة في وضع AOD", "AOD Dimming Darkness")
                                font.pixelSize: 13; color: Theme.m3_onSurface; Layout.fillWidth: true
                            }
                            Text {
                                text: Math.round(LockSettingsService.aodDimOpacity * 100) + "%"
                                font.pixelSize: 12; font.weight: Font.Bold; color: Theme.m3_primary
                            }
                        }
                        StyleSlider {
                            Layout.fillWidth: true
                            size: "s"
                            from: 25; to: 85; stepSize: 5
                            value: LockSettingsService.aodDimOpacity * 100
                            showToolTip: false; iconText: "󰃠"; scrollEnabled: false
                            onUserMoved:    function(v) { LockSettingsService.aodDimOpacity = Number((v / 100).toFixed(2)) }
                            onUserReleased: function(v) { LockSettingsService.aodDimOpacity = Number((v / 100).toFixed(2)) }
                        }
                    }

                    // أزرار الإجراءات السفلية (استعادة الافتراضي + تجربة القفل)
                    RowLayout {
                        Layout.fillWidth: true
                        Layout.leftMargin: 4
                        Layout.rightMargin: 4
                        Layout.topMargin: 8
                        spacing: 10

                        Rectangle {
                            Layout.fillWidth: true
                            height: 46
                            radius: resetMouse.containsPress ? 12 : 23
                            color: resetMouse.containsMouse
                                   ? Qt.alpha(Theme.m3_error, 0.16)
                                   : Qt.alpha(Theme.m3_error, 0.08)
                            border.color: Qt.alpha(Theme.m3_error, resetMouse.containsMouse ? 0.45 : 0.22)
                            border.width: 1
                            scale: resetMouse.containsPress ? 0.96 : 1.0

                            Behavior on color  { ColorAnimation { duration: 150 } }
                            Behavior on radius { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                            Behavior on scale  { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }

                            RowLayout {
                                anchors.centerIn: parent
                                spacing: 8
                                MaterialSymbol { icon: "restart_alt"; size: 18; iconWeight: 600; color: Theme.m3_error }
                                Text {
                                    text: root.tr("استعادة الافتراضي", "Reset Defaults")
                                    font.pixelSize: 12
                                    font.weight: Font.Bold
                                    color: Theme.m3_error
                                }
                            }

                            MouseArea {
                                id: resetMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: LockSettingsService.resetToDefaults()
                            }
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            height: 46
                            radius: testBottomMouse.containsPress ? 12 : 23
                            color: testBottomMouse.containsMouse ? Theme.m3_primary : Theme.m3_primaryContainer
                            border.color: Qt.alpha(Theme.m3_primary, 0.4)
                            border.width: 1
                            scale: testBottomMouse.containsPress ? 0.96 : 1.0

                            Behavior on color  { ColorAnimation { duration: 150 } }
                            Behavior on radius { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                            Behavior on scale  { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }

                            RowLayout {
                                anchors.centerIn: parent
                                spacing: 8
                                MaterialSymbol {
                                    icon: "lock"
                                    size: 18
                                    filled: true
                                    color: testBottomMouse.containsMouse ? Theme.m3_onPrimary : Theme.m3_onPrimaryContainer
                                }
                                Text {
                                    text: root.tr("اختبار شاشة القفل", "Preview Lockscreen")
                                    font.pixelSize: 12
                                    font.weight: Font.Bold
                                    color: testBottomMouse.containsMouse ? Theme.m3_onPrimary : Theme.m3_onPrimaryContainer
                                }
                            }

                            MouseArea {
                                id: testBottomMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: Quickshell.execDetached(["qs", "ipc", "call", "lockscreen", "lock"])
                            }
                        }
                    }
                }

                Item { height: 22 }
            }
        }
    }
}