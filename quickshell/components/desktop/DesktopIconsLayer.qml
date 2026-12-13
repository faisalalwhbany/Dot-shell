// DesktopIconsLayer.qml
//
// ── تعديل: توسيع/تقليص مواضع الأيقونات حسب حجم كل شاشة ──
// كل مواضع الأيقونات (x, y) المخزَّنة في DesktopIconsLogic.icons هي دائماً
// بمقياس "الشاشة الأساسية" (isPrimaryHost=true)، أي المرجع الوحيد الذي
// تُحسب به findNearestFreeSpot/arrangeIconsAligned داخل DesktopIconsLogic.
// على أي شاشة أخرى (حجمها مختلف)، هذه الطبقة تحوّل تلك المواضع بصرياً فقط
// عبر عاملي تحجيم scaleX/scaleY = (حجم هذه الشاشة / حجم الشاشة الأساسية)،
// دون تعديل البيانات المخزَّنة نفسها. كل التفاعلات (سحب، لصق، تبديل...)
// تعود فتُحوَّل من "بكسل هذه الشاشة" إلى "بكسل المرجع" عبر _toRefX/_toRefY
// قبل تمريرها إلى DesktopIconsLogic، وتُحوَّل نتائجها مرة أخرى عبر
// _toLocalX/_toLocalY قبل عرضها على هذه الشاشة. بهذا تبقى نسبة تموضع
// الأيقونات (مثلاً "أعلى يسار الشاشة" أو "منتصف الشاشة تقريباً") متماثلة
// بصرياً على كل الشاشات بصرف النظر عن اختلاف أبعادها.
//
// ── تعديل إصلاح الفليكر + دعم "إظهار على كل الشاشات" ──
// 1) isPrimaryHost: تُمرَّر من DesktopBackground.qml لتحديد أي نسخة هي
//    المرجع الثابت لحسابات المواضع (hostItem)، بصرف النظر عن عدد النسخ
//    التي تعمل فعلياً (نسخة واحدة لكل شاشة عند تفعيل الخيار).
// 2) أُزيلت المؤقتات الدورية الثلاثة من هنا (منقولة إلى DesktopIconsLogic)
//    فتعمل مرة واحدة فقط حتى مع عدة نسخ من هذه الطبقة.
// 3) أُضيفت دوال تفعيل/تعطيل "إظهار الأيقونات على كل الشاشات".

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import QtQuick.Controls
import qs.themes
import qs.components.desktop.components
import qs.components.desktop.components.Popup
import qs.services
import qs.modules

