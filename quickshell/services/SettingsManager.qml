//SettingsManager.qml

pragma Singleton
//pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: settingsManager

    // مسار مجلد وملف حفظ الإعدادات بصيغة JSON (يدعم XDG_CONFIG_HOME)
    readonly property string settingsDirPath:  (Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")) + "/quickshell"
    readonly property string settingsFilePath: settingsDirPath + "/settings.json"

    // حراس داخليون لمنع حلقات الحفظ المكررة أو ضياع التعديلات المتتالية
    property bool _reloadingFromDisk: false
    property bool _batchUpdating:     false
    property bool _isSaving:          false
    property bool _dirty:             false

    signal settingsSaved()
    signal settingsSaveFailed(var error)
    signal settingsReloaded()
    signal settingsReset()

    // ══════════════════════════════════════════
    // ===== ويدجت سطح المكتب =====
    // ══════════════════════════════════════════
    property bool desktopBatteryEnabled:          true
    property bool desktopClockEnabled:            true
    property bool desktopWeatherEnabled:          true
    property bool desktopCalendarEnabled:         true
    property bool desktopHijriCalendarEnabled:    true
    property bool desktopMusicEnabled:            true
    property bool desktopPrayerTimesEnabled:      true
    property bool desktopSystemMonitorEnabled:    true
    property bool desktopDigitalClockV2Enabled:   true
    property bool desktopSwissClockEnabled:       true
    property bool desktopSwissClockV2Enabled:     true
    property bool desktopWeatherV2Enabled:        true
    property bool desktopWeatherV3Enabled:        true
    property bool desktopWeatherV4Enabled:        true
    property bool desktopMusicWidgetCircularEnabled:     true
    property bool desktopVinylMusicWidgetEnabled:     true
    property bool desktopWeatherWidgetCompactEnabled:     true
    property bool desktopAppFolderWidgetEnabled:     true

    property bool desktopWidgetsOnAllScreens:        false   // ✅ جديد — عرض الويدجت 

    // ══════════════════════════════════════════
    // ===== أيقونات سطح المكتب =====
    // ══════════════════════════════════════════
    property real   desktopIconSize:      88
    property bool   desktopIconsVisible:  true
    property string desktopIconSortMode:  "manual"   // manual | name | date | color
    property string desktopIconShape: "circle"
    property bool desktopIconMaskEnabled: true
    property string desktopIconMaskColorMode: "icon"   // "icon" أو "theme"

    // ── تلوين الأيقونة نفسها (Icon Tint) — مستقل عن لون القناع ──────
    property bool   desktopIconTintEnabled: false
    property string desktopIconTintMode: "theme"
    property string desktopIconTintColor: "#ffffff"
    property real   desktopIconTintAmount: 1.0
    // ══════════════════════════════════════════
    // ===== ويدجتات سطح المكتب - المظهر =====
    // ══════════════════════════════════════════
    property int  desktopWidgetRadius: 36
    property real desktopWidgetOpacity: 0.88

    // -1 = استخدم القيمة العامة
    property int  desktopBatteryRadius: -1
    property real desktopBatteryOpacity: -1

    property int  desktopClockRadius: -1
    property real desktopClockOpacity: -1

    property int  desktopWeatherRadius: -1
    property real desktopWeatherOpacity: -1

    property int  desktopCalendarRadius: -1
    property real desktopCalendarOpacity: -1

    property int  desktopHijriCalendarRadius: -1
    property real desktopHijriCalendarOpacity: -1

    property int  desktopMusicRadius: -1
    property real desktopMusicOpacity: -1

    property int  desktopPrayerTimesRadius: -1
    property real desktopPrayerTimesOpacity: -1

    property int  desktopSystemMonitorRadius: -1
    property real desktopSystemMonitorOpacity: -1

    property int  desktopDigitalClockV2Radius: -1
    property real desktopDigitalClockV2Opacity: -1

    property int  desktopSwissClockRadius: -1
    property real desktopSwissClockOpacity: -1

    property int  desktopSwissClockV2Radius: -1
    property real desktopSwissClockV2Opacity: -1

    property int  desktopWeatherV2Radius: -1
    property real desktopWeatherV2Opacity: -1

    property int  desktopWeatherV3Radius: -1
    property real desktopWeatherV3Opacity: -1

    property int  desktopWeatherV4Radius: -1
    property real desktopWeatherV4Opacity: -1

    // ══════════════════════════════════════════
    // ===== عام =====
    // ══════════════════════════════════════════
    property string language:         "ar"
    property bool   animations:       true
    property bool   blur:             true
    property real   blurStrength:     0.8
    property real   uiScale:          1.0
    property int    fontSize:         13
    property bool   reduceMotion:     false
    property int    renderInterval:   16
    property bool   gpuAccel:         true
    property bool   powerSaveMode:    false
    property string dateFormat:       "dd/MM/yyyy"
    property string weekStart:        "0"
    property string numberFormat:     "latin"
    property int    cornerRadius:     24

    property bool   autostart:        false
    property int    startupDelay:     0
    property bool   restoreSession:   false

    property bool   clipboardHistory: true
    property bool   appHistory:       true
    property bool   sendAnalytics:    false

    // ══════════════════════════════════════════
    // ===== StyledText =====
    // ══════════════════════════════════════════
    property int    fontSizeReference: 13
    property string fontFamily:        "inter"
    property bool   textAnimateColor:  true
    property real   textLetterSpacing: 0.0
    property int    fontWeight:        400

    // ══════════════════════════════════════════
    // ===== اللانشر =====
    // ══════════════════════════════════════════
    property bool   launcherIsGridView:        true
    property int    launcherColumnCount:       5
    property int    launcherColumnCountV2:     5
    property bool   launcherShowFrequent:      true
    property string launcherSortMode:          "alpha"
    property int    launcherMaxFrequent:       7
    property bool   launcherShowUsageBadge:    true
    property bool   launcherAnimationsEnabled: true
    property bool   launcherShowAppDesc:       true
    property int    launcherIconSize:          2
    property bool   launcherCloseOnLaunch:     true
    property bool   launcherRememberSearch:    false
    property int    launcherRadius:            24
    property real   launcherOpacity:           0.97

    // ══════════════════════════════════════════
    // ===== الدوك =====
    // ══════════════════════════════════════════
    property string dockPinnedJson:    "[]"
    property int    dockIconSize:      48
    property int    dockMargin:        8
    property int    dockPadding:       10
    property int    dockSpacing:       6
    property int    dockRadius:        20
    property real   dockBgOpacity:     0.92
    property bool   dockShowSep:       true
    property bool   dockMagnify:       true
    property real   dockMagnifyScale:  1.5
    property real   dockMagnifySpread: 3
    property bool   dockBounce:        true
    property bool   dockShowLabels:    false
    property bool   dockShowRunning:   true
    property bool   dockEnabled:       true
    property bool   dockAutoHide:      false
    property bool   dockFloating:      false
    property bool   dockFullWidth:     false
    property string dockAlignment:     "center"
    property string dockDisplayMode:   "primary"   // ✅ جديد — "primary" | "all"

    // Dock Window Preview
    property bool dockPreviewEnabled: true
    property int  dockPreviewShowDelay: 500
    property int  dockPreviewHideDelay: 350
    property int  dockPreviewCardWidth: 176
    property int  dockPreviewCardHeight: 156
    property real dockPreviewOpacity: 0.95
    property bool dockPreviewLiveThumbnail: true
    property bool dockPreviewShowAppIcon: true
    property bool dockPreviewShowTitle: true
    property bool dockPreviewCloseButton: true
    property bool dockPreviewKeyboardNav: true
    property bool dockPreviewHoverPeek: true

    // ══════════════════════════════════════════
    // ===== مركز التحكم =====
    // ══════════════════════════════════════════

    // ── المظهر ──
    property string ccPosition:       "top-right"
    property int    ccWidth:          530
    property int    ccMargin:         8

    // ── Blur & Glass ──
    property bool   ccBlurEnabled:    true
    property int    ccBlurStrength:   70
    property real   ccSurfaceOpacity: 0.82
    property bool   ccGlassShimmer:   true

    // ── الحركة ──
    property string ccAnimationSpeed: "normal"
    property bool   ccSpringMotion:   true
    property bool   ccScaleEffect:    true

    // ── الأقسام المرئية ──
    property bool   ccShowMedia:      true
    property bool   ccShowToggles:    true
    property bool   ccShowVolume:     true
    property bool   ccShowBrightness: true
    property bool   ccShowPowerMenu:  true
    property bool   ccShowClock:      true

    // ── Quick Toggles ──
    property string ccToggleColumns:   "4"
    property bool   ccToggleLabels:    true
    property bool   ccToggleLargeSize: false
    property bool   ccToggleHaptic:    false

    // ── السلوك ──
    property bool   ccCloseOnOutsideClick: true
    property bool   ccCloseOnEscape:       true
    property bool   ccAutoFocus:           true
    property bool   ccShowScrim:           true
    property real   ccScrimOpacity:        0.0

    // ══════════════════════════════════════════
    // ===== الحافظة =====
    // ══════════════════════════════════════════
    property int    clipboardMaxItems:        50
    property bool   clipboardSaveImages:      true
    property bool   clipboardIgnorePasswords: true
    property bool   clipboardClearOnExit:     false
    property string clipboardRetention:       "forever"

    // ══════════════════════════════════════════
    // ===== لوحة المفاتيح =====
    // ══════════════════════════════════════════
    property string kbLayout1:         "us"
    property string kbLayout2:         "ara"
    property string capsLockBehavior:  "caps"
    property string layoutSwitchKey:   "grp:alt_shift_toggle"
    property int    kbRepeatRate:      30
    property int    kbRepeatDelay:     300
    property bool   numpadAlwaysNum:   false
    property bool   disableInternalKb: false

    // ══════════════════════════════════════════
    // ===== الشريط =====
    // ══════════════════════════════════════════
    property bool   showClock:       true
    property bool   showDate:        true
    property bool   showBattery:     true
    property bool   showNetwork:     true
    property bool   showMedia:       true
    property bool   showWeather:     true

    // المصدر المنطقي الرئيسي
    property bool   clock24h:        true
    // الصيغة المتاحة للاستهلاك من بقية الويدجتات والخدمات
    property string clockFormat:     "HH:mm"

    property int    barHeight:       64
    property int    barMargin:       8
    property int    barRadius:       16
    property int    barPadding:      20
    property string barPosition:     "top"
    property string barExclusionMode: "normal"

    property string barDisplayMode:  "primary"   // ✅ جديد — "primary" | "all"

    property bool   barAutoHide:       false   // إخفاء الشريط تلقائياً
    property int    barAutoHideDelay:  400     // ms — تأخير الإخفاء بعد خروج

    property bool   barTransparent:  false
    property real   barOpacity:      1.0
    property bool   barBlur:         false
    property bool   barBorder:       true
    property bool   barShadow:       true

    property string barStyle: "bar"          // "bar" | "island"

    property int  islandMaxPrimary: 2
    property bool islandSideBySide: false
    property bool islandAutoCycle: false
    property int  islandCycleInterval: 3500
    property int  islandAutoCollapse: 4000
    property int  islandAlertHold: 2600
    property real islandEdgeGap: 6
    property real islandSplitGap: 10
    property bool islandDotsEnabled: true
    property bool islandDotsAutoHide: true
    property int  islandDotsFade: 200

    property bool   islandAutoHide: false
    property int    islandAutoHideDelay: 400
    property string islandExclusionMode: "normal"   // "normal" | "overlay"

    // ── Status Bar Icon Styles & Visibility ──
    property string statusBarIconStyle:      "minimal"
    property bool   statusBarShowMetrics:    true
    property bool   statusBarShowNetwork:    true
    property bool   statusBarShowBluetooth:  true
    property bool   statusBarShowBattery:    true
    property bool   statusBarShowVolume:     true
    property bool   statusBarShowBrightness: true
    property real   statusBarBgOpacity:      0.92
    property int    statusBarRadius:         18
    property string statusBarIconPack: "material"
    property int statusBarIconSize: 16

    property bool   showLauncher:      true
    property bool   showWorkspaces:    true
    property bool   showTaskbar:       true
    property bool   showTray:          true
    property bool   showBluetooth:     true
    property bool   showVolume:        true
    property bool   showBrightness:    true
    property bool   showKeyboard:      true
    property bool   showUpdates:       true
    property bool   showNotifications: true
    property bool   showClipboard:     true
    property bool   showControlCenter: true

    // ── BarPill ──
    property int    pillHeight:        34
    property int    pillRadius:        17
    property bool   pillHoverEffect:   true
    property bool   pillPressEffect:   true
    property bool   pillShadow:        true
    property bool   pillBorder:        false
    property real   pillBgOpacity:     1.0
    property bool   pillBgBlur:        false
    property real   pillBgBlurRadius:  32.0
    property real   pillBorderWidth:   1.0
    property real   pillBorderOpacity: 1.0
    property real   pillShadowOpacity: 0.12
    property real   pillShadowBlur:    0.6
    property real   pillShadowOffsetY: 2.0
    property real   pillShadowOffsetX: 0.0
    property real   pillHoverLighten:  1.04
    property real   pillHoverOverlay:  0.06
    property real   pillPressOverlay:  0.10

    // ══════════════════════════════════════════
    // ===== الإشعارات =====
    // ══════════════════════════════════════════
    property bool   notifEnabled:      true
    property int    notifTimeout:      5000
    property bool   notifSound:        false
    property string notifPosition:     "top-right"
    property int    notifMarginX:      15
    property int    notifMarginY:      65
    property int    notifWidth:        390
    property int    notifRadius:       22
    property bool   notifShowIcon:     true
    property bool   notifShowTime:     true
    property bool   notifShowProgress: true
    property int    notifMaxStored:    50
    property bool   notifPersist:      true
    property bool   notifDndCritical:  false
    property int    notifMaxVisible:   3
    property bool   notifDnd:          false

    // ══════════════════════════════════════════
    // ===== OSD =====
    // ══════════════════════════════════════════
    property bool   osdEnabled:     true
    property int    osdTimeout:     2000
    property string osdPosition:    "bottom"
    property int    osdWidth:       320
    property int    osdRadius:      20
    property int    osdMargin:      32
    property bool   osdShowPercent: true
    property bool   osdShowIcon:    true

    // ══════════════════════════════════════════
    // ===== البطارية =====
    // ══════════════════════════════════════════
    property bool   showBatteryPct:       true
    property bool   batteryLowAlert:      true
    property bool   batteryCriticalAlert: true
    property int    batteryLowThreshold:  25
    property int    batteryCriticalThreshold: 10
    property bool   batteryFullAlert:     true
    property int    batteryFullThreshold: 100
    property bool   batteryAlertSound:    false
    property bool   batteryAlertNotify:   true
    property bool   autoSaveMode:         false
    property int    autoSaveThreshold:    20

    property bool   batteryPlugAlert:     true
    property bool   batteryUnplugAlert:   true

    property string batteryLowSoundFile:      ""
    property string batteryCriticalSoundFile: ""
    property string batteryFullSoundFile:     ""
    property string batteryPlugSoundFile:     ""
    property string batteryUnplugSoundFile:   ""

    // ══════════════════════════════════════════
    // ===== الشاشة والخمول =====
    // ══════════════════════════════════════════
    property int    screenTimeout: 300
    property bool   dimOnIdle:     true
    property bool   lockOnSleep:   true

    // ══════════════════════════════════════════
    // ===== الوضع الليلي =====
    // ══════════════════════════════════════════
    property bool   nightModeEnabled:   false
    property int    nightModeTemp:      3500
    property bool   nightModeScheduled: false
    property string nightModeStartTime: "22:00"
    property string nightModeEndTime:   "07:00"

    // ══════════════════════════════════════════
    // ===== وضع القراءة =====
    // ══════════════════════════════════════════
    property bool   readingModeEnabled: false

    // ══════════════════════════════════════════
    // ===== إجراءات الطاقة =====
    // ══════════════════════════════════════════
    property string lidCloseAction: "suspend"
    property string powerBtnAction: "menu"

    // ══════════════════════════════════════════
    // ===== الصوت =====
    // ══════════════════════════════════════════
    property bool audioEffects:          false
    property bool virtualSurround:       false
    property bool loudnessEq:            false
    property bool noiseCancellation:     false
    property bool audioAutoSwitch:       true
    property bool audioRestoreOnStartup: true
    property bool audioBoostEnabled:     false
    property bool autoBypassOnSilence:   false
    property bool easyEffectsAutoStart:  true
    property bool easyEffectsEnabled:    true

    // ══════════════════════════════════════════
    // ===== الخلفية =====
    // ══════════════════════════════════════════
    property string wallpaperDir:                "/home/faisal/.config/quickshell/wall"
    property bool   autoTheme:                   true
    property bool   darkMode:                    true
    property string colorScheme:                 "scheme-tonal-spot"
    property int    wallpaperColumns:            4
    property string wallpaperTransition:         "grow"
    property real   wallpaperTransitionDuration: 1.0
    property int    wallpaperTransitionFps:      60
    property int    wallpaperTransitionAngle:    45
    property string wallpaperTransitionPos:      "center"
    property string wallpaperTransitionBezier:   "cubic"
    property bool   wallpaperAutoChange:         false
    property string wallpaperAutoInterval:       "1800000"
    property bool   wallpaperShuffle:            true

    // ══════════════════════════════════════════
    // ===== الموسيقى =====
    // ══════════════════════════════════════════
    property bool musicAutoRefresh:   true
    property bool musicShowInBar:     true
    property bool musicNotifications: true

    // ══════════════════════════════════════════
    // ===== متغيرات داخلية =====
    // ══════════════════════════════════════════
    property int  _savedRenderInterval:    16
    property bool _savedBlur:              true
    property bool _savedAnimations:        true
    property int  _savedIslandMaxPrimary:  2
    property bool _ready:                  false

    // ══════════════════════════════════════════
    // ===== دوال تنسيق الأرقام =====
    // ══════════════════════════════════════════
    function formatNumber(num) {
        var str    = num.toString()
        var latin  = "0123456789"
        var arabic = "٠١٢٣٤٥٦٧٨٩"
        var hindi  = "۰۱۲۳۴۵۶۷۸۹"

        if (numberFormat === "arabic") {
            for (var i = 0; i < 10; i++)
                str = str.replace(new RegExp(latin[i], "g"), arabic[i])
        } else if (numberFormat === "hindi") {
            for (var j = 0; j < 10; j++)
                str = str.replace(new RegExp(latin[j], "g"), hindi[j])
        }

        return str
    }

    function formatPercent(percent) {
        return formatNumber(Math.round(percent * 100)) + "%"
    }

    // ══════════════════════════════════════════
    // ===== دوال تنسيق الساعة =====
    // ══════════════════════════════════════════
    function syncClockFormatFromMode() {
        clockFormat = clock24h ? "HH:mm" : "hh:mm AP"
    }

    function syncClockModeFromFormat() {
        clock24h = clockFormat.indexOf("H") !== -1
    }


    // ══════════════════════════════════════════
    // ===== لوحة الإعدادات السريعة (QuickSettingsService) =====
    // ══════════════════════════════════════════
    property string qsTileOrderStr:      ""
    property string qsTileSizesStr:      ""
    property string qsContainerOrderStr: ""
    property int    qsTilesColumns:      4
    property string qsContainerSizesStr: ""
    property string qsRemovedTilesStr:   ""
    property string hotspotSsid:         "MyHotspot"
    property string hotspotPassword:     "12345678"
    property string hotspotBand:         "bg"


    // ══════════════════════════════════════════
    // ===== تسجيل والتقاط الشاشة (ScreenRecordService) =====
    // ══════════════════════════════════════════
    property bool   screenRecAudio:         false
    property string screenRecOutput:        ""
    property bool   screenRecRegion:        false
    property int    screenRecFps:           0
    property bool   screenRecShowGrid:      true
    property bool   screenRecShowMagnifier: true


    // ══════════════════════════════════════════
    // ===== الحافظة ومشغل التطبيقات (Clipboard & Launcher) =====
    // ══════════════════════════════════════════
    property string clipboardPinnedJson: "[]"
    property string launcherUsageJson:   "{}"


    // ══════════════════════════════════════════
    // ===== الألوان والخلفيات (MaterialColors & WallpapersTab) =====
    // ══════════════════════════════════════════
    property bool   themeIsDark:             true
    property string customThemeColor:        ""
    property int    wallpaperTabColumnCount: 4


    // ══════════════════════════════════════════
    // ===== الباليت الثابت وأيقونات النظام (StaticPalettes & SystemTray) =====
    // ══════════════════════════════════════════
    property string staticPaletteId:     ""
    property string systemTrayHiddenIds: ""

    // ══════════════════════════════════════════
    // ===== حفظ الإعدادات تلقائياً في ملف JSON =====
    // ══════════════════════════════════════════
    Timer {
        id: settingsSaveDebounce
        interval: 250
        repeat: false
        onTriggered: settingsManager._flushSave()
    }

    function _flushSave() {
        if (settingsManager._reloadingFromDisk || settingsManager._batchUpdating)
            return
        if (settingsManager._isSaving) {
            settingsManager._dirty = true
            return
        }
        settingsManager._isSaving = true
        settingsManager._dirty = false
        settingsFile.writeAdapter()
    }

    function forceSaveNow() {
        settingsSaveDebounce.stop()
        if (settingsManager._reloadingFromDisk)
            return
        if (settingsManager._isSaving) {
            settingsManager._dirty = true
            return
        }
        settingsManager._isSaving = true
        settingsManager._dirty = false
        settingsFile.writeAdapter()
    }

    function reloadFromDisk() {
        settingsManager._reloadingFromDisk = true
        settingsFile.reload()
    }

    Component.onDestruction: {
        if (settingsManager._ready)
            forceSaveNow()
    }

    // ══════════════════════════════════════════
    // ===== Processes (غير متعلقة بهايبرلاند) =====
    // ══════════════════════════════════════════
    Process {
        id: nightModeProc
        running: false
        command: {
            if (!settingsManager.nightModeEnabled) {
                return ["bash", "-c",
                    "pkill -x hyprsunset 2>/dev/null; " +
                    "pkill -x wlsunset  2>/dev/null; " +
                    "pkill -x gammastep 2>/dev/null; true"]
            }

            if (settingsManager.nightModeScheduled) {
                var sh = settingsManager.nightModeStartTime.split(":")
                var eh = settingsManager.nightModeEndTime.split(":")

                return ["bash", "-c",
                    "pkill -x wlsunset 2>/dev/null; pkill -x hyprsunset 2>/dev/null; " +
                    "wlsunset -S " + sh[0] + ":" + sh[1] +
                    " -E " + eh[0] + ":" + eh[1] +
                    " -t " + settingsManager.nightModeTemp + " &"]
            }

            return ["bash", "-c",
                "pkill -x hyprsunset 2>/dev/null; pkill -x wlsunset 2>/dev/null; " +
                "hyprsunset -t " + settingsManager.nightModeTemp + " &"]
        }
    }

    Process {
        id: idleProc
        running: false
        command: ["bash", "-c",
            "pkill -x swayidle 2>/dev/null; swayidle -w " +
            (settingsManager.dimOnIdle
                ? "timeout " + Math.round(settingsManager.screenTimeout * 0.7) +
                  " 'brightnessctl -s set 20%' " +
                  "resume 'brightnessctl -r' "
                : "") +
            "timeout " + settingsManager.screenTimeout +
            " 'hyprctl dispatch dpms off' " +
            "resume 'hyprctl dispatch dpms on' " +
            (settingsManager.lockOnSleep ? "before-sleep 'hyprlock' " : "") +
            "& disown"]
    }

    Process {
        id: lidProc
        running: false
        property string actionVal: "suspend"
        command: ["bash", "-c",
            "cfg=/etc/systemd/logind.conf; " +
            "grep -q '^HandleLidSwitch=' $cfg 2>/dev/null " +
            "&& sed -i 's/^HandleLidSwitch=.*/HandleLidSwitch=" + actionVal + "/' $cfg " +
            "|| echo 'HandleLidSwitch=" + actionVal + "' >> $cfg"]
    }

    // ══════════════════════════════════════════
    // ===== دوال التطبيق (غير متعلقة بهايبرلاند) =====
    // ══════════════════════════════════════════
    function _applyNightMode() {
        if (_ready)
            nightModeProc.running = true
    }

    function _applyIdle() {
        if (_ready)
            idleProc.running = true
    }

    function _applyLidAction() {
        if (!_ready)
            return

        var map = {
            "suspend":   "suspend",
            "hibernate": "hibernate",
            "lock":      "lock",
            "ignore":    "ignore",
            "nothing":   "ignore",
            "screenoff": "ignore"
        }

        lidProc.actionVal = map[lidCloseAction] || "suspend"
        lidProc.running = true
    }

    function _validatePillValues() {
        if (pillHeight < 24)
            pillHeight = 24
        if (pillHeight > 48)
            pillHeight = 48
        if (pillRadius < 0)
            pillRadius = 0
        if (pillRadius > pillHeight / 2)
            pillRadius = Math.round(pillHeight / 2)
    }

    // ══════════════════════════════════════════
    // ===== Watchers =====
    // ══════════════════════════════════════════
    onClock24hChanged: {
        if (!_ready)
            return

        var expected = clock24h ? "HH:mm" : "hh:mm AP"
        if (clockFormat !== expected)
            clockFormat = expected
    }

    onClockFormatChanged: {
        if (!_ready)
            return

        var newClock24h = clockFormat.indexOf("H") !== -1
        if (clock24h !== newClock24h)
            clock24h = newClock24h
    }

    onPillHeightChanged: {
        if (_ready && pillRadius > pillHeight / 2)
            pillRadius = Math.round(pillHeight / 2)
    }
    onIslandSideBySideChanged: {
        /*if (!_ready)
            return

        if (islandSideBySide) {
            if (islandMaxPrimary > 0)
                _savedIslandMaxPrimary = islandMaxPrimary
            islandMaxPrimary = 0
        } else {
            if (islandMaxPrimary === 0)
                islandMaxPrimary = _savedIslandMaxPrimary > 0 ? _savedIslandMaxPrimary : 2
        }*/
    }

    onPowerSaveModeChanged: {
        if (!_ready)
            return

        if (powerSaveMode) {
            _savedRenderInterval = renderInterval
            _savedBlur = blur
            _savedAnimations = animations
            renderInterval = 33
            blur = false
            animations = false
        } else {
            renderInterval = _savedRenderInterval
            blur = _savedBlur
            animations = _savedAnimations
        }
    }

    onNightModeEnabledChanged:   _applyNightMode()
    onNightModeTempChanged:      _applyNightMode()
    onNightModeScheduledChanged: _applyNightMode()
    onNightModeStartTimeChanged: _applyNightMode()
    onNightModeEndTimeChanged:   _applyNightMode()

    onScreenTimeoutChanged: _applyIdle()
    onDimOnIdleChanged:     _applyIdle()
    onLockOnSleepChanged:   _applyIdle()

    onLidCloseActionChanged: _applyLidAction()

    // ══════════════════════════════════════════
    // ===== البدء =====
    // ══════════════════════════════════════════
    Component.onCompleted: {
        Qt.application.name = "quickshell-config"
        Qt.application.organization = "faisal"
        Qt.application.organizationDomain = "local.faisal"
        if (settingsFile.loaded)
            _finalizeStartup()
    }

    function _finalizeStartup() {
        if (_ready) return
        Qt.application.name = "quickshell-config"
        Qt.application.organization = "faisal"
        Qt.application.organizationDomain = "local.faisal"

        if (!wallpaperAutoInterval || wallpaperAutoInterval === "" ||
                parseInt(wallpaperAutoInterval) <= 0)
            wallpaperAutoInterval = "1800000"

        if (!colorScheme || colorScheme === "")
            colorScheme = "scheme-tonal-spot"

        if (!wallpaperTransition || wallpaperTransition === "")
            wallpaperTransition = "grow"

        if (wallpaperTransitionDuration <= 0)
            wallpaperTransitionDuration = 1.0

        if (wallpaperTransitionFps < 10 || wallpaperTransitionFps > 240)
            wallpaperTransitionFps = 60

        if (wallpaperTransitionAngle < 0 || wallpaperTransitionAngle > 360)
            wallpaperTransitionAngle = 45

        if (!wallpaperTransitionPos || wallpaperTransitionPos === "")
            wallpaperTransitionPos = "center"

        if (!wallpaperTransitionBezier || wallpaperTransitionBezier === "")
            wallpaperTransitionBezier = "cubic"

        if (!osdPosition || osdPosition === "")
            osdPosition = "bottom"

        if (osdWidth <= 0)
            osdWidth = 320
        if (osdRadius <= 0)
            osdRadius = 20
        if (osdMargin <= 0)
            osdMargin = 32
        if (osdTimeout <= 0)
            osdTimeout = 2000

        // ── التحقق من إعدادات تنبيهات البطارية ──
        if (batteryLowThreshold < 5 || batteryLowThreshold > 60)
            batteryLowThreshold = 25
        if (batteryCriticalThreshold < 3 || batteryCriticalThreshold >= batteryLowThreshold)
            batteryCriticalThreshold = Math.min(10, batteryLowThreshold - 1)
        if (batteryFullThreshold < 50 || batteryFullThreshold > 100)
            batteryFullThreshold = 100

        if (nightModeTemp <= 0)
            nightModeTemp = 3500

        if (!nightModeStartTime || nightModeStartTime === "")
            nightModeStartTime = "22:00"

        if (!nightModeEndTime || nightModeEndTime === "")
            nightModeEndTime = "07:00"

        if (cornerRadius < 0 || cornerRadius > 32)
            cornerRadius = 24

        if (!numberFormat || numberFormat === "")
            numberFormat = "latin"

        if (clipboardMaxItems <= 0)
            clipboardMaxItems = 50

        if (!clipboardRetention || clipboardRetention === "")
            clipboardRetention = "forever"

        if (!kbLayout1 || kbLayout1 === "")
            kbLayout1 = "us"
        if (!kbLayout2 || kbLayout2 === "")
            kbLayout2 = "ara"
        if (!capsLockBehavior || capsLockBehavior === "")
            capsLockBehavior = "caps"
        if (!layoutSwitchKey || layoutSwitchKey === "")
            layoutSwitchKey = "grp:alt_shift_toggle"

        if (kbRepeatRate <= 0)
            kbRepeatRate = 30
        if (kbRepeatDelay <= 0)
            kbRepeatDelay = 300

        if (fontSize <= 0)
            fontSize = 13
        if (fontSizeReference <= 0)
            fontSizeReference = 13
        if (!fontFamily || fontFamily === "")
            fontFamily = "inter"
        if (textLetterSpacing < 0)
            textLetterSpacing = 0.0

        if (!barExclusionMode || barExclusionMode === "")
            barExclusionMode = "normal"

        if (barAutoHideDelay <= 0)
            barAutoHideDelay = 400

        if (!clockFormat || clockFormat === "")
            clockFormat = clock24h ? "HH:mm" : "hh:mm AP"

        if (barStyle !== "bar" && barStyle !== "island") barStyle = "bar"
        if (islandMaxPrimary < 0 || islandMaxPrimary > 2) islandMaxPrimary = 2
        if (islandAutoCollapse <= 0) islandAutoCollapse = 4000
        if (islandCycleInterval <= 0) islandCycleInterval = 3500
        if (islandAlertHold <= 0) islandAlertHold = 2600

        if (islandAutoHideDelay <= 0) islandAutoHideDelay = 400
        if (islandExclusionMode !== "normal" && islandExclusionMode !== "overlay") islandExclusionMode = "normal"
        if (!statusBarIconStyle || statusBarIconStyle === "") statusBarIconStyle = "minimal"
        if (statusBarBgOpacity < 0 || statusBarBgOpacity > 1) statusBarBgOpacity = 0.92
        if (statusBarRadius < 0 || statusBarRadius > 24)      statusBarRadius = 18
        if (!statusBarIconPack || statusBarIconPack === "") statusBarIconPack = "material"
        if (statusBarIconSize < 12 || statusBarIconSize > 22) statusBarIconSize = 16
        //if (islandSideBySide) islandMaxPrimary = 0

        /*if (islandSideBySide) {
            if (islandMaxPrimary > 0)
                _savedIslandMaxPrimary = islandMaxPrimary
            islandMaxPrimary = 0
        } else {
            _savedIslandMaxPrimary = islandMaxPrimary > 0 ? islandMaxPrimary : 2
        }*/

        syncClockModeFromFormat()
        syncClockFormatFromMode()

        _validatePillValues()

        _savedRenderInterval = renderInterval
        _savedBlur = blur
        _savedAnimations = animations
        _ready = true

        _applyNightMode()
        _applyIdle()
        _applyLidAction()
    }

    // ══════════════════════════════════════════
    // ===== إعادة التعيين =====
    // ══════════════════════════════════════════
    function resetToDefaults() {
        _batchUpdating = true
        desktopIconSize     = 88
        desktopIconsVisible = true
        desktopIconSortMode = "manual"
        desktopIconShape = "circle"
        desktopIconMaskEnabled = true
        desktopIconMaskColorMode = "icon"
        desktopIconTintEnabled = false
        desktopIconTintMode = "theme"
        desktopIconTintColor = "#ffffff"
        desktopIconTintAmount = 1.0

        // ══════════════════════════════════════════
        // ===== ويدجت سطح المكتب =====
        // ══════════════════════════════════════════
        desktopBatteryEnabled        = true
        desktopClockEnabled          = true
        desktopWeatherEnabled        = true
        desktopCalendarEnabled       = true
        desktopHijriCalendarEnabled  = true
        desktopMusicEnabled          = true
        desktopPrayerTimesEnabled    = true
        desktopSystemMonitorEnabled  = true
        desktopDigitalClockV2Enabled = true
        desktopSwissClockEnabled     = true
        desktopSwissClockV2Enabled   = true
        desktopWeatherV2Enabled      = true
        desktopWeatherV3Enabled      = true
        desktopWeatherV4Enabled      = true
        desktopMusicWidgetCircularEnabled     = true
        desktopVinylMusicWidgetEnabled        = true
        desktopWeatherWidgetCompactEnabled    = true
        desktopAppFolderWidgetEnabled         = true

        desktopWidgetsOnAllScreens            = false   // ✅ جديد

        desktopWidgetRadius  = 36
        desktopWidgetOpacity = 0.88

        desktopBatteryRadius        = -1
        desktopBatteryOpacity       = -1

        desktopClockRadius          = -1
        desktopClockOpacity         = -1

        desktopWeatherRadius        = -1
        desktopWeatherOpacity       = -1

        desktopCalendarRadius       = -1
        desktopCalendarOpacity      = -1

        desktopHijriCalendarRadius  = -1
        desktopHijriCalendarOpacity = -1

        desktopMusicRadius          = -1
        desktopMusicOpacity         = -1

        desktopPrayerTimesRadius    = -1
        desktopPrayerTimesOpacity   = -1

        desktopSystemMonitorRadius  = -1
        desktopSystemMonitorOpacity = -1

        desktopDigitalClockV2Radius  = -1
        desktopDigitalClockV2Opacity = -1

        desktopSwissClockRadius      = -1
        desktopSwissClockOpacity     = -1

        desktopSwissClockV2Radius    = -1
        desktopSwissClockV2Opacity   = -1

        desktopWeatherV2Radius       = -1
        desktopWeatherV2Opacity      = -1

        desktopWeatherV3Radius       = -1
        desktopWeatherV3Opacity      = -1

        desktopWeatherV4Radius       = -1
        desktopWeatherV4Opacity      = -1

        language       = "ar"
        animations     = true
        blur           = true
        blurStrength   = 0.8
        uiScale        = 1.0
        fontSize       = 13
        reduceMotion   = false
        renderInterval = 16
        gpuAccel       = true
        powerSaveMode  = false
        dateFormat     = "dd/MM/yyyy"
        weekStart      = "0"
        numberFormat   = "latin"
        cornerRadius   = 24

        autostart       = false
        startupDelay    = 0
        restoreSession  = false
        clipboardHistory = true
        appHistory      = true
        sendAnalytics   = false

        fontSizeReference = 13
        fontFamily        = "inter"
        textAnimateColor  = true
        textLetterSpacing = 0.0
        fontWeight        = 400

        launcherIsGridView        = true
        launcherColumnCount       = 5
        launcherColumnCountV2     = 5
        launcherShowFrequent      = true
        launcherSortMode          = "alpha"
        launcherMaxFrequent       = 7
        launcherShowUsageBadge    = true
        launcherAnimationsEnabled = true
        launcherShowAppDesc       = true
        launcherIconSize          = 2
        launcherCloseOnLaunch     = true
        launcherRememberSearch    = false
        launcherRadius            = 24
        launcherOpacity           = 0.97

        dockPinnedJson    = "[]"
        dockIconSize      = 48
        dockMargin        = 8
        dockPadding       = 10
        dockSpacing       = 6
        dockRadius        = 20
        dockBgOpacity     = 0.92
        dockShowSep       = true
        dockMagnify       = true
        dockMagnifyScale  = 1.5
        dockMagnifySpread = 3
        dockBounce        = true
        dockShowLabels    = false
        dockShowRunning   = true
        dockEnabled       = true
        dockAutoHide      = false
        dockFloating      = false
        dockFullWidth     = false
        dockAlignment     = "center"
        dockDisplayMode   = "primary"   // ✅ جديد

        dockPreviewEnabled = true
        dockPreviewShowDelay = 500
        dockPreviewHideDelay = 350
        dockPreviewCardWidth = 176
        dockPreviewCardHeight = 156
        dockPreviewOpacity = 0.95
        dockPreviewLiveThumbnail = true
        dockPreviewShowAppIcon = true
        dockPreviewShowTitle = true
        dockPreviewCloseButton = true
        dockPreviewKeyboardNav = true
        dockPreviewHoverPeek = true

        clipboardMaxItems        = 50
        clipboardSaveImages      = true
        clipboardIgnorePasswords = true
        clipboardClearOnExit     = false
        clipboardRetention       = "forever"

        kbLayout1         = "us"
        kbLayout2         = "ara"
        capsLockBehavior  = "caps"
        layoutSwitchKey   = "grp:alt_shift_toggle"
        kbRepeatRate      = 30
        kbRepeatDelay     = 300
        numpadAlwaysNum   = false
        disableInternalKb = false

        showClock   = true
        showDate    = true
        showBattery = true
        showNetwork = true
        showMedia   = true
        showWeather = true
        clock24h    = true
        clockFormat = "HH:mm"

        barHeight        = 64
        barMargin        = 8
        barRadius        = 16
        barPadding       = 20
        barPosition      = "top"
        barTransparent   = false
        barOpacity       = 1.0
        barBlur          = false
        barBorder        = true
        barShadow        = true


        barStyle = "bar"
        islandMaxPrimary = 2
        islandSideBySide = false
        islandAutoCycle = false
        islandCycleInterval = 3500
        islandAutoCollapse = 4000
        islandAlertHold = 2600
        islandEdgeGap = 6
        islandSplitGap = 10
        islandDotsEnabled = true
        islandDotsAutoHide = true
        islandDotsFade = 200
        islandAutoHide = false
        islandAutoHideDelay = 400
        islandExclusionMode = "normal"
        statusBarIconStyle      = "minimal"
        statusBarShowMetrics    = true
        statusBarShowNetwork    = true
        statusBarShowBluetooth  = true
        statusBarShowBattery    = true
        statusBarShowVolume     = true
        statusBarShowBrightness = true
        statusBarBgOpacity      = 0.92
        statusBarRadius         = 18
        statusBarIconPack = "material"
        statusBarIconSize = 16



        barExclusionMode = "normal"
        barDisplayMode   = "primary"   // ✅ جديد

        barAutoHide      = false
        barAutoHideDelay = 400

        showLauncher      = true
        showWorkspaces    = true
        showTaskbar       = true
        showTray          = true
        showBluetooth     = true
        showVolume        = true
        showBrightness    = true
        showKeyboard      = true
        showUpdates       = true
        showNotifications = true
        showClipboard     = true
        showControlCenter = true

        pillHeight        = 34
        pillRadius        = 17
        pillHoverEffect   = true
        pillPressEffect   = true
        pillShadow        = true
        pillBorder        = false
        pillBgOpacity     = 1.0
        pillBgBlur        = false
        pillBgBlurRadius  = 32.0
        pillBorderWidth   = 1.0
        pillBorderOpacity = 1.0
        pillShadowOpacity = 0.12
        pillShadowBlur    = 0.6
        pillShadowOffsetY = 2.0
        pillShadowOffsetX = 0.0
        pillHoverLighten  = 1.04
        pillHoverOverlay  = 0.06
        pillPressOverlay  = 0.10

        notifEnabled      = true
        notifTimeout      = 5000
        notifSound        = false
        notifPosition     = "top-right"
        notifMarginX      = 15
        notifMarginY      = 65
        notifWidth        = 390
        notifRadius       = 22
        notifShowIcon     = true
        notifShowTime     = true
        notifShowProgress = true
        notifMaxStored    = 50
        notifPersist      = true
        notifDndCritical  = false
        notifMaxVisible   = 3
        notifDnd          = false

        osdEnabled     = true
        osdTimeout     = 2000
        osdPosition    = "bottom"
        osdWidth       = 320
        osdRadius      = 20
        osdMargin      = 32
        osdShowPercent = true
        osdShowIcon    = true

        showBatteryPct       = true
        batteryLowAlert      = true
        batteryCriticalAlert = true
        batteryLowThreshold  = 25
        batteryCriticalThreshold = 10
        batteryFullAlert      = true
        batteryFullThreshold  = 100
        batteryAlertSound     = false
        batteryAlertNotify    = true
        autoSaveMode         = false
        autoSaveThreshold    = 20
        batteryPlugAlert      = true
        batteryUnplugAlert    = true

        batteryLowSoundFile      = ""
        batteryCriticalSoundFile = ""
        batteryFullSoundFile     = ""
        batteryPlugSoundFile     = ""
        batteryUnplugSoundFile   = ""

        screenTimeout = 300
        dimOnIdle     = true
        lockOnSleep   = true

        nightModeEnabled   = false
        nightModeTemp      = 3500
        nightModeScheduled = false
        nightModeStartTime = "22:00"
        nightModeEndTime   = "07:00"

        readingModeEnabled = false
        lidCloseAction     = "suspend"
        powerBtnAction     = "menu"

        audioEffects          = false
        virtualSurround       = false
        loudnessEq            = false
        noiseCancellation     = false
        audioAutoSwitch       = true
        audioRestoreOnStartup = true
        audioBoostEnabled     = false
        autoBypassOnSilence   = false
        easyEffectsAutoStart  = true
        easyEffectsEnabled    = true

        wallpaperDir                = "/home/faisal/.config/quickshell/wall"
        autoTheme                   = true
        darkMode                    = true
        colorScheme                 = "scheme-tonal-spot"
        wallpaperColumns            = 4
        wallpaperTransition         = "grow"
        wallpaperTransitionDuration = 1.0
        wallpaperTransitionFps      = 60
        wallpaperTransitionAngle    = 45
        wallpaperTransitionPos      = "center"
        wallpaperTransitionBezier   = "cubic"
        wallpaperAutoChange         = false
        wallpaperAutoInterval       = "1800000"
        wallpaperShuffle            = true

        musicAutoRefresh   = true
        musicShowInBar     = true
        musicNotifications = true

        ccPosition            = "top-right"
        ccWidth               = 530
        ccMargin              = 8
        ccBlurEnabled         = true
        ccBlurStrength        = 70
        ccSurfaceOpacity      = 0.82
        ccGlassShimmer        = true
        ccAnimationSpeed      = "normal"
        ccSpringMotion        = true
        ccScaleEffect         = true
        ccShowMedia           = true
        ccShowToggles         = true
        ccShowVolume          = true
        ccShowBrightness      = true
        ccShowPowerMenu       = true
        ccShowClock           = true
        ccToggleColumns       = "4"
        ccToggleLabels        = true
        ccToggleLargeSize     = false
        ccToggleHaptic        = false
        ccCloseOnOutsideClick = true
        ccCloseOnEscape       = true
        ccAutoFocus           = true
        ccShowScrim           = true
        ccScrimOpacity        = 0.0


        qsTileOrderStr      = ""
        qsTileSizesStr      = ""
        qsContainerOrderStr = ""
        qsTilesColumns      = 4
        qsContainerSizesStr = ""
        qsRemovedTilesStr   = ""
        hotspotSsid         = "MyHotspot"
        hotspotPassword     = "12345678"
        hotspotBand         = "bg"


        screenRecAudio         = false
        screenRecOutput        = ""
        screenRecRegion        = false
        screenRecFps           = 0
        screenRecShowGrid      = true
        screenRecShowMagnifier = true


        clipboardPinnedJson = "[]"
        launcherUsageJson   = "{}"


        themeIsDark             = true
        customThemeColor        = ""
        wallpaperTabColumnCount = 4


        staticPaletteId     = ""
        systemTrayHiddenIds = ""

        _batchUpdating = false
        forceSaveNow()
        settingsReset()
    }

    // ══════════════════════════════════════════
    // ===== حفظ الإعدادات =====
    // ══════════════════════════════════════════
    FileView {
        id: settingsFile
        path: settingsManager.settingsFilePath
        blockLoading: true
        atomicWrites: true
        watchChanges: false

        onLoaded: {
            const wasReloading = settingsManager._reloadingFromDisk
            settingsManager._reloadingFromDisk = false
            if (!settingsManager._ready) {
                settingsManager._finalizeStartup()
            } else if (wasReloading) {
                settingsManager.settingsReloaded()
            }
        }
        onAdapterUpdated: {
            if (settingsManager._ready && !settingsManager._reloadingFromDisk && !settingsManager._batchUpdating) {
                settingsManager._dirty = true
                settingsSaveDebounce.restart()
            }
        }
        onSaved: {
            settingsManager._isSaving = false
            if (settingsManager._dirty) {
                settingsSaveDebounce.restart()
            } else {
                settingsManager.settingsSaved()
            }
        }
        onSaveFailed: error => {
            settingsManager._isSaving = false
            console.warn("SettingsManager: failed to save", path, "error:", error)
            settingsManager.settingsSaveFailed(error)
        }
        onLoadFailed: error => {
            settingsManager._reloadingFromDisk = false
            if (error === FileViewError.FileNotFound) {
                if (!settingsManager._ready)
                    settingsManager._finalizeStartup()
                writeAdapter()
            } else {
                console.warn("SettingsManager: failed to load", path, "error:", error)
                if (!settingsManager._ready)
                    settingsManager._finalizeStartup()
            }
        }

        JsonAdapter {
            id: qsSettings

            property alias desktopIconSize:     settingsManager.desktopIconSize
            property alias desktopIconsVisible: settingsManager.desktopIconsVisible
            property alias desktopIconSortMode: settingsManager.desktopIconSortMode
            property alias desktopIconShape: settingsManager.desktopIconShape
            property alias desktopIconMaskEnabled: settingsManager.desktopIconMaskEnabled
            property alias desktopIconMaskColorMode: settingsManager.desktopIconMaskColorMode

            property alias desktopIconTintEnabled: settingsManager.desktopIconTintEnabled
            property alias desktopIconTintMode: settingsManager.desktopIconTintMode
            property alias desktopIconTintColor: settingsManager.desktopIconTintColor
            property alias desktopIconTintAmount: settingsManager.desktopIconTintAmount

            // ══════════════════════════════════════════
            // ===== ويدجت سطح المكتب =====
            // ══════════════════════════════════════════
            property alias desktopBatteryEnabled:        settingsManager.desktopBatteryEnabled
            property alias desktopClockEnabled:          settingsManager.desktopClockEnabled
            property alias desktopWeatherEnabled:        settingsManager.desktopWeatherEnabled
            property alias desktopCalendarEnabled:       settingsManager.desktopCalendarEnabled
            property alias desktopHijriCalendarEnabled:  settingsManager.desktopHijriCalendarEnabled
            property alias desktopMusicEnabled:          settingsManager.desktopMusicEnabled
            property alias desktopPrayerTimesEnabled:    settingsManager.desktopPrayerTimesEnabled
            property alias desktopSystemMonitorEnabled:  settingsManager.desktopSystemMonitorEnabled
            property alias desktopDigitalClockV2Enabled: settingsManager.desktopDigitalClockV2Enabled
            property alias desktopSwissClockEnabled:     settingsManager.desktopSwissClockEnabled
            property alias desktopSwissClockV2Enabled:   settingsManager.desktopSwissClockV2Enabled
            property alias desktopWeatherV2Enabled:      settingsManager.desktopWeatherV2Enabled
            property alias desktopWeatherV3Enabled:      settingsManager.desktopWeatherV3Enabled
            property alias desktopWeatherV4Enabled:      settingsManager.desktopWeatherV4Enabled
            property alias desktopMusicWidgetCircularEnabled:      settingsManager.desktopMusicWidgetCircularEnabled
            property alias desktopVinylMusicWidgetEnabled:      settingsManager.desktopVinylMusicWidgetEnabled
            property alias desktopWeatherWidgetCompactEnabled:      settingsManager.desktopWeatherWidgetCompactEnabled
            property alias desktopAppFolderWidgetEnabled:      settingsManager.desktopAppFolderWidgetEnabled

            property alias desktopWidgetsOnAllScreens:         settingsManager.desktopWidgetsOnAllScreens   // ✅ جديد

            property alias desktopWidgetRadius:  settingsManager.desktopWidgetRadius
            property alias desktopWidgetOpacity: settingsManager.desktopWidgetOpacity

            property alias desktopBatteryRadius:  settingsManager.desktopBatteryRadius
            property alias desktopBatteryOpacity: settingsManager.desktopBatteryOpacity

            property alias desktopClockRadius:  settingsManager.desktopClockRadius
            property alias desktopClockOpacity: settingsManager.desktopClockOpacity

            property alias desktopWeatherRadius:  settingsManager.desktopWeatherRadius
            property alias desktopWeatherOpacity: settingsManager.desktopWeatherOpacity

            property alias desktopCalendarRadius:  settingsManager.desktopCalendarRadius
            property alias desktopCalendarOpacity: settingsManager.desktopCalendarOpacity

            property alias desktopHijriCalendarRadius:  settingsManager.desktopHijriCalendarRadius
            property alias desktopHijriCalendarOpacity: settingsManager.desktopHijriCalendarOpacity

            property alias desktopMusicRadius:  settingsManager.desktopMusicRadius
            property alias desktopMusicOpacity: settingsManager.desktopMusicOpacity

            property alias desktopPrayerTimesRadius:  settingsManager.desktopPrayerTimesRadius
            property alias desktopPrayerTimesOpacity: settingsManager.desktopPrayerTimesOpacity

            property alias desktopSystemMonitorRadius:  settingsManager.desktopSystemMonitorRadius
            property alias desktopSystemMonitorOpacity: settingsManager.desktopSystemMonitorOpacity

            property alias desktopDigitalClockV2Radius:  settingsManager.desktopDigitalClockV2Radius
            property alias desktopDigitalClockV2Opacity: settingsManager.desktopDigitalClockV2Opacity

            property alias desktopSwissClockRadius:  settingsManager.desktopSwissClockRadius
            property alias desktopSwissClockOpacity: settingsManager.desktopSwissClockOpacity

            property alias desktopSwissClockV2Radius:  settingsManager.desktopSwissClockV2Radius
            property alias desktopSwissClockV2Opacity: settingsManager.desktopSwissClockV2Opacity

            property alias desktopWeatherV2Radius:  settingsManager.desktopWeatherV2Radius
            property alias desktopWeatherV2Opacity: settingsManager.desktopWeatherV2Opacity

            property alias desktopWeatherV3Radius:  settingsManager.desktopWeatherV3Radius
            property alias desktopWeatherV3Opacity: settingsManager.desktopWeatherV3Opacity

            property alias desktopWeatherV4Radius:  settingsManager.desktopWeatherV4Radius
            property alias desktopWeatherV4Opacity: settingsManager.desktopWeatherV4Opacity

            //end desktop

            property alias language:         settingsManager.language
            property alias animations:       settingsManager.animations
            property alias blur:             settingsManager.blur
            property alias blurStrength:     settingsManager.blurStrength
            property alias uiScale:          settingsManager.uiScale
            property alias fontSize:         settingsManager.fontSize
            property alias reduceMotion:     settingsManager.reduceMotion
            property alias renderInterval:   settingsManager.renderInterval
            property alias gpuAccel:         settingsManager.gpuAccel
            property alias powerSaveMode:    settingsManager.powerSaveMode
            property alias dateFormat:       settingsManager.dateFormat
            property alias weekStart:        settingsManager.weekStart
            property alias numberFormat:     settingsManager.numberFormat
            property alias cornerRadius:     settingsManager.cornerRadius
            property alias autostart:        settingsManager.autostart
            property alias startupDelay:     settingsManager.startupDelay
            property alias restoreSession:   settingsManager.restoreSession
            property alias clipboardHistory: settingsManager.clipboardHistory
            property alias appHistory:       settingsManager.appHistory
            property alias sendAnalytics:    settingsManager.sendAnalytics

            property alias fontSizeReference:  settingsManager.fontSizeReference
            property alias fontFamily:         settingsManager.fontFamily
            property alias textAnimateColor:   settingsManager.textAnimateColor
            property alias textLetterSpacing:  settingsManager.textLetterSpacing
            property alias fontWeight:         settingsManager.fontWeight

            property alias launcherIsGridView:        settingsManager.launcherIsGridView
            property alias launcherColumnCount:       settingsManager.launcherColumnCount
            property alias launcherColumnCountV2:     settingsManager.launcherColumnCountV2
            property alias launcherShowFrequent:      settingsManager.launcherShowFrequent
            property alias launcherSortMode:          settingsManager.launcherSortMode
            property alias launcherMaxFrequent:       settingsManager.launcherMaxFrequent
            property alias launcherShowUsageBadge:    settingsManager.launcherShowUsageBadge
            property alias launcherAnimationsEnabled: settingsManager.launcherAnimationsEnabled
            property alias launcherShowAppDesc:       settingsManager.launcherShowAppDesc
            property alias launcherIconSize:          settingsManager.launcherIconSize
            property alias launcherCloseOnLaunch:     settingsManager.launcherCloseOnLaunch
            property alias launcherRememberSearch:    settingsManager.launcherRememberSearch
            property alias launcherRadius:            settingsManager.launcherRadius
            property alias launcherOpacity:           settingsManager.launcherOpacity

            property alias dockPinnedJson:    settingsManager.dockPinnedJson
            property alias dockIconSize:      settingsManager.dockIconSize
            property alias dockMargin:        settingsManager.dockMargin
            property alias dockPadding:       settingsManager.dockPadding
            property alias dockSpacing:       settingsManager.dockSpacing
            property alias dockRadius:        settingsManager.dockRadius
            property alias dockBgOpacity:     settingsManager.dockBgOpacity
            property alias dockShowSep:       settingsManager.dockShowSep
            property alias dockMagnify:       settingsManager.dockMagnify
            property alias dockMagnifyScale:  settingsManager.dockMagnifyScale
            property alias dockMagnifySpread: settingsManager.dockMagnifySpread
            property alias dockBounce:        settingsManager.dockBounce
            property alias dockShowLabels:    settingsManager.dockShowLabels
            property alias dockShowRunning:   settingsManager.dockShowRunning
            property alias dockEnabled:       settingsManager.dockEnabled
            property alias dockAutoHide:      settingsManager.dockAutoHide
            property alias dockFloating:      settingsManager.dockFloating
            property alias dockFullWidth:     settingsManager.dockFullWidth
            property alias dockAlignment:     settingsManager.dockAlignment
            property alias dockDisplayMode:   settingsManager.dockDisplayMode   // ✅ جديد

            property alias dockPreviewEnabled:       settingsManager.dockPreviewEnabled
            property alias dockPreviewShowDelay:     settingsManager.dockPreviewShowDelay
            property alias dockPreviewHideDelay:     settingsManager.dockPreviewHideDelay
            property alias dockPreviewCardWidth:     settingsManager.dockPreviewCardWidth
            property alias dockPreviewCardHeight:    settingsManager.dockPreviewCardHeight
            property alias dockPreviewOpacity:       settingsManager.dockPreviewOpacity
            property alias dockPreviewLiveThumbnail: settingsManager.dockPreviewLiveThumbnail
            property alias dockPreviewShowAppIcon:   settingsManager.dockPreviewShowAppIcon
            property alias dockPreviewShowTitle:     settingsManager.dockPreviewShowTitle
            property alias dockPreviewCloseButton:   settingsManager.dockPreviewCloseButton
            property alias dockPreviewKeyboardNav:   settingsManager.dockPreviewKeyboardNav
            property alias dockPreviewHoverPeek:     settingsManager.dockPreviewHoverPeek

            property alias clipboardMaxItems:        settingsManager.clipboardMaxItems
            property alias clipboardSaveImages:      settingsManager.clipboardSaveImages
            property alias clipboardIgnorePasswords: settingsManager.clipboardIgnorePasswords
            property alias clipboardClearOnExit:     settingsManager.clipboardClearOnExit
            property alias clipboardRetention:       settingsManager.clipboardRetention

            property alias kbLayout1:         settingsManager.kbLayout1
            property alias kbLayout2:         settingsManager.kbLayout2
            property alias capsLockBehavior:  settingsManager.capsLockBehavior
            property alias layoutSwitchKey:   settingsManager.layoutSwitchKey
            property alias kbRepeatRate:      settingsManager.kbRepeatRate
            property alias kbRepeatDelay:     settingsManager.kbRepeatDelay
            property alias numpadAlwaysNum:   settingsManager.numpadAlwaysNum
            property alias disableInternalKb: settingsManager.disableInternalKb

            property alias showClock:         settingsManager.showClock
            property alias showDate:          settingsManager.showDate
            property alias showBattery:       settingsManager.showBattery
            property alias showNetwork:       settingsManager.showNetwork
            property alias showMedia:         settingsManager.showMedia
            property alias showWeather:       settingsManager.showWeather
            property alias clockFormat:       settingsManager.clockFormat
            property alias clock24h:          settingsManager.clock24h
            property alias barHeight:         settingsManager.barHeight
            property alias barMargin:         settingsManager.barMargin
            property alias barRadius:         settingsManager.barRadius
            property alias barPadding:        settingsManager.barPadding
            property alias barPosition:       settingsManager.barPosition
            property alias barExclusionMode:  settingsManager.barExclusionMode

            property alias barDisplayMode:    settingsManager.barDisplayMode   // ✅ جديد

            property alias barAutoHide:      settingsManager.barAutoHide
            property alias barAutoHideDelay: settingsManager.barAutoHideDelay

            property alias barTransparent:    settingsManager.barTransparent
            property alias barOpacity:        settingsManager.barOpacity
            property alias barBlur:           settingsManager.barBlur
            property alias barBorder:         settingsManager.barBorder
            property alias barShadow:         settingsManager.barShadow

            property alias barStyle:            settingsManager.barStyle
            property alias islandMaxPrimary:    settingsManager.islandMaxPrimary
            property alias islandSideBySide:    settingsManager.islandSideBySide
            property alias islandAutoCycle:     settingsManager.islandAutoCycle
            property alias islandCycleInterval: settingsManager.islandCycleInterval
            property alias islandAutoCollapse:  settingsManager.islandAutoCollapse
            property alias islandAlertHold:     settingsManager.islandAlertHold
            property alias islandEdgeGap:       settingsManager.islandEdgeGap
            property alias islandSplitGap:      settingsManager.islandSplitGap
            property alias islandDotsEnabled:   settingsManager.islandDotsEnabled
            property alias islandDotsAutoHide:  settingsManager.islandDotsAutoHide
            property alias islandDotsFade:      settingsManager.islandDotsFade

            property alias islandAutoHide:       settingsManager.islandAutoHide
            property alias islandAutoHideDelay:  settingsManager.islandAutoHideDelay
            property alias islandExclusionMode:  settingsManager.islandExclusionMode

            property alias statusBarIconStyle:      settingsManager.statusBarIconStyle
            property alias statusBarShowMetrics:    settingsManager.statusBarShowMetrics
            property alias statusBarShowNetwork:    settingsManager.statusBarShowNetwork
            property alias statusBarShowBluetooth:  settingsManager.statusBarShowBluetooth
            property alias statusBarShowBattery:    settingsManager.statusBarShowBattery
            property alias statusBarShowVolume:     settingsManager.statusBarShowVolume
            property alias statusBarShowBrightness: settingsManager.statusBarShowBrightness
            property alias statusBarBgOpacity:      settingsManager.statusBarBgOpacity
            property alias statusBarRadius:         settingsManager.statusBarRadius
            property alias statusBarIconPack:       settingsManager.statusBarIconPack
            property alias statusBarIconSize: settingsManager.statusBarIconSize


            property alias showLauncher:      settingsManager.showLauncher
            property alias showWorkspaces:    settingsManager.showWorkspaces
            property alias showTaskbar:       settingsManager.showTaskbar
            property alias showTray:          settingsManager.showTray
            property alias showBluetooth:     settingsManager.showBluetooth
            property alias showVolume:        settingsManager.showVolume
            property alias showBrightness:    settingsManager.showBrightness
            property alias showKeyboard:      settingsManager.showKeyboard
            property alias showUpdates:       settingsManager.showUpdates
            property alias showNotifications: settingsManager.showNotifications
            property alias showClipboard:     settingsManager.showClipboard
            property alias showControlCenter: settingsManager.showControlCenter

            property alias pillHeight:        settingsManager.pillHeight
            property alias pillRadius:        settingsManager.pillRadius
            property alias pillHoverEffect:   settingsManager.pillHoverEffect
            property alias pillPressEffect:   settingsManager.pillPressEffect
            property alias pillShadow:        settingsManager.pillShadow
            property alias pillBorder:        settingsManager.pillBorder
            property alias pillBgOpacity:     settingsManager.pillBgOpacity
            property alias pillBgBlur:        settingsManager.pillBgBlur
            property alias pillBgBlurRadius:  settingsManager.pillBgBlurRadius
            property alias pillBorderWidth:   settingsManager.pillBorderWidth
            property alias pillBorderOpacity: settingsManager.pillBorderOpacity
            property alias pillShadowOpacity: settingsManager.pillShadowOpacity
            property alias pillShadowBlur:    settingsManager.pillShadowBlur
            property alias pillShadowOffsetY: settingsManager.pillShadowOffsetY
            property alias pillShadowOffsetX: settingsManager.pillShadowOffsetX
            property alias pillHoverLighten:  settingsManager.pillHoverLighten
            property alias pillHoverOverlay:  settingsManager.pillHoverOverlay
            property alias pillPressOverlay:  settingsManager.pillPressOverlay

            property alias notifEnabled:      settingsManager.notifEnabled
            property alias notifTimeout:      settingsManager.notifTimeout
            property alias notifSound:        settingsManager.notifSound
            property alias notifPosition:     settingsManager.notifPosition
            property alias notifMarginX:      settingsManager.notifMarginX
            property alias notifMarginY:      settingsManager.notifMarginY
            property alias notifWidth:        settingsManager.notifWidth
            property alias notifRadius:       settingsManager.notifRadius
            property alias notifShowIcon:     settingsManager.notifShowIcon
            property alias notifShowTime:     settingsManager.notifShowTime
            property alias notifShowProgress: settingsManager.notifShowProgress
            property alias notifMaxStored:    settingsManager.notifMaxStored
            property alias notifPersist:      settingsManager.notifPersist
            property alias notifDndCritical:  settingsManager.notifDndCritical
            property alias notifMaxVisible:   settingsManager.notifMaxVisible
            property alias notifDnd:          settingsManager.notifDnd

            property alias osdEnabled:     settingsManager.osdEnabled
            property alias osdTimeout:     settingsManager.osdTimeout
            property alias osdPosition:    settingsManager.osdPosition
            property alias osdWidth:       settingsManager.osdWidth
            property alias osdRadius:      settingsManager.osdRadius
            property alias osdMargin:      settingsManager.osdMargin
            property alias osdShowPercent: settingsManager.osdShowPercent
            property alias osdShowIcon:    settingsManager.osdShowIcon

            property alias showBatteryPct:       settingsManager.showBatteryPct
            property alias batteryLowAlert:      settingsManager.batteryLowAlert
            property alias batteryCriticalAlert: settingsManager.batteryCriticalAlert
            property alias batteryLowThreshold:  settingsManager.batteryLowThreshold
            property alias batteryCriticalThreshold: settingsManager.batteryCriticalThreshold
            property alias batteryFullAlert:      settingsManager.batteryFullAlert
            property alias batteryFullThreshold:  settingsManager.batteryFullThreshold
            property alias batteryAlertSound: settingsManager.batteryAlertSound
            property alias batteryAlertNotify: settingsManager.batteryAlertNotify
            property alias autoSaveMode:         settingsManager.autoSaveMode
            property alias autoSaveThreshold:    settingsManager.autoSaveThreshold
            property alias batteryPlugAlert: settingsManager.batteryPlugAlert
            property alias batteryUnplugAlert: settingsManager.batteryUnplugAlert

            property alias batteryLowSoundFile: settingsManager.batteryLowSoundFile
            property alias batteryCriticalSoundFile: settingsManager.batteryCriticalSoundFile
            property alias batteryFullSoundFile: settingsManager.batteryFullSoundFile
            property alias batteryPlugSoundFile: settingsManager.batteryPlugSoundFile
            property alias batteryUnplugSoundFile: settingsManager.batteryUnplugSoundFile


            property alias screenTimeout: settingsManager.screenTimeout
            property alias dimOnIdle:     settingsManager.dimOnIdle
            property alias lockOnSleep:   settingsManager.lockOnSleep

            property alias nightModeEnabled:   settingsManager.nightModeEnabled
            property alias nightModeTemp:      settingsManager.nightModeTemp
            property alias nightModeScheduled: settingsManager.nightModeScheduled
            property alias nightModeStartTime: settingsManager.nightModeStartTime
            property alias nightModeEndTime:   settingsManager.nightModeEndTime

            property alias readingModeEnabled: settingsManager.readingModeEnabled

            property alias lidCloseAction: settingsManager.lidCloseAction
            property alias powerBtnAction: settingsManager.powerBtnAction

            property alias audioEffects:          settingsManager.audioEffects
            property alias virtualSurround:       settingsManager.virtualSurround
            property alias loudnessEq:            settingsManager.loudnessEq
            property alias noiseCancellation:     settingsManager.noiseCancellation
            property alias audioAutoSwitch:       settingsManager.audioAutoSwitch
            property alias audioRestoreOnStartup: settingsManager.audioRestoreOnStartup
            property alias audioBoostEnabled:     settingsManager.audioBoostEnabled
            property alias autoBypassOnSilence:   settingsManager.autoBypassOnSilence
            property alias easyEffectsAutoStart:  settingsManager.easyEffectsAutoStart
            property alias easyEffectsEnabled:    settingsManager.easyEffectsEnabled

            property alias wallpaperDir:                settingsManager.wallpaperDir
            property alias autoTheme:                   settingsManager.autoTheme
            property alias darkMode:                    settingsManager.darkMode
            property alias colorScheme:                 settingsManager.colorScheme
            property alias wallpaperColumns:            settingsManager.wallpaperColumns
            property alias wallpaperTransition:         settingsManager.wallpaperTransition
            property alias wallpaperTransitionDuration: settingsManager.wallpaperTransitionDuration
            property alias wallpaperTransitionFps:      settingsManager.wallpaperTransitionFps
            property alias wallpaperTransitionAngle:    settingsManager.wallpaperTransitionAngle
            property alias wallpaperTransitionPos:      settingsManager.wallpaperTransitionPos
            property alias wallpaperTransitionBezier:   settingsManager.wallpaperTransitionBezier
            property alias wallpaperAutoChange:         settingsManager.wallpaperAutoChange
            property alias wallpaperAutoInterval:       settingsManager.wallpaperAutoInterval
            property alias wallpaperShuffle:            settingsManager.wallpaperShuffle

            property alias musicAutoRefresh:   settingsManager.musicAutoRefresh
            property alias musicShowInBar:     settingsManager.musicShowInBar
            property alias musicNotifications: settingsManager.musicNotifications

            property alias ccPosition:            settingsManager.ccPosition
            property alias ccWidth:               settingsManager.ccWidth
            property alias ccMargin:              settingsManager.ccMargin
            property alias ccBlurEnabled:         settingsManager.ccBlurEnabled
            property alias ccBlurStrength:        settingsManager.ccBlurStrength
            property alias ccSurfaceOpacity:      settingsManager.ccSurfaceOpacity
            property alias ccGlassShimmer:        settingsManager.ccGlassShimmer
            property alias ccAnimationSpeed:      settingsManager.ccAnimationSpeed
            property alias ccSpringMotion:        settingsManager.ccSpringMotion
            property alias ccScaleEffect:         settingsManager.ccScaleEffect
            property alias ccShowMedia:           settingsManager.ccShowMedia
            property alias ccShowToggles:         settingsManager.ccShowToggles
            property alias ccShowVolume:          settingsManager.ccShowVolume
            property alias ccShowBrightness:      settingsManager.ccShowBrightness
            property alias ccShowPowerMenu:       settingsManager.ccShowPowerMenu
            property alias ccShowClock:           settingsManager.ccShowClock
            property alias ccToggleColumns:       settingsManager.ccToggleColumns
            property alias ccToggleLabels:        settingsManager.ccToggleLabels
            property alias ccToggleLargeSize:     settingsManager.ccToggleLargeSize
            property alias ccToggleHaptic:        settingsManager.ccToggleHaptic
            property alias ccCloseOnOutsideClick: settingsManager.ccCloseOnOutsideClick
            property alias ccCloseOnEscape:       settingsManager.ccCloseOnEscape
            property alias ccAutoFocus:           settingsManager.ccAutoFocus
            property alias ccShowScrim:           settingsManager.ccShowScrim
            property alias ccScrimOpacity:        settingsManager.ccScrimOpacity

            property alias qsTileOrderStr:      settingsManager.qsTileOrderStr
            property alias qsTileSizesStr:      settingsManager.qsTileSizesStr
            property alias qsContainerOrderStr: settingsManager.qsContainerOrderStr
            property alias qsTilesColumns:      settingsManager.qsTilesColumns
            property alias qsContainerSizesStr: settingsManager.qsContainerSizesStr
            property alias qsRemovedTilesStr:   settingsManager.qsRemovedTilesStr
            property alias hotspotSsid:         settingsManager.hotspotSsid
            property alias hotspotPassword:     settingsManager.hotspotPassword
            property alias hotspotBand:         settingsManager.hotspotBand

            property alias screenRecAudio:         settingsManager.screenRecAudio
            property alias screenRecOutput:        settingsManager.screenRecOutput
            property alias screenRecRegion:        settingsManager.screenRecRegion
            property alias screenRecFps:           settingsManager.screenRecFps
            property alias screenRecShowGrid:      settingsManager.screenRecShowGrid
            property alias screenRecShowMagnifier: settingsManager.screenRecShowMagnifier

            property alias clipboardPinnedJson: settingsManager.clipboardPinnedJson
            property alias launcherUsageJson:   settingsManager.launcherUsageJson

            property alias themeIsDark:             settingsManager.themeIsDark
            property alias customThemeColor:        settingsManager.customThemeColor
            property alias wallpaperTabColumnCount: settingsManager.wallpaperTabColumnCount

            property alias staticPaletteId:     settingsManager.staticPaletteId
            property alias systemTrayHiddenIds: settingsManager.systemTrayHiddenIds
        }
    }
}
