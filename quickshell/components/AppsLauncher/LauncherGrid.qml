// LauncherGrid.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Widgets
import Quickshell.Io
import qs.themes 1.0
import qs.services
import qs.Config
import qs.modules
import qs.components.desktop
import qs.components.Settings

ColumnLayout {
    id: gridRoot
    spacing: 0
    anchors.fill: parent

    property bool isGridView: SettingsManager.launcherIsGridView
    property int columnCount: SettingsManager.launcherColumnCount
    property int columnCountV2: SettingsManager.launcherColumnCountV2
    property bool useV2Columns: false
    property bool showFrequent: SettingsManager.launcherShowFrequent
    property string sortMode: SettingsManager.launcherSortMode
    property int maxFrequent: SettingsManager.launcherMaxFrequent
    property bool showUsageBadge: SettingsManager.launcherShowUsageBadge
    property bool showAppDesc: SettingsManager.launcherShowAppDesc
    property int iconSize: SettingsManager.launcherIconSize
    property bool closeOnLaunch: SettingsManager.launcherCloseOnLaunch

    readonly property int activeColumnCount: useV2Columns ? columnCountV2 : columnCount

    onIsGridViewChanged: SettingsManager.launcherIsGridView = isGridView
    onColumnCountChanged: if (!useV2Columns) SettingsManager.launcherColumnCount = columnCount
    onColumnCountV2Changed: if (useV2Columns) SettingsManager.launcherColumnCountV2 = columnCountV2
    onShowFrequentChanged: SettingsManager.launcherShowFrequent = showFrequent
    onSortModeChanged: SettingsManager.launcherSortMode = sortMode

    property string _pendingExec: ""

    // ── تحسين: تجهيز قائمة التطبيقات مع البيانات النصية مسبقًا لتسريع البحث والفرز ──
    readonly property var _allApps: [...DesktopEntries.applications.values]

    // ── ذاكرة تخزين مؤقت لمسارات الأيقونات ──
    property var _iconPathCache: ({})
    readonly property string _fallbackIcon: Quickshell.iconPath("application-x-executable", true)

    function resolveIconPath(iconName) {
        if (!iconName) return _fallbackIcon
        const cached = _iconPathCache[iconName]
        if (cached !== undefined) return cached
        const p = Quickshell.iconPath(iconName, "application-x-executable")
        _iconPathCache[iconName] = p
        return p
    }

    signal closeRequested()

    function requestClose() {
        closeRequested()
        if (typeof launcherWindow !== "undefined" && launcherWindow)
            launcherWindow.visible = false
    }

    // ── تقليل زمن استجابة البحث إلى 60ms ليكون أسرع وأسلس ──
    property string _debouncedQuery: ""
    Timer {
        id: searchDebounce
        interval: 60
        onTriggered: gridRoot._debouncedQuery = searchInput.text.trim().toLowerCase()
    }

    Process {
        id: termLauncher
        command: ["kitty", "-e", gridRoot._pendingExec]
        running: false
        onExited: running = false
    }

    readonly property var tuiApps: [
        "btop", "htop", "bpytop", "nvim", "vim", "vi", "nano",
        "ranger", "yazi", "nnn", "lf", "cmus", "ncspot", "ncmpcpp",
        "lazygit", "lazydocker", "gitui", "tig", "top", "glances",
        "s-tui", "bandwhich", "bottom", "dust", "procs", "battop",
        "mc", "lynx", "w3m", "mutt", "neomutt", "aerc", "taskwarrior",
        "calcurse", "vifm", "felix", "joshuto"
    ]

    function launchEntry(entry) {
        var appId = (entry.id || "").toLowerCase()
        var appName = (entry.name || "").toLowerCase()
        var idBase = appId.replace(/\.desktop$/i, "").split("/").pop().trim()

        var needsTerm = tuiApps.indexOf(idBase) !== -1
            || tuiApps.indexOf(appName) !== -1

        if (needsTerm) {
            gridRoot._pendingExec = idBase
            termLauncher.running = true
        } else {
            entry.execute()
        }
    }

    TapHandler {
        target: null
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onTapped: (eventPoint) => {
            const pos = eventPoint.position
            const posInContainer = gridRoot.mapToItem(searchContainer, pos.x, pos.y)
            if (!searchContainer.contains(posInContainer)) {
                searchInput.focus = false
            }
        }
    }

    Item {
        Layout.fillWidth: true
        Layout.preferredHeight: 80
        Layout.leftMargin: Appearance.spacing.huge
        Layout.rightMargin: Appearance.spacing.huge
        Layout.topMargin: Appearance.spacing.huge

        RowLayout {
            anchors.fill: parent
            spacing: Appearance.spacing.normal

            Rectangle {
                id: searchContainer
                Layout.fillWidth: true
                height: 56
                radius: Appearance.rounding.full
                color: searchInput.activeFocus
                    ? Theme.m3_surfaceContainerHighest
                    : Theme.m3_surfaceContainerHigh
                border.color: searchInput.activeFocus
                    ? Theme.m3_primary
                    : Qt.alpha(Theme.m3_outline, 0.35)
                border.width: searchInput.activeFocus ? 2 : 1
                Behavior on color { Appearance.ColorDefault {} }
                Behavior on border.color { Appearance.ColorFast {} }
                scale: searchInput.activeFocus ? 1.015 : 1.0

                Behavior on scale {
                    NumberAnimation {
                        duration: Appearance.motion.fastSpatial.duration
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Appearance.motion.fastSpatial.curve
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    z: -1
                    onClicked: searchInput.forceActiveFocus()
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 20
                    anchors.rightMargin: 12
                    spacing: Appearance.spacing.normal

                    Text {
                        text: "󰍉"
                        font.pixelSize: Appearance.fontSize.extraLarge
                        color: searchInput.activeFocus ? Theme.m3_primary : Theme.m3_onSurfaceVariant
                        Behavior on color { Appearance.ColorFast {} }
                        scale: searchInput.activeFocus ? 1.15 : 1.0

                        Behavior on scale {
                            NumberAnimation {
                                duration: Appearance.motion.fastSpatial.duration
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: Appearance.motion.fastSpatial.curve
                            }
                        }
                    }

                    TextInput {
                        id: searchInput
                        Layout.fillWidth: true
                        color: Theme.m3_onSurface
                        font.pixelSize: Appearance.fontSize.large
                        font.weight: Font.Medium
                        verticalAlignment: TextInput.AlignVCenter
                        focus: false
                        selectByMouse: true
                        selectionColor: Qt.alpha(Theme.m3_primary, 0.35)

                        onTextChanged: {
                            if (text === "") {
                                searchDebounce.stop()
                                gridRoot._debouncedQuery = ""
                            } else {
                                searchDebounce.restart()
                            }
                        }

                        Keys.onEscapePressed: {
                            if (text !== "") text = ""
                            else gridRoot.requestClose()
                        }

                        Keys.onPressed: (event) => {
                            const v = viewLoader.item
                            if (!v) return
                            if (event.key === Qt.Key_Down) {
                                gridRoot.isGridView ? v.moveCurrentIndexDown() : v.incrementCurrentIndex()
                            } else if (event.key === Qt.Key_Up) {
                                gridRoot.isGridView ? v.moveCurrentIndexUp() : v.decrementCurrentIndex()
                            } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                                if (v.currentItem) v.currentItem.launch()
                            }
                        }

                        Text {
                            text: "ابحث في التطبيقات..."
                            visible: parent.text === ""
                            color: Qt.alpha(Theme.m3_onSurfaceVariant, 0.5)
                            anchors.verticalCenter: parent.verticalCenter
                            font.pixelSize: Appearance.fontSize.large
                        }
                    }

                    // ── زر مسح البحث (لمس: 40×40 بدل 32×32) ──
                    Rectangle {
                        width: 40
                        height: 40
                        radius: Appearance.rounding.full
                        color: (clearBtn.containsMouse || clearBtn.pressed)
                            ? Qt.alpha(Theme.m3_onSurface, 0.12)
                            : Qt.alpha(Theme.m3_onSurface, 0.07)
                        visible: searchInput.text !== ""
                        opacity: visible ? 1.0 : 0.0
                        Behavior on opacity { Appearance.NumberFast {} }
                        Behavior on color { Appearance.ColorFast {} }
                        scale: clearBtn.containsMouse ? 1.1 : 1.0

                        Behavior on scale {
                            NumberAnimation {
                                duration: Appearance.motion.fastSpatial.duration
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: Appearance.motion.fastSpatial.curve
                            }
                        }

                        Text {
                            anchors.centerIn: parent
                            text: "󰅖"
                            font.pixelSize: Appearance.fontSize.normal
                            color: Theme.m3_onSurfaceVariant
                        }

                        MouseArea {
                            id: clearBtn
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: searchInput.text = ""
                        }
                    }
                }
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        Layout.leftMargin: Appearance.spacing.huge + Appearance.spacing.large
        Layout.rightMargin: Appearance.spacing.huge + Appearance.spacing.large
        Layout.topMargin: Appearance.spacing.normal
        Layout.bottomMargin: Appearance.spacing.small
        spacing: Appearance.spacing.large
        visible: searchInput.text === ""

        Text {
            Layout.fillWidth: true
            text: (appsModel.values?.length ?? 0) + (searchInput.text !== "" ? " نتيجة" : " تطبيق")
            font.pixelSize: Appearance.fontSize.small
            font.weight: Font.Medium
            color: Qt.alpha(Theme.m3_onSurface, 0.4)
        }

        VerticalOptions {
            id: sortGroup
            title: ""
            icon: ""
            pillHeight: 40   // لمس: كان 34
            Layout.fillWidth: false
            Layout.preferredWidth: implicitWidth
            anchors.verticalCenter: parent.verticalCenter

            options: [
                "\uf15d أبجدي",
                "\uf201 الأكثر استخداماً",
                "\uf017 الأحدث"
            ]
            values: ["alpha", "usage", "recent"]
            current: gridRoot.sortMode

            onPicked: function(value) {
                gridRoot.sortMode = value
                SettingsManager.launcherSortMode = value
            }
        }

        // ── مفتاح تبديل العرض (لمس: 88×40 بدل 72×34) ──
        Rectangle {
            id: viewToggle
            width: 88
            height: 40
            radius: Appearance.rounding.full
            color: Theme.m3_secondaryContainer
            border.color: Qt.alpha(Theme.m3_outlineVariant, 0.25)
            border.width: 1

            Rectangle {
                id: _thumb
                width: 40
                height: 32
                anchors.verticalCenter: parent.verticalCenter
                x: gridRoot.isGridView ? 3 : parent.width - width - 3
                radius: height / 2
                color: Theme.m3_primary

                Behavior on radius {
                    NumberAnimation {
                        duration: Appearance.motion.fastSpatial.duration
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Appearance.motion.fastSpatial.curve
                    }
                }
                Behavior on x {
                    NumberAnimation {
                        duration: Appearance.motion.defaultSpatial.duration
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Appearance.motion.defaultSpatial.curve
                    }
                }
            }

            Row {
                anchors.fill: parent
                anchors.margins: 3
                spacing: 0

                Repeater {
                    model: [{ icon: "󰕰", grid: true }, { icon: "󰕲", grid: false }]
                    delegate: Item {
                        required property var modelData
                        width: 41
                        height: parent.height

                        Text {
                            anchors.centerIn: parent
                            text: modelData.icon
                            font.pixelSize: Appearance.fontSize.normal
                            color: (gridRoot.isGridView === modelData.grid)
                                ? Theme.m3_onPrimary
                                : Qt.alpha(Theme.m3_onSecondaryContainer, 0.6)
                            Behavior on color { Appearance.ColorFast {} }
                            scale: (gridRoot.isGridView === modelData.grid) ? 1.1 : 1.0

                            Behavior on scale {
                                NumberAnimation {
                                    duration: Appearance.motion.fastSpatial.duration
                                    easing.type: Easing.BezierSpline
                                    easing.bezierCurve: Appearance.motion.fastSpatial.curve
                                }
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                gridRoot.isGridView = modelData.grid
                                SettingsManager.launcherIsGridView = modelData.grid
                            }
                        }
                    }
                }
            }
        }

        Row {
            spacing: 2
            visible: gridRoot.isGridView
            opacity: gridRoot.isGridView ? 1.0 : 0.0
            Behavior on opacity { Appearance.NumberFast {} }

            Rectangle {
                width: colRow.implicitWidth + 8
                height: 42   // لمس: كان 34
                radius: Appearance.rounding.full
                color: Theme.m3_secondaryContainer
                border.color: Qt.alpha(Theme.m3_outlineVariant, 0.25)
                border.width: 1

                Row {
                    id: colRow
                    anchors.centerIn: parent
                    spacing: 2

                    Repeater {
                        model: [
                            { icon: "󰍴", delta: -1, enabled: gridRoot.activeColumnCount > 2 },
                            { icon: "", delta: 0, enabled: false },
                            { icon: "󰐕", delta: +1, enabled: gridRoot.activeColumnCount < 8 }
                        ]

                        delegate: Rectangle {
                            required property var modelData
                            width: 38    // لمس: كان 30
                            height: 38
                            radius: modelData.delta === 0
                                ? height / 2
                                : (_cm.pressed ? height * 0.28 : height / 2)

                            Behavior on radius {
                                NumberAnimation {
                                    duration: Appearance.motion.fastSpatial.duration
                                    easing.type: Easing.BezierSpline
                                    easing.bezierCurve: Appearance.motion.fastSpatial.curve
                                }
                            }

                            color: modelData.delta === 0
                                ? Theme.m3_primary
                                : (_cm.containsMouse || _cm.pressed)
                                    ? Qt.alpha(Theme.m3_secondaryContainer, 0.8)
                                    : "transparent"

                            Behavior on color { Appearance.ColorFast {} }

                            opacity: (modelData.delta !== 0 && !modelData.enabled) ? 0.3 : 1.0
                            Behavior on opacity { Appearance.NumberFast {} }

                            scale: _cm.pressed ? Appearance.pressScale : (_cm.containsMouse ? Appearance.hoverScale : 1.0)

                            Behavior on scale {
                                NumberAnimation {
                                    duration: Appearance.motion.fastSpatial.duration
                                    easing.type: Easing.BezierSpline
                                    easing.bezierCurve: Appearance.motion.fastSpatial.curve
                                }
                            }

                            Text {
                                anchors.centerIn: parent
                                text: modelData.delta === 0 ? gridRoot.activeColumnCount : modelData.icon
                                font.pixelSize: modelData.delta === 0 ? Appearance.fontSize.small : Appearance.fontSize.normal
                                font.weight: modelData.delta === 0 ? Font.Black : Font.Normal
                                color: modelData.delta === 0 ? Theme.m3_onPrimary : Theme.m3_onSurface
                            }

                            MouseArea {
                                id: _cm
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                enabled: modelData.delta !== 0 && parent.modelData.enabled

                                onClicked: {
                                    if (gridRoot.useV2Columns) {
                                        gridRoot.columnCountV2 += modelData.delta
                                        SettingsManager.launcherColumnCountV2 = gridRoot.columnCountV2
                                    } else {
                                        gridRoot.columnCount += modelData.delta
                                        SettingsManager.launcherColumnCount = gridRoot.columnCount
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    Rectangle {
        Layout.fillWidth: true
        Layout.leftMargin: Appearance.spacing.huge
        Layout.rightMargin: Appearance.spacing.huge
        height: 1
        color: Qt.alpha(Theme.m3_outlineVariant, 0.2)
        visible: searchInput.text === ""
    }

    RowLayout {
        Layout.fillWidth: true
        Layout.leftMargin: Appearance.spacing.huge + Appearance.spacing.large
        Layout.rightMargin: Appearance.spacing.huge + Appearance.spacing.large
        Layout.topMargin: Appearance.spacing.normal
        spacing: 0
        visible: searchInput.text === "" && _frequentRepeater.count > 0

        Text {
            Layout.fillWidth: true
            text: "الأكثر استخداماً"
            font.pixelSize: Appearance.fontSize.small
            font.weight: Font.Bold
            color: Qt.alpha(Theme.m3_primary, 0.8)
        }

        // ── زر طي/فتح المتكررة (لمس: 40×40 بدل 28×28) ──
        Rectangle {
            width: 40
            height: 40
            radius: Appearance.rounding.full
            color: (_toggleFreq.containsMouse || _toggleFreq.pressed) ? Qt.alpha(Theme.m3_onSurface, 0.1) : "transparent"
            Behavior on color { Appearance.ColorFast {} }

            Text {
                anchors.centerIn: parent
                text: "󰅃"
                font.pixelSize: Appearance.fontSize.normal
                color: Qt.alpha(Theme.m3_onSurface, 0.4)
                rotation: gridRoot.showFrequent ? 0 : 180

                Behavior on rotation {
                    NumberAnimation {
                        duration: Appearance.motion.defaultSpatial.duration
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Appearance.motion.defaultSpatial.curve
                    }
                }
            }

            MouseArea {
                id: _toggleFreq
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    gridRoot.showFrequent = !gridRoot.showFrequent
                    SettingsManager.launcherShowFrequent = gridRoot.showFrequent
                }
            }
        }
    }

    Item {
        id: frequentSection
        Layout.fillWidth: true
        Layout.leftMargin: Appearance.spacing.huge
        Layout.rightMargin: Appearance.spacing.huge
        Layout.preferredHeight: _sectionVisible ? _frequentInner.implicitHeight + 16 : 0
        clip: true

        readonly property bool _sectionVisible:
            gridRoot.showFrequent && searchInput.text === "" && _frequentRepeater.count > 0

        Behavior on Layout.preferredHeight { Appearance.NumberSpatialDefault {} }

        Column {
            id: _frequentInner
            width: parent.width
            spacing: Appearance.spacing.large
            topPadding: Appearance.spacing.normal

            Row {
                width: parent.width
                spacing: Appearance.spacing.normal

                Repeater {
                    id: _frequentRepeater
                    model: ScriptModel {
                        values: {
                            const u = LauncherUsageStore.counts || {}
                            return gridRoot._allApps
                                .filter(a => (u[a.id]?.count || 0) > 0)
                                .sort((a, b) => (u[b.id]?.count || 0) - (u[a.id]?.count || 0))
                                .slice(0, SettingsManager.launcherMaxFrequent)
                        }
                    }

                    delegate: Item {
                        id: _fd
                        required property var modelData
                        required property int index
                        width: 72
                        height: 90

                        readonly property bool _h: _fMouse.containsMouse || _fMouse.pressed

                        Column {
                            anchors.horizontalCenter: parent.horizontalCenter
                            anchors.top: parent.top
                            spacing: Appearance.spacing.normal

                            Rectangle {
                                width: 56
                                height: 56
                                radius: _fd._h ? Appearance.rounding.full : Appearance.rounding.large
                                anchors.horizontalCenter: parent.horizontalCenter
                                color: _fd._h ? Theme.m3_primaryContainer : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.8)
                                Behavior on radius { Appearance.NumberSpatialFast {} }
                                Behavior on color { Appearance.ColorFast {} }
                                scale: _fd._h ? 1.14 : 1.0

                                Behavior on scale {
                                    NumberAnimation {
                                        duration: Appearance.motion.fastSpatial.duration
                                        easing.type: Easing.BezierSpline
                                        easing.bezierCurve: Appearance.motion.fastSpatial.curve
                                    }
                                }

                                AdaptiveIcon {
                                    anchors.centerIn: parent
                                    size: 34
                                    iconItem: Image {
                                        fillMode: Image.PreserveAspectFit
                                        smooth: true
                                        asynchronous: true
                                        cache: true
                                        sourceSize: Qt.size(68, 68)
                                        source: gridRoot.resolveIconPath(modelData.icon)
                                        onStatusChanged: if (status === Image.Error) source = gridRoot._fallbackIcon
                                    }
                                }

                                Rectangle {
                                    anchors.top: parent.top
                                    anchors.right: parent.right
                                    anchors.topMargin: -3
                                    anchors.rightMargin: -3
                                    width: 18
                                    height: 18
                                    radius: Appearance.rounding.full
                                    color: Theme.m3_tertiary
                                    visible: SettingsManager.launcherShowUsageBadge &&
                                        (LauncherUsageStore.counts[modelData.id]?.count || 0) > 1

                                    Text {
                                        anchors.centerIn: parent
                                        text: Math.min(LauncherUsageStore.counts[modelData.id]?.count || 0, 99)
                                        font.pixelSize: 8
                                        font.weight: Font.Bold
                                        color: Theme.m3_onTertiary
                                    }
                                }
                            }

                            Text {
                                width: 70
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: modelData.name || ""
                                font.pixelSize: Appearance.fontSize.small
                                font.weight: _fd._h ? Font.DemiBold : Font.Normal
                                color: _fd._h ? Theme.m3_primary : Qt.alpha(Theme.m3_onSurface, 0.6)
                                horizontalAlignment: Text.AlignHCenter
                                elide: Text.ElideRight
                                Behavior on color { Appearance.ColorFast {} }
                            }
                        }

                        function launch() {
                            LauncherUsageStore.bump(modelData.id)
                            gridRoot.launchEntry(modelData)
                            if (SettingsManager.launcherCloseOnLaunch)
                                gridRoot.requestClose()
                        }

                        MouseArea {
                            id: _fMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: _fd.launch()
                        }
                    }
                }
            }

            Rectangle {
                width: parent.width
                height: 1
                color: Qt.alpha(Theme.m3_outlineVariant, 0.2)
            }
        }
    }

    Item {
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.leftMargin: Appearance.spacing.large
        Layout.rightMargin: Appearance.spacing.large
        Layout.bottomMargin: Appearance.spacing.large

        // ── تحسين: استبدال localeCompare البطيئة بمقارنة نصية سريعة ──
        ScriptModel {
            id: appsModel
            values: {
                const q = gridRoot._debouncedQuery
                const all = gridRoot._allApps
                const usage = LauncherUsageStore.counts || {}
                const mode = gridRoot.sortMode

                let list = []
                for (let i = 0, len = all.length; i < len; ++i) {
                    const app = all[i]
                    const name = (app.name || "").toLowerCase()
                    let score = 0

                    if (q !== "") {
                        if (name === q) score = 10000
                        else if (name.startsWith(q)) score = 5000
                        else if (name.includes(q)) score = 1000
                        else if ((app.comment || "").toLowerCase().includes(q)) score = 200
                        else continue
                    }

                    const stats = usage[app.id]
                    list.push({
                        app: app,
                        nameLower: name,
                        count: stats ? (stats.count || 0) : 0,
                        last: stats ? (stats.last || 0) : 0,
                        score: score
                    })
                }

                list.sort((a, b) => {
                    if (a.score !== b.score) return b.score - a.score
                    if (mode === "usage" && b.count !== a.count) return b.count - a.count
                    if (mode === "recent" && b.last !== a.last) return b.last - a.last
                    return a.nameLower < b.nameLower ? -1 : (a.nameLower > b.nameLower ? 1 : 0)
                })

                return list.map(i => i.app)
            }
        }

        Column {
            anchors.centerIn: parent
            spacing: Appearance.spacing.large
            visible: appsModel.values.length === 0
            opacity: visible ? 1.0 : 0.0
            Behavior on opacity { Appearance.NumberDefault {} }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "󰍉"
                font.pixelSize: 52
                color: Qt.alpha(Theme.m3_onSurface, 0.15)
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "لا توجد نتائج لـ \"" + searchInput.text + "\""
                font.pixelSize: Appearance.fontSize.normal
                font.weight: Font.Medium
                color: Qt.alpha(Theme.m3_onSurface, 0.35)
            }
        }

        Loader {
            id: viewLoader
            anchors { fill: parent; rightMargin: 12 }
            sourceComponent: gridRoot.isGridView ? gridViewComponent : listViewComponent
        }

        // ══════════════ عرض الشبكة ══════════════
        Component {
            id: gridViewComponent
            GridView {
                id: appGrid
                cellWidth: Math.floor(width / Math.max(1, gridRoot.activeColumnCount))
                cellHeight: cellWidth + 36
                clip: true
                cacheBuffer: 1600 // الاحتفاظ بالعناصر في الذاكرة لمنع التقطيع أثناء التمرير
                currentIndex: 0
                model: appsModel

                // ── لمس: تمرير عمودي سلس ──
                flickableDirection: Flickable.VerticalFlick
                boundsBehavior: Flickable.StopAtBounds
                maximumFlickVelocity: 3000

                delegate: Item {
                    id: _gd
                    required property var modelData
                    required property int index
                    width: appGrid.cellWidth
                    height: appGrid.cellHeight

                    readonly property bool _h: _gMouse.containsMouse
                    readonly property bool _p: _gMouse.containsPress
                    readonly property real _iSize: {
                        const base = Math.min(Math.floor(appGrid.cellWidth * 0.50), 88)
                        const s = SettingsManager.launcherIconSize
                        return s === 0 ? base * 0.7 : s === 1 ? base * 0.85 : s === 3 ? Math.min(base * 1.1, 96) : base
                    }

                    function launch() {
                        _ripple.start()
                        LauncherUsageStore.bump(modelData.id)
                        gridRoot.launchEntry(modelData)
                        if (SettingsManager.launcherCloseOnLaunch)
                            gridRoot.requestClose()
                    }

                    ColumnLayout {
                        anchors.centerIn: parent
                        spacing: Appearance.spacing.normal

                        Item {
                            width: _gd._iSize + 16
                            height: _gd._iSize + 16
                            Layout.alignment: Qt.AlignHCenter

                            Rectangle {
                                anchors.fill: parent
                                radius: _gd._h ? width / 2 : width * 0.32
                                color: _gd._p
                                    ? Qt.alpha(Theme.m3_primaryContainer, 0.9)
                                    : _gd._h
                                        ? Qt.alpha(Theme.m3_primaryContainer, 0.7)
                                        : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.6)
                                Behavior on radius { Appearance.NumberSpatialFast {} }
                                Behavior on color { Appearance.ColorFast {} }
                                scale: _gd._p ? Appearance.activeScale : (_gd._h ? 1.1 : 1.0)

                                Behavior on scale {
                                    NumberAnimation {
                                        duration: Appearance.motion.fastSpatial.duration
                                        easing.type: Easing.BezierSpline
                                        easing.bezierCurve: Appearance.motion.fastSpatial.curve
                                    }
                                }
                            }

                            AdaptiveIcon {
                                anchors.centerIn: parent
                                size: _gd._iSize
                                iconItem: Image {
                                    fillMode: Image.PreserveAspectFit
                                    smooth: true
                                    asynchronous: true
                                    cache: true
                                    sourceSize: Qt.size(96, 96) // تحجيم الأيقونة في الذاكرة لتسريع فك الضغط
                                    source: gridRoot.resolveIconPath(modelData.icon)
                                    onStatusChanged: if (status === Image.Error) source = gridRoot._fallbackIcon
                                }
                            }

                            Rectangle {
                                id: _rippleRect
                                anchors.centerIn: parent
                                width: 0
                                height: 0
                                radius: width / 2
                                color: Qt.alpha(Theme.m3_primary, 0.25)
                                opacity: 0
                            }

                            SequentialAnimation {
                                id: _ripple
                                ParallelAnimation {
                                    NumberAnimation {
                                        target: _rippleRect
                                        property: "width"
                                        to: _gd._iSize * 2
                                        duration: Appearance.motion.defaultSpatial.duration
                                        easing.type: Easing.BezierSpline
                                        easing.bezierCurve: Appearance.motion.defaultSpatial.curve
                                    }
                                    NumberAnimation {
                                        target: _rippleRect
                                        property: "height"
                                        to: _gd._iSize * 2
                                        duration: Appearance.motion.defaultSpatial.duration
                                        easing.type: Easing.BezierSpline
                                        easing.bezierCurve: Appearance.motion.defaultSpatial.curve
                                    }
                                    NumberAnimation {
                                        target: _rippleRect
                                        property: "opacity"
                                        to: 1
                                        duration: Appearance.motion.fastEffect.duration
                                    }
                                }
                                NumberAnimation {
                                    target: _rippleRect
                                    property: "opacity"
                                    to: 0
                                    duration: Appearance.motion.defaultEffect.duration
                                }
                                ScriptAction {
                                    script: {
                                        _rippleRect.width = 0
                                        _rippleRect.height = 0
                                    }
                                }
                            }
                        }

                        Text {
                            Layout.preferredWidth: appGrid.cellWidth - 12
                            Layout.alignment: Qt.AlignHCenter
                            text: modelData.name || ""
                            font.pixelSize: Appearance.fontSize.small
                            font.weight: _gd._h ? Font.DemiBold : Font.Normal
                            color: _gd._h ? Theme.m3_primary : Theme.m3_onSurface
                            horizontalAlignment: Text.AlignHCenter
                            elide: Text.ElideRight
                        }
                    }

                    // نقرة = تشغيل | لمس + ضغطة مطوّلة = قائمة السياق
                    MouseArea {
                        id: _gMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        pressAndHoldInterval: 500
                        onClicked: _gd.launch()
                        onPressAndHold: (mouse) => {
                            if (mouse.source === Qt.MouseEventNotSynthesized) return
                            appContextMenu.openFor(modelData, _gd.x + mouse.x, _gd.y + mouse.y)
                        }
                    }

                    // ماوس / تاتش باد: زر أيمن = قائمة السياق
                    TapHandler {
                        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                        acceptedButtons: Qt.RightButton
                        gesturePolicy: TapHandler.ReleaseWithinBounds
                        onTapped: (eventPoint) => {
                            const p = eventPoint.position
                            appContextMenu.openFor(modelData, _gd.x + p.x, _gd.y + p.y)
                        }
                    }
                }
            }
        }

        // ══════════════ عرض القائمة (SegmentedList) ══════════════
        Component {
            id: listViewComponent
            SegmentedList {
                id: appList
                itemHeight: 64
                animateEntrance: false
                cacheBuffer: 1200
                currentIndex: 0
                model: appsModel

                flickableDirection: Flickable.VerticalFlick
                boundsBehavior: Flickable.StopAtBounds
                maximumFlickVelocity: 3000

                onItemClicked: function(index, itemData) {
                    if (!itemData) return
                    LauncherUsageStore.bump(itemData.id)
                    gridRoot.launchEntry(itemData)
                    if (SettingsManager.launcherCloseOnLaunch)
                        gridRoot.requestClose()
                }

                itemContent: Component {
                    Item {
                        id: _ld
                        property var  itemData
                        property int  itemIndex
                        property bool isSelected
                        property bool isHovered

                        readonly property bool _h: isHovered || _lMouse.containsMouse
                        readonly property bool _p: _lMouse.containsPress

                        function launch() {
                            if (!itemData) return
                            LauncherUsageStore.bump(itemData.id)
                            gridRoot.launchEntry(itemData)
                            if (SettingsManager.launcherCloseOnLaunch)
                                gridRoot.requestClose()
                        }

                        RowLayout {
                            anchors { fill: parent; leftMargin: 14; rightMargin: 18 }
                            spacing: Appearance.spacing.extraLarge

                            Rectangle {
                                width: 50
                                height: 50
                                radius: _ld._h ? Appearance.rounding.full : Appearance.rounding.large
                                Behavior on radius { Appearance.NumberSpatialFast {} }
                                color: _ld._h ? Theme.m3_primaryContainer : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.9)
                                Behavior on color { Appearance.ColorFast {} }
                                scale: _ld._h ? 1.08 : 1.0

                                Behavior on scale {
                                    NumberAnimation {
                                        duration: Appearance.motion.fastSpatial.duration
                                        easing.type: Easing.BezierSpline
                                        easing.bezierCurve: Appearance.motion.fastSpatial.curve
                                    }
                                }

                                AdaptiveIcon {
                                    anchors.centerIn: parent
                                    size: 32
                                    iconItem: Image {
                                        fillMode: Image.PreserveAspectFit
                                        smooth: true
                                        asynchronous: true
                                        cache: true
                                        sourceSize: Qt.size(64, 64)
                                        source: _ld.itemData ? gridRoot.resolveIconPath(_ld.itemData.icon) : ""
                                        onStatusChanged: if (status === Image.Error) source = gridRoot._fallbackIcon
                                    }
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 2

                                Text {
                                    Layout.fillWidth: true
                                    text: _ld.itemData ? (_ld.itemData.name || "") : ""
                                    color: _ld._h ? Theme.m3_primary : Theme.m3_onSurface
                                    font.pixelSize: Appearance.fontSize.large
                                    font.weight: _ld._h ? Font.DemiBold : Font.Medium
                                    elide: Text.ElideRight
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: _ld.itemData ? (_ld.itemData.comment || _ld.itemData.id || "") : ""
                                    visible: SettingsManager.launcherShowAppDesc && text !== ""
                                    color: Qt.alpha(Theme.m3_onSurfaceVariant, 0.65)
                                    font.pixelSize: Appearance.fontSize.small
                                    elide: Text.ElideRight
                                }
                            }

                            Text {
                                text: "󰄾"
                                font.pixelSize: Appearance.fontSize.extraLarge
                                color: Qt.alpha(Theme.m3_primary, 0.7)
                                opacity: _ld._h ? 1.0 : 0.0
                                Behavior on opacity { Appearance.NumberFast {} }

                                transform: Translate {
                                    x: _ld._h ? 0 : 8
                                    Behavior on x { Appearance.NumberDefault {} }
                                }
                            }
                        }

                        // نقرة = تشغيل | لمس + ضغطة مطوّلة = قائمة السياق
                        MouseArea {
                            id: _lMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            pressAndHoldInterval: 500
                            onClicked: _ld.launch()
                            onPressAndHold: (mouse) => {
                                if (mouse.source === Qt.MouseEventNotSynthesized || !_ld.itemData) return
                                const p = _ld.mapToItem(appList.contentItem, mouse.x, mouse.y)
                                appContextMenu.openFor(_ld.itemData, p.x, p.y)
                            }
                        }

                        // ماوس / تاتش باد: زر أيمن = قائمة السياق
                        TapHandler {
                            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                            acceptedButtons: Qt.RightButton
                            gesturePolicy: TapHandler.ReleaseWithinBounds
                            onTapped: (eventPoint) => {
                                if (!_ld.itemData) return
                                const p = _ld.mapToItem(appList.contentItem, eventPoint.position.x, eventPoint.position.y)
                                appContextMenu.openFor(_ld.itemData, p.x, p.y)
                            }
                        }
                    }
                }
            }
        }

        // ══════════════ شريط التمرير ══════════════
        Rectangle {
            id: _scrollTrack
            anchors { right: parent.right; top: parent.top; bottom: parent.bottom }
            anchors.topMargin: Appearance.spacing.normal
            anchors.bottomMargin: Appearance.spacing.normal
            width: 3
            radius: 2
            color: Qt.alpha(Theme.m3_outlineVariant, 0.18)

            readonly property var _view: viewLoader.item
            visible: _view && _view.contentHeight > _view.height

            Rectangle {
                width: parent.width
                radius: parent.radius
                color: (_sThumb.containsMouse || _sThumb.pressed)
                    ? Theme.m3_primary
                    : Qt.alpha(Theme.m3_primary, 0.4)
                Behavior on color { Appearance.ColorFast {} }

                height: _scrollTrack._view
                    ? Math.max(28, _scrollTrack.height * (_scrollTrack._view.height /
                        Math.max(_scrollTrack._view.contentHeight, 1)))
                    : 0

                // إزالة Behavior on y لأن contentY يتحرك بسلاسة تلقائيًا، ووجوده يسبب ثقلًا أثناء التمرير
                y: _scrollTrack._view
                    ? (_scrollTrack.height - height) * (_scrollTrack._view.contentY /
                        Math.max(_scrollTrack._view.contentHeight - _scrollTrack._view.height, 1))
                    : 0

                // ── لمس: منطقة لمس أعرض (16 بكسل يساراً) مع منع سرقة السحب ──
                MouseArea {
                    id: _sThumb
                    anchors.fill: parent
                    anchors.leftMargin: -16
                    hoverEnabled: true
                    preventStealing: true

                    onPositionChanged: (mouse) => {
                        if (!pressed || !_scrollTrack._view) return
                        const v = _scrollTrack._view
                        v.contentY = Math.max(0, Math.min(
                            (mouse.y / _scrollTrack.height) * Math.max(v.contentHeight - v.height, 0),
                            v.contentHeight - v.height
                        ))
                    }
                }
            }
        }
    }

    AppContextMenu {
        id: appContextMenu
        hostItem: gridRoot

        onLaunchRequested: (app) => {
            if (app) gridRoot.launchEntry(app)
            if (SettingsManager.launcherCloseOnLaunch) gridRoot.requestClose()
        }

        onAddToDesktopRequested: (app) => {
            if (app) DesktopIconsService.addAppById(app.id)
        }

        onPropertiesRequested: (app) => {
            appPropertiesDialog.targetApp = app
            appPropertiesDialog.open()
        }
    }

    AppPropertiesDialog { id: appPropertiesDialog }
}