Item {
    id: root

    property bool enabled: true
    readonly property var logic: DesktopIconsLogic
    visible: enabled

    function activateIconAt(sceneX, sceneY) {
        if (root.anyFolderUIOpen) return false
        for (let i = iconRepeater.count - 1; i >= 0; --i) {
            const item = iconRepeater.itemAt(i)
            if (!item || !item.visible) continue
            if (sceneX >= item.x && sceneX <= item.x + item.width &&
                sceneY >= item.y && sceneY <= item.y + item.height) {
                const d = item.modelData
                if (d.isAppFolder === true)
                    root.openAppFolder(d.name, item.x, item.y, root.iconSize)
                else
                    item.activateIcon()
                return true
            }
        }
        return false
    }

    // تُحدَّد من الخارج (من DesktopBackground.qml): هل هذه النسخة هي المضيفة
    // الأساسية (مرجع حسابات المواضع) بصرف النظر عن كونها الأولى تحميلاً؟
    property bool isPrimaryHost: false

    readonly property bool iconsVisible: SettingsManager.desktopIconsVisible
    function toggleIconsVisibility() {
        SettingsManager.desktopIconsVisible = !SettingsManager.desktopIconsVisible
    }

    // ── إظهار الأيقونات على كل الشاشات المتصلة (قابل للحفظ والتبديل) ──
    readonly property bool iconsOnAllScreens: DesktopIconsLogic.desktopIconsOnAllScreens
    function setIconsOnAllScreens(enabled) { logic.setIconsOnAllScreens(enabled) }
    function toggleIconsOnAllScreens() { logic.toggleIconsOnAllScreens() }

    // ── تحجيم المواضع حسب حجم هذه الشاشة نسبةً إلى الشاشة الأساسية ──
    // الشاشة الأساسية نفسها تبقى بمقياس 1:1 دائماً (root === logic.hostItem)
    readonly property real _refWidth: logic.hostItem ? logic.hostItem.width : root.width
    readonly property real _refHeight: logic.hostItem ? logic.hostItem.height : root.height
    readonly property real scaleX: _refWidth > 0 ? root.width / _refWidth : 1
    readonly property real scaleY: _refHeight > 0 ? root.height / _refHeight : 1

    function _toRefX(localX) { return scaleX > 0 ? localX / scaleX : localX }
    function _toRefY(localY) { return scaleY > 0 ? localY / scaleY : localY }
    function _toLocalX(refX) { return refX * scaleX }
    function _toLocalY(refY) { return refY * scaleY }

    property bool isRenameDialogOpen: renameDialogLoader.active && renameDialogLoader.item ? renameDialogLoader.item.visible : false
    property var highlightedTrashItem: null
    property Item trashItem: null 

    // ── هل نافذة مجلد تطبيقات أو نافذة تخصيصه مفتوحة حالياً؟ ──
    readonly property bool _anyFolderUIOpen:
        (appFolderPopupLoader.active && appFolderPopupLoader.item && appFolderPopupLoader.item.opened) ||
        (appFolderCustomizeLoader.active && appFolderCustomizeLoader.item && appFolderCustomizeLoader.item.opened)

    Component.onCompleted: {
        DesktopIconsLogic.registerHostItem(root, root.isPrimaryHost)
        DesktopIconsService.layerInstance = root
    }

    Component.onDestruction: {
        DesktopIconsLogic.unregisterHostItem(root)
        if (DesktopIconsService.layerInstance === root) {
            DesktopIconsService.layerInstance = null
        }
    }

    // حساب مسار أيقونة سلة المهملات مرة واحدة
    readonly property string resolvedTrashIconPath: {
        const wantFull = !root.trashEmpty
        const primaryName = wantFull ? "user-trash-full" : "user-trash"
        const fallbackName = wantFull ? "user-trash" : "user-trash-full"
        const primaryPath = Quickshell.iconPath(primaryName, true)
        return primaryPath.length > 0 ? primaryPath : Quickshell.iconPath(fallbackName, true)
    }

    

    readonly property var icons: DesktopIconsLogic.icons
    readonly property real iconSize: DesktopIconsLogic.iconSize
    readonly property real minIconSize: DesktopIconsLogic.minIconSize
    readonly property real maxIconSize: DesktopIconsLogic.maxIconSize
    readonly property bool trashEmpty: DesktopIconsLogic.trashEmpty
    readonly property bool iconsLoaded: DesktopIconsLogic.iconsLoaded
    readonly property string swapTargetName: DesktopIconsLogic.swapTargetName
    readonly property real swapTargetDisplacedX: DesktopIconsLogic.swapTargetDisplacedX
    readonly property real swapTargetDisplacedY: DesktopIconsLogic.swapTargetDisplacedY
    readonly property string currentAlignSide: DesktopIconsLogic.currentAlignSide

    signal trashEmptied()
    Connections { target: logic; function onTrashEmptied() { root.trashEmptied() } }

    // ... (الدوال تبقى كما هي مع إضافة readonly حيث يناسب) ...
    function refreshTrashState() { logic.refreshTrashState() }
    function ensureTrashIconExists() { logic.ensureTrashIconExists() }
    function addIcon(entry) { logic.addIcon(entry) }
    function removeIcon(name) { logic.removeIcon(name) }
    function renameIcon(oldName, newName) { logic.renameIcon(oldName, newName) }
    function addAppById(id) { logic.addAppById(id) }
    function createNewFolder() { logic.createNewFolder() }
    function createNewFile() { logic.createNewFile() }
    function addExistingPath(fullPath, isDir) { logic.addExistingPath(fullPath, isDir) }
    function openFolderOrFile(path) { logic.openFolderOrFile(path) }
    function refreshFolderEmptyStates() { logic.refreshFolderEmptyStates() }
    function setIconSize(v) { logic.setIconSize(v) }
    function increaseIconSize() { logic.increaseIconSize() }
    function decreaseIconSize() { logic.decreaseIconSize() }
    function arrangeIconsAutomatically(sortedList) { logic.arrangeIconsAutomatically(sortedList) }
    function sortByName() { logic.sortByName() }
    function sortByDateAdded() { logic.sortByDateAdded() }
    function sortByColor() { logic.sortByColor() }
    function setIconColorHue(name, hue) { logic.setIconColorHue(name, hue) }

    // ── مغلَّفة بتحويل الإحداثيات: هذه الطبقة تتحدث بـ"بكسل هذه الشاشة"،
    //    وDesktopIconsLogic يتحدث بـ"بكسل الشاشة الأساسية" فقط ──
    function updateSwapTarget(n, x, y) { logic.updateSwapTarget(n, root._toRefX(x), root._toRefY(y)) }
    function swapIcons(a, ap, b, bp) { logic.swapIcons(a, ap, b, bp) }
    function clearSwapTarget() { logic.clearSwapTarget() }
    function findNearestFreeSpot(x, y, ex) {
        const r = logic.findNearestFreeSpot(root._toRefX(x), root._toRefY(y), ex)
        return { x: root._toLocalX(r.x), y: root._toLocalY(r.y) }
    }
    function findNearestFreeSpotExcluding(x, y, ex) {
        const r = logic.findNearestFreeSpotExcluding(root._toRefX(x), root._toRefY(y), ex)
        return { x: root._toLocalX(r.x), y: root._toLocalY(r.y) }
    }
    function updateIconPosition(name, x, y) {
        const r = logic.updateIconPosition(name, root._toRefX(x), root._toRefY(y))
        return { x: root._toLocalX(r.x), y: root._toLocalY(r.y) }
    }
    function rectsOverlap(x1, y1, x2, y2) { return logic.rectsOverlap(x1, y1, x2, y2) }
    function positionOverlaps(x, y, ex) { return logic.positionOverlaps(x, y, ex) }
    function copyIconToClipboard(name) { logic.copyIconToClipboard(name) }
    function cutIconToClipboard(name) { logic.cutIconToClipboard(name) }
    function pasteIconFromClipboard(x, y) { logic.pasteIconFromClipboard(root._toRefX(x), root._toRefY(y)) }
    function hasClipboardIcon() { return logic.hasClipboardIcon() }
    function duplicateIcon(name) { logic.duplicateIcon(name) }
    function copyExecPathToSystemClipboard(exec) { logic.copyExecPathToSystemClipboard(exec) }
    function copyPathToSystemClipboard(path) { logic.copyPathToSystemClipboard(path) }
    function revealExecInFileManager(exec) { logic.revealExecInFileManager(exec) }
    function revealPathInFileManager(path) { logic.revealPathInFileManager(path) }
    function openSystemTrash() { logic.openSystemTrash() }
    function emptyTrash() { logic.emptyTrash() }
    function restoreFromTrash() { logic.restoreFromTrash() }
    function refreshDesktop() { logic.refreshDesktop() }
    function moveToRealTrash(path) { logic.moveToRealTrash(path) }
    function scanDesktopFolder() { logic.scanDesktopFolder() }
    function pasteFromSystemClipboard(px, py) { logic.pasteFromSystemClipboard(root._toRefX(px), root._toRefY(py)) }
    function pasteUnified(px, py) { logic.pasteUnified(root._toRefX(px), root._toRefY(py)) }
    function hasAnyClipboardContent() { return logic.hasAnyClipboardContent() }
    function arrangeIconsAligned(side, sortedList) { logic.arrangeIconsAligned(side, sortedList) }
    function alignIconsToRight() { logic.alignIconsToRight() }
    function alignIconsToLeft() { logic.alignIconsToLeft() }
    function sortByType() { logic.sortByType() }
    function sortBySize() { logic.sortBySize() }
    function sortByModifiedDate() { logic.sortByModifiedDate() }

    
    function createAppFolder(appsList, atX, atY, folderName) {
        return logic.createAppFolder(appsList, root._toRefX(atX), root._toRefY(atY), folderName)
    }
    function addAppToFolder(folderName, appEntry) { logic.addAppToFolder(folderName, appEntry) }
    function addAppToFolderAndRemove(folderName, appEntry, removedName) { logic.addAppToFolderAndRemove(folderName, appEntry, removedName) }
    function removeAppFromFolder(folderName, appId) { return logic.removeAppFromFolder(folderName, appId) }
    function extractAppFromFolderToDesktop(folderName, appId, dropX, dropY) {
        logic.extractAppFromFolderToDesktop(folderName, appId, root._toRefX(dropX), root._toRefY(dropY))
    }
    function deleteAppFolderAndExtractApps(folderName) { logic.deleteAppFolderAndExtractApps(folderName) }
    function isAppIcon(item) { return logic.isAppIcon(item) }

    // ── تخصيص متقدم لمجلد التطبيقات ──
    function setAppFolderColorHue(folderName, hue) { logic.setAppFolderColorHue(folderName, hue) }
    function resetAppFolderColor(folderName) { logic.resetAppFolderColor(folderName) }
    function setAppFolderColorGradient(folderName, hue1, hue2) { logic.setAppFolderColorGradient(folderName, hue1, hue2) }
    function setAppFolderCornerStyle(folderName, style) { logic.setAppFolderCornerStyle(folderName, style) }
    function setAppFolderShape(folderName, shapeKey) { logic.setAppFolderShape(folderName, shapeKey) }
    function setAppFolderBgOpacity(folderName, opacityValue) { logic.setAppFolderBgOpacity(folderName, opacityValue) }
    function setAppFolderGlow(folderName, enabled) { logic.setAppFolderGlow(folderName, enabled) }
    function setAppFolderSpacingMode(folderName, mode) { logic.setAppFolderSpacingMode(folderName, mode) }
    function setAppFolderGridColumns(folderName, columns) { logic.setAppFolderGridColumns(folderName, columns) }
    function setAppFolderIconScale(folderName, scale) { logic.setAppFolderIconScale(folderName, scale) }
    function setAppFolderSortMode(folderName, mode) { logic.setAppFolderSortMode(folderName, mode) }
    function resetAppFolderCustomization(folderName) { logic.resetAppFolderCustomization(folderName) }

    // ── إنشاء مجلد تطبيقات جديد من أيقونة تطبيق واحدة (عبر قائمة السياق) ──
    function createAppFolderFromIcon(iconInfo) {
        if (!iconInfo || !logic.isAppIcon(iconInfo)) return
        const entry = {
            appId: iconInfo.appId || null,
            name: iconInfo.name || "",
            iconName: iconInfo.iconName || "",
            exec: iconInfo.exec || [],
            runInTerminal: iconInfo.runInTerminal === true
        }
        // iconInfo.x/y هنا بالفعل بمقياس المرجع (تأتي من logic.icons مباشرة)
        const atX = iconInfo.x
        const atY = iconInfo.y
        const removedName = iconInfo.name
        // إزالة الأيقونة الأصلية بالاسم، ثم إنشاء المجلد في نفس الموضع (بمقياس المرجع، بدون تحويل)
        logic._commit(logic.icons.filter(i => i.name !== removedName || i.isTrash === true))
        logic.createAppFolder([entry], atX, atY)
    }

    signal filePropertiesReady(var info)
    Connections { target: logic; function onFilePropertiesReady(info) { root.filePropertiesReady(info) } }
    function fetchFileProperties(path, isDir) { logic.fetchFileProperties(path, isDir) }
    function formatFileSize(bytes) { return logic.formatFileSize(bytes) }

    signal folderDeleteConfirmationNeeded(string name, string path, int itemCount)
    Connections {
        target: logic
        function onFolderDeleteConfirmationNeeded(name, path, itemCount) {
            confirmFolderDeleteDialogLoader.active = true
            confirmFolderDeleteDialogLoader.item.pendingName = name
            confirmFolderDeleteDialogLoader.item.pendingPath = path
            confirmFolderDeleteDialogLoader.item.itemCount = itemCount
            confirmFolderDeleteDialogLoader.item.open()
        }
    }
    function requestDeleteToTrash(name, path, isFolder) { logic.requestDeleteToTrash(name, path, isFolder) }

    function setTrashHighlight(item) {
        if (root.highlightedTrashItem === item) return
        if (root.highlightedTrashItem) root.highlightedTrashItem.trashHighlighted = false
        root.highlightedTrashItem = item
        if (item) item.trashHighlighted = true
    }
    function clearTrashHighlight() { root.setTrashHighlight(null) }

    // ── اختبارات الإصابة (hit-testing) كلها محلية بالكامل: تُقارن بـ
    //    item.x/item.y الفعلية المعروضة على هذه الشاشة (بعد التحجيم)، لذا
    //    لا حاجة لأي تحويل هنا ──
    function trashIconAt(sceneX, sceneY) {
        const item = root.trashItem
        if (!item || !item.visible) return null
        if (sceneX >= item.x && sceneX <= item.x + item.width &&
            sceneY >= item.y && sceneY <= item.y + item.height) return item
        return null
    }

    function iconAt(sceneX, sceneY) {
        for (let i = iconRepeater.count - 1; i >= 0; --i) {
            const item = iconRepeater.itemAt(i)
            if (!item || !item.visible) continue
            if (sceneX >= item.x && sceneX <= item.x + item.width &&
                sceneY >= item.y && sceneY <= item.y + item.height) return item.modelData
        }
        return null
    }

    function iconNameAt(sceneX, sceneY) {
        const info = root.iconAt(sceneX, sceneY)
        return info ? info.name : ""
    }
    function hitAnyIcon(sceneX, sceneY) { return root.iconNameAt(sceneX, sceneY) !== "" }

    function openRemoveMenuFor(name, sceneX, sceneY) {
        const info = logic.icons.find(i => i.name === name)
        root.openIconContextMenu(info, sceneX, sceneY)
    }

    function openIconContextMenu(iconInfo, sceneX, sceneY) {
        if (!iconInfo) return
        iconContextMenuLoader.active = true
        const menu = iconContextMenuLoader.item
        menu.targetName = iconInfo.name
        menu.targetIsTrash = iconInfo.isTrash === true
        menu.targetExec = iconInfo.exec || []
        menu.targetRunInTerminal = iconInfo.runInTerminal === true
        menu.targetIsFolder = iconInfo.isFolder === true
        menu.targetIsFile = iconInfo.isFile === true
        menu.targetIsAppFolder = iconInfo.isAppFolder === true
        menu.targetIsApp = logic.isAppIcon(iconInfo)
        menu.targetPath = iconInfo.path || ""
        menu.targetAppId = iconInfo.appId || ""
        // sceneX/sceneY هنا محلية بالفعل (موضع العرض على هذه الشاشة) — القائمة تُفتح بصرياً هنا فقط
        menu.openAt(sceneX, sceneY)
    }

    function showPropertiesFor(name) {
        const info = logic.icons.find(i => i.name === name)
        if (!info) return
        propertiesDialogLoader.active = true
        propertiesDialogLoader.item.targetInfo = info
        propertiesDialogLoader.item.open()
    }

    function showPropertiesForApp(appData) {
        if (!appData) return
        propertiesDialogLoader.active = true
        propertiesDialogLoader.item.targetInfo = {
            name: appData.name || "",
            iconName: appData.iconName || "",
            exec: appData.exec || [],
            runInTerminal: appData.runInTerminal === true,
            isFile: false,
            isFolder: false,
            isAppFolder: false,
            isTrash: false
        }
        propertiesDialogLoader.item.open()
    }

    function _restoreIconVisualPosition(name) {
        for (let i = 0; i < iconRepeater.count; ++i) {
            const item = iconRepeater.itemAt(i)
            if (item && item.modelData && item.modelData.name === name) {
                // إعادة الربط بموضع الـmodelData الأصلي (بمقياس المرجع) محوّلاً لبكسل هذه الشاشة
                item.x = item.modelData.x * root.scaleX
                item.y = item.modelData.y * root.scaleY
                break
            }
        }
    }

    // ── فتح نافذة مجلد التطبيقات بأنيميشن تكبير من موضع الأيقونة نفسها ──
    // originX/Y هنا محلية (موضع العرض الفعلي على هذه الشاشة) — لا تحويل مطلوب،
    // لأن الأنيميشن بصري بحت ويحدث داخل نطاق هذه الشاشة فقط.
    function openAppFolder(folderName, originX, originY, originSize) {
        const info = logic.icons.find(i => i.name === folderName && i.isAppFolder === true)
        if (!info) return
        appFolderPopupLoader.active = true
        appFolderPopupLoader.item.openFor(
            folderName, info.apps || [], originX, originY, originSize,
            info.colorMode || (info.colorHue === -2 ? "auto" : (info.colorHue >= 0 ? "solid" : "none")),
            info.colorHue !== undefined ? info.colorHue : -1,
            info.colorHue2 !== undefined ? info.colorHue2 : 0.9,
            info.cornerStyle || "rounded",
            info.bgOpacity !== undefined ? info.bgOpacity : 1.0,
            info.glowEnabled === true,
            info.spacingMode || "normal",
            info.gridColumns || 4,
            info.iconScale || "m",
            info.sortMode || "manual",
            info.folderShape || ""
        )
    }

    // ── فتح نافذة تخصيص المجلد المتقدم ──
    function openAppFolderCustomize(folderName) {
        const info = logic.icons.find(i => i.name === folderName && i.isAppFolder === true)
        if (!info) return
        appFolderCustomizeLoader.active = true
        appFolderCustomizeLoader.item.openFor(
            folderName,
            info.colorHue !== undefined ? info.colorHue : -1,
            info.gridColumns || 4,
            info.iconScale || "m",
            info.sortMode || "manual",
            {
                colorMode: info.colorMode || (info.colorHue === -2 ? "auto" : (info.colorHue >= 0 ? "solid" : "none")),
                colorHue2: info.colorHue2,
                cornerStyle: info.cornerStyle,
                shape: info.folderShape,
                bgOpacity: info.bgOpacity,
                glowEnabled: info.glowEnabled,
                spacingMode: info.spacingMode
            }
        )
    }

    // ملاحظة: المؤقتات الدورية (السلة/المجلدات الفارغة/سطح المكتب) أُزيلت من هنا
    // ونُقلت إلى DesktopIconsLogic.qml لتعمل مرة واحدة فقط مهما كان عدد الشاشات.

    Repeater {
        id: iconRepeater
        model: root.icons

        delegate: Item {
            id: iconDelegate
            required property var modelData
            required property int index

            visible: root.iconsVisible

            function activateIcon() {
                if (modelData.isTrash === true) {
                    root.openSystemTrash()
                } else if (modelData.isAppFolder === true) {
                    return
                } else if (modelData.isFolder === true || modelData.isFile === true) {
                    root.openFolderOrFile(modelData.path)
                } else if (modelData.exec && modelData.exec.length > 0) {
                    logic.launchApp(modelData.appId, modelData.exec, modelData.runInTerminal)
                }
            }

            
            property bool isSwapDisplaced: modelData.isAppFolder !== true &&
                                            root.swapTargetName === modelData.name && !dragHandler.active

            // تمييز بصري فقط لمجلد تطبيقات يكون هدفاً حالياً لسحب تطبيق (بدون أي إزاحة لموضعه)
            property bool isAppFolderDropTarget: modelData.isAppFolder === true &&
                                                  root.swapTargetName === modelData.name && !dragHandler.active

            readonly property string _folderColorMode: modelData.colorMode ||
                (modelData.colorHue === -2 ? "auto" : ((modelData.colorHue !== undefined && modelData.colorHue >= 0) ? "solid" : "none"))
            readonly property color _resolvedFolderColor: {
                if (_folderColorMode === "auto") return Theme.m3_primary
                if (_folderColorMode === "solid" || _folderColorMode === "gradient")
                    return Qt.hsla(modelData.colorHue !== undefined ? modelData.colorHue : 0.6, 0.45, 0.32, 1.0)
                return Theme.m3_surfaceContainerHigh
            }
            readonly property color _resolvedFolderColor2: Qt.hsla(
                modelData.colorHue2 !== undefined ? modelData.colorHue2 : 0.9, 0.45, 0.32, 1.0)
            
            readonly property string _folderShapeKey: modelData.folderShape ||
                (modelData.cornerStyle === "square" ? "square" : (modelData.cornerStyle === "circle" ? "circle" : "square"))
            readonly property real _folderRadius: {
                const style = modelData.cornerStyle || "rounded"
                return style === "square" ? width * 0.09 : (style === "circle" ? width / 2 : width / 4)
            }
            // ── شفافية الخلفية فقط (لا تؤثر على معاينة الأيقونات) ──
            readonly property real _folderOpacity: modelData.bgOpacity !== undefined ? modelData.bgOpacity : 1.0
            readonly property bool _folderGlow: modelData.glowEnabled === true

            // ── الموضع المخزَّن (modelData.x/y) بمقياس الشاشة الأساسية دائماً؛
            //    نضربه بعامل التحجيم الخاص بهذه الشاشة لعرضه في مكانه النسبي
            //    الصحيح بصرف النظر عن اختلاف الأبعاد ──
            x: (isSwapDisplaced ? root.swapTargetDisplacedX : modelData.x) * root.scaleX
            y: (isSwapDisplaced ? root.swapTargetDisplacedY : modelData.y) * root.scaleY
            width: root.iconSize
            height: root.iconSize + 28
            z: dragHandler.active ? 1000 : 0

            Component.onCompleted: {
                if (modelData.isTrash === true) root.trashItem = iconDelegate
            }
            Component.onDestruction: {
                if (modelData.isTrash === true && root.trashItem === iconDelegate) root.trashItem = null
            }

            Behavior on x { enabled: !dragHandler.active; NumberAnimation { duration: 280; easing.type: Easing.OutBack; easing.overshoot: 1.6 } }
            Behavior on y { enabled: !dragHandler.active; NumberAnimation { duration: 280; easing.type: Easing.OutBack; easing.overshoot: 1.6 } }

            property bool trashHighlighted: false
            property bool iconHovered: hoverHandler.hovered && !dragHandler.active

            HoverHandler { id: hoverHandler; cursorShape: Qt.PointingHandCursor; enabled: !root._anyFolderUIOpen }

            // تحسين: استخراج مصدر الأيقونة في خاصية منفصلة لتقليل التقييم المستمر في الرابط (Binding)
            readonly property string resolvedIconSource: {
                if (modelData.isTrash === true) return root.resolvedTrashIconPath
                if (modelData.isAppFolder === true) return Quickshell.iconPath(modelData.iconName || "folder", true)
                if (modelData.isFolder === true) return Quickshell.iconPath(modelData.iconName || "folder", true)
                if (modelData.isFile === true) {
                    if (logic._isImageFile(modelData.name) && modelData.path) return "file://" + modelData.path
                    return Quickshell.iconPath(modelData.iconName || "text-x-generic", true)
                }
                if (modelData.iconSource && modelData.iconSource.length > 0) return modelData.iconSource
                if (modelData.iconName) return Quickshell.iconPath(modelData.iconName, true)
                return ""
            }

            Column {
                anchors.fill: parent
                spacing: 6
                scale: iconDelegate.isSwapDisplaced ? 0.92 : 1.0
                Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.OutBack; easing.overshoot: 1.4 } }

                property bool draggedOverTrash: dragHandler.active && modelData.isTrash !== true && iconDelegate.trashHighlighted

                Item {
                    id: iconImageWrapper
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: root.iconSize * 0.72; height: root.iconSize * 0.72

                    Rectangle {
                        id: emptyBurstRing
                        anchors.centerIn: parent
                        width: parent.width; height: parent.height
                        radius: width / 2
                        color: "transparent"; border.width: 3; border.color: Theme.m3_primary
                        scale: 0.6; opacity: 0
                        Behavior on scale { NumberAnimation { duration: 480; easing.type: Easing.OutCubic } }
                        Behavior on opacity { NumberAnimation { duration: 480; easing.type: Easing.OutCubic } }
                    }

                    SequentialAnimation {
                        id: emptyBurstAnim
                        ScriptAction { script: { emptyBurstRing.scale = 0.6; emptyBurstRing.opacity = 0.9 } }
                        PauseAnimation { duration: 16 }
                        ScriptAction { script: { emptyBurstRing.scale = 1.9; emptyBurstRing.opacity = 0 } }
                    }

                    SequentialAnimation {
                        id: emptyBounceAnim
                        NumberAnimation { target: iconImage; property: "scale"; to: 0.72; duration: 110; easing.type: Easing.OutCubic }
                        NumberAnimation { target: iconImage; property: "scale"; to: 1.18; duration: 180; easing.type: Easing.OutBack; easing.overshoot: 2.2 }
                        NumberAnimation { target: iconImage; property: "scale"; to: 1.0; duration: 160; easing.type: Easing.OutCubic }
                    }

                    Connections {
                        target: root
                        enabled: modelData.isTrash === true
                        function onTrashEmptied() {
                            emptyBurstAnim.restart(); emptyBounceAnim.restart()
                        }
                    }

                    Rectangle {
                        id: hoverGlow
                        anchors.centerIn: parent
                        width: parent.width; height: parent.height
                        radius: width / 2
                        color: (modelData.isTrash === true && iconDelegate.trashHighlighted) ? Theme.m3_error : Theme.m3_primary
                        opacity: (iconDelegate.iconHovered || iconDelegate.trashHighlighted || iconDelegate.isSwapDisplaced) ? (modelData.isTrash === true && iconDelegate.trashHighlighted ? 0.28 : 0.16) : 0.0
                        scale: (iconDelegate.iconHovered || iconDelegate.trashHighlighted || iconDelegate.isSwapDisplaced) ? 1.0 : 0.7
                        Behavior on opacity { enabled: !dragHandler.active; NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
                        Behavior on scale { enabled: !dragHandler.active; NumberAnimation { duration: 160; easing.type: Easing.OutBack } }
                        Behavior on color { enabled: !dragHandler.active; ColorAnimation { duration: 160 } }

                        SequentialAnimation on scale {
                            running: modelData.isTrash === true && iconDelegate.trashHighlighted
                            loops: Animation.Infinite
                            NumberAnimation { to: 1.12; duration: 260; easing.type: Easing.InOutSine }
                            NumberAnimation { to: 1.0; duration: 260; easing.type: Easing.InOutSine }
                        }
                    }

                    
                    AppFolderIconVisual {
                        anchors.fill: parent
                        isFolder: modelData.isAppFolder === true
                        shapeKey: iconDelegate._folderShapeKey
                        colorMode: iconDelegate._folderColorMode
                        resolvedColor: iconDelegate._resolvedFolderColor
                        resolvedColor2: iconDelegate._resolvedFolderColor2
                        folderOpacity: iconDelegate._folderOpacity
                        glowEnabled: iconDelegate._folderGlow
                        isDropTarget: iconDelegate.isAppFolderDropTarget
                        apps: modelData.apps || []
                    }

                    AdaptiveIcon {
                        id: adaptiveIconWrapper
                        visible: modelData.isAppFolder !== true
                        anchors.centerIn: parent
                        size: root.iconSize * 0.58
                        backgroundColor: modelData.isTrash === true ? Theme.m3_surfaceContainerHigh : adaptiveIconWrapper.resolvedBackgroundColor
                        iconColorHue: modelData.colorHue !== undefined ? modelData.colorHue : -1

                        iconItem: Image {
                            id: iconImage
                            fillMode: Image.PreserveAspectCrop
                            smooth: true
                            mipmap: true
                            asynchronous: true
                            cache: true
                            sourceSize.width: root.iconSize
                            sourceSize.height: root.iconSize
                            source: iconDelegate.resolvedIconSource // استخدام المصدر المحسوب
                            onStatusChanged: {
                                if (status === Image.Error && modelData.isFile === true && logic._isImageFile(modelData.name)) {
                                    source = Quickshell.iconPath("image-x-generic", true)
                                }
                            }
                        }
                        scale: iconDelegate.draggedOverTrash ? 0.55 : ((iconDelegate.iconHovered || iconDelegate.trashHighlighted) ? 1.12 : 1.0)
                        opacity: iconDelegate.draggedOverTrash ? 0.35 : 1.0
                        rotation: iconDelegate.draggedOverTrash ? 18 : 0
                        Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutBack } }
                        Behavior on opacity { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
                        Behavior on rotation { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
                    }
                }

                Loader {
                    id: colorLoader
                    property bool _colorExtracted: false
                    active: iconImage.status === Image.Ready && modelData.isTrash !== true
                            && modelData.colorHue === undefined && !_colorExtracted
                    visible: false
                    sourceComponent: Canvas {
                        width: 8; height: 8
                        onPaint: {
                            const ctx = getContext("2d")
                            ctx.clearRect(0, 0, width, height)
                            ctx.drawImage(iconImage, 0, 0, width, height)
                            const data = ctx.getImageData(0, 0, width, height).data
                            let r = 0, g = 0, b = 0, count = 0
                            for (let i = 0; i < data.length; i += 4) {
                                if (data[i + 3] < 32) continue
                                r += data[i]; g += data[i + 1]; b += data[i + 2]; count++
                            }
                            if (count > 0) {
                                r /= count; g /= count; b /= count
                                const hue = Qt.rgba(r / 255, g / 255, b / 255, 1).hslHue
                                root.setIconColorHue(modelData.name, hue)
                            }
                            colorLoader._colorExtracted = true
                        }
                        Component.onCompleted: requestPaint()
                    }
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: modelData.name || ""
                    color: (modelData.isTrash === true && iconDelegate.trashHighlighted) ? Theme.m3_error
                        : ((iconDelegate.iconHovered || iconDelegate.trashHighlighted) ? Theme.m3_primary : "white")
                    opacity: iconDelegate.draggedOverTrash ? 0.35 : 1.0
                    font.pixelSize: 12
                    width: iconDelegate.width - 4
                    horizontalAlignment: Text.AlignHCenter
                    elide: Text.ElideRight
                    style: Text.Outline
                    styleColor: "black"
                    Behavior on color { ColorAnimation { duration: 160 } }
                    Behavior on opacity { NumberAnimation { duration: 160 } }
                }
            }

            DragHandler {
                id: dragHandler
                target: iconDelegate
                enabled: !root._anyFolderUIOpen
                onActiveChanged: {
                    if (active) {
                        root.draggedIconName = modelData.name
                    } else {
                        const sceneX = iconDelegate.x + iconDelegate.width / 2
                        const sceneY = iconDelegate.y + iconDelegate.height / 2

                        if (modelData.isTrash !== true) {
                            const trashHit = root.trashIconAt(sceneX, sceneY)
                            if (trashHit) {
                                root.clearTrashHighlight()
                                root.clearSwapTarget()
                                if ((modelData.isFolder === true || modelData.isFile === true) && modelData.path) {
                                    root.requestDeleteToTrash(modelData.name, modelData.path, modelData.isFolder === true)
                                } else {
                                    root.removeIcon(modelData.name)
                                }
                                return
                            }
                        }

                        root.clearTrashHighlight()

                        if (root.swapTargetName !== "" && root.swapTargetName !== modelData.name) {
                            const targetInfo = logic.icons.find(i => i.name === root.swapTargetName)
                            const isDropOnAppFolder = targetInfo && targetInfo.isAppFolder === true && logic.isAppIcon(modelData)

                            // نلتقط كل القيم المطلوبة محلياً قبل أي مسح للحالة
                            const targetFolderName = targetInfo ? targetInfo.name : ""
                            const otherName = root.swapTargetName
                            const originX = logic.swapTargetOriginX, originY = logic.swapTargetOriginY
                            const dispX = root.swapTargetDisplacedX, dispY = root.swapTargetDisplacedY
                            const draggedAppId = modelData.appId, draggedName = modelData.name
                            const draggedIconName = modelData.iconName, draggedExec = modelData.exec
                            const draggedRunInTerminal = modelData.runInTerminal

                            
                            root.clearSwapTarget()

                            if (isDropOnAppFolder) {
                                root.addAppToFolderAndRemove(targetFolderName, {
                                    appId: draggedAppId, name: draggedName,
                                    iconName: draggedIconName, exec: draggedExec,
                                    runInTerminal: draggedRunInTerminal
                                }, draggedName)
                                return
                            }

                            // originX/Y وdispX/Y هنا بمقياس المرجع بالفعل (قادمة من logic مباشرة) — بدون تحويل
                            root.swapIcons(draggedName, { x: originX, y: originY },
                                otherName, { x: dispX, y: dispY })
                        } else {
                            // iconDelegate.x/y محلية (بكسل هذه الشاشة)؛ الغلاف يحوّلها للمرجع
                            // ويُرجع freeSpot محوَّلاً مرة أخرى لبكسل هذه الشاشة
                            const freeSpot = root.updateIconPosition(modelData.name, iconDelegate.x, iconDelegate.y)
                            iconDelegate.x = freeSpot.x
                            iconDelegate.y = freeSpot.y
                        }
                    }
                }
                onActiveTranslationChanged: {
                    if (!active) return
                    const sceneX = iconDelegate.x + iconDelegate.width / 2
                    const sceneY = iconDelegate.y + iconDelegate.height / 2

                    if (modelData.isTrash === true) {
                        root.clearTrashHighlight()
                        root.updateSwapTarget(modelData.name, sceneX, sceneY)
                        return
                    }

                    const trashHit = root.trashIconAt(sceneX, sceneY)
                    if (trashHit) {
                        root.setTrashHighlight(trashHit)
                        root.clearSwapTarget()
                    } else {
                        root.clearTrashHighlight()
                        root.updateSwapTarget(modelData.name, sceneX, sceneY)
                    }
                }
            }

           
                        // ── ماوس / تاتش باد: نقر أيسر (نقرة واحدة لمجلد التطبيقات، ومزدوجة للفتح) ──
            TapHandler {
                acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                acceptedButtons: Qt.LeftButton
                gesturePolicy: TapHandler.WithinBounds
                enabled: !root.anyFolderUIOpen

                onTapped: {
                    if (modelData.isAppFolder === true)
                        root.openAppFolder(modelData.name, iconDelegate.x, iconDelegate.y, root.iconSize)
                }

                onDoubleTapped: iconDelegate.activateIcon()
            }

            // ── ماوس / تاتش باد: نقر أيمن = قائمة السياق ──
            TapHandler {
                acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                acceptedButtons: Qt.RightButton
                gesturePolicy: TapHandler.ReleaseWithinBounds
                enabled: !root.anyFolderUIOpen

                onTapped: function(eventPoint, button) {
                    const p = eventPoint.position
                    root.openIconContextMenu(modelData, iconDelegate.x + p.x, iconDelegate.y + p.y)
                }
            }

            
        }
    }

    // ── تحميل كسول للقوائم والنوافذ المنبثقة (Lazy Loading) ──
    Loader {
        id: iconContextMenuLoader
        active: false
        z: 3000
        sourceComponent: M3Popup {
            parent: root
            property string targetName: ""
            property bool targetIsTrash: false
            property var targetExec: []
            property bool targetRunInTerminal: false
            property bool targetIsFolder: false
            property bool targetIsFile: false
            property bool targetIsAppFolder: false
            property bool targetIsApp: false
            property string targetPath: ""
            property string targetAppId: ""
            width: 240
            property real menuHeight: menuColumn.implicitHeight + 16

            function openAt(px, py) {
                let fx = px, fy = py
                if (fx + width > root.width) fx = root.width - width - 12
                if (fy + menuHeight > root.height) fy = root.height - menuHeight - 12
                x = fx; y = fy
                open()
            }

            contentItem: Column {
                id: menuColumn
                width: iconContextMenuLoader.item.width
                topPadding: 8
                bottomPadding: 8
                spacing: 2
                M3MenuItem {
                    visible: iconContextMenuLoader.item.targetIsTrash
                    text: "فتح سلة المهملات"
                    iconGlyph: "delete"
                    onClicked: { root.openSystemTrash(); iconContextMenuLoader.item.close() }
                }
                M3MenuItem {
                    visible: iconContextMenuLoader.item.targetIsTrash
                    text: "استعادة العناصر..."
                    iconGlyph: "restore_from_trash"
                    enabled: !root.trashEmpty
                    opacity: enabled ? 1.0 : 0.38
                    onClicked: { root.restoreFromTrash(); iconContextMenuLoader.item.close() }
                }
                M3MenuDivider { visible: iconContextMenuLoader.item.targetIsTrash }
                M3MenuItem {
                    visible: iconContextMenuLoader.item.targetIsTrash
                    enabled: !root.trashEmpty
                    opacity: enabled ? 1.0 : 0.38
                    text: "إفراغ سلة المهملات"
                    iconGlyph: "delete_forever"
                    destructive: true
                    onClicked: { iconContextMenuLoader.item.close(); confirmEmptyTrashDialogLoader.active = true; confirmEmptyTrashDialogLoader.item.open() }
                }
                M3MenuItem {
                    visible: iconContextMenuLoader.item.targetIsAppFolder
                    text: "فتح المجلد"
                    iconGlyph: "folder_open"
                    onClicked: {
                        const info = logic.icons.find(i => i.name === iconContextMenuLoader.item.targetName && i.isAppFolder === true)
                        if (info) root.openAppFolder(info.name, info.x, info.y, root.iconSize)
                        iconContextMenuLoader.item.close()
                    }
                }
                M3MenuItem {
                    visible: iconContextMenuLoader.item.targetIsAppFolder
                    text: "تخصيص المجلد..."
                    iconGlyph: "settings"
                    onClicked: {
                        root.openAppFolderCustomize(iconContextMenuLoader.item.targetName)
                        iconContextMenuLoader.item.close()
                    }
                }
                M3MenuItem {
                    visible: !iconContextMenuLoader.item.targetIsTrash && (iconContextMenuLoader.item.targetIsFolder || iconContextMenuLoader.item.targetIsFile)
                    text: iconContextMenuLoader.item.targetIsFolder ? "فتح المجلد" : "فتح الملف"
                    iconGlyph: iconContextMenuLoader.item.targetIsFolder ? "folder_open" : "description"
                    onClicked: { root.openFolderOrFile(iconContextMenuLoader.item.targetPath); iconContextMenuLoader.item.close() }
                }
                M3MenuItem {
                    visible: !iconContextMenuLoader.item.targetIsTrash && !iconContextMenuLoader.item.targetIsFolder && !iconContextMenuLoader.item.targetIsFile && !iconContextMenuLoader.item.targetIsAppFolder
                    enabled: iconContextMenuLoader.item.targetExec && iconContextMenuLoader.item.targetExec.length > 0
                    text: "فتح"
                    iconGlyph: "open_in_new"
                    onClicked: {
                        logic.launchApp(iconContextMenuLoader.item.targetAppId, iconContextMenuLoader.item.targetExec, iconContextMenuLoader.item.targetRunInTerminal)
                        iconContextMenuLoader.item.close()
                    }
                }
                M3MenuItem {
                    visible: iconContextMenuLoader.item.targetIsApp
                    text: "نقل إلى مجلد تطبيقات جديد"
                    iconGlyph: "create_new_folder"
                    onClicked: {
                        const info = logic.icons.find(i => i.name === iconContextMenuLoader.item.targetName)
                        if (info) root.createAppFolderFromIcon(info)
                        iconContextMenuLoader.item.close()
                    }
                }
                M3MenuItem {
                    visible: !iconContextMenuLoader.item.targetIsTrash
                    text: "إعادة تسمية"
                    iconGlyph: "edit"
                    onClicked: {
                        renameDialogLoader.active = true
                        renameDialogLoader.item.currentName = iconContextMenuLoader.item.targetName
                        renameDialogLoader.item.newName = iconContextMenuLoader.item.targetName
                        renameDialogLoader.item.open()
                        iconContextMenuLoader.item.close()
                    }
                }
                M3MenuDivider { visible: !iconContextMenuLoader.item.targetIsTrash }
                M3MenuItem {
                    visible: !iconContextMenuLoader.item.targetIsTrash && !iconContextMenuLoader.item.targetIsAppFolder
                    text: "نسخ"
                    iconGlyph: "content_copy"
                    onClicked: { root.copyIconToClipboard(iconContextMenuLoader.item.targetName); iconContextMenuLoader.item.close() }
                }
                M3MenuItem {
                    visible: !iconContextMenuLoader.item.targetIsTrash && !iconContextMenuLoader.item.targetIsAppFolder
                    text: "قص"
                    iconGlyph: "content_cut"
                    onClicked: { root.cutIconToClipboard(iconContextMenuLoader.item.targetName); iconContextMenuLoader.item.close() }
                }
                M3MenuItem {
                    visible: !iconContextMenuLoader.item.targetIsTrash && !iconContextMenuLoader.item.targetIsAppFolder
                    text: "تكرار"
                    iconGlyph: "content_paste"
                    onClicked: { root.duplicateIcon(iconContextMenuLoader.item.targetName); iconContextMenuLoader.item.close() }
                }
                M3MenuDivider { visible: !iconContextMenuLoader.item.targetIsTrash }
                M3MenuItem {
                    visible: !iconContextMenuLoader.item.targetIsTrash && !iconContextMenuLoader.item.targetIsFolder && !iconContextMenuLoader.item.targetIsFile && !iconContextMenuLoader.item.targetIsAppFolder
                    enabled: iconContextMenuLoader.item.targetExec && iconContextMenuLoader.item.targetExec.length > 0
                    text: "إظهار في مدير الملفات"
                    iconGlyph: "folder_open"
                    onClicked: { root.revealExecInFileManager(iconContextMenuLoader.item.targetExec); iconContextMenuLoader.item.close() }
                }
                M3MenuItem {
                    visible: !iconContextMenuLoader.item.targetIsTrash && !iconContextMenuLoader.item.targetIsFolder && !iconContextMenuLoader.item.targetIsFile && !iconContextMenuLoader.item.targetIsAppFolder
                    enabled: iconContextMenuLoader.item.targetExec && iconContextMenuLoader.item.targetExec.length > 0
                    text: "نسخ المسار"
                    iconGlyph: "link"
                    onClicked: { root.copyExecPathToSystemClipboard(iconContextMenuLoader.item.targetExec); iconContextMenuLoader.item.close() }
                }
                M3MenuItem {
                    visible: !iconContextMenuLoader.item.targetIsTrash && (iconContextMenuLoader.item.targetIsFolder || iconContextMenuLoader.item.targetIsFile)
                    text: "إظهار في مدير الملفات"
                    iconGlyph: "folder_open"
                    onClicked: { root.revealPathInFileManager(iconContextMenuLoader.item.targetPath); iconContextMenuLoader.item.close() }
                }
                M3MenuItem {
                    visible: !iconContextMenuLoader.item.targetIsTrash && (iconContextMenuLoader.item.targetIsFolder || iconContextMenuLoader.item.targetIsFile)
                    text: "نسخ المسار"
                    iconGlyph: "link"
                    onClicked: { root.copyPathToSystemClipboard(iconContextMenuLoader.item.targetPath); iconContextMenuLoader.item.close() }
                }
                M3MenuItem {
                    visible: !iconContextMenuLoader.item.targetIsTrash
                    text: "خصائص"
                    iconGlyph: "info"
                    onClicked: { root.showPropertiesFor(iconContextMenuLoader.item.targetName); iconContextMenuLoader.item.close() }
                }
                M3MenuDivider { visible: !iconContextMenuLoader.item.targetIsTrash }
                M3MenuItem {
                    visible: !iconContextMenuLoader.item.targetIsTrash && !iconContextMenuLoader.item.targetIsAppFolder
                    text: (iconContextMenuLoader.item.targetIsFolder || iconContextMenuLoader.item.targetIsFile)
                        ? "نقل إلى سلة المهملات"
                        : "إزالة من سطح المكتب"
                    iconGlyph: "close"
                    destructive: true
                    onClicked: {
                        if ((iconContextMenuLoader.item.targetIsFolder || iconContextMenuLoader.item.targetIsFile) && iconContextMenuLoader.item.targetPath) {
                            root.requestDeleteToTrash(iconContextMenuLoader.item.targetName, iconContextMenuLoader.item.targetPath, iconContextMenuLoader.item.targetIsFolder)
                        } else {
                            root.removeIcon(iconContextMenuLoader.item.targetName)
                        }
                        iconContextMenuLoader.item.close()
                    }
                }
                M3MenuItem {
                    visible: iconContextMenuLoader.item.targetIsAppFolder
                    text: "حذف المجلد (إعادة التطبيقات لسطح المكتب)"
                    iconGlyph: "close"
                    destructive: true
                    onClicked: {
                        root.deleteAppFolderAndExtractApps(iconContextMenuLoader.item.targetName)
                        iconContextMenuLoader.item.close()
                    }
                }
            }
        }
    }

    // ── تحميل كسول للنوافذ الحوارية ──
    Loader {
        id: confirmEmptyTrashDialogLoader
        active: false
        z: 4000
        sourceComponent: ConfirmEmptyTrashDialog {
            parent: root
        }
    }

    Loader {
        id: renameDialogLoader
        active: false
        z: 4000
        sourceComponent: RenameDialog {
            parent: root
        }
    }

    Loader {
        id: propertiesDialogLoader
        active: false
        z: 4000
        sourceComponent: PropertiesDialog {
            parent: root
        }
    }

    Loader {
        id: confirmFolderDeleteDialogLoader
        active: false
        z: 4000
        sourceComponent: ConfirmFolderDeleteDialog {
            parent: root
            property bool _wasConfirmed: false

            onConfirmed: (name, path) => {
                _wasConfirmed = true
                logic.confirmFolderDelete(name, path)
            }
            onOpened: _wasConfirmed = false
            onClosed: {
                if (!_wasConfirmed) {
                    root._restoreIconVisualPosition(pendingName)
                }
            }
        }
    }

    // ── تحميل كسول لنافذة مجلد التطبيقات ──
    Loader {
        id: appFolderPopupLoader
        active: false
        z: 2000
        sourceComponent: AppFolderPopup {
            parent: root
            logic: root.logic

            onAppRemoveRequested: (appId) => {
                const info = logic.icons.find(i => i.name === folderName && i.isAppFolder === true)
                const dropX = info ? info.x + 40 : 20
                const dropY = info ? info.y + 40 : 20
                // إحداثيات المجلد (info.x/y) بمقياس المرجع بالفعل — لا تحويل هنا
                logic.extractAppFromFolderToDesktop(folderName, appId, dropX, dropY)
                const updated = logic.icons.find(i => i.name === folderName && i.isAppFolder === true)
                refreshApps(updated ? (updated.apps || []) : [])
            }

            onAppPropertiesRequested: (appData) => {
                root.showPropertiesForApp(appData)
            }

            onFolderRenameRequested: {
                renameDialogLoader.active = true
                renameDialogLoader.item.currentName = folderName
                renameDialogLoader.item.newName = folderName
                renameDialogLoader.item.open()
                appFolderPopupLoader.item.close()
            }

            onFolderDeleteRequested: {
                root.deleteAppFolderAndExtractApps(folderName)
                appFolderPopupLoader.item.close()
            }

            onCustomizeRequested: {
                root.openAppFolderCustomize(folderName)
            }
        }
    }

    // ── تحميل كسول لنافذة تخصيص مجلد التطبيقات المتقدم ──
    Loader {
        id: appFolderCustomizeLoader
        active: false
        z: 2500
        sourceComponent: AppFolderCustomizeDialog {
            parent: root
            logic: root.logic

            onFolderColorPicked: (hue) => {
                const mode = hue === -1 ? "none" : (hue === -2 ? "auto" : "solid")
                root.setAppFolderColorHue(folderName, hue)
                if (appFolderPopupLoader.item && appFolderPopupLoader.item.folderName === folderName)
                    appFolderPopupLoader.item.applyCustomization({ colorMode: mode, hue: hue })
            }
            onColorReset: {
                root.resetAppFolderColor(folderName)
                if (appFolderPopupLoader.item && appFolderPopupLoader.item.folderName === folderName)
                    appFolderPopupLoader.item.applyCustomization({ colorMode: "none", hue: -1 })
            }
            onGradientColorsPicked: (hue1, hue2) => {
                root.setAppFolderColorGradient(folderName, hue1, hue2)
                if (appFolderPopupLoader.item && appFolderPopupLoader.item.folderName === folderName)
                    appFolderPopupLoader.item.applyCustomization({ colorMode: "gradient", hue: hue1, hue2: hue2 })
            }
            onCornerStylePicked: (styleKey) => {
                root.setAppFolderCornerStyle(folderName, styleKey)
                if (appFolderPopupLoader.item && appFolderPopupLoader.item.folderName === folderName)
                    appFolderPopupLoader.item.applyCustomization({ cornerStyle: styleKey })
            }
            onShapePicked: (shapeKey) => {
                root.setAppFolderShape(folderName, shapeKey)
                if (appFolderPopupLoader.item && appFolderPopupLoader.item.folderName === folderName)
                    appFolderPopupLoader.item.applyCustomization({ shape: shapeKey })
            }
            onBgOpacityPicked: (value) => {
                root.setAppFolderBgOpacity(folderName, value)
                if (appFolderPopupLoader.item && appFolderPopupLoader.item.folderName === folderName)
                    appFolderPopupLoader.item.applyCustomization({ bgOpacity: value })
            }
            onGlowPicked: (enabled) => {
                root.setAppFolderGlow(folderName, enabled)
                if (appFolderPopupLoader.item && appFolderPopupLoader.item.folderName === folderName)
                    appFolderPopupLoader.item.applyCustomization({ glowEnabled: enabled })
            }
            onSpacingModePicked: (mode) => {
                root.setAppFolderSpacingMode(folderName, mode)
                if (appFolderPopupLoader.item && appFolderPopupLoader.item.folderName === folderName)
                    appFolderPopupLoader.item.applyCustomization({ spacingMode: mode })
            }
            onColumnsPicked: (columns) => {
                root.setAppFolderGridColumns(folderName, columns)
                if (appFolderPopupLoader.item && appFolderPopupLoader.item.folderName === folderName)
                    appFolderPopupLoader.item.applyCustomization({ columns: columns })
            }
            onIconScalePicked: (scaleKey) => {
                root.setAppFolderIconScale(folderName, scaleKey)
                if (appFolderPopupLoader.item && appFolderPopupLoader.item.folderName === folderName)
                    appFolderPopupLoader.item.applyCustomization({ iconScale: scaleKey })
            }
            onSortModePicked: (mode) => {
                root.setAppFolderSortMode(folderName, mode)
                const updated = logic.icons.find(i => i.name === folderName && i.isAppFolder === true)
                if (appFolderPopupLoader.item && appFolderPopupLoader.item.folderName === folderName) {
                    appFolderPopupLoader.item.applyCustomization({ sortMode: mode })
                    appFolderPopupLoader.item.refreshApps(updated ? (updated.apps || []) : [])
                }
            }
            onResetAllRequested: {
                root.resetAppFolderCustomization(folderName)
                const info = logic.icons.find(i => i.name === folderName && i.isAppFolder === true)
                colorMode = "none"; currentHue = 0.6; currentHue2 = 0.9
                cornerStyle = "rounded"; currentShape = "circle"; bgOpacity = 1.0; glowEnabled = false
                spacingMode = "normal"; currentColumns = 4; currentIconScale = "m"; currentSortMode = "manual"
                if (appFolderPopupLoader.item && appFolderPopupLoader.item.folderName === folderName) {
                    appFolderPopupLoader.item.applyCustomization({
                        colorMode: "none", hue: -1, hue2: 0.9, cornerStyle: "rounded", shape: "circle",
                        bgOpacity: 1.0, glowEnabled: false, spacingMode: "normal",
                        columns: 4, iconScale: "m", sortMode: "manual"
                    })
                    if (info) appFolderPopupLoader.item.refreshApps(info.apps || [])
                }
            }
        }
    }
}