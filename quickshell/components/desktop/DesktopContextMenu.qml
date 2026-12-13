// DesktopContextMenu.qml

import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import qs.components.Settings
import qs.components.desktop.components
import qs.modules
import qs.services
import qs.themes

Item {
    id: root

    // ── خصائص مطلوبة من المستدعي ─────────────────────────────────
    required property var hostPanel // PanelWindow المضيف (لأجل الأبعاد وربط الودجات)
    required property var editState // كائن حالة تعديل الودجات المشترك
    required property var iconsLayer // مرجع طبقة أيقونات سطح المكتب (تم تغيير الاسم لتجنب التضارب)

    // ── دالة الفتح العامة ─────────────────────────────────────────
    function openAt(px, py) {
        contextMenu.openAt(px, py)
    }

    // ── حالة موحّدة لأي قائمة/قائمة فرعية مفتوحة (لتحكم تركيز الكيبورد) ──
    readonly property bool isAnySubmenuOpen:
        contextMenu.opened || widgetsSubmenu.opened || addAppSubmenu.opened ||
        iconSizeSubmenu.opened || iconSortSubmenu.opened || alignSubmenu.opened ||
        newItemSubmenu.opened

    // ── دوال إجراءات القائمة ─────────────────────────────────────
    QtObject {
        id: menuActions

        function arrangeWidgetsAutomatically() {
            const spacing = 24
            const cols = Math.max(1, Math.floor(root.hostPanel.width / 540))
            let col = 0
            let rowHeight = 0
            let cursorX = spacing
            let cursorY = spacing

            for (let i = 0; i < root.editState.widgets.length; ++i) {
                const w = root.editState.widgets[i]
                if (!w || !w.visible) continue

                w.x = cursorX
                w.y = cursorY

                rowHeight = Math.max(rowHeight, w.height)
                cursorX += w.width + spacing
                col++

                if (col >= cols) {
                    col = 0
                    cursorX = spacing
                    cursorY += rowHeight + spacing
                    rowHeight = 0
                }
            }
        }

        function changeWallpaper() {
            settingsPopupLoader.active = true
            settingsPopupLoader.item.open(3)
        }

        signal desktopSettingsRequested()

        function openDesktopSettings() {
            desktopSettingsRequested()
        }

        function reloadShell() {
            
            Quickshell.reload(false)
        }

        function refreshDesktop() {
            // تحديث الأيقونات والملفات
            if (root.iconsLayer) {
                root.iconsLayer.refreshDesktop()
                root.iconsLayer.scanDesktopFolder()

            }
            // الخروج من وضع التحرير
            root.editState.exitAllWidgets()
        }
    }

    // ── ربط طلب فتح إعدادات سطح المكتب بلوحة SettingsPopup الفعلية ──
    LazyLoader {
        id: settingsPopupLoader
        active: false

        SettingsPopup {
            id: settingsPopupInstance
        }
    }

    Connections {
        target: menuActions
        function onDesktopSettingsRequested() {
            settingsPopupLoader.active = true
            settingsPopupLoader.item.open(13)
        }
    }

    // ── معالجة اختيار مجلد/ملف موجود مسبقًا لإضافته كاختصار على سطح المكتب ──
    Process {
        id: pickPathProcess
        command: ["sh", "-c",
            "p=$(zenity --file-selection --title='اختر مجلدًا أو ملفًا' 2>/dev/null); " +
            "[ -z \"$p\" ] && exit 0; " +
            "if [ -d \"$p\" ]; then echo \"DIR|$p\"; else echo \"FILE|$p\"; fi"
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                const out = this.text.trim()
                if (!out) return
                const idx = out.indexOf("|")
                const kind = out.substring(0, idx)
                const path = out.substring(idx + 1)
                root.iconsLayer.addExistingPath(path, kind === "DIR")
            }
        }
    }

    // ══════════════════════════════════════════════════════════
    // القائمة السياقية بتصميم Material 3 Expressive الموحّد (M3Popup)
    // ══════════════════════════════════════════════════════════
    M3Popup {
        id: contextMenu
        parent: root.hostPanel.contentItem
        width: 360

        property real menuHeight: menuColumn.implicitHeight + 16

        property real lastOpenX: 0
        property real lastOpenY: 0

        function openAt(px, py) {
            lastOpenX = px
            lastOpenY = py
            let fx = px
            let fy = py
            if (fx + width > root.hostPanel.width) fx = root.hostPanel.width - width - 12
            if (fy + menuHeight > root.hostPanel.height) fy = root.hostPanel.height - menuHeight - 12
            x = fx
            y = fy
            open()
        }

        contentItem: Column {
            id: menuColumn
            width: contextMenu.width
            topPadding: 8
            bottomPadding: 8
            spacing: 2

            M3MenuItem {
                text: "لصق"
                iconGlyph: "content_paste"
                visible: root.iconsLayer.hasAnyClipboardContent()
                onClicked: {
                    root.iconsLayer.pasteUnified(contextMenu.lastOpenX, contextMenu.lastOpenY)
                    contextMenu.close()
                }
            }

            M3MenuItem {
                text: "تحديث سطح المكتب"
                iconGlyph: "refresh"
                onClicked: {
                    menuActions.refreshDesktop()
                    contextMenu.close()
                }
            }

            M3MenuItem {
                text: "ترتيب الودجات تلقائياً"
                iconGlyph: "auto_awesome_mosaic"
                onClicked: {
                    menuActions.arrangeWidgetsAutomatically()
                    contextMenu.close()
                }
            }

            M3MenuItem {
                text: "ترتيب أيقونات سطح المكتب"
                iconGlyph: "grid_view"
                hasSubmenu: true
                onClicked: {
                    iconSortSubmenu.openBesides(this)
                }
            }

            M3MenuItem {
                text: "محاذاة أيقونات سطح المكتب"
                iconGlyph: "format_align_center"
                hasSubmenu: true
                onClicked: {
                    alignSubmenu.openBesides(this)
                }
            }

            M3MenuItem {
                text: "حجم أيقونات سطح المكتب"
                iconGlyph: "photo_size_select_large"
                hasSubmenu: true
                onClicked: {
                    iconSizeSubmenu.openBesides(this)
                }
            }

            M3MenuDivider {}

            M3MenuItem {
                text: "إظهار/إخفاء الودجات"
                iconGlyph: "widgets"
                hasSubmenu: true
                onClicked: {
                    widgetsSubmenu.openBesides(this)
                }
            }

            M3MenuItem {
                text: "إضافة تطبيق لسطح المكتب"
                iconGlyph: "add_box"
                hasSubmenu: true
                onClicked: {
                    addAppSubmenu.openBesides(this)
                }
            }

            M3MenuItem {
                text: "جديد"
                iconGlyph: "add_circle"
                hasSubmenu: true
                onClicked: {
                    newItemSubmenu.openBesides(this)
                }
            }

            // العنصر الذي كان يختفي، تم إصلاح المرجع الخاص به
            M3MenuItem {
                text: root.iconsLayer.iconsVisible ? "إخفاء أيقونات سطح المكتب" : "إظهار أيقونات سطح المكتب"
                iconGlyph: root.iconsLayer.iconsVisible ? "visibility_off" : "visibility"
                onClicked: {
                    root.iconsLayer.toggleIconsVisibility()
                    contextMenu.close()
                }
            }

            M3MenuItem {
                text: "تغيير الخلفية"
                iconGlyph: "wallpaper"
                onClicked: {
                    menuActions.changeWallpaper()
                    contextMenu.close()
                }
            }

            M3MenuDivider {}

            M3MenuItem {
                text: "إعدادات سطح المكتب"
                iconGlyph: "settings"
                onClicked: {
                    menuActions.openDesktopSettings()
                    contextMenu.close()
                }
            }

            M3MenuItem {
                text: "إعادة تحميل Quickshell"
                iconGlyph: "restart_alt"
                destructive: true
                onClicked: {
                    menuActions.reloadShell()
                    contextMenu.close()
                }
            }
        }
    }

    // ── قائمة فرعية لتفعيل/تعطيل الودجات ─────────────────────
    M3Popup {
        id: widgetsSubmenu
        parent: root.hostPanel.contentItem
        width: 360

        readonly property real maxAllowedHeight: root.hostPanel.height - 24
        readonly property real naturalHeight: subMenuColumn.implicitHeight + 16
        height: Math.min(naturalHeight, maxAllowedHeight)

        function openBesides(anchorItem) {
            x = contextMenu.x + contextMenu.width + 4
            let fy = contextMenu.y
            if (fy + height > root.hostPanel.height) fy = root.hostPanel.height - height - 12
            y = Math.max(12, fy)
            open()
        }

        contentItem: Flickable {
            id: subMenuFlickable
            implicitWidth: widgetsSubmenu.width
            implicitHeight: widgetsSubmenu.height
            contentWidth: width
            contentHeight: subMenuColumn.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            Column {
                id: subMenuColumn
                width: subMenuFlickable.width
                topPadding: 8
                bottomPadding: 8
                spacing: 2

                M3MenuToggleItem {
                    text: "الساعة"
                    isChecked: SettingsManager.desktopClockEnabled
                    onToggleRequested: SettingsManager.desktopClockEnabled = !SettingsManager.desktopClockEnabled
                }

                M3MenuToggleItem {
                    text: "الطقس"
                    isChecked: SettingsManager.desktopWeatherEnabled
                    onToggleRequested: SettingsManager.desktopWeatherEnabled = !SettingsManager.desktopWeatherEnabled
                }

                M3MenuToggleItem {
                    text: "التقويم"
                    isChecked: SettingsManager.desktopCalendarEnabled
                    onToggleRequested: SettingsManager.desktopCalendarEnabled = !SettingsManager.desktopCalendarEnabled
                }

                M3MenuToggleItem {
                    text: "التقويم الهجري"
                    isChecked: SettingsManager.desktopHijriCalendarEnabled
                    onToggleRequested: SettingsManager.desktopHijriCalendarEnabled = !SettingsManager.desktopHijriCalendarEnabled
                }

                M3MenuToggleItem {
                    text: "الموسيقى"
                    isChecked: SettingsManager.desktopMusicEnabled
                    onToggleRequested: SettingsManager.desktopMusicEnabled = !SettingsManager.desktopMusicEnabled
                }

                M3MenuToggleItem {
                    text: "مواقيت الصلاة"
                    isChecked: SettingsManager.desktopPrayerTimesEnabled
                    onToggleRequested: SettingsManager.desktopPrayerTimesEnabled = !SettingsManager.desktopPrayerTimesEnabled
                }

                M3MenuToggleItem {
                    text: "مراقب النظام"
                    isChecked: SettingsManager.desktopSystemMonitorEnabled
                    onToggleRequested: SettingsManager.desktopSystemMonitorEnabled = !SettingsManager.desktopSystemMonitorEnabled
                }

                M3MenuToggleItem {
                    text: "البطارية"
                    isChecked: SettingsManager.desktopBatteryEnabled
                    onToggleRequested: SettingsManager.desktopBatteryEnabled = !SettingsManager.desktopBatteryEnabled
                }

                M3MenuDivider {}

                M3MenuToggleItem {
                    text: "الساعة الرقمية V2"
                    isChecked: SettingsManager.desktopDigitalClockV2Enabled
                    onToggleRequested: SettingsManager.desktopDigitalClockV2Enabled = !SettingsManager.desktopDigitalClockV2Enabled
                }

                M3MenuToggleItem {
                    text: "الساعة السويسرية"
                    isChecked: SettingsManager.desktopSwissClockEnabled
                    onToggleRequested: SettingsManager.desktopSwissClockEnabled = !SettingsManager.desktopSwissClockEnabled
                }

                M3MenuToggleItem {
                    text: "الساعة السويسرية V2"
                    isChecked: SettingsManager.desktopSwissClockV2Enabled
                    onToggleRequested: SettingsManager.desktopSwissClockV2Enabled = !SettingsManager.desktopSwissClockV2Enabled
                }

                M3MenuDivider {}

                M3MenuToggleItem {
                    text: "الطقس V2"
                    isChecked: SettingsManager.desktopWeatherV2Enabled
                    onToggleRequested: SettingsManager.desktopWeatherV2Enabled = !SettingsManager.desktopWeatherV2Enabled
                }

                M3MenuToggleItem {
                    text: "الطقس V3"
                    isChecked: SettingsManager.desktopWeatherV3Enabled
                    onToggleRequested: SettingsManager.desktopWeatherV3Enabled = !SettingsManager.desktopWeatherV3Enabled
                }

                M3MenuToggleItem {
                    text: "الطقس V4"
                    isChecked: SettingsManager.desktopWeatherV4Enabled
                    onToggleRequested: SettingsManager.desktopWeatherV4Enabled = !SettingsManager.desktopWeatherV4Enabled
                }

                M3MenuToggleItem {
                    text: "الطقس المصغّر"
                    isChecked: SettingsManager.desktopWeatherWidgetCompactEnabled
                    onToggleRequested: SettingsManager.desktopWeatherWidgetCompactEnabled = !SettingsManager.desktopWeatherWidgetCompactEnabled
                }

                M3MenuDivider {}

                M3MenuToggleItem {
                    text: "الموسيقى الدائرية"
                    isChecked: SettingsManager.desktopMusicWidgetCircularEnabled
                    onToggleRequested: SettingsManager.desktopMusicWidgetCircularEnabled = !SettingsManager.desktopMusicWidgetCircularEnabled
                }

                M3MenuToggleItem {
                    text: "مشغّل الفينيل"
                    isChecked: SettingsManager.desktopVinylMusicWidgetEnabled
                    onToggleRequested: SettingsManager.desktopVinylMusicWidgetEnabled = !SettingsManager.desktopVinylMusicWidgetEnabled
                }

                M3MenuToggleItem {
                    text: " مجلد التطبيقات"
                    isChecked: SettingsManager.desktopAppFolderWidgetEnabled
                    onToggleRequested: SettingsManager.desktopAppFolderWidgetEnabled = !SettingsManager.desktopAppFolderWidgetEnabled
                }
            }

            ScrollBar.vertical: ScrollBar {
                policy: ScrollBar.AsNeeded
            }
        }
    }

    // ══════════════════════════════════════════════════════════
    // قائمة فرعية: إضافة تطبيق من فهرس النظام لسطح المكتب
    // ══════════════════════════════════════════════════════════
    M3Popup {
        id: addAppSubmenu
        parent: root.hostPanel.contentItem
        width: 360

        readonly property real maxAllowedHeight: root.hostPanel.height - 24
        height: Math.min(480, maxAllowedHeight)

        // ★ يصبح true عند أول فتح فعلي فقط، ويبقى true بعدها (لا حاجة لإعادة
        //   البناء في كل مرة يُفتح فيها، فقط أول مرة تُبنى القائمة كسولاً)
        property bool everOpened: false

        function openBesides(anchorItem) {
            x = contextMenu.x + contextMenu.width + 4
            let fy = contextMenu.y
            if (fy + height > root.hostPanel.height) fy = root.hostPanel.height - height - 12
            y = Math.max(12, fy)
            appSearchField.text = ""
            everOpened = true
            open()
        }

        contentItem: Column {
            id: addAppColumn
            width: addAppSubmenu.width
            topPadding: 16
            bottomPadding: 12
            spacing: 16

            Text {
                text: "إضافة تطبيق لسطح المكتب"
                color: Theme.m3_primary
                font.pixelSize: 16
                font.weight: Font.DemiBold
                leftPadding: 18
                rightPadding: 18
            }

            TextField {
                id: appSearchField
                width: parent.width - 32
                anchors.horizontalCenter: parent.horizontalCenter
                placeholderText: "بحث عن تطبيق..."
                placeholderTextColor: Theme.m3_onSurfaceVariant
                color: Theme.m3_onSurface
                font.pixelSize: 14
                leftPadding: 20
                rightPadding: 20
                topPadding: 12
                bottomPadding: 12

                background: Rectangle {
                    radius: 24
                    color: Theme.m3_surfaceContainerHigh
                    border.width: appSearchField.activeFocus ? 2 : 0
                    border.color: Theme.m3_primary
                    Behavior on border.width {
                        NumberAnimation { duration: 150; easing.type: Easing.OutCubic }
                    }
                }
            }

            // ★ Loader كسول: القائمة نفسها (وكل أيقوناتها) لا تُبنى إطلاقاً
            //   حتى أول فتح فعلي لهذه القائمة الفرعية بالذات
            Loader {
                width: parent.width
                height: addAppSubmenu.height - appSearchField.height - 90
                active: addAppSubmenu.everOpened
                asynchronous: true

                sourceComponent: ListView {
                    id: appListView
                    clip: true
                    spacing: 4
                    boundsBehavior: Flickable.StopAtBounds

                    // ★ virtualization حقيقية: cacheBuffer يبني فقط عازلاً صغيراً
                    //   خارج الشاشة بدل كل التطبيقات دفعة واحدة
                    cacheBuffer: 400

                    model: {
                        const all = DesktopEntries.applications.values
                        const q = appSearchField.text.toLowerCase()
                        if (q.length === 0) return all
                        return all.filter(app => app.name && app.name.toLowerCase().includes(q))
                    }

                    delegate: Rectangle {
                        id: appRow
                        required property var modelData
                        width: appListView.width - 16
                        anchors.horizontalCenter: parent ? parent.horizontalCenter : undefined
                        height: 64
                        radius: 16

                        color: tapHandler.pressed ? Qt.alpha(Theme.m3_onSurface, 0.12) :
                            appHover.hovered ? Qt.alpha(Theme.m3_onSurface, 0.08) : "transparent"

                        Behavior on color {
                            ColorAnimation { duration: 120; easing.type: Easing.OutCubic }
                        }

                        HoverHandler { id: appHover }

                        Row {
                            anchors.fill: parent
                            anchors.leftMargin: 12
                            anchors.rightMargin: 16
                            spacing: 16

                            Rectangle {
                                width: 44
                                height: 44
                                radius: 14
                                color: Theme.m3_surfaceContainerHighest
                                anchors.verticalCenter: parent.verticalCenter

                                AdaptiveIcon {
                                    anchors.centerIn: parent
                                    size: 28
                                    iconItem: Image {
                                        fillMode: Image.PreserveAspectFit
                                        smooth: true
                                        asynchronous: true   // ★ صريحة الآن بدل الاعتماد على الافتراضي
                                        cache: true          // ★ يمنع إعادة تحميل نفس الأيقونة عند إعادة التمرير
                                        sourceSize.width: 28
                                        sourceSize.height: 28
                                        source: appRow.modelData.icon ? Quickshell.iconPath(appRow.modelData.icon, true) : ""
                                    }
                                }
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: appRow.modelData.name ?? ""
                                color: Theme.m3_onSurface
                                font.pixelSize: 15
                                font.weight: Font.Medium
                                elide: Text.ElideRight
                                width: appRow.width - 88
                            }
                        }

                        TapHandler {
                            id: tapHandler
                            gesturePolicy: TapHandler.WithinBounds
                            onTapped: {
                                root.iconsLayer.addAppById(appRow.modelData.id)
                                addAppSubmenu.close()
                                contextMenu.close()
                            }
                        }
                    }

                    ScrollBar.vertical: ScrollBar {
                        policy: ScrollBar.AsNeeded
                    }
                }
            }
        }
    }

    // ── قائمة فرعية للتحكم بحجم أيقونات سطح المكتب ─────────────────────
    M3Popup {
        id: iconSizeSubmenu
        parent: root.hostPanel.contentItem
        width: 360

        readonly property real naturalHeight: iconSizeColumn.implicitHeight + 16
        height: Math.min(naturalHeight, root.hostPanel.height - 24)

        function openBesides(anchorItem) {
            x = contextMenu.x + contextMenu.width + 4
            let fy = contextMenu.y
            if (fy + height > root.hostPanel.height) fy = root.hostPanel.height - height - 12
            y = Math.max(12, fy)
            open()
        }

        contentItem: Column {
            id: iconSizeColumn
            width: iconSizeSubmenu.width
            topPadding: 12
            bottomPadding: 12
            spacing: 10

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Math.round(root.iconsLayer.iconSize) + " px"
                color: Theme.m3_onSurface ?? "white"
                font.pixelSize: 13
            }

            StyleSlider {
                id: iconSizeSlider
                size: "xs"
                anchors.horizontalCenter: parent.horizontalCenter
                width: iconSizeColumn.width - 32
                stepMode: true
                steps: {
                    const list = []
                    for (let v = root.iconsLayer.minIconSize; v <= root.iconsLayer.maxIconSize; v += 8)
                        list.push(v)
                    return list
                }
                stepModeValue: root.iconsLayer.iconSize
                from: 64; to: 160
                showToolTip: false
                onUserMoved: (v) => root.iconsLayer.setIconSize(v)
            }

            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 12

                M3MenuItem {
                    text: "تصغير"
                    iconGlyph: "remove"
                    width: 110
                    onClicked: {
                        root.iconsLayer.decreaseIconSize()
                        iconSizeSlider.stepModeValue = root.iconsLayer.iconSize
                    }
                }

                M3MenuItem {
                    text: "تكبير"
                    iconGlyph: "add"
                    width: 110
                    onClicked: {
                        root.iconsLayer.increaseIconSize()
                        iconSizeSlider.stepModeValue = root.iconsLayer.iconSize
                    }
                }
            }
        }
    }

    // ── قائمة فرعية لطرق ترتيب أيقونات سطح المكتب ───────────────────────
    M3Popup {
        id: iconSortSubmenu
        parent: root.hostPanel.contentItem
        width: 240

        readonly property real naturalHeight: iconSortColumn.implicitHeight + 16
        height: Math.min(naturalHeight, root.hostPanel.height - 24)

        function openBesides(anchorItem) {
            x = contextMenu.x + contextMenu.width + 4
            let fy = contextMenu.y
            if (fy + height > root.hostPanel.height) fy = root.hostPanel.height - height - 12
            y = Math.max(12, fy)
            open()
        }

        contentItem: Column {
            id: iconSortColumn
            width: iconSortSubmenu.width
            topPadding: 8
            bottomPadding: 8
            spacing: 2

            M3MenuItem {
                text: "ترتيب تلقائي (شبكة)"
                iconGlyph: "grid_view"
                onClicked: {
                    root.iconsLayer.arrangeIconsAutomatically()
                    iconSortSubmenu.close()
                    contextMenu.close()
                }
            }

            M3MenuDivider {}

            M3MenuItem {
                text: "ترتيب حسب الاسم"
                iconGlyph: "sort_by_alpha"
                onClicked: {
                    root.iconsLayer.sortByName()
                    iconSortSubmenu.close()
                    contextMenu.close()
                }
            }

            M3MenuItem {
                text: "ترتيب حسب تاريخ الإضافة"
                iconGlyph: "schedule"
                onClicked: {
                    root.iconsLayer.sortByDateAdded()
                    iconSortSubmenu.close()
                    contextMenu.close()
                }
            }

            M3MenuItem {
                text: "ترتيب حسب تاريخ التعديل"
                iconGlyph: "update"
                onClicked: {
                    root.iconsLayer.sortByModifiedDate()
                    iconSortSubmenu.close()
                    contextMenu.close()
                }
            }

            M3MenuItem {
                text: "ترتيب حسب النوع"
                iconGlyph: "category"
                onClicked: {
                    root.iconsLayer.sortByType()
                    iconSortSubmenu.close()
                    contextMenu.close()
                }
            }

            M3MenuItem {
                text: "ترتيب حسب الحجم"
                iconGlyph: "sort"
                onClicked: {
                    root.iconsLayer.sortBySize()
                    iconSortSubmenu.close()
                    contextMenu.close()
                }
            }

            M3MenuItem {
                text: "ترتيب حسب لون الأيقونة"
                iconGlyph: "palette"
                onClicked: {
                    root.iconsLayer.sortByColor()
                    iconSortSubmenu.close()
                    contextMenu.close()
                }
            }
        }
    }

    // ══════════════════════════════════════════════════════════
    // ── قائمة فرعية لخيارات محاذاة أيقونات سطح المكتب ──
    // ══════════════════════════════════════════════════════════
    
    M3Popup {
        id: alignSubmenu
        parent: root.hostPanel.contentItem
        width: 240

        readonly property real naturalHeight: alignColumn.implicitHeight + 16
        height: Math.min(naturalHeight, root.hostPanel.height - 24)

        function openBesides(anchorItem) {
            x = contextMenu.x + contextMenu.width + 4
            let fy = contextMenu.y
            if (fy + height > root.hostPanel.height) fy = root.hostPanel.height - height - 12
            y = Math.max(12, fy)
            open()
        }

        contentItem: Column {
            id: alignColumn
            width: alignSubmenu.width
            topPadding: 8
            bottomPadding: 8
            spacing: 2

            M3MenuItem {
                text: "محاذاة لليمين"
                iconGlyph: root.iconsLayer.currentAlignSide === "right" ? "check" : "format_align_right"
                onClicked: {
                    root.iconsLayer.alignIconsToRight()
                    alignSubmenu.close()
                    contextMenu.close()
                }
            }

            M3MenuItem {
                text: "محاذاة لليسار"
                iconGlyph: root.iconsLayer.currentAlignSide === "left" ? "check" : "format_align_left"
                onClicked: {
                    root.iconsLayer.alignIconsToLeft()
                    alignSubmenu.close()
                    contextMenu.close()
                }
            }
        }
    }

    // ══════════════════════════════════════════════════════════
    // ── قائمة فرعية لخيارات "جديد" (مجلد/ملف/إضافة موجود) ──
    // ══════════════════════════════════════════════════════════
    M3Popup {
        id: newItemSubmenu
        parent: root.hostPanel.contentItem
        width: 260

        readonly property real naturalHeight: newItemColumn.implicitHeight + 16
        height: Math.min(naturalHeight, root.hostPanel.height - 24)

        function openBesides(anchorItem) {
            x = contextMenu.x + contextMenu.width + 4
            let fy = contextMenu.y
            if (fy + height > root.hostPanel.height) fy = root.hostPanel.height - height - 12
            y = Math.max(12, fy)
            open()
        }

        contentItem: Column {
            id: newItemColumn
            width: newItemSubmenu.width
            topPadding: 8
            bottomPadding: 8
            spacing: 2

            M3MenuItem {
                text: "مجلد جديد"
                iconGlyph: "create_new_folder"
                onClicked: {
                    root.iconsLayer.createNewFolder()
                    newItemSubmenu.close()
                    contextMenu.close()
                }
            }

            M3MenuItem {
                text: "ملف نصي جديد"
                iconGlyph: "note_add"
                onClicked: {
                    root.iconsLayer.createNewFile()
                    newItemSubmenu.close()
                    contextMenu.close()
                }
            }

            M3MenuDivider {}

            M3MenuItem {
                text: "إضافة مجلد/ملف موجود..."
                iconGlyph: "drive_file_move"
                onClicked: {
                    pickPathProcess.running = true
                    newItemSubmenu.close()
                    contextMenu.close()
                }
            }
        }
    }
}