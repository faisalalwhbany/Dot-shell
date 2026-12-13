//M3AppFolderWidget.qml
// الملف الرئيسي المُنسّق: يحتفظ بكل الخصائص العامة والإشارات العامة كما كانت
// تماماً (للحفاظ على التوافق الكامل مع أي كود خارجي يستخدم هذا المكوّن)،
// ويُفوّض المنطق والواجهات البصرية إلى ملفات منفصلة:
//
//   M3FolderStorage.qml        → الحفظ/التحميل من القرص (JSON)
//   M3FolderAppsModel.qml      → إدارة التطبيقات (مزامنة/إضافة/حذف/ترتيب/تشغيل)
//   M3FolderSettingsIO.qml     → تصدير/استيراد/استعادة الإعدادات كنص JSON
//   M3FolderCompactView.qml    → الحالة المطوية (البلوب/الأشكال + الأيقونات)
//   M3FolderExpandedView.qml   → الحالة الموسّعة (M3Popup)
//   M3FolderSettingsPanel.qml  → لوحة الإعدادات المتقدمة (تُحمَّل من الملف أعلاه)
//   M3AddAppsOverlay.qml       → نافذة إضافة تطبيقات (M3Popup ابن)
//   M3DeleteConfirmPopup.qml   → نافذة تأكيد حذف تطبيق
//
// إصلاح هذه النسخة: M3AddAppsOverlay أصبح M3Popup (بدل Item عادي) ليحل
// مشكلة عدم استقبال حقل البحث لإدخال لوحة المفاتيح (كان خارج نطاق فوكس
// M3FolderExpandedView الحصري كـ Popup). بما أن Popup لا يُدرَج كطفل مباشر
// داخل شجرة Item عادية (تماماً كحال expandedPopup)، أصبح يُنشأ هنا عبر
// مرجع مباشر (property addAppsPopup) بدل التصريح المباشر كطفل.
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import qs.themes 1.0
import qs.services
import qs.modules
import qs.components.desktop.widgets

