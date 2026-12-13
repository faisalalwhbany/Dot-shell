// M3FolderStorage.qml
// طبقة التخزين المستمر لبيانات المجلد (قراءة/كتابة JSON على القرص).
//
// إضافة هذه النسخة: حقل folderShape جديد في JsonAdapter (يخزّن مفتاح الشكل
// المختار من IconShapeRegistry، أو "organic" للشكل العضوي الأصلي) - يُحفَظ
// ويُحمَّل بنفس آلية بقية حقول المظهر.
//
// يحتفظ هذا الملف بإصلاح مشكلة عدم انتهاء مؤشر "جارِ الحفظ…": saving تعكس
// isWriting الفعلية (مضبوطة ضمن try/finally) بدل حالة تايمر الـ debounce،
// ويُتجاهل أول onAdapterUpdated ناتج عن كتابتنا نحن للملف عبر
// ignoreNextAdapterUpdate، لمنع حلقة إعادة الحفظ اللانهائية.
import QtQuick
import Quickshell
import Quickshell.Io

QtObject {
    id: storage

    required property var ownerRoot

    readonly property string configDir: (Quickshell.env("HOME") || "/tmp") + "/.config/quickshell/app-folders"
    readonly property string safeFolderId: (ownerRoot.folderId && ownerRoot.folderId.length > 0) ? ownerRoot.folderId : "default"
    readonly property string configPath: storage.configDir + "/" + storage.safeFolderId + ".json"

    property bool directoriesCreated: false
    property bool settingsLoaded: false
    property bool suppressSave: true
    property double lastSaveTime: 0

    property bool isWriting: false
    property bool ignoreNextAdapterUpdate: false

    function init() {
        ensureDirProc.running = true
    }

    property Process ensureDirProc: Process {
        command: ["mkdir", "-p", storage.configDir]
        running: false
        onExited: (code) => {
            storage.directoriesCreated = true
        }
    }

    property FileView settingsFile: FileView {
        id: settingsFile
        path: storage.directoriesCreated ? storage.configPath : ""
        watchChanges: true
        printErrors: false

        onFileChanged: reload()

        onAdapterUpdated: {
            if (storage.ignoreNextAdapterUpdate) {
                storage.ignoreNextAdapterUpdate = false
                return
            }
            if (!storage.suppressSave) storage.scheduleSave()
        }

        onLoadFailed: (error) => {
            storage.settingsLoaded = true
            unlockSaveTimer.restart()
            ownerRoot.settingsLoadFailed(error.toString())
            saveDebounceTimer.restart()
        }

        onLoaded: {
            storage.applyLoadedSettings()
            storage.settingsLoaded = true
            unlockSaveTimer.restart()
        }

        JsonAdapter {
            id: settingsAdapter

            property string folderName: "تطبيقاتي"
            property string folderAccentColor: ""
            property bool useCustomColor: false
            property string customAccentColor: "#8ab4f8"
            property real customHue: 0.0
            property bool useGradientBackground: false
            property string gradientSecondColor: ""

            // شكل جسم المجلد المطوي: "organic" (البلوب الأصلي) أو أي مفتاح
            // من IconShapeRegistry.shapeGetters (مثل "circle", "hexagon"...)
            property string folderShape: "organic"

            property int gridColumns: 4
            property int iconSizeMode: 1
            property real folderOpacity: 1.0
            property bool iconsFloatOverFolder: false

            property int sortMode: 0
            property bool reverseOrder: false
            property var appUsageCounts: ({})
            property var appLastUsed: ({})

            property bool openOnSingleClick: true
            property bool closeOnLaunch: true
            property bool confirmBeforeDelete: true
            property bool showAppNamesInGrid: true
            property bool showCountBadgeCompact: true
            property bool reduceMotion: false
            property bool showGenericNameTooltips: true

            property var folderAppIds: []
        }
    }

    readonly property alias adapter: settingsAdapter

    property Timer unlockSaveTimer: Timer {
        id: unlockSaveTimer
        interval: 200
        repeat: false
        onTriggered: storage.suppressSave = false
    }

    property Timer saveDebounceTimer: Timer {
        id: saveDebounceTimer
        interval: 450
        repeat: false
        onTriggered: storage.writeSettingsNow()
    }

    readonly property alias saving: storage.isWriting

    function scheduleSave() {
        if (storage.suppressSave || !storage.settingsLoaded || !storage.directoriesCreated) return
        saveDebounceTimer.restart()
    }

    function writeSettingsNow() {
        if (!storage.directoriesCreated) return
        if (settingsFile.path === "" || settingsFile.path === undefined) return

        storage.isWriting = true
        try {
            const r = ownerRoot

            settingsAdapter.folderName = r.folderName
            settingsAdapter.folderAccentColor = r.folderAccentColor.toString()
            settingsAdapter.useCustomColor = r.useCustomColor
            settingsAdapter.customAccentColor = r.customAccentColor.toString()
            settingsAdapter.customHue = r.customHue
            settingsAdapter.useGradientBackground = r.useGradientBackground
            settingsAdapter.gradientSecondColor = r.gradientSecondColor.toString()
            settingsAdapter.folderShape = r.folderShape

            settingsAdapter.gridColumns = r.gridColumns
            settingsAdapter.iconSizeMode = r.iconSizeMode
            settingsAdapter.folderOpacity = r.folderOpacity
            settingsAdapter.iconsFloatOverFolder = r.iconsFloatOverFolder

            settingsAdapter.sortMode = r.sortMode
            settingsAdapter.reverseOrder = r.reverseOrder
            settingsAdapter.appUsageCounts = r.appUsageCounts
            settingsAdapter.appLastUsed = r.appLastUsed

            settingsAdapter.openOnSingleClick = r.openOnSingleClick
            settingsAdapter.closeOnLaunch = r.closeOnLaunch
            settingsAdapter.confirmBeforeDelete = r.confirmBeforeDelete
            settingsAdapter.showAppNamesInGrid = r.showAppNamesInGrid
            settingsAdapter.showCountBadgeCompact = r.showCountBadgeCompact
            settingsAdapter.reduceMotion = r.reduceMotion
            settingsAdapter.showGenericNameTooltips = r.showGenericNameTooltips

            settingsAdapter.folderAppIds = r.folderAppIds

            storage.ignoreNextAdapterUpdate = true
            settingsFile.writeAdapter()
            storage.lastSaveTime = Date.now()
            ownerRoot.settingsSaved()
        } catch (e) {
            console.warn("M3FolderStorage: فشل حفظ الإعدادات -", e)
        } finally {
            storage.isWriting = false
        }
    }

    function applyLoadedSettings() {
        storage.suppressSave = true
        const r = ownerRoot

        if (settingsAdapter.folderName) r.folderName = settingsAdapter.folderName
        if (settingsAdapter.folderAccentColor) r.folderAccentColor = settingsAdapter.folderAccentColor
        r.useCustomColor = settingsAdapter.useCustomColor
        if (settingsAdapter.customAccentColor) r.customAccentColor = settingsAdapter.customAccentColor
        r.customHue = settingsAdapter.customHue
        r.useGradientBackground = settingsAdapter.useGradientBackground
        if (settingsAdapter.gradientSecondColor) r.gradientSecondColor = settingsAdapter.gradientSecondColor
        if (settingsAdapter.folderShape) r.folderShape = settingsAdapter.folderShape

        if (settingsAdapter.gridColumns) r.gridColumns = settingsAdapter.gridColumns
        r.iconSizeMode = settingsAdapter.iconSizeMode
        r.folderOpacity = settingsAdapter.folderOpacity > 0 ? settingsAdapter.folderOpacity : 1.0
        r.iconsFloatOverFolder = settingsAdapter.iconsFloatOverFolder

        r.sortMode = settingsAdapter.sortMode
        r.reverseOrder = settingsAdapter.reverseOrder
        r.appUsageCounts = settingsAdapter.appUsageCounts || ({})
        r.appLastUsed = settingsAdapter.appLastUsed || ({})

        r.openOnSingleClick = settingsAdapter.openOnSingleClick
        r.closeOnLaunch = settingsAdapter.closeOnLaunch
        r.confirmBeforeDelete = settingsAdapter.confirmBeforeDelete
        r.showAppNamesInGrid = settingsAdapter.showAppNamesInGrid
        r.showCountBadgeCompact = settingsAdapter.showCountBadgeCompact
        r.reduceMotion = settingsAdapter.reduceMotion
        r.showGenericNameTooltips = settingsAdapter.showGenericNameTooltips

        if (settingsAdapter.folderAppIds && settingsAdapter.folderAppIds.length > 0) {
            r.folderAppIds = settingsAdapter.folderAppIds
        }

        r.syncFolderApps()
    }

    function forceSaveNow() {
        saveDebounceTimer.stop()
        storage.writeSettingsNow()
    }

    property Process deleteFileProc: Process {
        running: false
        onExited: (code) => {
            ownerRoot.showStatus(code === 0 ? "تم حذف ملف الحفظ من القرص" : "فشل حذف الملف")
        }
    }

    function deleteSavedFile() {
        deleteFileProc.command = ["rm", "-f", storage.configPath]
        deleteFileProc.running = true
    }
}