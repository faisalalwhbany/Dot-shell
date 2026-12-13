// components/Settings/AboutSettings.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import qs.themes 1.0
import qs.services
import qs.modules

Item {
    id: root
    Layout.fillWidth: true
    Layout.fillHeight: true

    readonly property bool isRtl: Qt.locale().name.indexOf("ar") === 0
    function tr(arText, enText) { return isRtl ? arText : enText }

    // ── بيانات النظام والعتاد ──
    property string osName:      Translations.t("loading")
    property string kernel:      "..."
    property string hostname:    "..."
    property string uptime:      "..."
    property string cpuModel:    "..."
    property string cpuCores:    "..."
    property string gpuModel:    "..."
    property string ramTotal:    "..."
    property string ramUsed:     "..."
    property string ramFree:     "..."
    property real   ramPercent:  0.0
    property string diskTotal:   "..."
    property string diskUsed:    "..."
    property string diskFree:    "..."
    property real   diskPercent: 0.0
    property string shellVer:    "..."
    property string qtVer:       "..."
    property string wlProtocol:  "..."
    property string locale:      "..."
    property string timezone:    "..."
    property string packages:    "..."

    property string copiedLabel: ""
    property bool   showCopied:  false

    function copyToClipboard(text, label) {
        if (!text || text === "—" || text === "...") return
        Quickshell.execDetached(["wl-copy", text])
        root.copiedLabel = label
        root.showCopied  = true
        copiedTimer.restart()
    }

    Timer {
        id: copiedTimer
        interval: 2400
        onTriggered: root.showCopied = false
    }

    // ── جلب المعلومات الثابتة دفعة واحدة ──
    Process {
        id: staticInfoProc
        running: true
        command: [
            "bash", "-c",
            "echo \"OS|$(grep PRETTY_NAME /etc/os-release 2>/dev/null | cut -d'=' -f2 | tr -d '\"')\";" +
            "echo \"KERNEL|$(uname -r)\";" +
            "echo \"HOST|$(cat /etc/hostname 2>/dev/null || hostname)\";" +
            "echo \"CPU|$(grep 'model name' /proc/cpuinfo | head -1 | cut -d':' -f2 | xargs)\";" +
            "echo \"CORES|$(nproc --all)\";" +
            "echo \"GPU|$(lspci 2>/dev/null | grep -iE 'vga|3d|display' | head -1 | sed 's/.*: //' | sed 's/ (.*//' | xargs)\";" +
            "echo \"SHELL|$(quickshell --version 2>/dev/null | head -1)\";" +
            "echo \"QT|$(qml6 --version 2>/dev/null | head -1 || qml --version 2>/dev/null | head -1 || echo 'Qt 6.x')\";" +
            "echo \"PROTO|$([ -n \"$WAYLAND_DISPLAY\" ] && echo 'Wayland' || echo 'X11')\";" +
            "echo \"LOCALE|$(locale 2>/dev/null | grep LANG= | cut -d= -f2 | head -1)\";" +
            "echo \"TZ|$(timedatectl show --property=Timezone --value 2>/dev/null || cat /etc/timezone 2>/dev/null)\";" +
            "echo \"PKGS|$(pacman -Q 2>/dev/null | wc -l || dpkg -l 2>/dev/null | grep -c '^ii' || echo '')\""
        ]
        stdout: SplitParser {
            onRead: function(line) {
                const idx = line.indexOf("|")
                if (idx < 0) return
                const k = line.substring(0, idx).trim()
                const v = line.substring(idx + 1).trim()
                if (!v) return

                if      (k === "OS")     root.osName     = v
                else if (k === "KERNEL") root.kernel     = v
                else if (k === "HOST")   root.hostname   = v
                else if (k === "CPU")    root.cpuModel   = v
                else if (k === "CORES")  root.cpuCores   = v + " " + Translations.t("cores")
                else if (k === "GPU")    root.gpuModel   = v
                else if (k === "SHELL")  root.shellVer   = v
                else if (k === "QT")     root.qtVer      = v
                else if (k === "PROTO")  root.wlProtocol = v
                else if (k === "LOCALE") root.locale     = v
                else if (k === "TZ")     root.timezone   = v
                else if (k === "PKGS" && v !== "0") root.packages = v + " " + Translations.t("packages")
            }
        }
    }

    // ── جلب المقاييس الحية (Uptime, RAM, Disk) ──
    Process {
        id: liveStatsProc
        running: true
        command: [
            "bash", "-c",
            "echo \"UP|$(uptime -p | sed 's/up //')\";" +
            "free -h | awk 'NR==2 {print \"RAMH|\"$2\"|\"$3\"|\"$7}';" +
            "free | awk 'NR==2 {printf \"RAMP|%.3f\\n\", $3/$2}';" +
            "df -h / | awk 'NR==2 {print \"DISKH|\"$2\"|\"$3\"|\"$4}';" +
            "df / | awk 'NR==2 {printf \"DISKP|%.3f\\n\", $3/$2}'"
        ]
        stdout: SplitParser {
            onRead: function(line) {
                const p = line.trim().split("|")
                if (p[0] === "UP" && p[1]) {
                    root.uptime = p[1]
                } else if (p[0] === "RAMH" && p.length >= 4) {
                    root.ramTotal = p[1]
                    root.ramUsed  = p[2]
                    root.ramFree  = p[3]
                } else if (p[0] === "RAMP" && p[1]) {
                    root.ramPercent = parseFloat(p[1]) || 0
                } else if (p[0] === "DISKH" && p.length >= 4) {
                    root.diskTotal = p[1]
                    root.diskUsed  = p[2]
                    root.diskFree  = p[3]
                } else if (p[0] === "DISKP" && p[1]) {
                    root.diskPercent = parseFloat(p[1]) || 0
                }
            }
        }
    }

    Timer {
        interval: 5000
        repeat: true
        running: root.visible
        onTriggered: {
            liveStatsProc.running = false
            liveStatsProc.running = true
        }
    }

    // ═════════════════════════════════════════════════════════════════════════
    // منطقة التمرير الرئيسية
    // ═════════════════════════════════════════════════════════════════════════
    Flickable {
        id: scrollArea
        anchors.fill: parent
        contentWidth: width
        contentHeight: pageCol.implicitHeight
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
                Behavior on color { ColorAnimation { duration: 150 } }
            }
            background: Rectangle { color: "transparent" }
        }

        ColumnLayout {
            id: pageCol
            width: scrollArea.width
            spacing: 12

            Item { height: 6 }

            // ═════════════════════════════════════════════════════════════════
            // 1. بطاقة الهوية والبطل (Hero Shell Card)
            // ═════════════════════════════════════════════════════════════════
            ContentCard {
                cardTitle: "Quickshell Desktop Environment"
                cardSubtitle: "Material 3 Expressive Shell • Hyprland Wayland"
                cardIcon: "auto_awesome"
                cardBadge: root.wlProtocol
                elevated: true
                accentColor: Theme.m3_primary
                contentSpacing: 12

                Rectangle {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4; Layout.rightMargin: 4
                    implicitHeight: heroRow.implicitHeight + 28
                    radius: 22
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0.0; color: Qt.alpha(Theme.m3_primaryContainer, 0.68) }
                        GradientStop { position: 1.0; color: Qt.alpha(Theme.m3_tertiaryContainer, 0.38) }
                    }
                    border.color: Qt.alpha(Theme.m3_primary, 0.3)
                    border.width: 1

                    RowLayout {
                        id: heroRow
                        anchors.fill: parent
                        anchors.margins: 16
                        spacing: 16

                        // شعار Squircle متحرك
                        Rectangle {
                            width: 76; height: 76; radius: 26
                            color: Theme.m3_primary
                            border.color: Qt.alpha(Theme.m3_onPrimary, 0.2)
                            border.width: 1.5

                            MaterialSymbol {
                                anchors.centerIn: parent
                                icon: "settings"
                                size: 38
                                filled: true
                                color: Theme.m3_onPrimary

                                RotationAnimation on rotation {
                                    running: root.visible
                                    loops: Animation.Infinite
                                    from: 0; to: 360; duration: 36000
                                }
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 6

                            Text {
                                text: "Quickshell Config"
                                font.pixelSize: 22
                                font.weight: Font.Black
                                color: Theme.m3_onSurface
                            }

                            Text {
                                text: root.tr("واجهة سطح مكتب حديثة مبنية على Qt6/QML بتصميم Material 3 Expressive",
                                              "Modern Qt6/QML desktop shell crafted with Material 3 Expressive")
                                font.pixelSize: 12
                                color: Theme.m3_onSurfaceVariant
                                wrapMode: Text.WordWrap
                                Layout.fillWidth: true
                            }

                            // شارات التقنيات النشطة
                            Flow {
                                Layout.fillWidth: true
                                spacing: 6

                                Repeater {
                                    model: [
                                        { text: "Hyprland", icon: "space_dashboard", bg: Theme.m3_primary, fg: Theme.m3_onPrimary },
                                        { text: root.wlProtocol, icon: "monitor", bg: Theme.m3_secondaryContainer, fg: Theme.m3_onSecondaryContainer },
                                        { text: root.qtVer, icon: "code", bg: Theme.m3_tertiaryContainer, fg: Theme.m3_onTertiaryContainer }
                                    ]
                                    delegate: Rectangle {
                                        required property var modelData
                                        visible: modelData.text !== "" && modelData.text !== "..."
                                        height: 24
                                        implicitWidth: chipRow.implicitWidth + 14
                                        radius: 12
                                        color: modelData.bg

                                        RowLayout {
                                            id: chipRow
                                            anchors.centerIn: parent
                                            spacing: 5
                                            MaterialSymbol { icon: modelData.icon; size: 13; filled: true; color: modelData.fg }
                                            Text {
                                                text: modelData.text
                                                font.pixelSize: 10
                                                font.weight: Font.Black
                                                color: modelData.fg
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // صف أزرار الإجراءات السريعة
                RowLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4; Layout.rightMargin: 4
                    spacing: 8

                    Repeater {
                        model: [
                            { icon: "open_in_new", labelKey: "about_action_github",  args: ["xdg-open", "https://github.com"], tone: Theme.m3_primary },
                            { icon: "folder_open", labelKey: "about_action_config",  args: ["bash", "-c", "xdg-open \"$HOME/.config/quickshell\""], tone: Theme.m3_secondary },
                            { icon: "article",     labelKey: "about_action_logs",    args: ["bash", "-c", "journalctl -xe -n 80 > /tmp/qs-log.txt && xdg-open /tmp/qs-log.txt"], tone: Theme.m3_tertiary },
                            { icon: "restart_alt", labelKey: "about_action_restart", args: ["bash", "-c", "quickshell restart 2>/dev/null || pkill quickshell"], tone: Theme.m3_error }
                        ]
                        delegate: Rectangle {
                            required property var modelData
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            height: 44
                            radius: actionMouse.containsPress ? 11 : 22
                            scale: actionMouse.containsPress ? 0.95 : 1.0
                            color: actionMouse.containsMouse
                                   ? Qt.alpha(modelData.tone, 0.2)
                                   : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.65)
                            border.color: Qt.alpha(modelData.tone, actionMouse.containsMouse ? 0.45 : 0.25)
                            border.width: 1

                            Behavior on color  { ColorAnimation  { duration: 150 } }
                            Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                            Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                            RowLayout {
                                anchors.centerIn: parent
                                spacing: 6
                                MaterialSymbol {
                                    icon: modelData.icon
                                    size: 16
                                    filled: true
                                    color: modelData.tone
                                }
                                Text {
                                    text: Translations.t(modelData.labelKey)
                                    font.pixelSize: 12
                                    font.weight: Font.Black
                                    color: Theme.m3_onSurface
                                    elide: Text.ElideRight
                                }
                            }

                            MouseArea {
                                id: actionMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: Quickshell.execDetached(modelData.args)
                            }
                        }
                    }
                }
            }

            // ═════════════════════════════════════════════════════════════════
            // 2. بطاقة المطور والإصدار (Developer & Build)
            // ═════════════════════════════════════════════════════════════════
            ContentCard {
                cardTitle: Translations.t("about_card_developer")
                cardIcon: "person"
                accentColor: Theme.m3_tertiary
                contentSpacing: 4

                Repeater {
                    model: [
                        { icon: "person",  label: Translations.t("about_name"),      value: "فيصل الوهباني",        copyable: true,  mono: false, valColor: Theme.m3_onSurface },
                        { icon: "code",    label: Translations.t("about_framework"), value: "Quickshell + QML",      copyable: false, mono: false, valColor: Theme.m3_onSurface },
                        { icon: "palette", label: Translations.t("about_design"),    value: "Material 3 Expressive", copyable: false, mono: false, valColor: Theme.m3_tertiary },
                        { icon: "tag",     label: Translations.t("about_version"),   value: root.shellVer,           copyable: true,  mono: true,  valColor: Theme.m3_onSurface },
                        { icon: "memory",  label: "Qt",                              value: root.qtVer,              copyable: true,  mono: true,  valColor: Theme.m3_onSurface },
                        { icon: "monitor", label: Translations.t("about_protocol"),  value: root.wlProtocol,         copyable: false, mono: false, valColor: Theme.m3_onSurface }
                    ]
                    delegate: Rectangle {
                        required property var modelData
                        Layout.fillWidth: true
                        height: 44
                        radius: 14
                        visible: modelData.value !== "—" && modelData.value !== "" && modelData.value !== "..."
                        color: (devRowMouse.containsMouse && modelData.copyable) ? Qt.alpha(Theme.m3_tertiary, 0.08) : "transparent"
                        Behavior on color { ColorAnimation { duration: 150 } }

                        RowLayout {
                            anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 8; spacing: 12
                            Rectangle {
                                width: 28; height: 28; radius: 9
                                color: Qt.alpha(Theme.m3_tertiary, 0.14)
                                MaterialSymbol { anchors.centerIn: parent; icon: modelData.icon; size: 16; filled: true; color: Theme.m3_tertiary }
                            }
                            Text {
                                text: modelData.label
                                font.pixelSize: 12; font.weight: Font.Bold; color: Theme.m3_onSurfaceVariant
                                Layout.preferredWidth: 100; elide: Text.ElideRight
                            }
                            Text {
                                text: modelData.value
                                font.pixelSize: 13; font.weight: Font.Black
                                font.family: modelData.mono ? "monospace" : Appearance.fontchang
                                color: modelData.valColor
                                Layout.fillWidth: true; elide: Text.ElideRight
                            }
                            Rectangle {
                                visible: modelData.copyable
                                width: 30; height: 30; radius: 10
                                opacity: devRowMouse.containsMouse ? 1.0 : 0.45
                                color: devCopyMouse.containsMouse ? Qt.alpha(Theme.m3_tertiary, 0.16) : "transparent"
                                MaterialSymbol { anchors.centerIn: parent; icon: "content_copy"; size: 15; color: Theme.m3_tertiary }
                                MouseArea {
                                    id: devCopyMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: root.copyToClipboard(modelData.value, modelData.label)
                                }
                            }
                        }
                        MouseArea {
                            id: devRowMouse; anchors.fill: parent; z: -1; hoverEnabled: true
                            enabled: modelData.copyable; cursorShape: modelData.copyable ? Qt.PointingHandCursor : Qt.ArrowCursor
                            onClicked: root.copyToClipboard(modelData.value, modelData.label)
                        }
                    }
                }
            }

            // ═════════════════════════════════════════════════════════════════
            // 3. بطاقة النظام (Operating System)
            // ═════════════════════════════════════════════════════════════════
            ContentCard {
                cardTitle: Translations.t("about_card_system")
                cardIcon: "computer"
                cardBadge: root.uptime !== "..." ? root.uptime : ""
                accentColor: Theme.m3_primary
                contentSpacing: 4

                Repeater {
                    model: [
                        { icon: "terminal",        label: Translations.t("about_distro"),   value: root.osName,   copyable: true,  mono: false, valColor: Theme.m3_onSurface },
                        { icon: "developer_board", label: Translations.t("about_kernel"),   value: root.kernel,   copyable: true,  mono: true,  valColor: Theme.m3_onSurface },
                        { icon: "dns",             label: Translations.t("about_device"),   value: root.hostname, copyable: true,  mono: true,  valColor: Theme.m3_onSurface },
                        { icon: "schedule",        label: Translations.t("about_uptime"),   value: root.uptime,   copyable: false, mono: false, valColor: Theme.m3_primary },
                        { icon: "public",          label: Translations.t("about_timezone"), value: root.timezone, copyable: true,  mono: false, valColor: Theme.m3_onSurface },
                        { icon: "language",        label: Translations.t("about_locale"),   value: root.locale,   copyable: true,  mono: false, valColor: Theme.m3_onSurface },
                        { icon: "inventory_2",     label: Translations.t("about_packages"), value: root.packages, copyable: false, mono: false, valColor: Theme.m3_onSurface }
                    ]
                    delegate: Rectangle {
                        required property var modelData
                        Layout.fillWidth: true
                        height: 44
                        radius: 14
                        visible: modelData.value !== "—" && modelData.value !== "" && modelData.value !== "..."
                        color: (sysRowMouse.containsMouse && modelData.copyable) ? Qt.alpha(Theme.m3_primary, 0.08) : "transparent"
                        Behavior on color { ColorAnimation { duration: 150 } }

                        RowLayout {
                            anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 8; spacing: 12
                            Rectangle {
                                width: 28; height: 28; radius: 9
                                color: Qt.alpha(Theme.m3_primary, 0.14)
                                MaterialSymbol { anchors.centerIn: parent; icon: modelData.icon; size: 16; filled: true; color: Theme.m3_primary }
                            }
                            Text {
                                text: modelData.label
                                font.pixelSize: 12; font.weight: Font.Bold; color: Theme.m3_onSurfaceVariant
                                Layout.preferredWidth: 100; elide: Text.ElideRight
                            }
                            Text {
                                text: modelData.value
                                font.pixelSize: 13; font.weight: Font.Black
                                font.family: modelData.mono ? "monospace" : Appearance.fontchang
                                color: modelData.valColor
                                Layout.fillWidth: true; elide: Text.ElideRight
                            }
                            Rectangle {
                                visible: modelData.copyable
                                width: 30; height: 30; radius: 10
                                opacity: sysRowMouse.containsMouse ? 1.0 : 0.45
                                color: sysCopyMouse.containsMouse ? Qt.alpha(Theme.m3_primary, 0.16) : "transparent"
                                MaterialSymbol { anchors.centerIn: parent; icon: "content_copy"; size: 15; color: Theme.m3_primary }
                                MouseArea {
                                    id: sysCopyMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: root.copyToClipboard(modelData.value, modelData.label)
                                }
                            }
                        }
                        MouseArea {
                            id: sysRowMouse; anchors.fill: parent; z: -1; hoverEnabled: true
                            enabled: modelData.copyable; cursorShape: modelData.copyable ? Qt.PointingHandCursor : Qt.ArrowCursor
                            onClicked: root.copyToClipboard(modelData.value, modelData.label)
                        }
                    }
                }
            }

            // ═════════════════════════════════════════════════════════════════
            // 4. بطاقة العتاد والموارد (Hardware & Live Resources)
            // ═════════════════════════════════════════════════════════════════
            ContentCard {
                cardTitle: Translations.t("about_card_hardware")
                cardIcon: "memory"
                cardBadge: root.cpuCores !== "..." ? root.cpuCores : ""
                accentColor: Theme.m3_secondary
                contentSpacing: 8

                Repeater {
                    model: [
                        { icon: "memory",          label: Translations.t("about_cpu"),   value: root.cpuModel, copyable: true },
                        { icon: "grid_view",       label: Translations.t("about_cores"), value: root.cpuCores, copyable: false },
                        { icon: "videogame_asset", label: Translations.t("about_gpu"),   value: root.gpuModel, copyable: true }
                    ]
                    delegate: Rectangle {
                        required property var modelData
                        Layout.fillWidth: true
                        height: 44
                        radius: 14
                        visible: modelData.value !== "—" && modelData.value !== "" && modelData.value !== "..."
                        color: (hwRowMouse.containsMouse && modelData.copyable) ? Qt.alpha(Theme.m3_secondary, 0.08) : "transparent"
                        Behavior on color { ColorAnimation { duration: 150 } }

                        RowLayout {
                            anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 8; spacing: 12
                            Rectangle {
                                width: 28; height: 28; radius: 9
                                color: Qt.alpha(Theme.m3_secondary, 0.14)
                                MaterialSymbol { anchors.centerIn: parent; icon: modelData.icon; size: 16; filled: true; color: Theme.m3_secondary }
                            }
                            Text {
                                text: modelData.label
                                font.pixelSize: 12; font.weight: Font.Bold; color: Theme.m3_onSurfaceVariant
                                Layout.preferredWidth: 100; elide: Text.ElideRight
                            }
                            Text {
                                text: modelData.value
                                font.pixelSize: 13; font.weight: Font.Black
                                color: Theme.m3_onSurface
                                Layout.fillWidth: true; elide: Text.ElideRight
                            }
                            Rectangle {
                                visible: modelData.copyable
                                width: 30; height: 30; radius: 10
                                opacity: hwRowMouse.containsMouse ? 1.0 : 0.45
                                color: hwCopyMouse.containsMouse ? Qt.alpha(Theme.m3_secondary, 0.16) : "transparent"
                                MaterialSymbol { anchors.centerIn: parent; icon: "content_copy"; size: 15; color: Theme.m3_secondary }
                                MouseArea {
                                    id: hwCopyMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: root.copyToClipboard(modelData.value, modelData.label)
                                }
                            }
                        }
                        MouseArea {
                            id: hwRowMouse; anchors.fill: parent; z: -1; hoverEnabled: true
                            enabled: modelData.copyable; cursorShape: modelData.copyable ? Qt.PointingHandCursor : Qt.ArrowCursor
                            onClicked: root.copyToClipboard(modelData.value, modelData.label)
                        }
                    }
                }

                // شبكة ثنائية لاستهلاك الذاكرة والتخزين
                GridLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4; Layout.rightMargin: 4
                    Layout.topMargin: 4
                    columns: 2
                    columnSpacing: 8
                    rowSpacing: 8

                    // بطاقة استهلاك الذاكرة RAM
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        implicitHeight: ramCol.implicitHeight + 22
                        radius: 18
                        color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.48)
                        border.color: Qt.alpha(Theme.m3_secondary, 0.25)
                        border.width: 1

                        ColumnLayout {
                            id: ramCol
                            anchors.top: parent.top; anchors.left: parent.left; anchors.right: parent.right
                            anchors.margins: 12
                            spacing: 8

                            RowLayout {
                                Layout.fillWidth: true; spacing: 8
                                Rectangle {
                                    width: 30; height: 30; radius: 10
                                    color: Qt.alpha(Theme.m3_secondary, 0.16)
                                    MaterialSymbol { anchors.centerIn: parent; icon: "straighten"; size: 16; filled: true; color: Theme.m3_secondary }
                                }
                                Text {
                                    text: Translations.t("about_ram")
                                    font.pixelSize: 13; font.weight: Font.Bold; color: Theme.m3_onSurface
                                    Layout.fillWidth: true
                                }
                                Rectangle {
                                    height: 22; implicitWidth: ramPctTxt.implicitWidth + 12; radius: 11
                                    color: Qt.alpha(Theme.m3_secondary, 0.16)
                                    Text {
                                        id: ramPctTxt; anchors.centerIn: parent
                                        text: Math.round(root.ramPercent * 100) + "%"
                                        font.pixelSize: 11; font.weight: Font.Black; color: Theme.m3_secondary
                                    }
                                }
                            }

                            ProgressBar {
                                Layout.fillWidth: true
                                orientation: ProgressBar.Orientation.Horizontal
                                value: root.ramPercent
                                barHeight: 8
                                gapSize: 4
                                barColor: Theme.m3_secondary
                                trackColor: Qt.alpha(Theme.m3_secondary, 0.14)
                            }

                            Text {
                                text: root.ramUsed + " / " + root.ramTotal + "  (" + Translations.t("about_free") + ": " + root.ramFree + ")"
                                font.pixelSize: 11; font.family: "monospace"; font.weight: Font.DemiBold
                                color: Theme.m3_onSurfaceVariant
                                elide: Text.ElideRight; Layout.fillWidth: true
                            }
                        }
                    }

                    // بطاقة استهلاك التخزين Disk
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        implicitHeight: diskCol.implicitHeight + 22
                        radius: 18
                        color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.48)
                        border.color: Qt.alpha(Theme.m3_tertiary, 0.25)
                        border.width: 1

                        ColumnLayout {
                            id: diskCol
                            anchors.top: parent.top; anchors.left: parent.left; anchors.right: parent.right
                            anchors.margins: 12
                            spacing: 8

                            RowLayout {
                                Layout.fillWidth: true; spacing: 8
                                Rectangle {
                                    width: 30; height: 30; radius: 10
                                    color: Qt.alpha(Theme.m3_tertiary, 0.16)
                                    MaterialSymbol { anchors.centerIn: parent; icon: "storage"; size: 16; filled: true; color: Theme.m3_tertiary }
                                }
                                Text {
                                    text: Translations.t("about_disk")
                                    font.pixelSize: 13; font.weight: Font.Bold; color: Theme.m3_onSurface
                                    Layout.fillWidth: true
                                }
                                Rectangle {
                                    height: 22; implicitWidth: diskPctTxt.implicitWidth + 12; radius: 11
                                    color: Qt.alpha(Theme.m3_tertiary, 0.16)
                                    Text {
                                        id: diskPctTxt; anchors.centerIn: parent
                                        text: Math.round(root.diskPercent * 100) + "%"
                                        font.pixelSize: 11; font.weight: Font.Black; color: Theme.m3_tertiary
                                    }
                                }
                            }

                            ProgressBar {
                                Layout.fillWidth: true
                                orientation: ProgressBar.Orientation.Horizontal
                                value: root.diskPercent
                                barHeight: 8
                                gapSize: 4
                                barColor: Theme.m3_tertiary
                                trackColor: Qt.alpha(Theme.m3_tertiary, 0.14)
                            }

                            Text {
                                text: root.diskUsed + " / " + root.diskTotal + "  (" + Translations.t("about_free") + ": " + root.diskFree + ")"
                                font.pixelSize: 11; font.family: "monospace"; font.weight: Font.DemiBold
                                color: Theme.m3_onSurfaceVariant
                                elide: Text.ElideRight; Layout.fillWidth: true
                            }
                        }
                    }
                }
            }

            // ═════════════════════════════════════════════════════════════════
            // 5. بطاقة بيئة سطح المكتب (Desktop Environment)
            // ═════════════════════════════════════════════════════════════════
            ContentCard {
                cardTitle: Translations.t("about_card_environment")
                cardIcon: "space_dashboard"
                accentColor: Theme.m3_error
                collapsible: true
                contentSpacing: 4

                Repeater {
                    model: [
                        { icon: "space_dashboard", label: Translations.t("about_wm"),        value: "Hyprland",     valColor: Theme.m3_error },
                        { icon: "toolbar",         label: Translations.t("about_shell"),     value: "Quickshell",   valColor: Theme.m3_onSurface },
                        { icon: "palette",         label: Translations.t("about_graphics"),  value: "Qt 6.x / QML", valColor: Theme.m3_onSurface },
                        { icon: "volume_up",       label: Translations.t("about_audio"),     value: "PipeWire",     valColor: Theme.m3_onSurface },
                        { icon: "bluetooth",       label: Translations.t("about_bluetooth"), value: "BlueZ",        valColor: Theme.m3_onSurface }
                    ]
                    delegate: Rectangle {
                        required property var modelData
                        Layout.fillWidth: true
                        height: 44
                        radius: 14
                        color: "transparent"

                        RowLayout {
                            anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 8; spacing: 12
                            Rectangle {
                                width: 28; height: 28; radius: 9
                                color: Qt.alpha(Theme.m3_error, 0.14)
                                MaterialSymbol { anchors.centerIn: parent; icon: modelData.icon; size: 16; filled: true; color: Theme.m3_error }
                            }
                            Text {
                                text: modelData.label
                                font.pixelSize: 12; font.weight: Font.Bold; color: Theme.m3_onSurfaceVariant
                                Layout.preferredWidth: 100; elide: Text.ElideRight
                            }
                            Text {
                                text: modelData.value
                                font.pixelSize: 13; font.weight: Font.Black
                                color: modelData.valColor
                                Layout.fillWidth: true; elide: Text.ElideRight
                            }
                        }
                    }
                }
            }

            // ═════════════════════════════════════════════════════════════════
            // 6. زر تصدير ونسخ ملخص النظام
            // ═════════════════════════════════════════════════════════════════
            Rectangle {
                Layout.fillWidth: true
                Layout.leftMargin: 64; Layout.rightMargin: 64
                height: 52
                radius: exportMouse.containsPress ? 14 : 26
                scale: exportMouse.containsPress ? 0.96 : 1.0
                color: exportMouse.containsMouse ? Theme.m3_primary : Theme.m3_primaryContainer
                border.color: Qt.alpha(Theme.m3_primary, 0.4)
                border.width: 1

                Behavior on color  { ColorAnimation  { duration: 160 } }
                Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                RowLayout {
                    anchors.centerIn: parent
                    spacing: 10

                    MaterialSymbol {
                        icon: "content_copy"
                        size: 19
                        filled: true
                        color: exportMouse.containsMouse ? Theme.m3_onPrimary : Theme.m3_onPrimaryContainer
                    }

                    Text {
                        text: Translations.t("about_copy_summary")
                        font.pixelSize: 13
                        font.weight: Font.Black
                        color: exportMouse.containsMouse ? Theme.m3_onPrimary : Theme.m3_onPrimaryContainer
                    }
                }

                MouseArea {
                    id: exportMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        const summary =
                            "=== Quickshell System Info ===\n" +
                            "OS:      " + root.osName   + "\n" +
                            "Kernel:  " + root.kernel   + "\n" +
                            "Host:    " + root.hostname + "\n" +
                            "CPU:     " + root.cpuModel + " (" + root.cpuCores + ")\n" +
                            "GPU:     " + root.gpuModel + "\n" +
                            "RAM:     " + root.ramUsed  + " / " + root.ramTotal + " (Free: " + root.ramFree + ")\n" +
                            "Disk:    " + root.diskUsed + " / " + root.diskTotal + " (Free: " + root.diskFree + ")\n" +
                            "Uptime:  " + root.uptime   + "\n" +
                            "WM:      Hyprland\n" +
                            "Shell:   Quickshell " + root.shellVer + "\n" +
                            "Qt:      " + root.qtVer
                        root.copyToClipboard(summary, Translations.t("about_summary_label"))
                    }
                }
            }

            Item { height: 24 }
        }
    }

    // ── إشعار النسخ العائم (Expressive Floating Toast) ──
    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 24
        z: 50

        height: 44
        implicitWidth: toastRow.implicitWidth + 32
        radius: 22
        color: Theme.m3_inverseSurface

        visible: opacity > 0
        opacity: root.showCopied ? 1.0 : 0.0
        Behavior on opacity { NumberAnimation { duration: 220; easing.type: Easing.InOutQuad } }

        transform: Translate {
            y: root.showCopied ? 0 : 14
            Behavior on y { NumberAnimation { duration: 300; easing.type: Easing.OutBack; easing.overshoot: 1.2 } }
        }

        RowLayout {
            id: toastRow
            anchors.centerIn: parent
            spacing: 8

            MaterialSymbol {
                icon: "check_circle"
                size: 17
                filled: true
                color: Theme.m3_inverseOnSurface
            }

            Text {
                id: toastTxt
                text: Translations.t("about_copied_prefix") + " " + root.copiedLabel
                font.pixelSize: 12
                font.weight: Font.Black
                color: Theme.m3_inverseOnSurface
            }
        }
    }
}