// InstalledAppsTab.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import qs.themes 1.0
import qs.services
import qs.modules
import qs.components.Settings
import qs.components.Settings.AppManager.Modules

Item {
    id: root

    // ══════════════════════════════════════════════════════════
    // ── التخزين الدائم لتفضيلات هذا التبويب فقط ──
    // ══════════════════════════════════════════════════════════
    FileView {
        id: prefsFile
        path: Quickshell.env("HOME") + "/.config/quickshell/apps_tab_prefs.json"
        watchChanges: true
        onFileChanged: reload()
        onAdapterUpdated: writeAdapter()

        JsonAdapter {
            id: appPrefs
            property bool   isGridView:     true
            property string sortMode:       "name"
            property string activeCategory: "all"
            property var    favoriteApps:   []
            property var    recentApps:     []
            property var    pinnedApps:     []
            property bool   compactMode:    false
            property bool   showStats:      true
            property int    gridColumns:    5
            property string activeTab:      "all"
            property bool   showHiddenApps: false
        }
    }

    property alias isGridView:     appPrefs.isGridView
    property alias sortMode:       appPrefs.sortMode
    property alias activeCategory: appPrefs.activeCategory
    property alias favoriteApps:   appPrefs.favoriteApps
    property alias recentApps:     appPrefs.recentApps
    property alias pinnedApps:     appPrefs.pinnedApps
    property alias compactMode:    appPrefs.compactMode
    property alias showStats:      appPrefs.showStats
    property alias gridColumns:    appPrefs.gridColumns
    property alias activeTab:      appPrefs.activeTab
    property alias showHiddenApps: appPrefs.showHiddenApps

    property string searchText:       ""
    property var    selectedApp:      null
    property bool   _showContextMenu: false
    property real   _contextMenuX:    0
    property real   _contextMenuY:    0
    property var    _contextApp:      null
    property string _contextAppId:    ""

    readonly property var _allApps: DesktopEntries.applications.values
    property string preferredTerminal: "kitty"

    property var _iconPathCache: ({})
    function resolveIconPath(iconName) {
        if (!iconName) return Quickshell.iconPath("application-x-executable", true)
        if (_iconPathCache[iconName] !== undefined) return _iconPathCache[iconName]
        const p = Quickshell.iconPath(iconName, "application-x-executable")
        _iconPathCache[iconName] = p
        return p
    }

    function categoryLabel(cat) {
        const m = {
            "all": "الكل", "AudioVideo": "وسائط", "Audio": "صوت", "Video": "فيديو",
            "Graphics": "رسوميات", "Office": "مكتب", "Development": "تطوير",
            "Game": "ألعاب", "Network": "شبكة", "System": "نظام", "Utility": "أدوات",
            "Education": "تعليم", "Science": "علوم", "Settings": "إعدادات"
        }
        return m[cat] || cat
    }

    function categoryMaterialIcon(cat) {
        const m = {
            "all": "apps", "AudioVideo": "movie", "Audio": "headphones", "Video": "videocam",
            "Graphics": "palette", "Office": "description", "Development": "terminal", "Game": "sports_esports",
            "Network": "language", "System": "memory", "Utility": "build", "Education": "school",
            "Science": "science", "Settings": "settings"
        }
        return m[cat] || "apps"
    }

    function categoryIcon(cat) {
        const m = {
            "all": "󰀻", "AudioVideo": "󰝚", "Audio": "󰕾", "Video": "󰕧",
            "Graphics": "󰸬", "Office": "󰈙", "Development": "󰅩", "Game": "󰊖",
            "Network": "󰛳", "System": "󰒔", "Utility": "󰇅", "Education": "󰑴",
            "Science": "󰖪", "Settings": "󰒓"
        }
        return m[cat] || "󰀻"
    }

    readonly property var _favSet: new Set(favoriteApps)
    readonly property var _pinSet: new Set(pinnedApps)
    readonly property var _recSet: new Set(recentApps)

    function isFavorite(id) { return root._favSet.has(id) }
    function isPinned(id)   { return root._pinSet.has(id) }
    function isRecent(id)   { return root._recSet.has(id) }

    function toggleFavorite(id) {
        let a = [...favoriteApps]
        const i = a.indexOf(id)
        if (i === -1) a.push(id); else a.splice(i, 1)
        favoriteApps = a
    }
    function togglePin(id) {
        let a = [...pinnedApps]
        const i = a.indexOf(id)
        if (i === -1) a.unshift(id); else a.splice(i, 1)
        pinnedApps = a
    }

    function launchApp(app) {
        let r = [...recentApps]
        const id = app.id || app.name
        const i = r.indexOf(id)
        if (i !== -1) r.splice(i, 1)
        r.unshift(id)
        if (r.length > 20) r = r.slice(0, 20)
        recentApps = r

        LauncherUsageStore.bump(id)

        if (app.runInTerminal) {
            Quickshell.execDetached({ command: [preferredTerminal, "-e", ...app.command], workingDirectory: app.workingDirectory })
        } else {
            app.execute()
        }
    }

    readonly property var allCategories: {
        const s = new Set()
        s.add("all")
        const apps = root._allApps
        for (let i = 0; i < apps.length; i++) {
            const c = apps[i].categories
            if (c && c.length > 0) s.add(c[0])
        }
        return Array.from(s).slice(0, 12)
    }

    Timer {
        id: searchDebounceTimer
        interval: 150
        repeat: false
        property string pendingText: ""
        onTriggered: root.searchText = pendingText
    }

    readonly property var filteredApps: {
        const q = searchText.trim().toLowerCase()
        const apps = root._allApps
        let list = []

        const isFavTab = activeTab === "favorites"
        const isRecTab = activeTab === "recent"
        const isPinTab = activeTab === "pinned"
        const isCatActive = activeCategory !== "all"
        const isSearchActive = q !== ""

        const favSet = root._favSet
        const pinSet = root._pinSet
        const recSet = root._recSet

        for (let i = 0; i < apps.length; i++) {
            const a = apps[i]
            if (!showHiddenApps && a.noDisplay) continue
            const id = a.id || a.name

            if (isFavTab && !favSet.has(id)) continue
            if (isRecTab && !recSet.has(id)) continue
            if (isPinTab && !pinSet.has(id)) continue
            if (isCatActive && (!a.categories || a.categories[0] !== activeCategory)) continue

            if (isSearchActive) {
                const nameMatch = a.name && a.name.toLowerCase().includes(q)
                const genMatch = !nameMatch && a.genericName && a.genericName.toLowerCase().includes(q)
                const commentMatch = !nameMatch && !genMatch && a.comment && a.comment.toLowerCase().includes(q)
                if (!nameMatch && !genMatch && !commentMatch) continue
            }
            list.push(a)
        }

        let recentMap = {}
        if (sortMode === "recent") {
            const rApps = recentApps
            for (let i = 0; i < rApps.length; i++) {
                recentMap[rApps[i]] = i
            }
        }

        list.sort((a, b) => {
            const aId = a.id || a.name
            const bId = b.id || b.name
            const aPin = pinSet.has(aId) ? 0 : 1
            const bPin = pinSet.has(bId) ? 0 : 1
            if (aPin !== bPin) return aPin - bPin

            if (sortMode === "category") {
                const c = (a.categories?.[0] || "").localeCompare(b.categories?.[0] || "")
                if (c !== 0) return c
                return a.name.localeCompare(b.name)
            }
            if (sortMode === "recent") {
                const ia = recentMap[aId] !== undefined ? recentMap[aId] : -1
                const ib = recentMap[bId] !== undefined ? recentMap[bId] : -1
                if (ia === -1 && ib === -1) return a.name.localeCompare(b.name)
                if (ia === -1) return 1
                if (ib === -1) return -1
                return ia - ib
            }
            return a.name.localeCompare(b.name)
        })
        return list
    }

    readonly property int totalApps:     root._allApps.length
    readonly property int favoriteCount: favoriteApps.length
    readonly property int recentCount:   recentApps.length
    readonly property int pinnedCount:   pinnedApps.length

    readonly property var statsModel: [
        { tabId: "all",       icon: "apps",    label: "التطبيقات", value: root.totalApps,     bg: Theme.m3_primaryContainer,   fg: Theme.m3_onPrimaryContainer,   accent: Theme.m3_primary   },
        { tabId: "favorites", icon: "star",    label: "المفضلة",   value: root.favoriteCount, bg: Theme.m3_tertiaryContainer,  fg: Theme.m3_onTertiaryContainer,  accent: Theme.m3_tertiary  },
        { tabId: "recent",    icon: "history", label: "الأخيرة",   value: root.recentCount,   bg: Theme.m3_secondaryContainer, fg: Theme.m3_onSecondaryContainer, accent: Theme.m3_secondary },
        { tabId: "pinned",    icon: "keep",    label: "المثبتة",   value: root.pinnedCount,   bg: Theme.m3_errorContainer,     fg: Theme.m3_onErrorContainer,     accent: Theme.m3_error     }
    ]

    readonly property var tabsModel: [
        { id: "all",       icon: "apps",    label: "الكل"   },
        { id: "pinned",    icon: "keep",    label: "مثبتة"  },
        { id: "favorites", icon: "star",    label: "مفضلة"  },
        { id: "recent",    icon: "history", label: "أخيرة"  }
    ]

    readonly property int activeTabIndex: {
        for (let i = 0; i < tabsModel.length; i++) {
            if (tabsModel[i].id === root.activeTab) return i
        }
        return 0
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 8
        clip: true

        // ══════════════════════════════════════════════════════
        // 1) بطاقات الإحصائيات التعبيرية (بمحاذاة المحتوى داخل ContentCard)
        // ══════════════════════════════════════════════════════
        ContentCard {
            cardTitle: ""
            Layout.fillWidth: true
            visible: root.showStats

            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: 2
                Layout.rightMargin: 2
                spacing: 8

                Repeater {
                    model: root.statsModel
                    delegate: Rectangle {
                        id: statCard
                        required property var modelData
                        readonly property bool isSelected: root.activeTab === modelData.tabId

                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        height: 76
                        radius: statMouse.pressed ? 16 : (isSelected ? 24 : 20)
                        color: isSelected
                               ? modelData.bg
                               : (statMouse.containsMouse
                                  ? Qt.alpha(modelData.bg, 0.62)
                                  : Qt.alpha(modelData.bg, 0.38))
                        border.color: isSelected
                                      ? modelData.accent
                                      : Qt.alpha(modelData.accent, 0.22)
                        border.width: isSelected ? 1.5 : 1
                        scale: statMouse.pressed ? 0.95 : 1.0

                        Behavior on color        { ColorAnimation  { duration: 200; easing.type: Easing.OutCubic } }
                        Behavior on border.color { ColorAnimation  { duration: 200 } }
                        Behavior on radius       { NumberAnimation { duration: 220; easing.type: Easing.OutBack } }
                        Behavior on scale        { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                        Rectangle {
                            width: parent.width * 0.65
                            height: 1
                            anchors.top: parent.top
                            anchors.topMargin: 1
                            anchors.horizontalCenter: parent.horizontalCenter
                            color: Qt.alpha("white", 0.18)
                            radius: 1
                        }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 12
                            anchors.rightMargin: 12
                            spacing: 10

                            Rectangle {
                                width: 38
                                height: 38
                                radius: isSelected ? 14 : 19
                                color: isSelected
                                       ? Qt.alpha(modelData.fg, 0.14)
                                       : Qt.alpha(modelData.accent, 0.16)
                                Behavior on radius { NumberAnimation { duration: 220; easing.type: Easing.OutBack } }

                                MaterialSymbol {
                                    anchors.centerIn: parent
                                    icon: modelData.icon
                                    size: 20
                                    filled: isSelected
                                    iconWeight: isSelected ? 600 : 400
                                    color: modelData.fg
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 1

                                Text {
                                    text: modelData.value
                                    font.pixelSize: 20
                                    font.weight: Font.Black
                                    color: modelData.fg
                                    elide: Text.ElideRight
                                }

                                Text {
                                    text: modelData.label
                                    font.pixelSize: 11
                                    font.weight: isSelected ? Font.Bold : Font.Medium
                                    color: Qt.alpha(modelData.fg, 0.85)
                                    elide: Text.ElideRight
                                }
                            }
                        }

                        MouseArea {
                            id: statMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.activeTab = modelData.tabId
                        }
                    }
                }
            }
        }

        // ══════════════════════════════════════════════════════
        // 2) لوحة التحكم والبحث والتصفية (Control & Filter Card)
        // ══════════════════════════════════════════════════════
        ContentCard {
            cardTitle: ""
            Layout.fillWidth: true
            contentSpacing: 12

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 12

                // ── مبدّل التبويبات الكبسولي المتحرك ──
                Rectangle {
                    id: segTrack
                    Layout.fillWidth: true
                    height: 46
                    radius: 23
                    color: Qt.alpha(Theme.m3_surfaceContainerHigh, 0.65)
                    border.color: Qt.alpha(Theme.m3_outlineVariant, 0.3)
                    border.width: 1

                    Rectangle {
                        id: segPill
                        readonly property real slotW: (segTrack.width - 8) / root.tabsModel.length
                        x: 4 + root.activeTabIndex * slotW
                        y: 4
                        width: slotW
                        height: segTrack.height - 8
                        radius: height / 2
                        color: Theme.m3_secondaryContainer
                        border.color: Qt.alpha(Theme.m3_secondary, 0.35)
                        border.width: 1

                        Behavior on x {
                            NumberAnimation { duration: 280; easing.type: Easing.OutBack; easing.overshoot: 1.05 }
                        }
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 4
                        spacing: 0

                        Repeater {
                            model: root.tabsModel
                            delegate: Item {
                                required property var modelData
                                readonly property bool sel: root.activeTab === modelData.id

                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                scale: segM.pressed ? 0.94 : 1.0
                                Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                                RowLayout {
                                    anchors.centerIn: parent
                                    spacing: 6

                                    MaterialSymbol {
                                        icon: sel ? "check_circle" : modelData.icon
                                        size: 16
                                        filled: sel
                                        iconWeight: sel ? 600 : 400
                                        color: sel ? Theme.m3_onSecondaryContainer : Theme.m3_onSurfaceVariant
                                    }

                                    Text {
                                        text: modelData.label
                                        font.pixelSize: 12
                                        font.weight: sel ? Font.Black : Font.DemiBold
                                        color: sel ? Theme.m3_onSecondaryContainer : Theme.m3_onSurfaceVariant
                                        Behavior on color { ColorAnimation { duration: 180 } }
                                    }
                                }

                                MouseArea {
                                    id: segM
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.activeTab = modelData.id
                                }
                            }
                        }
                    }
                }

                // ── شريط البحث وأزرار العرض والفرز ──
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Rectangle {
                        Layout.fillWidth: true
                        height: 48
                        radius: searchFld.activeFocus ? 24 : 18
                        color: searchFld.activeFocus
                               ? Theme.m3_surfaceContainerLowest
                               : Theme.m3_surfaceContainerHigh
                        border.color: searchFld.activeFocus
                                      ? Theme.m3_primary
                                      : Qt.alpha(Theme.m3_outlineVariant, 0.25)
                        border.width: searchFld.activeFocus ? 2 : 1

                        Behavior on radius       { NumberAnimation { duration: 240; easing.type: Easing.OutBack } }
                        Behavior on color        { ColorAnimation  { duration: 200 } }
                        Behavior on border.color { ColorAnimation  { duration: 200 } }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 14
                            anchors.rightMargin: 10
                            spacing: 10

                            MaterialSymbol {
                                icon: "search"
                                size: 20
                                filled: searchFld.activeFocus
                                color: searchFld.activeFocus ? Theme.m3_primary : Theme.m3_onSurfaceVariant
                                scale: searchFld.activeFocus ? 1.12 : 1.0
                                Behavior on scale { NumberAnimation { duration: 240; easing.type: Easing.OutBack } }
                            }

                            TextInput {
                                id: searchFld
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                font.pixelSize: 14
                                font.weight: Font.Medium
                                color: Theme.m3_onSurface
                                clip: true
                                verticalAlignment: TextInput.AlignVCenter
                                onTextChanged: {
                                    searchDebounceTimer.pendingText = text
                                    searchDebounceTimer.restart()
                                }

                                Text {
                                    anchors.fill: parent
                                    text: "ابحث في التطبيقات بالاسم أو الوصف..."
                                    color: Qt.alpha(Theme.m3_onSurfaceVariant, 0.55)
                                    visible: !searchFld.text && !searchFld.activeFocus
                                    font: searchFld.font
                                    verticalAlignment: Text.AlignVCenter
                                    elide: Text.ElideRight
                                }
                            }

                            Rectangle {
                                width: 28; height: 28; radius: 14
                                color: clrM2.containsMouse
                                       ? Qt.alpha(Theme.m3_primary, 0.18)
                                       : Qt.alpha(Theme.m3_onSurface, 0.08)
                                visible: searchFld.text !== ""
                                scale: clrM2.pressed ? 0.88 : 1.0
                                Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutBack } }

                                MaterialSymbol {
                                    anchors.centerIn: parent
                                    icon: "close"
                                    size: 15
                                    color: Theme.m3_onSurfaceVariant
                                }

                                MouseArea {
                                    id: clrM2
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        searchFld.text = ""
                                        searchDebounceTimer.pendingText = ""
                                        root.searchText = ""
                                    }
                                }
                            }
                        }
                    }

                    PillBtn {
                        pbIcon:    root.sortMode === "name" ? "󰅪" : root.sortMode === "category" ? "󰒓" : "󱑃"
                        pbLabel:   root.sortMode === "name" ? "أبجدي" : root.sortMode === "category" ? "فئة" : "أخير"
                        pbColor:   Theme.m3_secondaryContainer
                        pbOnColor: Theme.m3_onSecondaryContainer
                        onTapped: {
                            const m = ["name", "category", "recent"]
                            root.sortMode = m[(m.indexOf(root.sortMode) + 1) % m.length]
                        }
                    }

                    PillBtn {
                        pbIcon:    root.isGridView ? "󰕰" : "󰒍"
                        pbLabel:   root.isGridView ? "شبكي" : "قائمة"
                        pbColor:   Theme.m3_primaryContainer
                        pbOnColor: Theme.m3_onPrimaryContainer
                        onTapped:  root.isGridView = !root.isGridView
                    }

                    PillBtn {
                        pbIcon:    "󰋁"
                        pbLabel:   root.gridColumns + ""
                        pbColor:   Theme.m3_tertiaryContainer
                        pbOnColor: Theme.m3_onTertiaryContainer
                        visible:   root.isGridView
                        onTapped:  root.gridColumns = root.gridColumns >= 8 ? 3 : root.gridColumns + 1
                    }

                    Rectangle {
                        width: 48; height: 48
                        radius: optM2.pressed ? 14 : 18
                        color: optM2.containsMouse
                               ? Theme.m3_surfaceContainerHighest
                               : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.78)
                        border.color: Qt.alpha(Theme.m3_outlineVariant, 0.25)
                        border.width: 1
                        scale: optM2.pressed ? 0.90 : (optM2.containsMouse ? 1.04 : 1.0)

                        Behavior on color  { ColorAnimation  { duration: 180 } }
                        Behavior on radius { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                        Behavior on scale  { NumberAnimation { duration: 220; easing.type: Easing.OutBack } }

                        MaterialSymbol {
                            anchors.centerIn: parent
                            icon: "tune"
                            size: 20
                            color: Theme.m3_onSurfaceVariant
                        }

                        MouseArea {
                            id: optM2
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                optionsPopupLoader.active = true
                                if (optionsPopupLoader.item) optionsPopupLoader.item.open()
                            }
                        }
                    }
                }

                // ── مكون VerticalOptions لاختيار الفئة ──
                VerticalOptions {
                    id: catOption
                    Layout.fillWidth: true
                    title: ""
                    icon: ""

                    options: root.allCategories.map(function(c) {
                        return root.categoryIcon(c) + "  " + root.categoryLabel(c)
                    })
                    values: root.allCategories

                    current: root.activeCategory

                    onPicked: function(value) {
                        root.activeCategory = value
                    }
                }

                // ── شريط الحالة والشارات النشطة ──
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    Rectangle {
                        height: 26; radius: 13
                        width: cntRow.implicitWidth + 18
                        color: Qt.alpha(Theme.m3_primaryContainer, 0.72)
                        RowLayout {
                            id: cntRow
                            anchors.centerIn: parent
                            spacing: 4
                            MaterialSymbol { icon: "apps"; size: 13; filled: true; color: Theme.m3_onPrimaryContainer }
                            Text {
                                text: root.filteredApps.length + " تطبيق"
                                font.pixelSize: 11
                                font.weight: Font.Bold
                                color: Theme.m3_onPrimaryContainer
                            }
                        }
                    }

                    Rectangle {
                        height: 26; radius: 13
                        width: acRow.implicitWidth + 18
                        color: Qt.alpha(Theme.m3_secondaryContainer, 0.75)
                        visible: root.activeCategory !== "all"

                        RowLayout {
                            id: acRow
                            anchors.centerIn: parent
                            spacing: 5
                            MaterialSymbol {
                                icon: root.categoryMaterialIcon(root.activeCategory)
                                size: 13
                                filled: true
                                color: Theme.m3_onSecondaryContainer
                            }
                            Text {
                                text: root.categoryLabel(root.activeCategory)
                                font.pixelSize: 11
                                font.weight: Font.Bold
                                color: Theme.m3_onSecondaryContainer
                            }
                            MaterialSymbol {
                                icon: "close"
                                size: 12
                                color: Theme.m3_onSecondaryContainer
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.activeCategory = "all"
                                }
                            }
                        }
                    }

                    Rectangle {
                        height: 26; radius: 13
                        width: hidRow.implicitWidth + 18
                        color: Qt.alpha(Theme.m3_errorContainer, 0.65)
                        visible: root.showHiddenApps

                        RowLayout {
                            id: hidRow
                            anchors.centerIn: parent
                            spacing: 4
                            MaterialSymbol { icon: "visibility"; size: 13; color: Theme.m3_onErrorContainer }
                            Text {
                                text: "مخفية مرئية"
                                font.pixelSize: 11
                                font.weight: Font.Bold
                                color: Theme.m3_onErrorContainer
                            }
                        }
                    }

                    Item { Layout.fillWidth: true }

                    Rectangle {
                        height: 26; radius: 13
                        width: stToggleRow.implicitWidth + 16
                        color: stToggleM.containsMouse ? Qt.alpha(Theme.m3_onSurface, 0.08) : "transparent"
                        Behavior on color { ColorAnimation { duration: 150 } }

                        RowLayout {
                            id: stToggleRow
                            anchors.centerIn: parent
                            spacing: 4
                            MaterialSymbol {
                                icon: root.showStats ? "expand_less" : "bar_chart"
                                size: 14
                                color: Theme.m3_onSurfaceVariant
                            }
                            Text {
                                text: root.showStats ? "إخفاء الإحصائيات" : "عرض الإحصائيات"
                                font.pixelSize: 11
                                font.weight: Font.Medium
                                color: Theme.m3_onSurfaceVariant
                            }
                        }

                        MouseArea {
                            id: stToggleM
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.showStats = !root.showStats
                        }
                    }
                }
            }
        }

        // ══════════════════════════════════════════════════════
        // 3) حاوية التطبيقات (Grid / List / Empty State)
        // ══════════════════════════════════════════════════════
        ContentCard {
            id: cardApps
            cardTitle: root.searchText !== ""    ? "نتائج \"" + root.searchText + "\""
                : root.activeTab === "favorites"  ? "المفضلة"
                : root.activeTab === "pinned"     ? "المثبتة"
                : root.activeTab === "recent"     ? "المفتوحة أخيراً"
                : root.activeCategory !== "all"   ? root.categoryLabel(root.activeCategory)
                : "جميع التطبيقات"
            cardIcon: root.searchText !== "" ? "search" : root.categoryMaterialIcon(root.activeCategory)
            cardBadge: root.filteredApps.length + ""
            Layout.fillWidth: true
            fillContent: true

            // ── 1. Loader for GridView ──
            Loader {
                Layout.fillWidth: true
                Layout.fillHeight: true
                active: root.isGridView && root.filteredApps.length > 0
                asynchronous: true
                visible: status === Loader.Ready && active
                sourceComponent: Component {
                    GridView {
                        id: appGrid
                        anchors.fill: parent
                        cellWidth:  Math.max(Math.floor(width / root.gridColumns), 72)
                        cellHeight: root.compactMode ? cellWidth + 26 : cellWidth + 46
                        clip: true
                        model: root.filteredApps
                        cacheBuffer: 120
                        displayMarginBeginning: 60
                        displayMarginEnd: 60

                        ScrollBar.vertical: ScrollBar {
                            policy: ScrollBar.AsNeeded
                            width: 5
                            contentItem: Rectangle {
                                radius: 2.5
                                color: Qt.alpha(Theme.m3_primary, 0.32)
                            }
                        }
                        add: Transition {
                            SequentialAnimation {
                                PauseAnimation { duration: Math.min(index * 6, 180) }
                                ParallelAnimation {
                                    NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 240; easing.type: Easing.OutCubic }
                                    NumberAnimation { property: "scale"; from: 0.82; to: 1; duration: 280; easing.type: Easing.OutBack }
                                }
                            }
                        }
                        delegate: GridAppCard {
                            required property DesktopEntry modelData
                            required property int index
                            appData:     modelData
                            cardCellW:   appGrid.cellWidth
                            cardCellH:   appGrid.cellHeight
                            cardCompact: root.compactMode
                            cardFav:     root.isFavorite(modelData.id || modelData.name)
                            cardPin:     root.isPinned(modelData.id || modelData.name)
                            onLaunched:         root.launchApp(modelData)
                            onFavToggled:       root.toggleFavorite(modelData.id || modelData.name)
                            onPinToggled:       root.togglePin(modelData.id || modelData.name)
                            onDetailsRequested: root.selectedApp = modelData
                            onRightClicked: (mx, my) => {
                                const p = mapToItem(root, mx, my)
                                root._contextAppId    = modelData.id || modelData.name
                                root._contextApp      = modelData
                                root._contextMenuX    = p.x
                                root._contextMenuY    = p.y
                                ctxMenuLoader.active  = true
                                root._showContextMenu = true
                            }
                        }
                    }
                }
            }

            // ── 2. Loader for SegmentedList (List View) ──
            Loader {
                Layout.fillWidth: true
                Layout.fillHeight: true
                height: 520
                active: !root.isGridView && root.filteredApps.length > 0
                asynchronous: true
                visible: status === Loader.Ready && active
                sourceComponent: Component {
                    SegmentedList {
                        id: appList
                        anchors.fill: parent
                        itemHeight: 68
                        model: root.filteredApps

                        // تمييز التطبيقات المثبتة بلون خفيف
                        customColorFn: function(item, idx, hovered) {
                            if (!item) return null
                            const id = item.id || item.name
                            if (root.isPinned(id))
                                return hovered ? Qt.alpha(Theme.m3_primaryContainer, 0.42) : Qt.alpha(Theme.m3_primaryContainer, 0.24)
                            return null
                        }

                        customBorderFn: function(item, idx, hovered) {
                            if (!item) return null
                            const id = item.id || item.name
                            if (root.isPinned(id))
                                return Qt.alpha(Theme.m3_primary, 0.32)
                            return null
                        }

                        itemContent: Component {
                            ListRow {
                                property var  itemData
                                property int  itemIndex
                                property bool isSelected

                                lrAppData: itemData
                                lrIndex:   itemIndex
                                lrFav:     itemData ? root.isFavorite(itemData.id || itemData.name) : false
                                lrPin:     itemData ? root.isPinned(itemData.id || itemData.name)   : false
                                lrRec:     itemData ? root.isRecent(itemData.id || itemData.name)   : false

                                onLaunched:         if (itemData) root.launchApp(itemData)
                                onFavToggled:       if (itemData) root.toggleFavorite(itemData.id || itemData.name)
                                onPinToggled:       if (itemData) root.togglePin(itemData.id || itemData.name)
                                onDetailsRequested: if (itemData) root.selectedApp = itemData
                                onRightClicked: (mx, my) => {
                                    if (!itemData) return
                                    const p = mapToItem(root, mx, my)
                                    root._contextAppId    = itemData.id || itemData.name
                                    root._contextApp      = itemData
                                    root._contextMenuX    = p.x
                                    root._contextMenuY    = p.y
                                    ctxMenuLoader.active  = true
                                    root._showContextMenu = true
                                }
                            }
                        }
                    }
                }
            }

            // ── 3. Loader for Expressive Empty State ──
            Loader {
                Layout.fillWidth: true
                Layout.topMargin: 44
                Layout.bottomMargin: 44
                active: root.filteredApps.length === 0
                visible: active
                sourceComponent: Component {
                    ColumnLayout {
                        spacing: 14

                        Item {
                            Layout.alignment: Qt.AlignHCenter
                            width: 100; height: 100

                            Rectangle {
                                anchors.fill: parent
                                radius: 50
                                color: Qt.alpha(Theme.m3_primaryContainer, 0.25)
                            }
                            Rectangle {
                                anchors.fill: parent
                                anchors.margins: 11
                                radius: 39
                                color: Qt.alpha(Theme.m3_primaryContainer, 0.45)
                            }
                            Rectangle {
                                anchors.fill: parent
                                anchors.margins: 22
                                radius: 24
                                color: Theme.m3_primaryContainer

                                MaterialSymbol {
                                    anchors.centerIn: parent
                                    icon: root.activeTab === "favorites" ? "star"
                                        : root.activeTab === "pinned"    ? "keep"
                                        : root.activeTab === "recent"    ? "history" : "search_off"
                                    size: 28
                                    filled: true
                                    color: Theme.m3_onPrimaryContainer
                                }
                            }
                        }

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: root.activeTab === "favorites" ? "لا توجد تطبيقات مفضلة بعد"
                                : root.activeTab === "pinned"    ? "لا توجد تطبيقات مثبتة"
                                : root.activeTab === "recent"    ? "لم تُفتح أي تطبيقات مؤخراً"
                                : "لا توجد نتائج مطابقة"
                            font.pixelSize: 16
                            font.weight: Font.Black
                            color: Theme.m3_onSurface
                        }

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: root.activeTab === "favorites" ? "أضف تطبيقاتك المفضلة بالضغط على أيقونة النجمة أو من قائمة السياق"
                                : root.activeTab === "pinned"    ? "ثبّت تطبيقاً مهماً ليظهر في مقدمة القائمة دائماً"
                                : root.searchText !== ""
                                    ? "لم يُعثر على أي تطبيق يطابق \"" + root.searchText + "\""
                                    : "لا توجد تطبيقات متاحة ضمن هذه الفئة حالياً"
                            font.pixelSize: 12
                            font.weight: Font.Medium
                            color: Theme.m3_onSurfaceVariant
                            horizontalAlignment: Text.AlignHCenter
                        }

                        Rectangle {
                            Layout.alignment: Qt.AlignHCenter
                            Layout.topMargin: 4
                            height: 42
                            radius: cfM.pressed ? 14 : 21
                            width: clrRow.implicitWidth + 32
                            color: cfM.containsMouse ? Theme.m3_secondaryContainer : Qt.alpha(Theme.m3_secondaryContainer, 0.78)
                            border.color: Qt.alpha(Theme.m3_secondary, 0.35)
                            border.width: 1
                            scale: cfM.pressed ? 0.94 : 1.0
                            visible: root.searchText !== "" || root.activeCategory !== "all"

                            Behavior on color  { ColorAnimation  { duration: 180 } }
                            Behavior on radius { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                            Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                            RowLayout {
                                id: clrRow
                                anchors.centerIn: parent
                                spacing: 6
                                MaterialSymbol { icon: "filter_alt_off"; size: 17; filled: true; color: Theme.m3_onSecondaryContainer }
                                Text {
                                    text: "مسح جميع الفلاتر"
                                    font.pixelSize: 13
                                    font.weight: Font.Bold
                                    color: Theme.m3_onSecondaryContainer
                                }
                            }

                            MouseArea {
                                id: cfM
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    searchFld.text = ""
                                    searchDebounceTimer.pendingText = ""
                                    root.searchText = ""
                                    root.activeCategory = "all"
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // ══════════════════════════════════════════════════════════
    // 4) قائمة السياق العائمة (M3 Expressive Context Menu)
    // ══════════════════════════════════════════════════════════
    Loader {
        id: ctxMenuLoader
        anchors.fill: parent
        z: 98
        active: false

        sourceComponent: Component {
            Item {
                anchors.fill: parent

                MouseArea {
                    anchors.fill: parent
                    enabled: root._showContextMenu
                    visible: root._showContextMenu
                    onClicked: root._showContextMenu = false
                }

                Rectangle {
                    id: ctxMenu
                    visible: root._showContextMenu && root._contextApp !== null
                    x: Math.max(8, Math.min(root._contextMenuX, parent.width  - width  - 10))
                    y: Math.max(8, Math.min(root._contextMenuY, parent.height - height - 10))
                    width: 232
                    height: ctxContent.implicitHeight + 14
                    radius: 22
                    color: Theme.m3_surfaceContainerHigh
                    border.color: Qt.alpha(Theme.m3_outlineVariant, 0.35)
                    border.width: 1
                    opacity: visible ? 1 : 0
                    scale:   visible ? 1 : 0.86
                    transformOrigin: Item.TopLeft

                    Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                    Behavior on scale   { NumberAnimation { duration: 260; easing.type: Easing.OutBack; easing.overshoot: 1.18 } }

                    ColumnLayout {
                        id: ctxContent
                        anchors.top: parent.top
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.margins: 7
                        spacing: 3

                        Rectangle {
                            Layout.fillWidth: true
                            height: 54
                            radius: 16
                            color: Qt.alpha(Theme.m3_primaryContainer, 0.42)
                            border.color: Qt.alpha(Theme.m3_primary, 0.2)
                            border.width: 1

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 10
                                anchors.rightMargin: 12
                                spacing: 10

                                Rectangle {
                                    width: 38; height: 38; radius: 13
                                    color: Qt.alpha(Theme.m3_surfaceContainerLowest, 0.7)

                                    AdaptiveIcon {
                                        anchors.centerIn: parent
                                        size: 32
                                        iconScaleFactor: 0.74
                                        iconItem: ctxIconImg
                                    }

                                    Image {
                                        id: ctxIconImg
                                        visible: false
                                        width: 32; height: 32
                                        sourceSize.width: 32; sourceSize.height: 32
                                        source: root._contextApp ? root.resolveIconPath(root._contextApp.icon) : ""
                                        fillMode: Image.PreserveAspectFit
                                        smooth: true
                                        asynchronous: true
                                    }
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 1
                                    Text {
                                        Layout.fillWidth: true
                                        text: root._contextApp ? root._contextApp.name : ""
                                        font.pixelSize: 13
                                        font.weight: Font.Black
                                        color: Theme.m3_onSurface
                                        elide: Text.ElideRight
                                    }
                                    Text {
                                        text: root._contextApp && root._contextApp.categories && root._contextApp.categories.length > 0
                                              ? root.categoryLabel(root._contextApp.categories[0]) : ""
                                        font.pixelSize: 10
                                        font.weight: Font.Medium
                                        color: Theme.m3_onSurfaceVariant
                                        visible: text !== ""
                                    }
                                }
                            }
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            height: 1
                            color: Qt.alpha(Theme.m3_outlineVariant, 0.25)
                            Layout.topMargin: 2
                            Layout.bottomMargin: 2
                        }

                        Repeater {
                            model: [
                                { icon: "play_arrow", label: "تشغيل التطبيق", action: "launch",  accent: Theme.m3_primary   },
                                { icon: "star",       label: root._contextApp && root.isFavorite(root._contextAppId) ? "إزالة من المفضلة" : "إضافة للمفضلة", action: "fav", accent: Theme.m3_tertiary  },
                                { icon: "keep",       label: root._contextApp && root.isPinned(root._contextAppId)   ? "إلغاء التثبيت"   : "تثبيت في الأعلى", action: "pin", accent: Theme.m3_secondary },
                                { icon: "info",       label: "تفاصيل التطبيق", action: "details", accent: Theme.m3_onSurfaceVariant }
                            ]
                            delegate: Rectangle {
                                required property var modelData
                                Layout.fillWidth: true
                                height: 42
                                radius: mItm.pressed ? 11 : 14
                                color: mItm.containsMouse ? Qt.alpha(modelData.accent, 0.14) : "transparent"
                                scale: mItm.pressed ? 0.96 : 1.0

                                Behavior on color  { ColorAnimation  { duration: 130 } }
                                Behavior on radius { NumberAnimation { duration: 160 } }
                                Behavior on scale  { NumberAnimation { duration: 160; easing.type: Easing.OutBack } }

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 12
                                    anchors.rightMargin: 12
                                    spacing: 10

                                    MaterialSymbol {
                                        icon: modelData.icon
                                        size: 18
                                        filled: mItm.containsMouse
                                        color: mItm.containsMouse ? modelData.accent : Theme.m3_onSurfaceVariant
                                    }

                                    Text {
                                        text: modelData.label
                                        font.pixelSize: 13
                                        font.weight: mItm.containsMouse ? Font.Bold : Font.Medium
                                        color: Theme.m3_onSurface
                                        Layout.fillWidth: true
                                    }
                                }

                                MouseArea {
                                    id: mItm
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        root._showContextMenu = false
                                        if (!root._contextApp) return
                                        switch (modelData.action) {
                                            case "launch":  root.launchApp(root._contextApp); break
                                            case "fav":     root.toggleFavorite(root._contextAppId); break
                                            case "pin":     root.togglePin(root._contextAppId); break
                                            case "details": root.selectedApp = root._contextApp; break
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // ══════════════════════════════════════════════════════════
    // 5) Lazy Loader for Options Popup
    // ══════════════════════════════════════════════════════════
    Loader {
        id: optionsPopupLoader
        active: false

        sourceComponent: Component {
            OptionsPopup {
                x: root.width - width - 8
                y: 130

                showHiddenApps: root.showHiddenApps
                compactMode:    root.compactMode
                showStats:      root.showStats

                onToggleHidden:    root.showHiddenApps = !root.showHiddenApps
                onToggleCompact:   root.compactMode    = !root.compactMode
                onToggleStats:     root.showStats      = !root.showStats
                onClearRecents:    root.recentApps     = []
                onClearFavorites:  root.favoriteApps   = []
                onClearPins:       root.pinnedApps     = []
            }
        }
    }

    // ══════════════════════════════════════════════════════════
    // 6) APP DETAIL SHEET
    // ══════════════════════════════════════════════════════════
    Loader {
        anchors.fill: parent
        active: root.selectedApp !== null
        sourceComponent: Component {
            AppDetailSheetFullSc {
                app: root.selectedApp
                onClose: root.selectedApp = null
                onLaunchRequested: (app) => root.launchApp(app)
            }
        }
    }
}