// M3FolderSettingsIO.qml
// دوال تصدير/استيراد/استعادة الإعدادات الافتراضية كنص JSON (نسخ احتياطي يدوي).
//
// إضافة هذه النسخة: folderShape ضمن exportSettings/importSettings/resetSettingsToDefault
// (يُعاد ضبطه على "organic" عند الاستعادة، مطابقاً للقيمة الافتراضية الجديدة
// على root في M3AppFolderWidget.qml).
import QtQuick
import qs.themes 1.0

QtObject {
    id: settingsIO

    required property var ownerRoot

    function exportSettings() {
        const r = ownerRoot
        return JSON.stringify({
            folderName: r.folderName,
            folderAccentColor: r.folderAccentColor.toString(),
            useCustomColor: r.useCustomColor,
            customAccentColor: r.customAccentColor.toString(),
            useGradientBackground: r.useGradientBackground,
            gradientSecondColor: r.gradientSecondColor.toString(),
            folderShape: r.folderShape,
            gridColumns: r.gridColumns,
            iconSizeMode: r.iconSizeMode,
            folderOpacity: r.folderOpacity,
            iconsFloatOverFolder: r.iconsFloatOverFolder,

            sortMode: r.sortMode,
            reverseOrder: r.reverseOrder,
            openOnSingleClick: r.openOnSingleClick,
            closeOnLaunch: r.closeOnLaunch,
            confirmBeforeDelete: r.confirmBeforeDelete,
            showAppNamesInGrid: r.showAppNamesInGrid,
            showCountBadgeCompact: r.showCountBadgeCompact,
            reduceMotion: r.reduceMotion,
            folderAppIds: r.folderAppIds
        }, null, 2)
    }

    function importSettings(jsonStr) {
        const r = ownerRoot
        try {
            const cfg = JSON.parse(jsonStr)
            if (cfg.folderName !== undefined) r.folderName = cfg.folderName
            if (cfg.folderAccentColor !== undefined) r.folderAccentColor = cfg.folderAccentColor
            if (cfg.useCustomColor !== undefined) r.useCustomColor = cfg.useCustomColor
            if (cfg.customAccentColor !== undefined) r.customAccentColor = cfg.customAccentColor
            if (cfg.useGradientBackground !== undefined) r.useGradientBackground = cfg.useGradientBackground
            if (cfg.gradientSecondColor !== undefined) r.gradientSecondColor = cfg.gradientSecondColor
            if (cfg.folderShape !== undefined) r.folderShape = cfg.folderShape
            if (cfg.gridColumns !== undefined) r.gridColumns = cfg.gridColumns
            if (cfg.iconSizeMode !== undefined) r.iconSizeMode = cfg.iconSizeMode
            if (cfg.folderOpacity !== undefined) r.folderOpacity = cfg.folderOpacity
            if (cfg.iconsFloatOverFolder !== undefined) r.iconsFloatOverFolder = cfg.iconsFloatOverFolder

            if (cfg.sortMode !== undefined) r.sortMode = cfg.sortMode
            if (cfg.reverseOrder !== undefined) r.reverseOrder = cfg.reverseOrder
            if (cfg.openOnSingleClick !== undefined) r.openOnSingleClick = cfg.openOnSingleClick
            if (cfg.closeOnLaunch !== undefined) r.closeOnLaunch = cfg.closeOnLaunch
            if (cfg.confirmBeforeDelete !== undefined) r.confirmBeforeDelete = cfg.confirmBeforeDelete
            if (cfg.showAppNamesInGrid !== undefined) r.showAppNamesInGrid = cfg.showAppNamesInGrid
            if (cfg.showCountBadgeCompact !== undefined) r.showCountBadgeCompact = cfg.showCountBadgeCompact
            if (cfg.reduceMotion !== undefined) r.reduceMotion = cfg.reduceMotion
            if (cfg.folderAppIds !== undefined) r.folderAppIds = cfg.folderAppIds
            r.syncFolderApps()
            r.forceSaveNow()
            r.showStatus("تم استيراد الإعدادات وحفظها بنجاح")
            r.settingsChanged()
        } catch (e) {
            r.showStatus("فشل استيراد الإعدادات: صيغة غير صالحة")
        }
    }

    function resetSettingsToDefault() {
        const r = ownerRoot
        r.folderAccentColor = Theme.m3_primaryContainer
        r.useCustomColor = false
        r.useGradientBackground = false
        r.folderShape = "organic"
        r.gridColumns = 4
        r.iconSizeMode = 1
        r.folderOpacity = 1.0
        r.iconsFloatOverFolder = false
        
        r.sortMode = 0
        r.reverseOrder = false
        r.openOnSingleClick = true
        r.closeOnLaunch = true
        r.confirmBeforeDelete = true
        r.showAppNamesInGrid = true
        r.showCountBadgeCompact = true
        r.reduceMotion = false
        r.syncFolderApps()
        r.forceSaveNow()
        r.showStatus("تمت استعادة الإعدادات الافتراضية وحُفظت")
    }
}