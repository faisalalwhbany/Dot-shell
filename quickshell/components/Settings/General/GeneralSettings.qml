// components/Settings/GeneralSettings.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import qs.themes 1.0
import qs.Config
import qs.services
import qs.modules
import qs.components.Settings

Item {
    id: root
    Layout.fillWidth:  true
    Layout.fillHeight: true

    readonly property bool isRtl: Qt.locale().name.indexOf("ar") === 0
    function tr(arText, enText) { return isRtl ? arText : enText }

    property int activeNavIndex: 0
    property bool isAutoScrolling: false

    readonly property var navCategories: [
        { ar: "المظهر",     en: "Look",     icon: "animation", targetItem: animSec },
        { ar: "النصوص",     en: "Text",     icon: "text_fields", targetItem: textSec },
        { ar: "اللغة",      en: "Locale",   icon: "language",  targetItem: localeSec },
        { ar: "المفاتيح",   en: "Keyboard", icon: "keyboard",  targetItem: kbSec },
        { ar: "النظام",     en: "System",   icon: "tune",      targetItem: perfSec }
    ]

    function fpsToSlider(interval) {
        var fps = Math.round(1000 / Math.max(interval, 1))
        fps = Math.min(165, Math.max(20, fps))
        return (fps - 20) / 145 * 100
    }
    function sliderToFps(v) {
        return Math.round(20 + (v / 100) * 145)
    }

    NumberAnimation {
        id: scrollAnim
        target: scrollArea
        property: "contentY"
        duration: 380
        easing.type: Easing.OutCubic
        onStopped: root.isAutoScrolling = false
    }

    // ══════════════════════════════════════════
    // ── Processes ──
    // ══════════════════════════════════════════
    Process {
        id: autostartEnableProc; running: false
        command: ["bash", "-c",
            "mkdir -p ~/.config/autostart && " +
            "{ cp ~/.config/quickshell/quickshell.desktop ~/.config/autostart/ 2>/dev/null || " +
            "printf '[Desktop Entry]\\nType=Application\\nName=Quickshell\\nExec=quickshell\\n" +
            "X-GNOME-Autostart-enabled=true\\n' > ~/.config/autostart/quickshell.desktop; } && " +
            "notify-send 'Quickshell' '" + Translations.t("autostart_enabled") + "'"]
    }

    Process {
        id: autostartDisableProc; running: false
        command: ["bash", "-c",
            "rm -f ~/.config/autostart/quickshell.desktop && " +
            "notify-send 'Quickshell' '" + Translations.t("autostart_disabled") + "'"]
    }

    Process {
        id: exportProc; running: false
        command: ["bash", "-c",
            "src=$(ls ~/.config/quickshell/*.conf 2>/dev/null | head -1); " +
            "[ -z \"$src\" ] && src=\"$HOME/.config/quickshell/quickshell.conf\"; " +
            "dest=\"$HOME/quickshell-backup-$(date +%Y%m%d-%H%M).conf\"; " +
            "cp \"$src\" \"$dest\" && " +
            "notify-send 'Quickshell' \"" + Translations.t("export_success") + " $(basename $dest) ✓\" || " +
            "notify-send -u critical 'Quickshell' '" + Translations.t("export_fail") + "'"]
    }

    Process {
        id: importProc; running: false
        command: ["bash", "-c",
            "latest=$(ls -t ~/quickshell-backup-*.conf 2>/dev/null | head -1); " +
            "[ -n \"$latest\" ] && " +
            "cp \"$latest\" ~/.config/quickshell/quickshell.conf && " +
            "notify-send 'Quickshell' \"" + Translations.t("import_success") + ": $(basename $latest)\" || " +
            "notify-send -u critical 'Quickshell' '" + Translations.t("import_fail") + "'"]
    }

    Process {
        id: clearHistProc; running: false
        command: ["bash", "-c",
            "cliphist wipe 2>/dev/null; " +
            "rm -f ~/.cache/quickshell/history.json ~/.cache/quickshell/clipboard.json; " +
            "notify-send 'Quickshell' '" + Translations.t("clipboard_cleared") + "' --icon=edit-clear"]
    }

    Process {
        id: sessionSaveProc; running: false
        command: ["bash", "-c",
            "mkdir -p ~/.cache/quickshell; " +
            "hyprctl clients -j 2>/dev/null | " +
            "python3 -c \"" +
            "import sys, json; clients = json.load(sys.stdin); " +
            "session = [{'class': c['class'], 'title': c['title']} " +
            "           for c in clients if c['class'] != '']; " +
            "print(json.dumps(session))\" " +
            "> ~/.cache/quickshell/session.json && " +
            "notify-send 'Quickshell' '" + Translations.t("session_saved") + "'"]
    }

    Process {
        id: sessionRestoreProc; running: false
        command: ["bash", "-c",
            "session=\"$HOME/.cache/quickshell/session.json\"; " +
            "[ -f \"$session\" ] || { notify-send -u critical 'Quickshell' '" + Translations.t("session_not_found") + "'; exit 1; }; " +
            "python3 -c \"" +
            "import json, subprocess, time; " +
            "f = open('$HOME/.cache/quickshell/session.json'); " +
            "clients = json.load(f); f.close(); " +
            "[subprocess.Popen(['gtk-launch', c['class']]) or time.sleep(0.3) " +
            " for c in clients if c.get('class')]; \" && " +
            "notify-send 'Quickshell' '" + Translations.t("session_restored") + "'"]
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
                                    text: root.isRtl ? navChip.modelData.ar : navChip.modelData.en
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
                policy: ScrollBar.AsNeeded; width: 6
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

                // 1. الحركات والتأثيرات
                AnimationsCard { id: animSec }

                // 2. الحجم والمقياس وانحناء الزوايا
                ContentCard {
                    cardTitle: Translations.t("section_scale")
                    cardIcon: "aspect_ratio"
                    cardBadge: SettingsManager.uiScale.toFixed(1) + "×"
                    accentColor: Theme.m3_primary
                    contentSpacing: 10

                    // حجم الواجهة
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.leftMargin: 4; Layout.rightMargin: 4
                        height: 74; radius: 20
                        color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.48)
                        border.color: Qt.alpha(Theme.m3_outlineVariant, 0.28); border.width: 1

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 14; anchors.rightMargin: 14
                            spacing: 12

                            Rectangle {
                                width: 38; height: 38; radius: 13
                                color: Qt.alpha(Theme.m3_primary, 0.15)
                                MaterialSymbol { anchors.centerIn: parent; icon: "zoom_in"; size: 19; filled: true; color: Theme.m3_primary }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true; spacing: 4
                                RowLayout {
                                    Layout.fillWidth: true
                                    StyledText {
                                        text: Translations.t("ui_scale")
                                        role: "label"; size: "lg"; Layout.fillWidth: true
                                    }
                                    Rectangle {
                                        height: 22; implicitWidth: _usVal.implicitWidth + 12; radius: 11
                                        color: Theme.m3_primaryContainer
                                        Text {
                                            id: _usVal; anchors.centerIn: parent
                                            text: SettingsManager.uiScale.toFixed(1) + "×"
                                            font.pixelSize: 11; font.weight: Font.Black
                                            color: Theme.m3_onPrimaryContainer
                                        }
                                    }
                                }

                                StyleSlider {
                                    Layout.fillWidth: true; Layout.preferredHeight: 32; size: "s"
                                    from: 0; to: 100; stepSize: 1
                                    value: (SettingsManager.uiScale - 0.8) / 0.7 * 100
                                    showToolTip: false; iconText: ""; scrollEnabled: false
                                    onUserMoved:    function(v) { SettingsManager.uiScale = parseFloat((0.8 + (v / 100) * 0.7).toFixed(1)) }
                                    onUserReleased: function(v) { SettingsManager.uiScale = parseFloat((0.8 + (v / 100) * 0.7).toFixed(1)) }
                                }
                            }
                        }
                    }

                    // انحناء الزوايا
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.leftMargin: 4; Layout.rightMargin: 4
                        implicitHeight: cornerCol.implicitHeight + 22
                        radius: 20
                        color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.48)
                        border.color: Qt.alpha(Theme.m3_outlineVariant, 0.28); border.width: 1

                        ColumnLayout {
                            id: cornerCol
                            anchors.top: parent.top; anchors.left: parent.left; anchors.right: parent.right
                            anchors.margins: 12
                            spacing: 10

                            RowLayout {
                                Layout.fillWidth: true; spacing: 10

                                Rectangle {
                                    width: 38; height: 38
                                    radius: Math.max(4, SettingsManager.cornerRadius - 6)
                                    color: Theme.m3_primaryContainer
                                    Behavior on radius { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }

                                    MaterialSymbol {
                                        anchors.centerIn: parent
                                        icon: "rounded_corner"; size: 19; filled: true; color: Theme.m3_onPrimaryContainer
                                    }
                                }

                                StyledText {
                                    text: Translations.t("theme_corner")
                                    role: "title"; size: "sm"; customWeight: Font.Black
                                    Layout.fillWidth: true; color: Theme.m3_onSurface
                                }

                                Rectangle {
                                    height: 22; implicitWidth: _cLbl.implicitWidth + 12; radius: 11
                                    color: Qt.alpha(Theme.m3_primary, 0.16)
                                    Text {
                                        id: _cLbl; anchors.centerIn: parent
                                        text: {
                                            var r = SettingsManager.cornerRadius
                                            if (r === 0)  return Translations.t("corner_sharp")
                                            if (r <= 8)   return Translations.t("corner_slight")
                                            if (r <= 16)  return Translations.t("corner_medium")
                                            if (r <= 24)  return Translations.t("corner_round")
                                            return Translations.t("corner_full")
                                        }
                                        font.pixelSize: 10; font.weight: Font.Black; color: Theme.m3_primary
                                    }
                                }
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 6

                                Repeater {
                                    model: [
                                        { value: 0,  labelKey: "corner_sharp"  },
                                        { value: 8,  labelKey: "corner_slight" },
                                        { value: 16, labelKey: "corner_medium" },
                                        { value: 24, labelKey: "corner_round"  },
                                        { value: 32, labelKey: "corner_full"   }
                                    ]
                                    delegate: Rectangle {
                                        required property var modelData
                                        readonly property bool isSelected: SettingsManager.cornerRadius === modelData.value

                                        Layout.fillWidth: true
                                        Layout.preferredWidth: 1
                                        height: 38
                                        radius: _sM.containsPress ? 10 : 19
                                        scale: _sM.containsPress ? 0.94 : 1.0
                                        color: isSelected
                                            ? Theme.m3_primary
                                            : (_sM.containsMouse ? Theme.m3_primaryContainer : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.75))
                                        border.color: isSelected ? Theme.m3_primary : Qt.alpha(Theme.m3_outlineVariant, 0.3)
                                        border.width: 1

                                        Behavior on color  { ColorAnimation  { duration: 150 } }
                                        Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                                        Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                                        RowLayout {
                                            anchors.centerIn: parent; spacing: 5
                                            Rectangle {
                                                width: 14; height: 14
                                                radius: modelData.value / 2.2
                                                color: "transparent"
                                                border.color: isSelected ? Theme.m3_onPrimary : Theme.m3_primary
                                                border.width: 1.5
                                            }
                                            Text {
                                                text: Translations.t(modelData.labelKey)
                                                font.pixelSize: 11; font.weight: isSelected ? Font.Black : Font.Bold
                                                color: isSelected ? Theme.m3_onPrimary : Theme.m3_onSurface
                                            }
                                        }

                                        MouseArea {
                                            id: _sM; anchors.fill: parent
                                            hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                            onClicked: SettingsManager.cornerRadius = modelData.value
                                        }
                                    }
                                }
                            }

                            StyleSlider {
                                Layout.fillWidth: true; Layout.preferredHeight: 32
                                size: "s"; stepMode: true; from: 0; to: 32
                                steps: [0, 8, 16, 24, 32]
                                stepLabels: ["0px","8px","16px","24px","32px"]
                                value: SettingsManager.cornerRadius
                                showToolTip: false; iconText: ""; scrollEnabled: false
                                onUserMoved:    function(v) { SettingsManager.cornerRadius = v }
                                onUserReleased: function(v) { SettingsManager.cornerRadius = v }
                            }
                        }
                    }

                    // تنبيه إعادة التشغيل
                    Rectangle {
                        Layout.fillWidth: true; Layout.leftMargin: 4; Layout.rightMargin: 4
                        implicitHeight: _scaleHintRow.implicitHeight + 14
                        radius: 14
                        color: Qt.alpha(Theme.m3_primaryContainer, 0.45)
                        border.color: Qt.alpha(Theme.m3_primary, 0.3); border.width: 1
                        visible: SettingsManager.uiScale !== 1.0

                        RowLayout {
                            id: _scaleHintRow
                            anchors.fill: parent; anchors.margins: 8; spacing: 8
                            MaterialSymbol { icon: "info"; size: 15; filled: true; color: Theme.m3_primary }
                            StyledText {
                                text: Translations.t("scale_restart_hint")
                                role: "caption"; size: "lg"
                                Layout.fillWidth: true; wrapMode: Text.WordWrap
                                color: Theme.m3_onPrimaryContainer
                            }
                        }
                    }
                }

                // 3. النصوص والخطوط
                TextSettingsSection { id: textSec }

                // 4. اللغة والمنطقة
                LocaleRegionCard { id: localeSec }

                // 5. لوحة المفاتيح
                KeyboardCard { id: kbSec }

                // 6. الأداء
                ContentCard {
                    id: perfSec
                    cardTitle: Translations.t("section_performance")
                    cardIcon: "speed"
                    cardBadge: SettingsManager.powerSaveMode ? "ECO" : (Math.round(1000 / Math.max(SettingsManager.renderInterval, 1)) + " FPS")
                    accentColor: Theme.m3_tertiary
                    collapsible: true
                    contentSpacing: 8

                    SwitchOption {
                        title: Translations.t("power_save_mode")
                        description: Translations.t("power_save_mode_desc")
                        icon: "󰁻"
                        checked: SettingsManager.powerSaveMode
                        onToggled: function(v) { SettingsManager.powerSaveMode = v }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.leftMargin: 4; Layout.rightMargin: 4
                        height: 72; radius: 20
                        opacity: SettingsManager.powerSaveMode ? 0.4 : 1.0
                        color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.48)
                        border.color: Qt.alpha(Theme.m3_outlineVariant, 0.28); border.width: 1
                        Behavior on opacity { NumberAnimation { duration: 200 } }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 14; anchors.rightMargin: 14
                            spacing: 12

                            Rectangle {
                                width: 38; height: 38; radius: 13
                                color: Qt.alpha(Theme.m3_tertiary, 0.15)
                                MaterialSymbol { anchors.centerIn: parent; icon: "speed"; size: 19; filled: true; color: Theme.m3_tertiary }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true; spacing: 4
                                RowLayout {
                                    Layout.fillWidth: true
                                    Text { text: Translations.t("render_rate"); font.pixelSize: 13; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.fillWidth: true }
                                    Rectangle {
                                        height: 22; implicitWidth: _fpsVal.implicitWidth + 12; radius: 11
                                        color: Theme.m3_tertiaryContainer
                                        Text {
                                            id: _fpsVal; anchors.centerIn: parent
                                            text: Math.round(1000 / Math.max(SettingsManager.renderInterval, 1)) + " fps"
                                            font.pixelSize: 11; font.weight: Font.Black; color: Theme.m3_onTertiaryContainer
                                        }
                                    }
                                }
                                StyleSlider {
                                    Layout.fillWidth: true; Layout.preferredHeight: 32; size: "s"
                                    from: 0; to: 100; stepSize: 1
                                    value: fpsToSlider(SettingsManager.renderInterval)
                                    enabled: !SettingsManager.powerSaveMode
                                    showToolTip: false; iconText: ""; scrollEnabled: false
                                    onUserMoved:    function(v) { SettingsManager.renderInterval = Math.round(1000 / sliderToFps(v)) }
                                    onUserReleased: function(v) { SettingsManager.renderInterval = Math.round(1000 / sliderToFps(v)) }
                                }
                            }
                        }
                    }

                    SwitchOption {
                        title: Translations.t("gpu_accel")
                        description: Translations.t("gpu_accel_desc")
                        icon: "󰾲"
                        checked: SettingsManager.gpuAccel
                        onToggled: function(v) { SettingsManager.gpuAccel = v }
                    }
                }

                // 7. بدء التشغيل والجلسة
                ContentCard {
                    cardTitle: Translations.t("section_startup")
                    cardIcon: "power_settings_new"
                    accentColor: Theme.m3_primary
                    collapsible: true
                    contentSpacing: 8

                    SwitchOption {
                        title: Translations.t("autostart")
                        description: Translations.t("autostart_desc")
                        icon: "󰐥"
                        checked: SettingsManager.autostart
                        onToggled: function(v) {
                            SettingsManager.autostart = v
                            if (v) autostartEnableProc.running  = true
                            else   autostartDisableProc.running = true
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.leftMargin: 4; Layout.rightMargin: 4
                        height: 72; radius: 20
                        opacity: SettingsManager.autostart ? 1.0 : 0.4
                        color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.48)
                        border.color: Qt.alpha(Theme.m3_outlineVariant, 0.28); border.width: 1
                        Behavior on opacity { NumberAnimation { duration: 200 } }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 14; anchors.rightMargin: 14
                            spacing: 12

                            Rectangle {
                                width: 38; height: 38; radius: 13
                                color: Qt.alpha(Theme.m3_primary, 0.15)
                                MaterialSymbol { anchors.centerIn: parent; icon: "timer"; size: 19; filled: true; color: Theme.m3_primary }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true; spacing: 4
                                RowLayout {
                                    Layout.fillWidth: true
                                    Text { text: Translations.t("startup_delay"); font.pixelSize: 13; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.fillWidth: true }
                                    Rectangle {
                                        height: 22; implicitWidth: _sdVal.implicitWidth + 12; radius: 11
                                        color: Theme.m3_primaryContainer
                                        Text {
                                            id: _sdVal; anchors.centerIn: parent
                                            text: SettingsManager.startupDelay === 0
                                                ? Translations.t("startup_instant")
                                                : SettingsManager.startupDelay + "s"
                                            font.pixelSize: 11; font.weight: Font.Black; color: Theme.m3_onPrimaryContainer
                                        }
                                    }
                                }
                                StyleSlider {
                                    Layout.fillWidth: true; Layout.preferredHeight: 32; size: "s"
                                    from: 0; to: 100; stepSize: 10
                                    value: SettingsManager.startupDelay / 10 * 100
                                    enabled: SettingsManager.autostart
                                    showToolTip: false; iconText: ""; scrollEnabled: false
                                    onUserMoved:    function(v) { SettingsManager.startupDelay = Math.round((v / 100) * 10) }
                                    onUserReleased: function(v) { SettingsManager.startupDelay = Math.round((v / 100) * 10) }
                                }
                            }
                        }
                    }

                    SwitchOption {
                        title: Translations.t("restore_session")
                        description: Translations.t("restore_session_desc")
                        icon: "󰦛"
                        checked: SettingsManager.restoreSession
                        onToggled: function(v) {
                            SettingsManager.restoreSession = v
                            if (v) { sessionSaveProc.running = false; sessionSaveProc.running = true }
                        }
                    }

                    RowLayout {
                        visible: SettingsManager.restoreSession
                        Layout.fillWidth: true
                        Layout.leftMargin: 4; Layout.rightMargin: 4
                        spacing: 8

                        Rectangle {
                            Layout.fillWidth: true; Layout.preferredWidth: 1
                            height: 42; radius: _saveM.containsPress ? 11 : 21
                            scale: _saveM.containsPress ? 0.95 : 1.0
                            color: _saveM.containsMouse ? Theme.m3_primary : Theme.m3_primaryContainer
                            border.color: Qt.alpha(Theme.m3_primary, 0.35); border.width: 1
                            Behavior on color  { ColorAnimation  { duration: 150 } }
                            Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                            Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                            RowLayout {
                                anchors.centerIn: parent; spacing: 6
                                MaterialSymbol { icon: "save"; size: 16; filled: true; color: _saveM.containsMouse ? Theme.m3_onPrimary : Theme.m3_onPrimaryContainer }
                                Text { text: Translations.t("session_save_now"); font.pixelSize: 12; font.weight: Font.Black; color: _saveM.containsMouse ? Theme.m3_onPrimary : Theme.m3_onPrimaryContainer }
                            }
                            MouseArea {
                                id: _saveM; anchors.fill: parent
                                hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: { sessionSaveProc.running = false; sessionSaveProc.running = true }
                            }
                        }

                        Rectangle {
                            Layout.fillWidth: true; Layout.preferredWidth: 1
                            height: 42; radius: _restoreM.containsPress ? 11 : 21
                            scale: _restoreM.containsPress ? 0.95 : 1.0
                            color: _restoreM.containsMouse ? Theme.m3_secondary : Theme.m3_secondaryContainer
                            border.color: Qt.alpha(Theme.m3_secondary, 0.35); border.width: 1
                            Behavior on color  { ColorAnimation  { duration: 150 } }
                            Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                            Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                            RowLayout {
                                anchors.centerIn: parent; spacing: 6
                                MaterialSymbol { icon: "restore"; size: 16; filled: true; color: _restoreM.containsMouse ? Theme.m3_onSecondary : Theme.m3_onSecondaryContainer }
                                Text { text: Translations.t("session_restore_now"); font.pixelSize: 12; font.weight: Font.Black; color: _restoreM.containsMouse ? Theme.m3_onSecondary : Theme.m3_onSecondaryContainer }
                            }
                            MouseArea {
                                id: _restoreM; anchors.fill: parent
                                hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: { sessionRestoreProc.running = false; sessionRestoreProc.running = true }
                            }
                        }
                    }
                }

                // 8. الخصوصية
                ContentCard {
                    cardTitle: Translations.t("section_privacy")
                    cardIcon: "shield"
                    accentColor: Theme.m3_error
                    collapsible: true
                    contentSpacing: 8

                    SwitchOption {
                        title: Translations.t("save_clipboard_history")
                        description: Translations.t("save_clipboard_history_desc")
                        icon: "󰅎"; checked: SettingsManager.clipboardHistory
                        onToggled: function(v) { SettingsManager.clipboardHistory = v }
                    }
                    SwitchOption {
                        title: Translations.t("save_app_history")
                        description: Translations.t("save_app_history_desc")
                        icon: "󰋚"; checked: SettingsManager.appHistory
                        onToggled: function(v) { SettingsManager.appHistory = v }
                    }
                    SwitchOption {
                        title: Translations.t("send_analytics")
                        description: Translations.t("send_analytics_desc")
                        icon: "󰆸"; checked: SettingsManager.sendAnalytics
                        onToggled: function(v) { SettingsManager.sendAnalytics = v }
                    }

                    Rectangle {
                        Layout.fillWidth: true; Layout.leftMargin: 4; Layout.rightMargin: 4
                        height: 44; radius: _clrAllM.containsPress ? 12 : 22
                        scale: _clrAllM.containsPress ? 0.96 : 1.0
                        color: _clrAllM.containsMouse ? Theme.m3_error : Qt.alpha(Theme.m3_error, 0.14)
                        border.color: Qt.alpha(Theme.m3_error, 0.35); border.width: 1
                        Behavior on color  { ColorAnimation  { duration: 150 } }
                        Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                        Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                        RowLayout {
                            anchors.centerIn: parent; spacing: 8
                            MaterialSymbol { icon: "delete_sweep"; size: 17; color: _clrAllM.containsMouse ? Theme.m3_onError : Theme.m3_error }
                            Text {
                                text: Translations.t("clear_all_history")
                                font.pixelSize: 12; font.weight: Font.Black
                                color: _clrAllM.containsMouse ? Theme.m3_onError : Theme.m3_error
                            }
                        }
                        MouseArea {
                            id: _clrAllM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                SettingsManager.appHistory       = false
                                SettingsManager.clipboardHistory = false
                                clearHistProc.running = true
                            }
                        }
                    }
                }

                // 9. الحافظة
                ContentCard {
                    cardTitle: Translations.t("section_clipboard")
                    cardIcon: "content_paste"
                    cardBadge: SettingsManager.clipboardHistory ? (SettingsManager.clipboardMaxItems + " " + Translations.t("items")) : "OFF"
                    accentColor: Theme.m3_secondary
                    collapsible: true
                    contentSpacing: 8

                    SwitchOption {
                        title: Translations.t("smart_clipboard")
                        description: Translations.t("smart_clipboard_desc")
                        icon: "󰅎"; checked: SettingsManager.clipboardHistory
                        onToggled: function(v) { SettingsManager.clipboardHistory = v }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.leftMargin: 4; Layout.rightMargin: 4
                        height: 72; radius: 20
                        opacity: SettingsManager.clipboardHistory ? 1.0 : 0.4
                        color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.48)
                        border.color: Qt.alpha(Theme.m3_outlineVariant, 0.28); border.width: 1
                        Behavior on opacity { NumberAnimation { duration: 200 } }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 14; anchors.rightMargin: 14
                            spacing: 12

                            Rectangle {
                                width: 38; height: 38; radius: 13
                                color: Qt.alpha(Theme.m3_secondary, 0.15)
                                MaterialSymbol { anchors.centerIn: parent; icon: "inventory_2"; size: 19; filled: true; color: Theme.m3_secondary }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true; spacing: 4
                                RowLayout {
                                    Layout.fillWidth: true
                                    Text { text: Translations.t("clipboard_max_items"); font.pixelSize: 13; font.weight: Font.Bold; color: Theme.m3_onSurface; Layout.fillWidth: true }
                                    Rectangle {
                                        height: 22; implicitWidth: _cbVal.implicitWidth + 12; radius: 11
                                        color: Theme.m3_secondaryContainer
                                        Text {
                                            id: _cbVal; anchors.centerIn: parent
                                            text: SettingsManager.clipboardMaxItems + " " + Translations.t("items")
                                            font.pixelSize: 11; font.weight: Font.Black; color: Theme.m3_onSecondaryContainer
                                        }
                                    }
                                }
                                StyleSlider {
                                    Layout.fillWidth: true; Layout.preferredHeight: 32; size: "s"
                                    from: 0; to: 100; stepSize: 1
                                    value: (SettingsManager.clipboardMaxItems - 10) / 190 * 100
                                    enabled: SettingsManager.clipboardHistory
                                    showToolTip: false; iconText: ""; scrollEnabled: false
                                    onUserMoved:    function(v) { SettingsManager.clipboardMaxItems = Math.round(10 + (v / 100) * 190) }
                                    onUserReleased: function(v) { SettingsManager.clipboardMaxItems = Math.round(10 + (v / 100) * 190) }
                                }
                            }
                        }
                    }

                    SwitchOption {
                        title: Translations.t("clipboard_save_images")
                        description: Translations.t("clipboard_save_images_desc")
                        icon: "󰋩"; checked: SettingsManager.clipboardSaveImages; enabled: SettingsManager.clipboardHistory
                        onToggled: function(v) { SettingsManager.clipboardSaveImages = v }
                    }
                    SwitchOption {
                        title: Translations.t("clipboard_ignore_passwords")
                        description: Translations.t("clipboard_ignore_passwords_desc")
                        icon: "󰌾"; checked: SettingsManager.clipboardIgnorePasswords; enabled: SettingsManager.clipboardHistory
                        onToggled: function(v) { SettingsManager.clipboardIgnorePasswords = v }
                    }
                    SwitchOption {
                        title: Translations.t("clipboard_clear_on_exit")
                        description: Translations.t("clipboard_clear_on_exit_desc")
                        icon: "󰩺"; checked: SettingsManager.clipboardClearOnExit
                        onToggled: function(v) { SettingsManager.clipboardClearOnExit = v }
                    }
                    OptionsOption {
                        title: Translations.t("clipboard_retention"); icon: "󰔚"
                        options: [
                            Translations.t("retention_1d"),
                            Translations.t("retention_7d"),
                            Translations.t("retention_30d"),
                            Translations.t("retention_forever")
                        ]
                        values: ["1d", "7d", "30d", "forever"]
                        current: SettingsManager.clipboardRetention; enabled: SettingsManager.clipboardHistory
                        onPicked: function(v) { SettingsManager.clipboardRetention = v }
                    }

                    Rectangle {
                        Layout.fillWidth: true; Layout.leftMargin: 4; Layout.rightMargin: 4
                        height: 44; radius: _clrCbM.containsPress ? 12 : 22
                        scale: _clrCbM.containsPress ? 0.96 : 1.0
                        color: _clrCbM.containsMouse ? Theme.m3_error : Qt.alpha(Theme.m3_error, 0.14)
                        border.color: Qt.alpha(Theme.m3_error, 0.35); border.width: 1
                        Behavior on color  { ColorAnimation  { duration: 150 } }
                        Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                        Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                        RowLayout {
                            anchors.centerIn: parent; spacing: 8
                            MaterialSymbol { icon: "delete"; size: 17; color: _clrCbM.containsMouse ? Theme.m3_onError : Theme.m3_error }
                            Text {
                                text: Translations.t("clear_clipboard_history")
                                font.pixelSize: 12; font.weight: Font.Black
                                color: _clrCbM.containsMouse ? Theme.m3_onError : Theme.m3_error
                            }
                        }
                        MouseArea {
                            id: _clrCbM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: clearHistProc.running = true
                        }
                    }
                }

                // 10. النسخ الاحتياطي وإعادة التعيين
                ContentCard {
                    cardTitle: Translations.t("section_backup")
                    cardIcon: "backup"
                    accentColor: Theme.m3_primary
                    collapsible: true
                    contentSpacing: 8

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.leftMargin: 4; Layout.rightMargin: 4
                        spacing: 8

                        Rectangle {
                            Layout.fillWidth: true; Layout.preferredWidth: 1
                            height: 44; radius: _expM.containsPress ? 12 : 22
                            scale: _expM.containsPress ? 0.95 : 1.0
                            color: _expM.containsMouse ? Theme.m3_primary : Theme.m3_primaryContainer
                            border.color: Qt.alpha(Theme.m3_primary, 0.4); border.width: 1
                            Behavior on color  { ColorAnimation  { duration: 150 } }
                            Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                            Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                            RowLayout {
                                anchors.centerIn: parent; spacing: 6
                                MaterialSymbol { icon: "upload"; size: 17; filled: true; color: _expM.containsMouse ? Theme.m3_onPrimary : Theme.m3_onPrimaryContainer }
                                Text { text: Translations.t("export_settings"); font.pixelSize: 12; font.weight: Font.Black; color: _expM.containsMouse ? Theme.m3_onPrimary : Theme.m3_onPrimaryContainer }
                            }
                            MouseArea { id: _expM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: exportProc.running = true }
                        }

                        Rectangle {
                            Layout.fillWidth: true; Layout.preferredWidth: 1
                            height: 44; radius: _impM.containsPress ? 12 : 22
                            scale: _impM.containsPress ? 0.95 : 1.0
                            color: _impM.containsMouse ? Theme.m3_secondary : Theme.m3_secondaryContainer
                            border.color: Qt.alpha(Theme.m3_secondary, 0.4); border.width: 1
                            Behavior on color  { ColorAnimation  { duration: 150 } }
                            Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                            Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                            RowLayout {
                                anchors.centerIn: parent; spacing: 6
                                MaterialSymbol { icon: "download"; size: 17; filled: true; color: _impM.containsMouse ? Theme.m3_onSecondary : Theme.m3_onSecondaryContainer }
                                Text { text: Translations.t("import_settings"); font.pixelSize: 12; font.weight: Font.Black; color: _impM.containsMouse ? Theme.m3_onSecondary : Theme.m3_onSecondaryContainer }
                            }
                            MouseArea { id: _impM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: importProc.running = true }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true; Layout.leftMargin: 4; Layout.rightMargin: 4
                        implicitHeight: _impHintRow.implicitHeight + 14
                        radius: 14
                        color: Qt.alpha(Theme.m3_secondaryContainer, 0.35)
                        RowLayout {
                            id: _impHintRow
                            anchors.fill: parent; anchors.margins: 8; spacing: 8
                            MaterialSymbol { icon: "info"; size: 15; color: Theme.m3_secondary }
                            Text {
                                text: Translations.t("import_restart_hint")
                                font.pixelSize: 11; color: Theme.m3_onSurfaceVariant
                                Layout.fillWidth: true; wrapMode: Text.WordWrap
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true; Layout.leftMargin: 4; Layout.rightMargin: 4
                        height: 44; radius: _rstM.containsPress ? 12 : 22
                        scale: _rstM.containsPress ? 0.96 : 1.0
                        color: _rstM.containsMouse ? Theme.m3_error : Qt.alpha(Theme.m3_error, 0.14)
                        border.color: Qt.alpha(Theme.m3_error, 0.35); border.width: 1
                        Behavior on color  { ColorAnimation  { duration: 150 } }
                        Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                        Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                        RowLayout {
                            anchors.centerIn: parent; spacing: 8
                            MaterialSymbol { icon: "restart_alt"; size: 17; color: _rstM.containsMouse ? Theme.m3_onError : Theme.m3_error }
                            Text { text: Translations.t("reset_all_settings"); font.pixelSize: 12; font.weight: Font.Black; color: _rstM.containsMouse ? Theme.m3_onError : Theme.m3_error }
                        }
                        MouseArea { id: _rstM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: resetConfirm.open() }
                    }
                }

                Item { height: 22 }
            }
        }
    }

    // ══════════════════════════════════════════
    // ── Dialog تأكيد إعادة التعيين ──
    // ══════════════════════════════════════════
    Item {
        id: resetConfirm
        anchors.fill: parent; visible: opacity > 0; opacity: 0; z: 99
        function open()  { opacity = 1 }
        function close() { opacity = 0 }
        Behavior on opacity { NumberAnimation { duration: 220; easing.type: Easing.InOutQuad } }

        Rectangle {
            anchors.fill: parent; color: Qt.rgba(0, 0, 0, 0.55)
            MouseArea { anchors.fill: parent; onClicked: resetConfirm.close() }
        }

        Rectangle {
            anchors.centerIn: parent; width: 360
            height: resetCol.implicitHeight + 48
            radius: 28
            color: Theme.m3_surfaceContainerHigh
            border.color: Qt.alpha(Theme.m3_error, 0.35); border.width: 1.5
            scale: resetConfirm.opacity > 0 ? 1.0 : 0.88
            Behavior on scale { NumberAnimation { duration: 320; easing.type: Easing.OutBack; easing.overshoot: 1.15 } }

            ColumnLayout {
                id: resetCol
                anchors.top: parent.top; anchors.left: parent.left; anchors.right: parent.right
                anchors.margins: 24; spacing: 16

                Rectangle {
                    Layout.alignment: Qt.AlignHCenter
                    width: 58; height: 58; radius: 20
                    color: Theme.m3_errorContainer
                    MaterialSymbol { anchors.centerIn: parent; icon: "restart_alt"; size: 28; filled: true; color: Theme.m3_onErrorContainer }
                }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: Translations.t("reset_confirm_title")
                    font.pixelSize: 18; font.weight: Font.Black; color: Theme.m3_onSurface
                }

                Text {
                    Layout.fillWidth: true
                    text: Translations.t("reset_confirm_body")
                    font.pixelSize: 12; color: Theme.m3_onSurfaceVariant
                    horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
                }

                RowLayout {
                    Layout.fillWidth: true; spacing: 10

                    Rectangle {
                        Layout.fillWidth: true; Layout.preferredWidth: 1
                        height: 44; radius: _cancelM.containsPress ? 12 : 22
                        scale: _cancelM.containsPress ? 0.95 : 1.0
                        color: _cancelM.containsMouse ? Qt.alpha(Theme.m3_onSurface, 0.1) : Qt.alpha(Theme.m3_onSurface, 0.06)
                        Behavior on color  { ColorAnimation  { duration: 150 } }
                        Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                        Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                        Text { anchors.centerIn: parent; text: Translations.t("cancel"); font.pixelSize: 13; font.weight: Font.Bold; color: Theme.m3_onSurface }
                        MouseArea { id: _cancelM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: resetConfirm.close() }
                    }

                    Rectangle {
                        Layout.fillWidth: true; Layout.preferredWidth: 1
                        height: 44; radius: _confirmM.containsPress ? 12 : 22
                        scale: _confirmM.containsPress ? 0.95 : 1.0
                        color: _confirmM.containsMouse ? Theme.m3_error : Theme.m3_errorContainer
                        Behavior on color  { ColorAnimation  { duration: 150 } }
                        Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                        Behavior on scale  { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                        Text { anchors.centerIn: parent; text: Translations.t("reset_confirm_btn"); font.pixelSize: 13; font.weight: Font.Black; color: _confirmM.containsMouse ? Theme.m3_onError : Theme.m3_onErrorContainer }
                        MouseArea { id: _confirmM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { resetConfirm.close(); SettingsManager.resetToDefaults() } }
                    }
                }
            }
        }
    }
}