// components/lockscreen/LockSettingsService.qml
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property string configPath: Quickshell.env("HOME") + "/.config/quickshell/lockscreen_settings.json"
    property bool _ready: false

    // ── 1. الساعة والتنسيق (ExpressiveClock) ──
    property alias clockStyle:        cfg.clock_style
    property alias clockSize:         cfg.clock_size
    property alias clockWeight:       cfg.clock_weight        // "normal" | "bold" | "black"
    property alias clockColorMode:    cfg.clock_color_mode    // "primary" | "tertiary" | "onSurface" | "white"
    property alias use24h:            cfg.use_24h
    property alias useArabicDigits:   cfg.use_arabic_digits
    property alias clockClickCycle:   cfg.clock_click_cycle
    property alias showSeconds:       cfg.show_seconds

    // ── 2. الخلفية والتأثيرات البصرية ──
    property alias wallpaperMode:       cfg.wallpaper_mode      // "desktop" | "gradient" | "custom"
    property alias customWallpaper:     cfg.custom_wallpaper
    property alias blurAmbient:         cfg.blur_ambient
    property alias blurBouncer:         cfg.blur_bouncer
    property alias backdropDim:         cfg.backdrop_dim
    property alias wallpaperSaturation: cfg.wallpaper_saturation
    property alias wallpaperZoomOnAuth: cfg.wallpaper_zoom_on_auth
    property alias ambientOrbs:         cfg.ambient_orbs

    // ── 3. المصادقة والقياسات الحيوية ──
    property alias faceEnabled:             cfg.face_enabled
    property alias faceRetries:             cfg.face_retries
    property alias faceBatterySave:         cfg.face_battery_save
    property alias faceBatteryThreshold:    cfg.face_battery_threshold
    property alias fingerprintEnabled:      cfg.fingerprint_enabled
    property alias autoOpenKeypad:          cfg.auto_open_keypad
    property alias expressiveShapes:        cfg.expressive_shapes
    property alias shakeOnError:            cfg.shake_on_error

    // ── 4. الويدجتات، الترحيب والخصوصية ──
    property alias showGreeting:      cfg.show_greeting
    property alias customGreeting:    cfg.custom_greeting
    property alias showNotifications: cfg.show_notifications
    property alias notifSide:         cfg.notif_side          // "right" | "left"
    property alias hideNotifContent:  cfg.hide_notif_content
    property alias maxNotifs:         cfg.max_notifs
    property alias showWeather:       cfg.show_weather
    property alias weatherCity:       cfg.weather_city
    property alias showPrayer:        cfg.show_prayer
    property alias showPrayerRem:     cfg.show_prayer_rem
    property alias showMedia:         cfg.show_media
    property alias mediaBlurBg:       cfg.media_blur_bg
    property alias mediaWaveProgress: cfg.media_wave_progress

    // ── 5. عناصر التحكم والطاقة (AOD) ──
    property alias showPowerMenu:     cfg.show_power_menu
    property alias showTopControls:   cfg.show_top_controls
    property alias showUserPill:      cfg.show_user_pill
    property alias bouncerTimeout:    cfg.bouncer_timeout
    property alias aodTimeout:        cfg.aod_timeout
    property alias aodDimOpacity:     cfg.aod_dim_opacity

    FileView {
        id: settingsFile
        path: root.configPath
        watchChanges: true
        onFileChanged: reload()
        onLoaded: { root._ready = true }
        onLoadFailed: error => {
            root._ready = true
            saveTimer.restart()
        }

        adapter: JsonAdapter {
            id: cfg

            // الساعة والتنسيق
            property string clock_style:        "stacked"
            property int    clock_size:         256
            property string clock_weight:       "black"
            property string clock_color_mode:   "primary"
            property bool   use_24h:            false
            property bool   use_arabic_digits:  false
            property bool   clock_click_cycle:  true
            property bool   show_seconds:       false

            // الخلفية والتأثيرات البصرية
            property string wallpaper_mode:         "desktop"
            property string custom_wallpaper:       ""
            property real   blur_ambient:           0.30
            property real   blur_bouncer:           1.0
            property real   backdrop_dim:           0.0
            property real   wallpaper_saturation:   0.30
            property bool   wallpaper_zoom_on_auth: true
            property bool   ambient_orbs:           true

            // المصادقة والقياسات الحيوية
            property bool   face_enabled:           true
            property int    face_retries:           3
            property bool   face_battery_save:      true
            property int    face_battery_threshold: 15
            property bool   fingerprint_enabled:    false
            property bool   auto_open_keypad:       false
            property bool   expressive_shapes:      true
            property bool   shake_on_error:         true

            // الويدجتات والخصوصية
            property bool   show_greeting:      false
            property string custom_greeting:    ""
            property bool   show_notifications: true
            property string notif_side:         "right"
            property bool   hide_notif_content: false
            property int    max_notifs:         4
            property bool   show_weather:       true
            property string weather_city:       "Rabigh"
            property bool   show_prayer:        true
            property bool   show_prayer_rem:    true
            property bool   show_media:         true
            property bool   media_blur_bg:      true
            property bool   media_wave_progress:true

            // عناصر التحكم والطاقة
            property bool   show_power_menu:    true
            property bool   show_top_controls:  true
            property bool   show_user_pill:     true
            property int    bouncer_timeout:    20
            property int    aod_timeout:        90
            property real   aod_dim_opacity:    0.58
        }
    }

    Timer {
        id: saveTimer
        interval: 250
        onTriggered: root.saveNow()
    }

    function scheduleSave() { if (_ready) saveTimer.restart() }
    function saveNow()      { settingsFile.writeAdapter() }

    onClockStyleChanged:            scheduleSave()
    onClockSizeChanged:             scheduleSave()
    onClockWeightChanged:           scheduleSave()
    onClockColorModeChanged:        scheduleSave()
    onUse24hChanged:                scheduleSave()
    onUseArabicDigitsChanged:       scheduleSave()
    onClockClickCycleChanged:       scheduleSave()
    onShowSecondsChanged:           scheduleSave()

    onWallpaperModeChanged:         scheduleSave()
    onCustomWallpaperChanged:       scheduleSave()
    onBlurAmbientChanged:           scheduleSave()
    onBlurBouncerChanged:           scheduleSave()
    onBackdropDimChanged:           scheduleSave()
    onWallpaperSaturationChanged:   scheduleSave()
    onWallpaperZoomOnAuthChanged:   scheduleSave()
    onAmbientOrbsChanged:           scheduleSave()

    onFaceEnabledChanged:           { scheduleSave(); syncQsFace() }
    onFaceRetriesChanged:           { scheduleSave(); syncQsFace() }
    onFaceBatterySaveChanged:       { scheduleSave(); syncQsFace() }
    onFaceBatteryThresholdChanged:  { scheduleSave(); syncQsFace() }
    onFingerprintEnabledChanged:    scheduleSave()
    onAutoOpenKeypadChanged:        scheduleSave()
    onExpressiveShapesChanged:      scheduleSave()
    onShakeOnErrorChanged:          scheduleSave()

    onShowGreetingChanged:          scheduleSave()
    onCustomGreetingChanged:        scheduleSave()
    onShowNotificationsChanged:     scheduleSave()
    onNotifSideChanged:             scheduleSave()
    onHideNotifContentChanged:      scheduleSave()
    onMaxNotifsChanged:             scheduleSave()
    onShowWeatherChanged:           scheduleSave()
    onWeatherCityChanged:           scheduleSave()
    onShowPrayerChanged:            scheduleSave()
    onShowPrayerRemChanged:         scheduleSave()
    onShowMediaChanged:             scheduleSave()
    onMediaBlurBgChanged:           scheduleSave()
    onMediaWaveProgressChanged:     scheduleSave()

    onShowPowerMenuChanged:         scheduleSave()
    onShowTopControlsChanged:       scheduleSave()
    onShowUserPillChanged:          scheduleSave()
    onBouncerTimeoutChanged:        scheduleSave()
    onAodTimeoutChanged:            scheduleSave()
    onAodDimOpacityChanged:         scheduleSave()

    Process {
        id: qsFaceSyncProc
        running: false
        command: [
            "python3", "-c",
            "import json, os; " +
            "p = os.path.expanduser('~/.local/share/qsface/settings.json'); " +
            "os.makedirs(os.path.dirname(p), exist_ok=True); " +
            "d = json.load(open(p)) if os.path.exists(p) else {}; " +
            "d['enabled'] = " + (root.faceEnabled ? "True" : "False") + "; " +
            "d['retries'] = " + root.faceRetries + "; " +
            "d['battery_save'] = " + (root.faceBatterySave ? "True" : "False") + "; " +
            "d['auto_pause_battery'] = " + root.faceBatteryThreshold + "; " +
            "json.dump(d, open(p, 'w'), indent=2)"
        ]
    }

    function syncQsFace() { if (_ready) qsFaceSyncProc.running = true }

    function resetToDefaults() {
        clockStyle           = "stacked"
        clockSize            = 256
        clockWeight          = "black"
        clockColorMode       = "primary"
        use24h               = false
        useArabicDigits      = false
        clockClickCycle      = true
        showSeconds          = false

        wallpaperMode        = "desktop"
        customWallpaper      = ""
        blurAmbient          = 0.30
        blurBouncer          = 1.0
        backdropDim          = 0.0
        wallpaperSaturation  = 0.30
        wallpaperZoomOnAuth  = true
        ambientOrbs          = true

        faceEnabled          = true
        faceRetries          = 3
        faceBatterySave      = true
        faceBatteryThreshold = 15
        fingerprintEnabled   = false
        autoOpenKeypad       = false
        expressiveShapes     = true
        shakeOnError         = true

        showGreeting         = false
        customGreeting       = ""
        showNotifications    = true
        notifSide            = "right"
        hideNotifContent     = false
        maxNotifs            = 4
        showWeather          = true
        weatherCity          = "Rabigh"
        showPrayer           = true
        showPrayerRem        = true
        showMedia            = true
        mediaBlurBg          = true
        mediaWaveProgress    = true

        showPowerMenu        = true
        showTopControls      = true
        showUserPill         = true
        bouncerTimeout       = 20
        aodTimeout           = 90
        aodDimOpacity        = 0.58

        saveNow()
    }
}