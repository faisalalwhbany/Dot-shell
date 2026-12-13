// ActivityRenderers.qml
// المُجمِّع الرفيع لعارضات الأنشطة — كل نوع نشاط له ملف عارض مستقلّ في
// المجلد الفرعي "Activities" بجانب هذا الملف.
//
// المسار المتوقَّع على القرص:
//   components/DynamicIsland/ActivityRenderers.qml   ← هذا الملف
//   components/DynamicIsland/Activities/*.qml         ← كل ملفات العارضات
//
// ── جديد: تسجيل نوع "updatesAvailable" (عدّاد التحديثات المعلَّقة) ──

import QtQuick
import qs.services
import qs.components.DynamicIsland.Activities
import qs.components.DynamicIsland.Activities.Notifications

QtObject {
    id: renderers

    property QtObject media:            MediaActivityRenderer {}
    property QtObject notification:     NotificationActivityRenderer {}
    property QtObject download:         DownloadActivityRenderer {}
    property QtObject updatesAvailable: UpdatesAvailableActivityRenderer {}
    //property QtObject volume:           VolumeActivityRenderer {}
    property QtObject battery:          BatteryActivityRenderer {}
    property QtObject prayer:           PrayerActivityRenderer {}
    property QtObject weather:          WeatherActivityRenderer {}
    property QtObject timer:            TimerActivityRenderer {}
    property QtObject recording:        RecordingActivityRenderer {}
    property QtObject bluetooth:        BluetoothActivityRenderer {}
    //property QtObject brightness:       BrightnessActivityRenderer {}
    //property QtObject keylock:          KeylockActivityRenderer {}
    property QtObject duoStatus:        DuoStatusActivityRenderer {}
    property QtObject dateTime:         DateTimeActivityRenderer {}
    property QtObject quicksettings:    QuickSettingsActivityRenderer {}
    property QtObject fallback:         DefaultActivityRenderer {}
    property QtObject apps:             AppsActivityRenderer {}
    property QtObject taskbar: TaskbarActivityRenderer {}
    property QtObject workspaces: WorkspacesActivityRenderer {}
    property QtObject clipboard: ClipboardActivityRenderer {}
    //property QtObject notificationPopup: NotificationPopupActivityRenderer {}
    property QtObject systemtray: SystemTrayActivityRenderer {}
    

    readonly property var byKind: ({
        "media":            media,
        "notification":     notification,
        "download":         download,
        "updatesAvailable": updatesAvailable,
        //"volume":           volume,
        "battery":          battery,
        "prayer":           prayer,
        "weather":          weather,
        "timer":            timer,
        "recording":        recording,
        "bluetooth":        bluetooth,
        //"brightness":       brightness,
        //"keylock":          keylock,
        "duoStatus":        duoStatus,
        "datetime":         dateTime,
        "quicksettings":    quicksettings,
        "apps":             apps,
        "taskbar":          taskbar,
        "workspaces":       workspaces,
        "clipboard":        clipboard,
        "systemtray": systemtray,
        //"notificationPopup": notificationPopup
    })

    function rendererFor(kind) {
        return renderers.byKind[kind] ?? renderers.fallback
    }

    function compactFor(kind) { return renderers.rendererFor(kind).compact }
    function expandedFor(kind) { return renderers.rendererFor(kind).expanded }
    function expandedSizeFor(kind) { return renderers.rendererFor(kind).expandedSize ?? Qt.size(260, 150) }
    function compactWidthFor(kind) { return renderers.rendererFor(kind).compactWidth ?? 220 }

    function beadFor(kind) {
        const r = renderers.rendererFor(kind)
        return r.bead ?? null
    }
}