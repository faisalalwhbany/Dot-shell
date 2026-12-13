// RunningProcessesTab.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import qs.themes 1.0
import qs.components.Settings
import qs.modules

ColumnLayout {
    id: root
    spacing: 8

    // ── الخصائص العامة ──
    property var    processes:       []
    property string searchText:      ""
    property string sortBy:          "cpu"
    property string filterUser:      "all"
    property string filterState:     "all"
    property int    refreshInterval: 3000
    property bool   isPaused:        false

    // ── العملية المحددة للـ Kill Dialog ──
    property var    pendingKill:    null
    property string killSignal:     "SIGKILL"
    property var    expandedPid:    null

    // ── إحصائيات محسوبة ──
    readonly property real totalCpu:    processes.reduce((s, p) => s + p.cpu, 0)
    readonly property real totalMem:    processes.reduce((s, p) => s + p.mem, 0)
    readonly property int  runCount:    processes.filter(p => p.state.startsWith("R")).length
    readonly property int  sleepCount:  processes.filter(p => p.state.startsWith("S")).length

    // ── دوال مساعدة موحّدة للألوان والأيقونات ──
    function stateColor(state) {
        if (!state) return Theme.m3_outline
        if (state.startsWith("R")) return Theme.m3_primary
        if (state.startsWith("S")) return Theme.m3_tertiary
        if (state.startsWith("D")) return Theme.m3_error
        return Theme.m3_outline
    }

    function stateContainerColor(state) {
        if (!state) return Theme.m3_surfaceContainerHighest
        if (state.startsWith("R")) return Theme.m3_primaryContainer
        if (state.startsWith("S")) return Theme.m3_tertiaryContainer
        if (state.startsWith("D")) return Theme.m3_errorContainer
        return Theme.m3_surfaceContainerHighest
    }

    function stateOnContainerColor(state) {
        if (!state) return Theme.m3_onSurfaceVariant
        if (state.startsWith("R")) return Theme.m3_onPrimaryContainer
        if (state.startsWith("S")) return Theme.m3_onTertiaryContainer
        if (state.startsWith("D")) return Theme.m3_onErrorContainer
        return Theme.m3_onSurfaceVariant
    }

    function stateLabel(state) {
        if (!state) return state
        if (state.startsWith("R")) return "نشط"
        if (state.startsWith("S")) return "نائم"
        if (state.startsWith("D")) return "انتظار"
        return state
    }

    function processMaterialIcon(cmd) {
        if (!cmd) return "memory"
        const c = cmd.toLowerCase()
        if (c.includes("chrom") || c.includes("firefox") || c.includes("brave")) return "language"
        if (c.includes("code") || c.includes("nvim") || c.includes("vim")) return "code"
        if (c.includes("python") || c.includes("node")) return "terminal"
        if (c.includes("bash") || c.includes("zsh") || c.includes("sh") || c.includes("kitty")) return "terminal"
        if (c.includes("music") || c.includes("mpv") || c.includes("spotify") || c.includes("pipewire")) return "graphic_eq"
        if (c.includes("hypr") || c.includes("quickshell") || c.includes("wayland")) return "desktop_windows"
        if (c.includes("kernel") || c.includes("systemd") || c.includes("init")) return "settings_applications"
        return "deployed_code"
    }

    // ── تحديث دوري ──
    Timer {
        interval: root.refreshInterval
        running:  !root.isPaused
        repeat:   true
        triggeredOnStart: true
        onTriggered: { psProc.running = false; psProc.running = true }
    }

    // ── جلب العمليات ──
    Process {
        id: psProc
        command: [
            "/bin/sh", "-c",
            "CORES=$(nproc); " +
            "ps aux --no-header | awk -v c=\"$CORES\" '{printf \"%s|%s|%.2f|%.2f|%s|%s|%s\\n\"," +
            "$1,$2,$3/c,$4,$8,$11,$12}'"
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = this.text.trim().split("\n").filter(l => l.includes("|"))
                root.processes = lines.map(line => {
                    const p = line.split("|")
                    const cmd = (p[5] || "").trim().split("/").pop().split(" ")[0]
                    return {
                        user:    (p[0] || "").trim(),
                        pid:     (p[1] || "").trim(),
                        cpu:     Math.min(parseFloat(p[2]) || 0, 100),
                        mem:     Math.min(parseFloat(p[3]) || 0, 100),
                        state:   (p[4] || "").trim(),
                        command: cmd,
                        args:    (p[6] || "").trim()
                    }
                }).filter(p => p.command.length > 0)
            }
        }
    }

    // ── Kill / Renice ──
    Process {
        id: killProc
        onExited: exitCode => {
            root.pendingKill = null
            psProc.running   = true
        }
    }

    Process {
        id: reniceProc
        onExited: { psProc.running = true }
    }

    // ── الفلترة والترتيب ──
    readonly property var filteredProcs: {
        const q = searchText.trim().toLowerCase()
        let list = processes.filter(p => {
            const matchSearch = q === "" ||
                p.command.toLowerCase().includes(q) ||
                p.pid.includes(q) ||
                p.user.toLowerCase().includes(q)
            const matchUser =
                filterUser === "all"    ? true :
                filterUser === "system" ? (p.user === "root" || parseInt(p.pid) < 100) :
                filterUser === "user"   ? (p.user !== "root" && parseInt(p.pid) >= 100) : true
            const matchState = filterState === "all" ? true : p.state.startsWith(filterState)
            return matchSearch && matchUser && matchState
        })
        if (sortBy === "cpu")  list.sort((a, b) => b.cpu - a.cpu)
        if (sortBy === "mem")  list.sort((a, b) => b.mem - a.mem)
        if (sortBy === "pid")  list.sort((a, b) => parseInt(a.pid) - parseInt(b.pid))
        if (sortBy === "name") list.sort((a, b) => a.command.localeCompare(b.command))
        return list
    }

    // ════════════════════════════════════════
    // 1) بطاقات الإحصائيات التعبيرية
    // ════════════════════════════════════════
    ContentCard {
        cardTitle: ""
        Layout.fillWidth: true

        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: 2
            Layout.rightMargin: 2
            spacing: 8

            Repeater {
                model: [
                    {
                        label: "المعالج",
                        icon: "memory",
                        value: root.totalCpu.toFixed(1) + "%",
                        bg: root.totalCpu > 80 ? Theme.m3_errorContainer : Theme.m3_primaryContainer,
                        fg: root.totalCpu > 80 ? Theme.m3_onErrorContainer : Theme.m3_onPrimaryContainer,
                        accent: root.totalCpu > 80 ? Theme.m3_error : Theme.m3_primary,
                        pct: Math.min(root.totalCpu / 100, 1),
                        action: "sort_cpu"
                    },
                    {
                        label: "الذاكرة",
                        icon: "developer_board",
                        value: root.totalMem.toFixed(1) + "%",
                        bg: root.totalMem > 80 ? Theme.m3_errorContainer : Theme.m3_tertiaryContainer,
                        fg: root.totalMem > 80 ? Theme.m3_onErrorContainer : Theme.m3_onTertiaryContainer,
                        accent: root.totalMem > 80 ? Theme.m3_error : Theme.m3_tertiary,
                        pct: Math.min(root.totalMem / 100, 1),
                        action: "sort_mem"
                    },
                    {
                        label: "نشطة الآن",
                        icon: "bolt",
                        value: root.runCount + "",
                        bg: Theme.m3_secondaryContainer,
                        fg: Theme.m3_onSecondaryContainer,
                        accent: Theme.m3_secondary,
                        pct: -1,
                        action: "filter_run"
                    },
                    {
                        label: "المعروضة",
                        icon: "monitoring",
                        value: root.filteredProcs.length + "/" + root.processes.length,
                        bg: Theme.m3_surfaceContainerHigh,
                        fg: Theme.m3_onSurface,
                        accent: Theme.m3_primary,
                        pct: -1,
                        action: "reset"
                    }
                ]

                delegate: Rectangle {
                    id: statBox
                    required property var modelData
                    readonly property bool isHighlighted:
                        (modelData.action === "sort_cpu" && root.sortBy === "cpu") ||
                        (modelData.action === "sort_mem" && root.sortBy === "mem") ||
                        (modelData.action === "filter_run" && root.filterState === "R")

                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    implicitHeight: 68
                    radius: statM.pressed ? 16 : (isHighlighted ? 22 : 18)
                    color: isHighlighted
                           ? Qt.alpha(modelData.bg, 0.85)
                           : (statM.containsMouse ? Qt.alpha(modelData.bg, 0.65) : Qt.alpha(modelData.bg, 0.45))
                    border.color: isHighlighted ? modelData.accent : Qt.alpha(modelData.accent, 0.24)
                    border.width: isHighlighted ? 1.5 : 1
                    scale: statM.pressed ? 0.95 : 1.0

                    Behavior on color        { ColorAnimation  { duration: 180 } }
                    Behavior on border.color { ColorAnimation  { duration: 180 } }
                    Behavior on radius       { NumberAnimation { duration: 220; easing.type: Easing.OutBack } }
                    Behavior on scale        { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                    ColumnLayout {
                        anchors { fill: parent; margins: 10 }
                        spacing: 5

                        RowLayout {
                            spacing: 8

                            Rectangle {
                                width: 30; height: 30; radius: 10
                                color: Qt.alpha(modelData.accent, 0.16)
                                MaterialSymbol {
                                    anchors.centerIn: parent
                                    icon: modelData.icon
                                    size: 16
                                    filled: true
                                    color: modelData.accent
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 0
                                Text {
                                    text: modelData.value
                                    font.pixelSize: 14
                                    font.weight: Font.Black
                                    color: modelData.fg
                                    elide: Text.ElideRight
                                }
                                Text {
                                    text: modelData.label
                                    font.pixelSize: 10
                                    font.weight: Font.Medium
                                    color: Qt.alpha(modelData.fg, 0.78)
                                    elide: Text.ElideRight
                                }
                            }
                        }

                        ProgressBar {
                            visible: modelData.pct >= 0
                            Layout.fillWidth: true
                            barHeight: 4
                            barColor: modelData.accent
                            trackColor: Qt.alpha(modelData.accent, 0.16)
                            value: modelData.pct
                        }

                        Item {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            visible: modelData.pct < 0
                        }
                    }

                    MouseArea {
                        id: statM
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (modelData.action === "sort_cpu") root.sortBy = "cpu"
                            else if (modelData.action === "sort_mem") root.sortBy = "mem"
                            else if (modelData.action === "filter_run") root.filterState = (root.filterState === "R" ? "all" : "R")
                            else if (modelData.action === "reset") {
                                root.filterState = "all"
                                root.filterUser = "all"
                                procSearchInput.text = ""
                                root.searchText = ""
                            }
                        }
                    }
                }
            }
        }
    }

    // ════════════════════════════════════════
    // 2) بطاقة البحث والفلاتر والتحكم الحي
    // ════════════════════════════════════════
    ContentCard {
        cardTitle: ""
        Layout.fillWidth: true
        contentSpacing: 10

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 10

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Rectangle {
                    Layout.fillWidth: true
                    height: 44
                    radius: procSearchInput.activeFocus ? 22 : 16
                    color: procSearchInput.activeFocus
                           ? Theme.m3_surfaceContainerLowest
                           : Theme.m3_surfaceContainerHigh
                    border.color: procSearchInput.activeFocus
                                  ? Theme.m3_primary
                                  : Qt.alpha(Theme.m3_outlineVariant, 0.28)
                    border.width: procSearchInput.activeFocus ? 2 : 1

                    Behavior on radius       { NumberAnimation { duration: 220; easing.type: Easing.OutBack } }
                    Behavior on color        { ColorAnimation  { duration: 180 } }
                    Behavior on border.color { ColorAnimation  { duration: 180 } }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 14
                        anchors.rightMargin: 10
                        spacing: 8

                        MaterialSymbol {
                            icon: "search"
                            size: 19
                            filled: procSearchInput.activeFocus
                            color: procSearchInput.activeFocus ? Theme.m3_primary : Theme.m3_onSurfaceVariant
                        }

                        TextInput {
                            id: procSearchInput
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            font.pixelSize: 13
                            font.weight: Font.Medium
                            color: Theme.m3_onSurface
                            clip: true
                            verticalAlignment: TextInput.AlignVCenter
                            onTextChanged: root.searchText = text

                            Text {
                                anchors.fill: parent
                                text: "ابحث باسم العملية، PID، أو المستخدم..."
                                color: Qt.alpha(Theme.m3_onSurfaceVariant, 0.55)
                                visible: !procSearchInput.text && !procSearchInput.activeFocus
                                font: procSearchInput.font
                                verticalAlignment: Text.AlignVCenter
                                elide: Text.ElideRight
                            }
                        }

                        Rectangle {
                            width: 24; height: 24; radius: 12
                            visible: procSearchInput.text !== ""
                            color: clrSearchM.containsMouse ? Qt.alpha(Theme.m3_primary, 0.18) : Qt.alpha(Theme.m3_onSurface, 0.08)
                            MaterialSymbol { anchors.centerIn: parent; icon: "close"; size: 14; color: Theme.m3_onSurfaceVariant }
                            MouseArea {
                                id: clrSearchM
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: { procSearchInput.text = ""; root.searchText = "" }
                            }
                        }
                    }
                }

                // زر إيقاف/استئناف التحديث التلقائي
                Rectangle {
                    height: 44
                    implicitWidth: pauseRow.implicitWidth + 24
                    radius: pauseM.pressed ? 14 : (root.isPaused ? 22 : 16)
                    color: root.isPaused
                           ? Theme.m3_tertiaryContainer
                           : (pauseM.containsMouse ? Theme.m3_surfaceContainerHighest : Theme.m3_surfaceContainerHigh)
                    border.color: root.isPaused ? Theme.m3_tertiary : Qt.alpha(Theme.m3_outlineVariant, 0.28)
                    border.width: root.isPaused ? 1.5 : 1
                    scale: pauseM.pressed ? 0.94 : 1.0

                    Behavior on color  { ColorAnimation  { duration: 180 } }
                    Behavior on radius { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                    Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                    RowLayout {
                        id: pauseRow
                        anchors.centerIn: parent
                        spacing: 6
                        MaterialSymbol {
                            icon: root.isPaused ? "play_arrow" : "pause"
                            size: 18
                            filled: true
                            color: root.isPaused ? Theme.m3_onTertiaryContainer : Theme.m3_primary
                        }
                        Text {
                            text: root.isPaused ? "متوقف" : "مباشر"
                            font.pixelSize: 12
                            font.weight: Font.Bold
                            color: root.isPaused ? Theme.m3_onTertiaryContainer : Theme.m3_onSurface
                        }
                    }

                    MouseArea {
                        id: pauseM
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.isPaused = !root.isPaused
                    }
                }

                // زر التحديث الفوري
                Rectangle {
                    width: 44; height: 44
                    radius: refM.pressed ? 14 : 16
                    color: refM.containsMouse ? Theme.m3_primaryContainer : Theme.m3_surfaceContainerHigh
                    border.color: Qt.alpha(Theme.m3_outlineVariant, 0.28)
                    border.width: 1
                    scale: refM.pressed ? 0.92 : 1.0

                    Behavior on color  { ColorAnimation  { duration: 180 } }
                    Behavior on radius { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                    Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                    MaterialSymbol {
                        anchors.centerIn: parent
                        icon: "refresh"
                        size: 20
                        color: refM.containsMouse ? Theme.m3_onPrimaryContainer : Theme.m3_onSurfaceVariant
                        rotation: psProc.running ? 180 : 0
                        Behavior on rotation { NumberAnimation { duration: 350; easing.type: Easing.OutCubic } }
                    }

                    MouseArea {
                        id: refM
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: { psProc.running = false; psProc.running = true }
                    }
                }
            }

            Flow {
                Layout.fillWidth: true
                spacing: 8

                VerticalOptions {
                    title: ""
                    icon: ""
                    pillHeight: 34

                    options: ["الكل", "نظام", "مستخدم"]
                    values: ["all", "system", "user"]
                    current: root.filterUser

                    onPicked: function(value) {
                        root.filterUser = value
                    }
                }

                VerticalOptions {
                    title: ""
                    icon: ""
                    pillHeight: 34

                    options: ["الكل", "يعمل", "نائم", "متوقف"]
                    values: ["all", "R", "S", "D"]
                    colors: [Theme.m3_onSurfaceVariant, Theme.m3_primary, Theme.m3_tertiary, Theme.m3_error]
                    current: root.filterState

                    onPicked: function(value) {
                        root.filterState = value
                    }
                }

                VerticalOptions {
                    title: ""
                    icon: ""
                    pillHeight: 34

                    options: ["CPU", "RAM", "PID", "الاسم"]
                    values: ["cpu", "mem", "pid", "name"]
                    current: root.sortBy

                    onPicked: function(value) {
                        root.sortBy = value
                    }
                }
            }
        }
    }

    // ════════════════════════════════════════
    // 3) قائمة العمليات باستخدام SegmentedList
    // ════════════════════════════════════════
    ContentCard {
        cardTitle: root.searchText !== ""
                   ? "نتائج البحث (" + root.filteredProcs.length + ")"
                   : "العمليات النشطة (" + root.filteredProcs.length + ")"
        cardIcon: "monitoring"
        cardBadge: root.sortBy.toUpperCase()
        Layout.fillWidth: true
        Layout.bottomMargin: 12
        fillContent: true

        SegmentedList {
            id: procList
            Layout.fillWidth: true
            Layout.fillHeight: true
            itemHeight: 68
            dynamicHeight: true
            animateEntrance: false
            model: root.filteredProcs

            selectedColor: Theme.m3_surfaceContainerHighest
            selectedBorder: Qt.alpha(Theme.m3_primary, 0.45)

            isSelectedFn: function(item, idx) {
                return item && root.expandedPid === item.pid
            }

            customColorFn: function(item, idx, hovered) {
                if (!item) return null
                const isHot = item.cpu > 60 || item.mem > 60
                if (isHot) return hovered ? Qt.alpha(Theme.m3_errorContainer, 0.45) : Qt.alpha(Theme.m3_errorContainer, 0.28)
                return null
            }

            customBorderFn: function(item, idx, hovered) {
                if (!item) return null
                const isHot = item.cpu > 60 || item.mem > 60
                if (isHot) return Qt.alpha(Theme.m3_error, 0.4)
                return null
            }

            onItemClicked: function(index, itemData) {
                if (itemData)
                    root.expandedPid = (root.expandedPid === itemData.pid) ? null : itemData.pid
            }

            itemContent: Component {
                Item {
                    id: pdContent
                    property var  itemData
                    property int  itemIndex
                    property bool isSelected
                    property bool isHovered

                    readonly property bool  isExpanded: isSelected
                    readonly property color stColor:    itemData ? root.stateColor(itemData.state) : Theme.m3_outline

                    implicitHeight: isExpanded ? (mainRow.height + argsRow.implicitHeight + 14) : 68

                    // شريط جانبي كبسولي يوضح حالة العملية
                    Rectangle {
                        width: 4
                        radius: 2
                        anchors {
                            top: parent.top
                            bottom: parent.bottom
                            left: parent.left
                            topMargin: 12
                            bottomMargin: 12
                            leftMargin: 6
                        }
                        color: pdContent.stColor
                    }

                    // ── الصف الرئيسي ──
                    RowLayout {
                        id: mainRow
                        anchors {
                            top: parent.top
                            left: parent.left
                            right: parent.right
                            leftMargin: 18
                            rightMargin: 12
                        }
                        height: 68
                        spacing: 12

                        // حاوية أيقونة العملية
                        Rectangle {
                            width: 40; height: 40
                            radius: pdContent.isExpanded ? 12 : 15
                            color: Qt.alpha(pdContent.stColor, 0.15)
                            border.color: Qt.alpha(pdContent.stColor, 0.28)
                            border.width: 1
                            Behavior on radius { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }

                            MaterialSymbol {
                                anchors.centerIn: parent
                                icon: pdContent.itemData ? root.processMaterialIcon(pdContent.itemData.command) : "memory"
                                size: 20
                                filled: pdContent.isExpanded || (pdContent.itemData && pdContent.itemData.state.startsWith("R"))
                                color: pdContent.stColor
                            }
                        }

                        // اسم العملية والمستخدم والحالة
                        ColumnLayout {
                            Layout.preferredWidth: 155
                            spacing: 3

                            Text {
                                Layout.fillWidth: true
                                text: pdContent.itemData ? pdContent.itemData.command : ""
                                font.pixelSize: 13
                                font.weight: Font.Bold
                                color: Theme.m3_onSurface
                                elide: Text.ElideRight
                            }

                            RowLayout {
                                spacing: 6
                                Text {
                                    text: pdContent.itemData ? pdContent.itemData.user : ""
                                    font.pixelSize: 11
                                    font.weight: Font.Medium
                                    color: Theme.m3_onSurfaceVariant
                                }
                                Rectangle {
                                    height: 17
                                    radius: 8.5
                                    width: stateText.implicitWidth + 12
                                    color: pdContent.itemData ? Qt.alpha(root.stateContainerColor(pdContent.itemData.state), 0.75) : "transparent"

                                    Text {
                                        id: stateText
                                        anchors.centerIn: parent
                                        text: pdContent.itemData ? root.stateLabel(pdContent.itemData.state) : ""
                                        font.pixelSize: 9
                                        font.weight: Font.Black
                                        color: pdContent.itemData ? root.stateOnContainerColor(pdContent.itemData.state) : Theme.m3_onSurfaceVariant
                                    }
                                }
                            }
                        }

                        // شارة رقم العملية PID
                        Rectangle {
                            Layout.preferredWidth: 66
                            height: 28
                            radius: 14
                            color: Qt.alpha(Theme.m3_secondaryContainer, 0.65)
                            border.color: Qt.alpha(Theme.m3_secondary, 0.22)
                            border.width: 1

                            Text {
                                anchors.centerIn: parent
                                text: pdContent.itemData ? ("#" + pdContent.itemData.pid) : ""
                                font.pixelSize: 11
                                font.weight: Font.Black
                                color: Theme.m3_onSecondaryContainer
                            }
                        }

                        // أشرطة استهلاك CPU و RAM
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 6

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 6
                                Text {
                                    text: "CPU"
                                    font.pixelSize: 9
                                    font.weight: Font.Bold
                                    color: Theme.m3_onSurfaceVariant
                                    Layout.preferredWidth: 26
                                }
                                ProgressBar {
                                    Layout.fillWidth: true
                                    barHeight: 6
                                    trackColor: Qt.alpha(Theme.m3_onSurface, 0.08)
                                    barColor: {
                                        const c = pdContent.itemData ? pdContent.itemData.cpu : 0
                                        return c > 60 ? Theme.m3_error : (c > 30 ? Theme.m3_tertiary : Theme.m3_primary)
                                    }
                                    value: pdContent.itemData ? Math.min(pdContent.itemData.cpu / 100, 1) : 0
                                }
                                Text {
                                    readonly property real cpuVal: pdContent.itemData ? pdContent.itemData.cpu : 0
                                    text: cpuVal.toFixed(1) + "%"
                                    font.pixelSize: 10
                                    font.weight: Font.Black
                                    color: cpuVal > 60 ? Theme.m3_error : Theme.m3_onSurface
                                    Layout.preferredWidth: 42
                                    horizontalAlignment: Text.AlignRight
                                }
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 6
                                Text {
                                    text: "RAM"
                                    font.pixelSize: 9
                                    font.weight: Font.Bold
                                    color: Theme.m3_onSurfaceVariant
                                    Layout.preferredWidth: 26
                                }
                                ProgressBar {
                                    Layout.fillWidth: true
                                    barHeight: 6
                                    trackColor: Qt.alpha(Theme.m3_onSurface, 0.08)
                                    barColor: {
                                        const m = pdContent.itemData ? pdContent.itemData.mem : 0
                                        return m > 60 ? Theme.m3_error : (m > 30 ? Theme.m3_tertiary : Theme.m3_secondary)
                                    }
                                    value: pdContent.itemData ? Math.min(pdContent.itemData.mem / 100, 1) : 0
                                }
                                Text {
                                    readonly property real memVal: pdContent.itemData ? pdContent.itemData.mem : 0
                                    text: memVal.toFixed(1) + "%"
                                    font.pixelSize: 10
                                    font.weight: Font.Black
                                    color: memVal > 60 ? Theme.m3_error : Theme.m3_onSurface
                                    Layout.preferredWidth: 42
                                    horizontalAlignment: Text.AlignRight
                                }
                            }
                        }

                        // أزرار التحكم (توسيع التفاصيل + إنهاء العملية)
                        RowLayout {
                            spacing: 6

                            Rectangle {
                                width: 34; height: 34
                                radius: expandM.pressed ? 11 : 17
                                color: pdContent.isExpanded
                                       ? Theme.m3_primaryContainer
                                       : (expandM.containsMouse ? Qt.alpha(Theme.m3_primaryContainer, 0.65) : Qt.alpha(Theme.m3_onSurface, 0.06))
                                scale: expandM.pressed ? 0.90 : 1.0

                                Behavior on color  { ColorAnimation  { duration: 150 } }
                                Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                                Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                                MaterialSymbol {
                                    anchors.centerIn: parent
                                    icon: pdContent.isExpanded ? "expand_less" : "expand_more"
                                    size: 19
                                    color: pdContent.isExpanded ? Theme.m3_onPrimaryContainer : Theme.m3_onSurfaceVariant
                                }

                                MouseArea {
                                    id: expandM
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        if (pdContent.itemData)
                                            root.expandedPid = pdContent.isExpanded ? null : pdContent.itemData.pid
                                    }
                                }
                            }

                            Rectangle {
                                width: 36; height: 36
                                radius: killHover.pressed ? 12 : 18
                                color: killHover.containsMouse ? Theme.m3_error : Qt.alpha(Theme.m3_errorContainer, 0.78)
                                scale: killHover.pressed ? 0.88 : 1.0

                                Behavior on color  { ColorAnimation  { duration: 150 } }
                                Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                                Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                                MaterialSymbol {
                                    anchors.centerIn: parent
                                    icon: "close"
                                    size: 18
                                    filled: true
                                    color: killHover.containsMouse ? Theme.m3_onError : Theme.m3_onErrorContainer
                                }

                                MouseArea {
                                    id: killHover
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        if (pdContent.itemData)
                                            root.pendingKill = pdContent.itemData
                                    }
                                }
                            }
                        }
                    }

                    // ── صف التفاصيل الموسّعة (Command Args + Renice) ──
                    Rectangle {
                        id: argsRow
                        anchors {
                            top: mainRow.bottom
                            left: parent.left
                            right: parent.right
                            leftMargin: 14
                            rightMargin: 14
                        }
                        implicitHeight: pdContent.isExpanded ? argsCol.implicitHeight + 20 : 0
                        height: implicitHeight
                        radius: 16
                        color: Qt.alpha(Theme.m3_surfaceContainerLowest, 0.75)
                        border.color: Qt.alpha(Theme.m3_outlineVariant, 0.28)
                        border.width: 1
                        clip: true
                        visible: pdContent.isExpanded

                        ColumnLayout {
                            id: argsCol
                            anchors { fill: parent; margins: 12 }
                            spacing: 10

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 8
                                MaterialSymbol { icon: "terminal"; size: 15; color: Theme.m3_primary }
                                Text {
                                    Layout.fillWidth: true
                                    text: pdContent.itemData ? (pdContent.itemData.args || pdContent.itemData.command) : ""
                                    font.pixelSize: 11
                                    font.family: "JetBrainsMono Nerd Font"
                                    color: Theme.m3_onSurfaceVariant
                                    wrapMode: Text.WrapAnywhere
                                }
                            }

                            Rectangle {
                                Layout.fillWidth: true
                                height: 1
                                color: Qt.alpha(Theme.m3_outlineVariant, 0.25)
                            }

                            RowLayout {
                                spacing: 8
                                MaterialSymbol { icon: "speed"; size: 15; color: Theme.m3_secondary }
                                Text {
                                    text: "أولوية التنفيذ:"
                                    font.pixelSize: 11
                                    font.weight: Font.Bold
                                    color: Theme.m3_onSurfaceVariant
                                }

                                Repeater {
                                    model: [
                                        { label: "عالية (-5)",  nice: -5, color: Theme.m3_error,    bg: Theme.m3_errorContainer    },
                                        { label: "عادية (0)",   nice: 0,  color: Theme.m3_primary,  bg: Theme.m3_primaryContainer  },
                                        { label: "منخفضة (10)", nice: 10, color: Theme.m3_tertiary, bg: Theme.m3_tertiaryContainer }
                                    ]
                                    delegate: Rectangle {
                                        height: 28
                                        radius: niceM.pressed ? 10 : 14
                                        width: niceLabel.implicitWidth + 20
                                        color: niceM.containsMouse ? Qt.alpha(modelData.bg, 0.85) : Qt.alpha(modelData.bg, 0.45)
                                        border.color: Qt.alpha(modelData.color, 0.35)
                                        border.width: 1
                                        scale: niceM.pressed ? 0.94 : 1.0

                                        Behavior on color  { ColorAnimation  { duration: 150 } }
                                        Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                                        Behavior on scale  { NumberAnimation { duration: 160; easing.type: Easing.OutBack } }

                                        Text {
                                            id: niceLabel
                                            anchors.centerIn: parent
                                            text: modelData.label
                                            font.pixelSize: 10
                                            font.weight: Font.Bold
                                            color: modelData.color
                                        }

                                        MouseArea {
                                            id: niceM
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: {
                                                if (pdContent.itemData) {
                                                    reniceProc.command = ["pkexec", "renice", modelData.nice, pdContent.itemData.pid]
                                                    reniceProc.running = true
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

            // ── حالة الفراغ التعبيرية ──
            Item {
                anchors.centerIn: parent
                visible: root.filteredProcs.length === 0

                ColumnLayout {
                    anchors.centerIn: parent
                    spacing: 14

                    Item {
                        Layout.alignment: Qt.AlignHCenter
                        width: 92; height: 92

                        Rectangle { anchors.fill: parent; radius: 46; color: Qt.alpha(Theme.m3_primaryContainer, 0.25) }
                        Rectangle { anchors.fill: parent; anchors.margins: 10; radius: 36; color: Qt.alpha(Theme.m3_primaryContainer, 0.45) }
                        Rectangle {
                            anchors.fill: parent; anchors.margins: 20; radius: 24
                            color: Theme.m3_primaryContainer
                            MaterialSymbol {
                                anchors.centerIn: parent
                                icon: root.searchText !== "" ? "search_off" : "monitoring"
                                size: 28
                                filled: true
                                color: Theme.m3_onPrimaryContainer
                            }
                        }
                    }

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: root.searchText !== ""
                              ? "لا توجد عمليات تطابق \"" + root.searchText + "\""
                              : "لا توجد عمليات في هذا التصنيف"
                        font.pixelSize: 15
                        font.weight: Font.Bold
                        color: Theme.m3_onSurfaceVariant
                    }
                }
            }
        }
    }

    // ════════════════════════════════════════
    // 4) حوار إنهاء العملية (M3 Expressive Kill Dialog)
    // ════════════════════════════════════════
    Rectangle {
        id: killDialog
        anchors.fill: parent
        color: Qt.alpha(Theme.m3_scrim, 0.52)
        visible: root.pendingKill !== null
        opacity: visible ? 1.0 : 0.0
        Behavior on opacity { NumberAnimation { duration: 200 } }
        z: 99

        MouseArea { anchors.fill: parent; onClicked: root.pendingKill = null }

        Rectangle {
            anchors.centerIn: parent
            width: 356
            radius: 28
            height: dialogCol.implicitHeight + 48
            color: Theme.m3_surfaceContainerHigh
            border.color: Qt.alpha(Theme.m3_outlineVariant, 0.32)
            border.width: 1

            layer.enabled: true
            layer.effect: MultiEffect {
                shadowEnabled: true
                shadowBlur: 0.9
                shadowVerticalOffset: 12
                shadowColor: Qt.rgba(0, 0, 0, 0.35)
            }

            scale: killDialog.visible ? 1.0 : 0.90
            Behavior on scale { NumberAnimation { duration: 260; easing.type: Easing.OutBack } }

            MouseArea { anchors.fill: parent; onClicked: {} }

            ColumnLayout {
                id: dialogCol
                anchors { top: parent.top; left: parent.left; right: parent.right; margins: 24 }
                spacing: 16

                Rectangle {
                    Layout.alignment: Qt.AlignHCenter
                    width: 60; height: 60; radius: 22
                    color: Theme.m3_errorContainer

                    MaterialSymbol {
                        anchors.centerIn: parent
                        icon: "warning"
                        size: 30
                        filled: true
                        color: Theme.m3_onErrorContainer
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: "إنهاء العملية؟"
                        font.pixelSize: 18
                        font.weight: Font.Black
                        color: Theme.m3_onSurface
                    }

                    Text {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignHCenter
                        text: root.pendingKill
                              ? "سيتم إرسال إشارة إنهاء إلى \"%1\" (PID: %2)".arg(root.pendingKill.command).arg(root.pendingKill.pid)
                              : ""
                        font.pixelSize: 13
                        color: Theme.m3_onSurfaceVariant
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.WordWrap
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Repeater {
                        model: [
                            { label: "SIGTERM", sub: "إنهاء نظيف وآمن", value: "SIGTERM", color: Theme.m3_tertiary, bg: Theme.m3_tertiaryContainer },
                            { label: "SIGKILL", sub: "إجبار على الإغلاق", value: "SIGKILL", color: Theme.m3_error,   bg: Theme.m3_errorContainer   }
                        ]
                        delegate: Rectangle {
                            Layout.fillWidth: true
                            height: 62
                            radius: sigM.pressed ? 14 : (sel ? 20 : 16)
                            readonly property bool sel: root.killSignal === modelData.value
                            color: sel ? Qt.alpha(modelData.bg, 0.85) : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.5)
                            border.color: sel ? modelData.color : Qt.alpha(Theme.m3_outlineVariant, 0.35)
                            border.width: sel ? 1.5 : 1
                            scale: sigM.pressed ? 0.95 : 1.0

                            Behavior on color  { ColorAnimation  { duration: 150 } }
                            Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                            Behavior on scale  { NumberAnimation { duration: 160; easing.type: Easing.OutBack } }

                            ColumnLayout {
                                anchors.centerIn: parent
                                spacing: 2
                                Text {
                                    Layout.alignment: Qt.AlignHCenter
                                    text: modelData.label
                                    font.pixelSize: 12
                                    font.weight: Font.Black
                                    color: modelData.color
                                }
                                Text {
                                    Layout.alignment: Qt.AlignHCenter
                                    text: modelData.sub
                                    font.pixelSize: 10
                                    font.weight: Font.Medium
                                    color: Theme.m3_onSurfaceVariant
                                }
                            }

                            MouseArea {
                                id: sigM
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.killSignal = modelData.value
                            }
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    Rectangle {
                        Layout.fillWidth: true
                        height: 46
                        radius: cancelB.pressed ? 16 : 23
                        color: cancelB.containsMouse ? Qt.alpha(Theme.m3_onSurface, 0.12) : Qt.alpha(Theme.m3_onSurface, 0.07)
                        scale: cancelB.pressed ? 0.95 : 1.0

                        Behavior on color  { ColorAnimation  { duration: 150 } }
                        Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                        Behavior on scale  { NumberAnimation { duration: 160; easing.type: Easing.OutBack } }

                        Text {
                            anchors.centerIn: parent
                            text: "إلغاء"
                            font.pixelSize: 14
                            font.weight: Font.Bold
                            color: Theme.m3_onSurface
                        }

                        MouseArea {
                            id: cancelB
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.pendingKill = null
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        height: 46
                        radius: confirmB.pressed ? 16 : 23
                        color: confirmB.containsMouse ? Theme.m3_error : Theme.m3_errorContainer
                        scale: confirmB.pressed ? 0.95 : 1.0

                        Behavior on color  { ColorAnimation  { duration: 150 } }
                        Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                        Behavior on scale  { NumberAnimation { duration: 160; easing.type: Easing.OutBack } }

                        Text {
                            anchors.centerIn: parent
                            text: "إنهاء العملية"
                            font.pixelSize: 14
                            font.weight: Font.Black
                            color: confirmB.containsMouse ? Theme.m3_onError : Theme.m3_onErrorContainer
                        }

                        MouseArea {
                            id: confirmB
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (root.pendingKill) {
                                    const sig = root.killSignal === "SIGTERM" ? "-15" : "-9"
                                    killProc.command = ["kill", sig, root.pendingKill.pid]
                                    killProc.running = true
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}