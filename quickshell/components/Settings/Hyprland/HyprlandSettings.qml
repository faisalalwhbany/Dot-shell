// components/Settings/Hyprland/HyprlandSettings.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import QtCore
import qs.themes 1.0
import qs.Config
import qs.services
import qs.modules
import qs.components.Settings

Item {
    id: root
    Layout.fillWidth: true
    Layout.fillHeight: true

    readonly property bool isRtl: Qt.locale().name.indexOf("ar") === 0
    function tr(arText, enText) { return isRtl ? arText : enText }

    readonly property string homePath: Quickshell.env("HOME")
    readonly property string configuratorPath: root.homePath + "/.config/quickshell/scripts/hyprconfigurator.py"
    readonly property string shellOverridesPath: root.homePath + "/.config/hypr/Overrides/shellOverrides/main.lua"

    property int currentTabIndex: 0
    property var visitedTabs: [true, false, false, false, false, false, false, false, false, false]

    readonly property var springFast:    [0.42, 1.67, 0.21, 0.90, 1, 1]
    readonly property var springDefault: [0.38, 1.21, 0.22, 1.00, 1, 1]
    readonly property var springSlow:    [0.39, 1.29, 0.35, 0.98, 1, 1]

    readonly property var tabsModel: [
        { icon: "tune",           label: root.tr("عام", "General"),          tone: "primary" },
        { icon: "rounded_corner", label: root.tr("المظهر", "Decoration"),    tone: "secondary" },
        { icon: "animation",      label: root.tr("الحركة", "Animations"),    tone: "tertiary" },
        { icon: "view_quilt",     label: root.tr("التخطيط", "Layouts"),      tone: "primary" },
        { icon: "mouse",          label: root.tr("الإدخال", "Input"),        tone: "secondary" },
        { icon: "swipe",          label: root.tr("الإيماءات", "Gestures"),   tone: "tertiary" },
        { icon: "tab",            label: root.tr("المجموعات", "Groups"),     tone: "primary" },
        { icon: "speed",          label: root.tr("الأداء", "Misc"),          tone: "secondary" },
        { icon: "build",          label: root.tr("الأدوات", "Tools"),        tone: "tertiary" },
        { icon: "keyboard",       label: root.tr("الاختصارات", "Keybinds"),  tone: "primary" }
    ]

    function toneColor(tone) {
        if (tone === "secondary") return Theme.m3_secondary
        if (tone === "tertiary")  return Theme.m3_tertiary
        return Theme.m3_primary
    }

    function markVisited(idx) {
        if (root.visitedTabs[idx]) return
        var v = root.visitedTabs.slice()
        v[idx] = true
        root.visitedTabs = v
    }

    function ensureTabVisible(idx) {
        if (!tabRepeater || idx < 0 || idx >= tabRepeater.count) return
        var item = tabRepeater.itemAt(idx)
        if (!item) return
        var targetX = item.x + item.width / 2 - tabFlick.width / 2
        var maxScroll = Math.max(0, tabFlick.contentWidth - tabFlick.width)
        tabScrollAnim.to = Math.max(0, Math.min(maxScroll, targetX))
        tabScrollAnim.restart()
    }

    // ─────────────────────────────────────────────────────────────
    // دوال التطبيق المشتركة — تُمرَّر لكل تبويب عبر controller
    // ─────────────────────────────────────────────────────────────
    function hypr(kw, v) {
        Quickshell.execDetached([
            "python3", root.configuratorPath,
            "--file", root.shellOverridesPath,
            "--set", kw, String(v)
        ])
    }

    function hyprReset(matchId) {
        Quickshell.execDetached([
            "python3", root.configuratorPath,
            "--file", root.shellOverridesPath,
            "--reset", matchId
        ])
    }

    function hyprBatch(pairs) {
        var args = [
            "python3", root.configuratorPath,
            "--file", root.shellOverridesPath
        ]
        pairs.forEach(function(p) {
            args.push("--set", p.k, String(p.v))
        })
        Quickshell.execDetached(args)
    }

    function hyprDispatch(args) {
        Quickshell.execDetached(["hyprctl", "dispatch"].concat(args))
    }

    function reload() {
        reloadProc.running = false
        reloadProc.running = true
        heroPulse.restart()
        reloadSpinAnim.restart()
    }

    function openResetDialog() { resetHyprDialog.open() }

    function backupHyprlandSettings() {
        var backupDir = root.homePath + "/.config/hypr/Overrides/shellOverrides/backups"
        var mainFile = root.shellOverridesPath
        var jsonFile = root.homePath + "/.config/quickshell/hyprland-settings.json"

        Quickshell.execDetached([
            "bash", "-c",
            "set -eu; " +
            "stamp=$(date +%Y%m%d-%H%M%S); " +
            "dir=" + shellQuote(backupDir) + "; " +
            "mkdir -p \"$dir\"; " +
            "[ -f " + shellQuote(mainFile) + " ] && cp -a " + shellQuote(mainFile) + " \"$dir/main-$stamp.lua\" || true; " +
            "[ -f " + shellQuote(jsonFile) + " ] && cp -a " + shellQuote(jsonFile) + " \"$dir/hyprland-settings-$stamp.json\" || true"
        ])
    }

    function shellQuote(value) {
        return "'" + String(value).replace(/'/g, "'\\\"'\\\"'") + "'"
    }

    function resetHyprlandSettings() {
        var backupDir = root.homePath + "/.config/hypr/Overrides/shellOverrides/backups"
        var mainFile = root.shellOverridesPath
        var jsonFile = root.homePath + "/.config/quickshell/hyprland-settings.json"

        Quickshell.execDetached([
            "bash", "-c",
            "set -eu; " +
            "stamp=$(date +%Y%m%d-%H%M%S); " +
            "dir=" + shellQuote(backupDir) + "; " +
            "mkdir -p \"$dir\"; " +
            "[ -f " + shellQuote(mainFile) + " ] && cp -a " + shellQuote(mainFile) + " \"$dir/main-before-reset-$stamp.lua\" || true; " +
            "[ -f " + shellQuote(jsonFile) + " ] && cp -a " + shellQuote(jsonFile) + " \"$dir/json-before-reset-$stamp.json\" || true; " +
            ": > " + shellQuote(mainFile) + "; " +
            "hyprctl reload"
        ])

        HyprlandConfig.resetToDefaults()
    }

    Process {
        id: batchProc
        running: false
        command: ["bash", "-c", "true"]
    }

    Process {
        id: reloadProc
        running: false
        command: ["hyprctl", "reload"]
    }

    function runBatch(cmdArray) {
        batchProc.command = cmdArray
        batchProc.running = false
        batchProc.running = true
    }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "configreloaded")
                console.log("[HyprlandSettings] Hyprland reloaded ✅")
        }
    }

    onCurrentTabIndexChanged: {
        tabSwitchAnim.restart()
        markVisited(currentTabIndex)
        ensureTabVisible(currentTabIndex)
    }

    // ─────────────────────────────────────────────────────────────
    // تطبيق الكل — شامل لكل التبويبات (يقرأ من HyprlandConfig)
    // ─────────────────────────────────────────────────────────────
    function applyAll() {
        hyprBatch([
            { k: "decoration:rounding", v: HyprlandConfig.hyprRounding },
            { k: "general:border_size", v: HyprlandConfig.hyprBorderEnabled ? HyprlandConfig.hyprBorderSize : 0 },
            { k: "general:gaps_in", v: HyprlandConfig.hyprGapsIn },
            { k: "general:gaps_out", v: HyprlandConfig.hyprGapsOut },
            { k: "general:resize_on_border", v: HyprlandConfig.hyprResizeOnBorder ? "true" : "false" },
            { k: "general:extend_border_grab_area", v: HyprlandConfig.hyprExtendBorderGrabArea },
            { k: "general:hover_icon_on_border", v: HyprlandConfig.hyprHoverIconOnBorder ? "true" : "false" },
            { k: "general:allow_tearing", v: HyprlandConfig.hyprAllowTearing ? "true" : "false" },
            { k: "general:no_focus_fallback", v: HyprlandConfig.hyprNoFocusFallback ? "true" : "false" },
            { k: "decoration:rounding_power", v: HyprlandConfig.hyprRoundingPower },
            { k: "decoration:shadow:enabled", v: HyprlandConfig.hyprShadow ? "true" : "false" },
            { k: "decoration:shadow:range", v: HyprlandConfig.hyprShadowRange },
            { k: "decoration:shadow:render_power", v: HyprlandConfig.hyprShadowRenderPower },
            { k: "decoration:blur:enabled", v: HyprlandConfig.hyprBlur ? "true" : "false" },
            { k: "decoration:blur:size", v: HyprlandConfig.hyprBlurSize },
            { k: "decoration:blur:passes", v: HyprlandConfig.hyprBlurPasses },
            { k: "decoration:blur:new_optimizations", v: HyprlandConfig.hyprBlurWallpaper ? "true" : "false" },
            { k: "decoration:blur:contrast", v: HyprlandConfig.hyprBlurContrast },
            { k: "decoration:blur:brightness", v: HyprlandConfig.hyprBlurBrightness },
            { k: "decoration:blur:vibrancy", v: HyprlandConfig.hyprBlurVibrancy },
            { k: "decoration:blur:vibrancy_darkness", v: HyprlandConfig.hyprBlurVibrancyDarkness },
            { k: "decoration:blur:noise", v: HyprlandConfig.hyprBlurNoise },
            { k: "decoration:blur:xray", v: HyprlandConfig.hyprBlurXray ? "true" : "false" },
            { k: "decoration:blur:ignore_opacity", v: HyprlandConfig.hyprBlurIgnoreOpacity ? "true" : "false" },
            { k: "decoration:blur:special", v: HyprlandConfig.hyprBlurSpecial ? "true" : "false" },
            { k: "decoration:active_opacity", v: HyprlandConfig.hyprOpacityActive.toFixed(2) },
            { k: "decoration:inactive_opacity", v: HyprlandConfig.hyprOpacityInactive.toFixed(2) },
            { k: "decoration:dim_inactive", v: HyprlandConfig.hyprDimInactive ? "true" : "false" },
            { k: "decoration:dim_strength", v: HyprlandConfig.hyprDimStrength.toFixed(2) },
            { k: "animations:enabled", v: HyprlandConfig.hyprAnimations ? "true" : "false" },
            { k: "general:layout", v: HyprlandConfig.hyprLayout },
            { k: "dwindle:preserve_split", v: HyprlandConfig.hyprDwindlePreserveSplit ? "true" : "false" },
            { k: "dwindle:force_split", v: HyprlandConfig.hyprDwindleForce ? "2" : "0" },
            { k: "dwindle:smart_split", v: HyprlandConfig.hyprDwindleSmartSplit ? "true" : "false" },
            { k: "dwindle:smart_resizing", v: HyprlandConfig.hyprDwindleSmartResizing ? "true" : "false" },
            { k: "dwindle:precise_mouse_move", v: HyprlandConfig.hyprDwindlePreciseMouseMove ? "true" : "false" },
            { k: "dwindle:split_width_multiplier", v: HyprlandConfig.hyprDwindleSplitWidthMultiplier },
            { k: "dwindle:use_active_for_splits", v: HyprlandConfig.hyprDwindleUseActiveForSplits ? "true" : "false" },
            { k: "dwindle:default_split_ratio", v: HyprlandConfig.hyprDwindleDefaultSplitRatio },
            { k: "dwindle:split_bias", v: HyprlandConfig.hyprDwindleSplitBias },
            { k: "master:mfact", v: HyprlandConfig.hyprMasterScale },
            { k: "master:new_status", v: HyprlandConfig.hyprMasterNewOnTop ? "master" : "slave" },
            { k: "master:allow_small_split", v: HyprlandConfig.hyprMasterAllowSmallSplit ? "true" : "false" },
            { k: "master:new_on_active", v: HyprlandConfig.hyprMasterNewOnActive },
            { k: "master:drop_at_cursor", v: HyprlandConfig.hyprMasterDropAtCursor ? "true" : "false" },
            { k: "master:always_keep_position", v: HyprlandConfig.hyprMasterAlwaysKeepPosition ? "true" : "false" },
            { k: "master:focus_master_on_close", v: HyprlandConfig.hyprMasterFocusOnClose ? "true" : "false" },
            { k: "master:slave_count_for_center_master", v: HyprlandConfig.hyprMasterSlaveCountCenter },
            { k: "master:center_master_fallback", v: HyprlandConfig.hyprMasterCenterFallback },
            { k: "scrolling:column_width", v: HyprlandConfig.hyprScrollColumnWidth },
            { k: "scrolling:wrap_focus", v: HyprlandConfig.hyprScrollCyclize ? "true" : "false" },
            { k: "input:sensitivity", v: HyprlandConfig.hyprMouseSensitivity.toFixed(1) },
            { k: "input:natural_scroll", v: HyprlandConfig.hyprNaturalScroll ? "true" : "false" },
            { k: "input:follow_mouse", v: HyprlandConfig.hyprFollowMouse ? "1" : "0" },
            { k: "input:touchpad:disable_while_typing", v: HyprlandConfig.hyprDisableWhileTyping ? "true" : "false" },
            { k: "input:focus_on_close", v: HyprlandConfig.hyprFocusOnClose },
            { k: "cursor:hide_on_key_press", v: HyprlandConfig.hyprHideCursor ? "true" : "false" },
            { k: "cursor:no_hardware_cursors", v: HyprlandConfig.hyprCursorNoHardware ? "true" : "false" },
            { k: "cursor:no_warps", v: HyprlandConfig.hyprCursorNoWarps ? "true" : "false" },
            { k: "cursor:inactive_timeout", v: HyprlandConfig.hyprCursorInactiveTimeout },
            { k: "xwayland:force_zero_scaling", v: HyprlandConfig.hyprXwaylandForceZeroScaling ? "true" : "false" },
            { k: "xwayland:use_nearest_neighbor", v: HyprlandConfig.hyprXwaylandNearestNeighbor ? "true" : "false" },
            { k: "group:insert_after_current", v: HyprlandConfig.hyprGroupInsertAfterCurrent ? "true" : "false" },
            { k: "group:focus_removed_window", v: HyprlandConfig.hyprGroupFocusRemovedWindow ? "true" : "false" },
            { k: "group:merge_groups_on_drag", v: HyprlandConfig.hyprGroupMergeOnDrag ? "true" : "false" },
            { k: "group:merge_groups_on_groupbar", v: HyprlandConfig.hyprGroupMergeGroupbar ? "true" : "false" },
            { k: "group:groupbar:enabled", v: HyprlandConfig.hyprGroupbarEnabled ? "true" : "false" },
            { k: "group:groupbar:height", v: HyprlandConfig.hyprGroupbarHeight },
            { k: "group:groupbar:font_size", v: HyprlandConfig.hyprGroupbarFontSize },
            { k: "group:groupbar:gradients", v: HyprlandConfig.hyprGroupbarGradients ? "true" : "false" },
            { k: "misc:vrr", v: HyprlandConfig.hyprVRR ? "1" : "0" },
            { k: "misc:focus_on_activate", v: HyprlandConfig.hyprFocusOnActivate ? "true" : "false" },
            { k: "misc:on_focus_under_fullscreen", v: HyprlandConfig.hyprOnFocusUnderFullscreen },
            { k: "misc:exit_window_retains_fullscreen", v: HyprlandConfig.hyprExitRetainsFullscreen },
            { k: "misc:mouse_move_enables_dpms", v: HyprlandConfig.hyprMouseMoveDpms ? "true" : "false" },
            { k: "misc:key_press_enables_dpms", v: HyprlandConfig.hyprKeyPressDpms ? "true" : "false" },
            { k: "misc:animate_manual_resizes", v: HyprlandConfig.hyprAnimateManualResizes ? "true" : "false" },
            { k: "misc:animate_mouse_windowdragging", v: HyprlandConfig.hyprAnimateMouseDragging ? "true" : "false" },
            { k: "misc:middle_click_paste", v: HyprlandConfig.hyprMiddleClickPaste ? "true" : "false" },
            { k: "misc:close_special_on_empty", v: HyprlandConfig.hyprCloseSpecialOnEmpty ? "true" : "false" },
            { k: "misc:always_follow_on_dnd", v: HyprlandConfig.hyprAlwaysFollowDnd ? "true" : "false" },
            { k: "layers:layers_hog_keyboard_focus", v: HyprlandConfig.hyprLayersHogFocus ? "true" : "false" },
            { k: "misc:enable_swallow", v: HyprlandConfig.hyprEnableSwallow ? "true" : "false" },
            { k: "misc:swallow_regex", v: HyprlandConfig.hyprSwallowRegex },
            { k: "misc:disable_hyprland_logo", v: HyprlandConfig.hyprDisableLogo ? "true" : "false" },
            { k: "misc:disable_splash_rendering", v: HyprlandConfig.hyprDisableSplash ? "true" : "false" },
            { k: "misc:disable_autoreload", v: HyprlandConfig.hyprDisableAutoreload ? "true" : "false" },
            { k: "misc:enable_anr_dialog", v: HyprlandConfig.hyprEnableAnrDialog ? "true" : "false" },
            { k: "misc:render_unfocused_fps", v: HyprlandConfig.hyprRenderUnfocusedFps }
        ])
        HyprlandConfig.forceSaveNow()
        heroPulse.restart()
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 10

        Item { height: 2 }

        // ═══════════════════════════════════════════════════════
        // 1) شريط الحالة — بطاقة "بطل" تعبيرية (Expressive Hero Card)
        // ═══════════════════════════════════════════════════════
        ContentCard {
            elevated: true
            contentSpacing: 0

            Rectangle {
                id: heroCard
                Layout.fillWidth: true
                Layout.leftMargin: 4
                Layout.rightMargin: 4
                height: 76
                radius: 24
                clip: true
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0.0; color: Qt.alpha(Theme.m3_primaryContainer, 0.62) }
                    GradientStop { position: 0.55; color: Qt.alpha(Theme.m3_secondaryContainer, 0.36) }
                    GradientStop { position: 1.0; color: Qt.alpha(Theme.m3_tertiaryContainer, 0.42) }
                }
                border.color: Qt.alpha(Theme.m3_primary, 0.38)
                border.width: 1.2
                Behavior on radius { NumberAnimation { duration: 400; easing.type: Easing.Bezier; easing.bezierCurve: root.springDefault } }

                // هالات ضوئية زخرفية لإبراز الطابع الزجاجي التعبيري
                Rectangle {
                    width: 130; height: 130; radius: 65
                    x: -20; y: -35
                    color: Qt.alpha(Theme.m3_primary, 0.16)
                }
                Rectangle {
                    width: 100; height: 100; radius: 50
                    anchors.right: parent.right
                    anchors.rightMargin: 80
                    y: 25
                    color: Qt.alpha(Theme.m3_tertiary, 0.14)
                }

                // إطار داخلي زجاجي رفيع (Glass Rim Highlight)
                Rectangle {
                    anchors.fill: parent
                    anchors.margins: 1
                    radius: Math.max(0, parent.radius - 1)
                    color: "transparent"
                    border.color: Qt.alpha(Theme.m3_onSurface, 0.06)
                    border.width: 1
                }

                SequentialAnimation {
                    id: heroPulse
                    NumberAnimation { target: heroCard; property: "radius"; to: 16; duration: 180; easing.type: Easing.Bezier; easing.bezierCurve: root.springFast }
                    NumberAnimation { target: heroCard; property: "radius"; to: 24; duration: 350; easing.type: Easing.Bezier; easing.bezierCurve: root.springDefault }
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 14
                    anchors.rightMargin: 14
                    spacing: 12

                    // أيقونة Squircle الرئيسية
                    Rectangle {
                        id: heroBadge
                        width: 48; height: 48; radius: 16
                        color: Theme.m3_primary
                        border.color: Qt.alpha(Theme.m3_onPrimary, 0.25)
                        border.width: 1

                        MaterialSymbol {
                            anchors.centerIn: parent
                            icon: "space_dashboard"
                            size: 24
                            filled: true
                            color: Theme.m3_onPrimary
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 3

                        RowLayout {
                            spacing: 8
                            Text {
                                text: "Hyprland Compositor"
                                font.pixelSize: 15
                                font.weight: Font.Black
                                color: Theme.m3_onSurface
                            }
                            Rectangle {
                                height: 20
                                implicitWidth: verTxt.implicitWidth + 12
                                radius: 10
                                color: Theme.m3_tertiaryContainer
                                border.color: Qt.alpha(Theme.m3_tertiary, 0.3)
                                border.width: 1
                                Text {
                                    id: verTxt
                                    anchors.centerIn: parent
                                    text: "Live IPC"
                                    font.pixelSize: 10
                                    font.weight: Font.Black
                                    color: Theme.m3_onTertiaryContainer
                                }
                            }
                            Rectangle {
                                height: 20
                                implicitWidth: activeTabPillTxt.implicitWidth + 12
                                radius: 10
                                color: Qt.alpha(root.toneColor(root.tabsModel[root.currentTabIndex].tone), 0.18)
                                border.color: Qt.alpha(root.toneColor(root.tabsModel[root.currentTabIndex].tone), 0.35)
                                border.width: 1
                                Text {
                                    id: activeTabPillTxt
                                    anchors.centerIn: parent
                                    text: root.tabsModel[root.currentTabIndex].label
                                    font.pixelSize: 10
                                    font.weight: Font.Black
                                    color: root.toneColor(root.tabsModel[root.currentTabIndex].tone)
                                }
                            }
                        }

                        Text {
                            text: root.tr("إعدادات مباشرة — تُطبَّق فوراً عبر hyprctl · محفوظة في JSON",
                                          "Live configuration — applied instantly via hyprctl · saved to JSON")
                            font.pixelSize: 11
                            font.weight: Font.Medium
                            color: Theme.m3_onSurfaceVariant
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                        }
                    }

                    // زر إعادة التحميل السريع (Expressive Squircle-to-Circle Button)
                    Rectangle {
                        width: 44; height: 44
                        radius: reloadTopM.containsPress ? 13 : 22
                        scale: reloadTopM.containsPress ? 0.92 : 1.0
                        color: reloadTopM.containsMouse ? Theme.m3_secondaryContainer : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.72)
                        border.color: reloadTopM.containsMouse ? Theme.m3_secondary : Qt.alpha(Theme.m3_outlineVariant, 0.35)
                        border.width: reloadTopM.containsMouse ? 1.5 : 1

                        Behavior on color        { ColorAnimation  { duration: 150 } }
                        Behavior on border.color { ColorAnimation  { duration: 150 } }
                        Behavior on radius       { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                        Behavior on scale        { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                        MaterialSymbol {
                            id: reloadHeroIcon
                            anchors.centerIn: parent
                            icon: "refresh"
                            size: 20
                            iconWeight: 600
                            color: reloadTopM.containsMouse ? Theme.m3_onSecondaryContainer : Theme.m3_secondary

                            RotationAnimation {
                                id: reloadSpinAnim
                                target: reloadHeroIcon
                                from: 0; to: 360
                                duration: 480
                                easing.type: Easing.OutCubic
                            }
                        }

                        MouseArea {
                            id: reloadTopM
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.reload()
                        }
                    }

                    // زر تطبيق الكل (Expressive Pill Button)
                    Rectangle {
                        id: applyAllBtn
                        height: 44
                        radius: applyAllM.containsPress ? 13 : 22
                        implicitWidth: applyAllRow.implicitWidth + 26
                        color: applyAllM.containsMouse ? Theme.m3_primary : Theme.m3_primaryContainer
                        border.color: Qt.alpha(Theme.m3_primary, 0.45)
                        border.width: 1.2
                        scale: applyAllM.containsPress ? 0.92 : 1.0

                        Behavior on color  { ColorAnimation  { duration: 150 } }
                        Behavior on scale  { NumberAnimation { duration: 320; easing.type: Easing.Bezier; easing.bezierCurve: root.springFast } }
                        Behavior on radius { NumberAnimation { duration: 320; easing.type: Easing.Bezier; easing.bezierCurve: root.springFast } }

                        RowLayout {
                            id: applyAllRow
                            anchors.centerIn: parent
                            spacing: 6
                            MaterialSymbol {
                                icon: "done_all"
                                size: 18
                                iconWeight: 700
                                color: applyAllM.containsMouse ? Theme.m3_onPrimary : Theme.m3_onPrimaryContainer
                            }
                            Text {
                                text: root.tr("تطبيق الكل", "Apply All")
                                font.pixelSize: 12
                                font.weight: Font.Black
                                color: applyAllM.containsMouse ? Theme.m3_onPrimary : Theme.m3_onPrimaryContainer
                            }
                        }

                        MouseArea {
                            id: applyAllM
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.applyAll()
                        }
                    }
                }
            }
        }

        // ═══════════════════════════════════════════════════════
        // 2) شريط التبويبات — Segmented Pills + تمركز تلقائي وتلاشي حواف
        // ═══════════════════════════════════════════════════════
        ContentCard {
            contentSpacing: 0

            Rectangle {
                id: tabBarCard
                Layout.fillWidth: true
                Layout.leftMargin: 4
                Layout.rightMargin: 4
                height: 52
                radius: 26
                color: Qt.alpha(Theme.m3_surfaceContainerHigh, 0.65)
                border.color: Qt.alpha(Theme.m3_outlineVariant, 0.34)
                border.width: 1
                clip: true

                LayoutMirroring.enabled: root.isRtl
                LayoutMirroring.childrenInherit: true

                Flickable {
                    id: tabFlick
                    anchors.fill: parent
                    anchors.margins: 6
                    contentWidth: tabRow.implicitWidth
                    contentHeight: height
                    flickableDirection: Flickable.HorizontalFlick
                    boundsBehavior: Flickable.StopAtBounds
                    clip: true

                    NumberAnimation {
                        id: tabScrollAnim
                        target: tabFlick
                        property: "contentX"
                        duration: 360
                        easing.type: Easing.Bezier
                        easing.bezierCurve: root.springDefault
                    }

                    Row {
                        id: tabRow
                        height: parent.height
                        spacing: 6
                        layoutDirection: root.isRtl ? Qt.RightToLeft : Qt.LeftToRight

                        Repeater {
                            id: tabRepeater
                            model: root.tabsModel
                            delegate: Rectangle {
                                id: tabPill
                                required property var modelData
                                required property int index
                                readonly property bool active: root.currentTabIndex === index
                                readonly property color tone: root.toneColor(modelData.tone)

                                height: 40
                                width: tabContent.implicitWidth + (active ? 30 : 22)
                                radius: tabM.containsPress ? 12 : 20

                                color: active
                                    ? Qt.alpha(tone, 0.22)
                                    : (tabM.containsMouse ? Qt.alpha(Theme.m3_onSurface, 0.08) : "transparent")
                                border.color: active ? tone : "transparent"
                                border.width: active ? 1.5 : 0

                                Behavior on width        { NumberAnimation { duration: 400; easing.type: Easing.Bezier; easing.bezierCurve: root.springDefault } }
                                Behavior on color        { ColorAnimation  { duration: 200 } }
                                Behavior on border.color { ColorAnimation  { duration: 200 } }
                                Behavior on radius       { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                                scale: tabM.containsPress ? 0.90 : 1.0
                                Behavior on scale { NumberAnimation { duration: 260; easing.type: Easing.Bezier; easing.bezierCurve: root.springFast } }

                                RowLayout {
                                    id: tabContent
                                    anchors.centerIn: parent
                                    spacing: 6
                                    layoutDirection: root.isRtl ? Qt.RightToLeft : Qt.LeftToRight

                                    MaterialSymbol {
                                        icon: tabPill.modelData.icon
                                        size: 17
                                        filled: tabPill.active
                                        iconWeight: tabPill.active ? 600 : 400
                                        color: tabPill.active ? tabPill.tone : Theme.m3_onSurfaceVariant
                                    }

                                    Text {
                                        text: tabPill.modelData.label
                                        font.pixelSize: 12
                                        font.weight: tabPill.active ? Font.Black : Font.Bold
                                        color: tabPill.active ? tabPill.tone : Theme.m3_onSurfaceVariant
                                        wrapMode: Text.NoWrap
                                    }
                                }

                                MouseArea {
                                    id: tabM
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.currentTabIndex = tabPill.index
                                }
                            }
                        }
                    }
                }

                // تلاشي الحافة اليمنى واليسرى
                Rectangle {
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    width: 22
                    visible: tabFlick.contentX > 2
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0.0; color: Qt.alpha(tabBarCard.color, 0.0) }
                        GradientStop { position: 1.0; color: Qt.alpha(tabBarCard.color, 1.0) }
                    }
                }
                Rectangle {
                    anchors.left: parent.left
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    width: 22
                    visible: tabFlick.contentX < tabFlick.contentWidth - tabFlick.width - 2
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0.0; color: Qt.alpha(tabBarCard.color, 1.0) }
                        GradientStop { position: 1.0; color: Qt.alpha(tabBarCard.color, 0.0) }
                    }
                }
            }
        }

        // ═══════════════════════════════════════════════════════
        // 3) محتوى التبويب الحالي — تحميل بطيء (Lazy) + انتقال shared-axis
        // ═══════════════════════════════════════════════════════
        StackLayout {
            id: tabStack
            Layout.fillWidth: true
            Layout.fillHeight: true
            currentIndex: root.currentTabIndex

            SequentialAnimation {
                id: tabSwitchAnim
                ScriptAction { script: { tabStack.opacity = 0.0; tabStack.scale = 0.985 } }
                ParallelAnimation {
                    NumberAnimation { target: tabStack; property: "opacity"; to: 1.0; duration: 380; easing.type: Easing.Bezier; easing.bezierCurve: root.springDefault }
                    NumberAnimation { target: tabStack; property: "scale";   to: 1.0; duration: 380; easing.type: Easing.Bezier; easing.bezierCurve: root.springDefault }
                }
            }

            // 0: عام
            Item {
                Layout.fillWidth: true; Layout.fillHeight: true
                Loader {
                    id: loader0
                    anchors.fill: parent
                    active: root.visitedTabs[0]
                    asynchronous: true
                    sourceComponent: Component { HyprlandGeneralTab { controller: root } }
                    opacity: status === Loader.Ready ? 1.0 : 0.0
                    Behavior on opacity { NumberAnimation { duration: 200 } }
                }
                ColumnLayout {
                    anchors.centerIn: parent; spacing: 10
                    visible: loader0.status !== Loader.Ready
                    Rectangle {
                        Layout.alignment: Qt.AlignHCenter; width: 36; height: 36; radius: 18
                        color: Qt.alpha(Theme.m3_primary, 0.2)
                        SequentialAnimation on opacity {
                            running: loader0.status !== Loader.Ready; loops: Animation.Infinite
                            NumberAnimation { to: 0.35; duration: 500 }
                            NumberAnimation { to: 1.0; duration: 500 }
                        }
                    }
                    Text { Layout.alignment: Qt.AlignHCenter; text: root.tr("جارٍ التحميل…", "Loading…"); font.pixelSize: 11; font.weight: Font.Bold; color: Theme.m3_onSurfaceVariant }
                }
            }

            // 1: المظهر
            Item {
                Layout.fillWidth: true; Layout.fillHeight: true
                Loader {
                    id: loader1
                    anchors.fill: parent
                    active: root.visitedTabs[1]
                    asynchronous: true
                    sourceComponent: Component { HyprlandDecorationTab { controller: root } }
                    opacity: status === Loader.Ready ? 1.0 : 0.0
                    Behavior on opacity { NumberAnimation { duration: 200 } }
                }
                ColumnLayout {
                    anchors.centerIn: parent; spacing: 10
                    visible: loader1.status !== Loader.Ready
                    Rectangle {
                        Layout.alignment: Qt.AlignHCenter; width: 36; height: 36; radius: 18
                        color: Qt.alpha(Theme.m3_secondary, 0.2)
                        SequentialAnimation on opacity {
                            running: loader1.status !== Loader.Ready; loops: Animation.Infinite
                            NumberAnimation { to: 0.35; duration: 500 }
                            NumberAnimation { to: 1.0; duration: 500 }
                        }
                    }
                    Text { Layout.alignment: Qt.AlignHCenter; text: root.tr("جارٍ التحميل…", "Loading…"); font.pixelSize: 11; font.weight: Font.Bold; color: Theme.m3_onSurfaceVariant }
                }
            }

            // 2: الحركة
            Item {
                Layout.fillWidth: true; Layout.fillHeight: true
                Loader {
                    id: loader2
                    anchors.fill: parent
                    active: root.visitedTabs[2]
                    asynchronous: true
                    sourceComponent: Component { HyprlandAnimationsTab { controller: root } }
                    opacity: status === Loader.Ready ? 1.0 : 0.0
                    Behavior on opacity { NumberAnimation { duration: 200 } }
                }
                ColumnLayout {
                    anchors.centerIn: parent; spacing: 10
                    visible: loader2.status !== Loader.Ready
                    Rectangle {
                        Layout.alignment: Qt.AlignHCenter; width: 36; height: 36; radius: 18
                        color: Qt.alpha(Theme.m3_tertiary, 0.2)
                        SequentialAnimation on opacity {
                            running: loader2.status !== Loader.Ready; loops: Animation.Infinite
                            NumberAnimation { to: 0.35; duration: 500 }
                            NumberAnimation { to: 1.0; duration: 500 }
                        }
                    }
                    Text { Layout.alignment: Qt.AlignHCenter; text: root.tr("جارٍ التحميل…", "Loading…"); font.pixelSize: 11; font.weight: Font.Bold; color: Theme.m3_onSurfaceVariant }
                }
            }

            // 3: التخطيط
            Item {
                Layout.fillWidth: true; Layout.fillHeight: true
                Loader {
                    id: loader3
                    anchors.fill: parent
                    active: root.visitedTabs[3]
                    asynchronous: true
                    sourceComponent: Component { HyprlandLayoutsTab { controller: root } }
                    opacity: status === Loader.Ready ? 1.0 : 0.0
                    Behavior on opacity { NumberAnimation { duration: 200 } }
                }
                ColumnLayout {
                    anchors.centerIn: parent; spacing: 10
                    visible: loader3.status !== Loader.Ready
                    Rectangle {
                        Layout.alignment: Qt.AlignHCenter; width: 36; height: 36; radius: 18
                        color: Qt.alpha(Theme.m3_primary, 0.2)
                        SequentialAnimation on opacity {
                            running: loader3.status !== Loader.Ready; loops: Animation.Infinite
                            NumberAnimation { to: 0.35; duration: 500 }
                            NumberAnimation { to: 1.0; duration: 500 }
                        }
                    }
                    Text { Layout.alignment: Qt.AlignHCenter; text: root.tr("جارٍ التحميل…", "Loading…"); font.pixelSize: 11; font.weight: Font.Bold; color: Theme.m3_onSurfaceVariant }
                }
            }

            // 4: الإدخال
            Item {
                Layout.fillWidth: true; Layout.fillHeight: true
                Loader {
                    id: loader4
                    anchors.fill: parent
                    active: root.visitedTabs[4]
                    asynchronous: true
                    sourceComponent: Component { HyprlandInputTab { controller: root } }
                    opacity: status === Loader.Ready ? 1.0 : 0.0
                    Behavior on opacity { NumberAnimation { duration: 200 } }
                }
                ColumnLayout {
                    anchors.centerIn: parent; spacing: 10
                    visible: loader4.status !== Loader.Ready
                    Rectangle {
                        Layout.alignment: Qt.AlignHCenter; width: 36; height: 36; radius: 18
                        color: Qt.alpha(Theme.m3_secondary, 0.2)
                        SequentialAnimation on opacity {
                            running: loader4.status !== Loader.Ready; loops: Animation.Infinite
                            NumberAnimation { to: 0.35; duration: 500 }
                            NumberAnimation { to: 1.0; duration: 500 }
                        }
                    }
                    Text { Layout.alignment: Qt.AlignHCenter; text: root.tr("جارٍ التحميل…", "Loading…"); font.pixelSize: 11; font.weight: Font.Bold; color: Theme.m3_onSurfaceVariant }
                }
            }

            // 5: الإيماءات
            Item {
                Layout.fillWidth: true; Layout.fillHeight: true
                Loader {
                    id: loader5
                    anchors.fill: parent
                    active: root.visitedTabs[5]
                    asynchronous: true
                    sourceComponent: Component { HyprlandGesturesTab { controller: root } }
                    opacity: status === Loader.Ready ? 1.0 : 0.0
                    Behavior on opacity { NumberAnimation { duration: 200 } }
                }
                ColumnLayout {
                    anchors.centerIn: parent; spacing: 10
                    visible: loader5.status !== Loader.Ready
                    Rectangle {
                        Layout.alignment: Qt.AlignHCenter; width: 36; height: 36; radius: 18
                        color: Qt.alpha(Theme.m3_tertiary, 0.2)
                        SequentialAnimation on opacity {
                            running: loader5.status !== Loader.Ready; loops: Animation.Infinite
                            NumberAnimation { to: 0.35; duration: 500 }
                            NumberAnimation { to: 1.0; duration: 500 }
                        }
                    }
                    Text { Layout.alignment: Qt.AlignHCenter; text: root.tr("جارٍ التحميل…", "Loading…"); font.pixelSize: 11; font.weight: Font.Bold; color: Theme.m3_onSurfaceVariant }
                }
            }

            // 6: المجموعات
            Item {
                Layout.fillWidth: true; Layout.fillHeight: true
                Loader {
                    id: loader6
                    anchors.fill: parent
                    active: root.visitedTabs[6]
                    asynchronous: true
                    sourceComponent: Component { HyprlandGroupsTab { controller: root } }
                    opacity: status === Loader.Ready ? 1.0 : 0.0
                    Behavior on opacity { NumberAnimation { duration: 200 } }
                }
                ColumnLayout {
                    anchors.centerIn: parent; spacing: 10
                    visible: loader6.status !== Loader.Ready
                    Rectangle {
                        Layout.alignment: Qt.AlignHCenter; width: 36; height: 36; radius: 18
                        color: Qt.alpha(Theme.m3_primary, 0.2)
                        SequentialAnimation on opacity {
                            running: loader6.status !== Loader.Ready; loops: Animation.Infinite
                            NumberAnimation { to: 0.35; duration: 500 }
                            NumberAnimation { to: 1.0; duration: 500 }
                        }
                    }
                    Text { Layout.alignment: Qt.AlignHCenter; text: root.tr("جارٍ التحميل…", "Loading…"); font.pixelSize: 11; font.weight: Font.Bold; color: Theme.m3_onSurfaceVariant }
                }
            }

            // 7: الأداء
            Item {
                Layout.fillWidth: true; Layout.fillHeight: true
                Loader {
                    id: loader7
                    anchors.fill: parent
                    active: root.visitedTabs[7]
                    asynchronous: true
                    sourceComponent: Component { HyprlandMiscTab { controller: root } }
                    opacity: status === Loader.Ready ? 1.0 : 0.0
                    Behavior on opacity { NumberAnimation { duration: 200 } }
                }
                ColumnLayout {
                    anchors.centerIn: parent; spacing: 10
                    visible: loader7.status !== Loader.Ready
                    Rectangle {
                        Layout.alignment: Qt.AlignHCenter; width: 36; height: 36; radius: 18
                        color: Qt.alpha(Theme.m3_secondary, 0.2)
                        SequentialAnimation on opacity {
                            running: loader7.status !== Loader.Ready; loops: Animation.Infinite
                            NumberAnimation { to: 0.35; duration: 500 }
                            NumberAnimation { to: 1.0; duration: 500 }
                        }
                    }
                    Text { Layout.alignment: Qt.AlignHCenter; text: root.tr("جارٍ التحميل…", "Loading…"); font.pixelSize: 11; font.weight: Font.Bold; color: Theme.m3_onSurfaceVariant }
                }
            }

            // 8: الأدوات
            Item {
                Layout.fillWidth: true; Layout.fillHeight: true
                Loader {
                    id: loader8
                    anchors.fill: parent
                    active: root.visitedTabs[8]
                    asynchronous: true
                    sourceComponent: Component { HyprlandToolsTab { controller: root } }
                    opacity: status === Loader.Ready ? 1.0 : 0.0
                    Behavior on opacity { NumberAnimation { duration: 200 } }
                }
                ColumnLayout {
                    anchors.centerIn: parent; spacing: 10
                    visible: loader8.status !== Loader.Ready
                    Rectangle {
                        Layout.alignment: Qt.AlignHCenter; width: 36; height: 36; radius: 18
                        color: Qt.alpha(Theme.m3_tertiary, 0.2)
                        SequentialAnimation on opacity {
                            running: loader8.status !== Loader.Ready; loops: Animation.Infinite
                            NumberAnimation { to: 0.35; duration: 500 }
                            NumberAnimation { to: 1.0; duration: 500 }
                        }
                    }
                    Text { Layout.alignment: Qt.AlignHCenter; text: root.tr("جارٍ التحميل…", "Loading…"); font.pixelSize: 11; font.weight: Font.Bold; color: Theme.m3_onSurfaceVariant }
                }
            }

            // 9: الاختصارات
            Item {
                Layout.fillWidth: true; Layout.fillHeight: true
                Loader {
                    id: loader9
                    anchors.fill: parent
                    active: root.visitedTabs[9]
                    asynchronous: true
                    sourceComponent: Component { HyprlandKeybindsTab { controller: root } }
                    opacity: status === Loader.Ready ? 1.0 : 0.0
                    Behavior on opacity { NumberAnimation { duration: 200 } }
                }
                ColumnLayout {
                    anchors.centerIn: parent; spacing: 10
                    visible: loader9.status !== Loader.Ready
                    Rectangle {
                        Layout.alignment: Qt.AlignHCenter; width: 36; height: 36; radius: 18
                        color: Qt.alpha(Theme.m3_primary, 0.2)
                        SequentialAnimation on opacity {
                            running: loader9.status !== Loader.Ready; loops: Animation.Infinite
                            NumberAnimation { to: 0.35; duration: 500 }
                            NumberAnimation { to: 1.0; duration: 500 }
                        }
                    }
                    Text { Layout.alignment: Qt.AlignHCenter; text: root.tr("جارٍ التحميل…", "Loading…"); font.pixelSize: 11; font.weight: Font.Bold; color: Theme.m3_onSurfaceVariant }
                }
            }
        }
    }

    // ─────────────────────────────────────────────────────────────
    // ديالوج تأكيد إعادة التحميل (Reload)
    // ─────────────────────────────────────────────────────────────
    Item {
        id: resetHyprDialog
        anchors.fill: parent
        visible: opacity > 0
        opacity: 0
        z: 99
        function open() { opacity = 1 }
        function close() { opacity = 0 }
        Behavior on opacity { NumberAnimation { duration: 250 } }

        Rectangle {
            anchors.fill: parent
            color: Qt.rgba(0, 0, 0, 0.52)
            MouseArea { anchors.fill: parent; onClicked: resetHyprDialog.close() }
        }

        Rectangle {
            id: dialogCard
            anchors.centerIn: parent
            width: 340
            height: reloadDialogCol.implicitHeight + 48
            radius: resetHyprDialog.opacity > 0 ? 28 : 14
            color: Theme.m3_surfaceContainerHigh
            border.color: Qt.alpha(Theme.m3_error, 0.32)
            border.width: 1.2
            Behavior on radius { NumberAnimation { duration: 420; easing.type: Easing.Bezier; easing.bezierCurve: root.springDefault } }
            scale: resetHyprDialog.opacity > 0 ? 1.0 : 0.9
            Behavior on scale { NumberAnimation { duration: 400; easing.type: Easing.Bezier; easing.bezierCurve: root.springDefault } }

            // إطار داخلي زجاجي رفيع
            Rectangle {
                anchors.fill: parent
                anchors.margins: 1
                radius: Math.max(0, parent.radius - 1)
                color: "transparent"
                border.color: Qt.alpha(Theme.m3_onSurface, 0.06)
                border.width: 1
            }

            ColumnLayout {
                id: reloadDialogCol
                anchors.top: parent.top; anchors.left: parent.left; anchors.right: parent.right
                anchors.margins: 24
                spacing: 14

                Rectangle {
                    Layout.alignment: Qt.AlignHCenter
                    width: 54; height: 54; radius: 18
                    color: Theme.m3_errorContainer
                    border.color: Qt.alpha(Theme.m3_error, 0.3); border.width: 1
                    MaterialSymbol {
                        anchors.centerIn: parent
                        icon: "refresh"
                        size: 26
                        color: Theme.m3_onErrorContainer
                    }
                }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: root.tr("إعادة تحميل Hyprland؟", "Reload Hyprland?")
                    font.pixelSize: 16
                    font.weight: Font.Black
                    color: Theme.m3_onSurface
                }

                Text {
                    Layout.fillWidth: true
                    text: root.tr("سيتم تشغيل hyprctl reload وستُطبَّق إعدادات main.lua الحالية",
                                  "Runs hyprctl reload to apply your current main.lua configuration")
                    font.pixelSize: 12
                    font.weight: Font.Medium
                    color: Theme.m3_onSurfaceVariant
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    Rectangle {
                        Layout.fillWidth: true; Layout.preferredWidth: 1
                        height: 44; radius: cancelHM.pressed ? 14 : 22
                        color: cancelHM.containsMouse ? Qt.alpha(Theme.m3_onSurface, 0.12) : Qt.alpha(Theme.m3_onSurface, 0.06)
                        Behavior on color  { ColorAnimation  { duration: 180 } }
                        Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                        scale: cancelHM.pressed ? 0.92 : 1.0
                        Behavior on scale { NumberAnimation { duration: 260; easing.type: Easing.Bezier; easing.bezierCurve: root.springFast } }
                        Text { anchors.centerIn: parent; text: root.tr("إلغاء", "Cancel"); font.pixelSize: 13; font.weight: Font.Bold; color: Theme.m3_onSurface }
                        MouseArea { id: cancelHM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: resetHyprDialog.close() }
                    }

                    Rectangle {
                        Layout.fillWidth: true; Layout.preferredWidth: 1
                        height: 44; radius: confirmHM.pressed ? 14 : 22
                        color: confirmHM.containsMouse ? Theme.m3_error : Theme.m3_errorContainer
                        border.color: Qt.alpha(Theme.m3_error, 0.4)
                        border.width: 1
                        Behavior on color  { ColorAnimation  { duration: 180 } }
                        Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                        scale: confirmHM.pressed ? 0.92 : 1.0
                        Behavior on scale { NumberAnimation { duration: 260; easing.type: Easing.Bezier; easing.bezierCurve: root.springFast } }
                        Text { anchors.centerIn: parent; text: root.tr("تأكيد", "Confirm"); font.pixelSize: 13; font.weight: Font.Black; color: confirmHM.containsMouse ? Theme.m3_onError : Theme.m3_onErrorContainer }
                        MouseArea {
                            id: confirmHM
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                resetHyprDialog.close()
                                root.reload()
                            }
                        }
                    }
                }
            }
        }
    }
}