M3WidgetSurface {
    id: root

    property string folderId: "default"

    // ──────────────────────────────────────────────────────────
    // خصائص التخصيص الأساسية (محفوظة كما هي + إضافات متوافقة للخلف)
    // ──────────────────────────────────────────────────────────
    property string folderName: "تطبيقاتي"
    property color folderAccentColor: Theme.m3_primaryContainer
    property bool isExpanded: false
    property bool isEditing: false

    property int gridColumns: 4
    property bool sortAlphabetically: false
    property string emptyStateHint: "اسحب التطبيقات هنا أو اضغط + للإضافة"
    property alias appCount: folderAppsModel.count

    property var folderAppIds: []

    // ──────────────────────────────────────────────────────────
    // خصائص التخصيص المتقدمة
    // ──────────────────────────────────────────────────────────

    // --- الشكل والحجم ---
    property int iconSizeMode: 1
    readonly property var iconSizePresets: [40, 52, 64]
    readonly property var iconInnerPresets: [26, 34, 42]
    readonly property real cornerStyle: 0.62
    property real folderOpacity: 1.0
    property bool useGradientBackground: false
    property color gradientSecondColor: Theme.m3_tertiaryContainer
    property bool iconsFloatOverFolder: false

    property real customHue: 0.0
    property bool useCustomColor: false
    property color customAccentColor: "#8ab4f8"

    // شكل جسم المجلد المطوي: "organic" (البلوب العضوي الأصلي، الافتراضي)
    // أو أي مفتاح من IconShapeRegistry.shapeGetters (مثل "circle", "square",
    // "hexagon", "cookie6Sided", "heart"...). يُحفظ ويُحمَّل مع بقية إعدادات
    // المظهر عبر M3FolderStorage، ويُصدَّر/يُستورد عبر M3FolderSettingsIO.
    property string folderShape: "organic"

    // --- الترتيب والفرز ---
    property int sortMode: 0
    property bool reverseOrder: false
    property var appUsageCounts: ({})
    property var appLastUsed: ({})

    // --- السلوك ---
    property bool openOnSingleClick: true
    property bool closeOnLaunch: true
    property bool confirmBeforeDelete: true
    property bool rememberLastState: true

    // --- العرض ---
    property bool showAppNamesInGrid: true
    property bool showCountBadgeCompact: true
    property bool reduceMotion: false
    property bool showGenericNameTooltips: true

    // --- لوحة الإعدادات ---
    property bool showSettingsPanel: false
    property int settingsTabIndex: 0

    // --- حالة النوافذ العائمة (overlays) ---
    property bool addAppOverlayVisible: false
    property bool deleteConfirmVisible: false
    property string deleteConfirmAppId: ""
    property string deleteConfirmAppName: ""

    property string currentSearchText: ""

    ListModel { id: folderAppsModel }
    ListModel { id: availableAppsModel }
    readonly property alias folderAppsModel: folderAppsModel
    readonly property alias availableAppsModel: availableAppsModel

    signal appLaunched(string appId)
    signal appAdded(string appId)
    signal appRemoved(string appId)
    signal folderRenamed(string newName)
    signal settingsChanged()
    signal settingsSaved()
    signal settingsLoadFailed(string reason)

    implicitWidth: 220
    implicitHeight: 220
    shadowBlurAmount: 1.4
    shadowYOffset: 10
    color: "transparent"
    border.width: 0
    backgroundGradient: "transparent"

    property string statusMessage: ""

    Timer {
        id: statusClearTimer
        interval: 2200
        repeat: false
        onTriggered: root.statusMessage = ""
    }

    function showStatus(msg) {
        root.statusMessage = msg
        statusClearTimer.restart()
    }

    // ──────────────────────────────────────────────────────────
    // طبقة التخزين (حفظ/تحميل القرص) - مُفوَّضة بالكامل إلى M3FolderStorage
    // ──────────────────────────────────────────────────────────
    M3FolderStorage {
        id: folderStorage
        ownerRoot: root
    }

    readonly property bool directoriesCreated: folderStorage.directoriesCreated
    readonly property bool isSaving: folderStorage.saving
    readonly property string configPath: folderStorage.configPath
    readonly property string safeFolderId: folderStorage.safeFolderId

    property bool _isReordering: false

    Component.onCompleted: {
        folderStorage.init()
        root.syncFolderApps()
    }

    function forceSaveNow() { folderStorage.forceSaveNow() }
    function deleteSavedFile() { folderStorage.deleteSavedFile() }
    function _scheduleSave() { folderStorage.scheduleSave() }

    // ──────────────────────────────────────────────────────────
    // طبقة منطق التطبيقات (مزامنة/إضافة/حذف/ترتيب/تشغيل) - M3FolderAppsModel
    // ──────────────────────────────────────────────────────────
    M3FolderAppsModel {
        id: appsLogic
        ownerRoot: root
        folderAppsModel: folderAppsModel
        availableAppsModel: availableAppsModel
    }

    function syncFolderApps() { appsLogic.syncFolderApps() }
    function removeApp(appId) { appsLogic.removeApp(appId) }
    function requestRemoveApp(appId, appName) { appsLogic.requestRemoveApp(appId, appName) }
    function addApp(appId) { appsLogic.addApp(appId) }
    function moveApp(fromIndex, toIndex) { appsLogic.moveApp(fromIndex, toIndex) }
    function updateAvailableAppsList(searchText) { appsLogic.updateAvailableAppsList(searchText || "") }
    function launchApp(appId) { appsLogic.launchApp(appId) }
    function getSystemApps() { return appsLogic.getSystemApps() }

    function openAddAppOverlay() { root.addAppOverlayVisible = true }
    function closeAddAppOverlay() { root.addAppOverlayVisible = false }
    function openDeleteConfirm(appId, appName) {
        root.deleteConfirmAppId = appId
        root.deleteConfirmAppName = appName
        root.deleteConfirmVisible = true
    }

    // ──────────────────────────────────────────────────────────
    // طبقة تصدير/استيراد الإعدادات - M3FolderSettingsIO
    // ──────────────────────────────────────────────────────────
    M3FolderSettingsIO {
        id: settingsIO
        ownerRoot: root
    }

    function exportSettings() { return settingsIO.exportSettings() }
    function importSettings(jsonStr) { settingsIO.importSettings(jsonStr) }
    function resetSettingsToDefault() { settingsIO.resetSettingsToDefault() }

    function commitFolderName(newName) {
        const trimmed = (newName || "").trim()
        if (trimmed.length === 0) return
        if (trimmed !== root.folderName) {
            root.folderName = trimmed
            root.folderRenamed(trimmed)
        }
    }

    function resolveIconName(toplevel) {
        return "application-x-executable"
    }

    onSortAlphabeticallyChanged: {
        root.sortMode = root.sortAlphabetically ? 1 : 0
        root.syncFolderApps()
    }

    Connections {
        target: (typeof DesktopEntries !== "undefined") ? DesktopEntries.applications : null
        ignoreUnknownSignals: true
        function onValuesChanged() {
            root.syncFolderApps()
            if (root.addAppOverlayVisible) root.updateAvailableAppsList(root.currentSearchText)
        }
    }

    onFolderAppIdsChanged: {
        if (!root._isReordering) {
            root.syncFolderApps()
        }
        root._scheduleSave()
    }
    onFolderNameChanged: root._scheduleSave()
    onFolderAccentColorChanged: root._scheduleSave()
    onUseCustomColorChanged: root._scheduleSave()
    onCustomAccentColorChanged: root._scheduleSave()
    onUseGradientBackgroundChanged: root._scheduleSave()
    onGradientSecondColorChanged: root._scheduleSave()
    onFolderShapeChanged: { root._scheduleSave(); root.settingsChanged() }
    onGridColumnsChanged: { root._scheduleSave(); root.settingsChanged() }
    onIconSizeModeChanged: { root._scheduleSave(); root.settingsChanged() }
    onFolderOpacityChanged: root._scheduleSave()
    
    onIconsFloatOverFolderChanged: { root._scheduleSave(); root.settingsChanged() }

    onSortModeChanged: root._scheduleSave()
    onReverseOrderChanged: root._scheduleSave()
    onAppUsageCountsChanged: root._scheduleSave()
    onAppLastUsedChanged: root._scheduleSave()
    onOpenOnSingleClickChanged: root._scheduleSave()
    onCloseOnLaunchChanged: root._scheduleSave()
    onConfirmBeforeDeleteChanged: root._scheduleSave()
    onShowAppNamesInGridChanged: root._scheduleSave()
    onShowCountBadgeCompactChanged: root._scheduleSave()
    onReduceMotionChanged: root._scheduleSave()
    onShowGenericNameTooltipsChanged: root._scheduleSave()

    Connections {
        target: Qt.application
        function onAboutToQuit() { root.forceSaveNow() }
    }

    // ──────────────────────────────────────────────────────────
    // نظام حركة M3 Expressive (Spring-based motion)
    // ──────────────────────────────────────────────────────────
    property int m3SpringFast: root.reduceMotion ? 0 : 350
    property int m3SpringDefault: root.reduceMotion ? 0 : 500
    property int m3SpringSlow: root.reduceMotion ? 0 : 650
    property real m3Overshoot: root.reduceMotion ? 1.0 : 1.7

    readonly property color effectiveAccentColor: root.useCustomColor ? root.customAccentColor : root.folderAccentColor
    readonly property int effectiveIconSize: root.iconSizePresets[root.iconSizeMode]
    readonly property int effectiveIconInner: root.iconInnerPresets[root.iconSizeMode]

    // ──────────────────────────────────────────────────────────
    // 1. الحالة المطوية (Compact View)
    // ──────────────────────────────────────────────────────────
    M3FolderCompactView {
        root: root
    }

    // ──────────────────────────────────────────────────────────
    // 2. الحالة الموسعة (M3Popup) + لوحة الإعدادات
    // ──────────────────────────────────────────────────────────
    // Popup لا يُدرَج كطفل مباشر داخل شجرة Item عادية (على عكس
    // Item/Rectangle)؛ يُنشأ هنا كخاصية مرجعية (expandedPopup) يستخدمها
    // M3FolderCompactView.centerWidgetAndExpand() لاستدعاء openFromFolder().
    property var expandedPopup: expandedPopupComponent.createObject(root, { folderRoot: root })

    Component {
        id: expandedPopupComponent
        M3FolderExpandedView {}
    }

    // ──────────────────────────────────────────────────────────
    // 3. نافذة إضافة التطبيقات - M3Popup ابن داخل expandedPopup.contentItem
    //    (إصلاح مشكلة الفوكس: انظر التعليق داخل M3AddAppsOverlay.qml).
    //    نفس سبب expandedPopup: Popup لا يُدرَج كطفل مباشر، يُنشأ كمرجع.
    // ──────────────────────────────────────────────────────────
    property var addAppsPopup: addAppsPopupComponent.createObject(root, { root: root })

    Component {
        id: addAppsPopupComponent
        M3AddAppsOverlay {}
    }

    Component.onDestruction: {
        if (root.expandedPopup) root.expandedPopup.destroy()
        if (root.addAppsPopup) root.addAppsPopup.destroy()
    }

    // ──────────────────────────────────────────────────────────
    // 4. نافذة تأكيد الحذف (Delete Confirmation Popup)
    // ──────────────────────────────────────────────────────────
    M3DeleteConfirmPopup {
        root: root
    }
}