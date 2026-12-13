// DockWindow.qml
import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.themes 1.0
import qs.services
import qs.components.AppsLauncher.AppsLauncherV2

Variants {
    id: dockWindowVariants

    model: {
        const all = Quickshell.screens

        if (SettingsManager.dockDisplayMode === "all")
            return all

        const primaryName = ScreenService.primaryMonitorInfo?.name ?? ""
        const found = all.find(s => s.name === primaryName)
        if (found) return [found]

        return all.length > 0 ? [all[0]] : []
    }

    delegate: PanelWindow {
        id: dockWindow

        required property var modelData
        screen: modelData

        visible: SettingsManager.dockEnabled

        WlrLayershell.layer:         WlrLayershell.Top
        WlrLayershell.keyboardFocus: WlrLayershell.None
        WlrLayershell.namespace:     "quickshell:DockWindow"

        WlrLayershell.exclusiveZone: {
            if (!SettingsManager.dockAutoHide)
                return SettingsManager.dockIconSize
                       + SettingsManager.dockPadding * 2
                       + dockWindow._labelExtra
                       + SettingsManager.dockMargin
            if (SettingsManager.dockFloating)
                return 0
            return dockWindow._dockVisible
                ? SettingsManager.dockIconSize
                  + SettingsManager.dockPadding * 2
                  + dockWindow._labelExtra
                  + SettingsManager.dockMargin
                : 0
        }

        mask: Region {
            item: dockWindow._dockVisible ? _fullDockHit : _edgeDetector
        }

        readonly property var manualClassOverrides: ({
            "org.quickshell": {
                appId:   "org.quickshell",
                appName: "الإعدادات",
                appIcon: "preferences-system"
            }
        })

        readonly property real _maxIconSize:
            SettingsManager.dockIconSize * SettingsManager.dockMagnifyScale

        readonly property real _labelExtra: SettingsManager.dockShowLabels ? 20 : 0

        property real _labelExtraAnim: _labelExtra
        Behavior on _labelExtraAnim {
            NumberAnimation { duration: 300; easing.type: Easing.OutCubic }
        }

        readonly property real _expandedHeight:
            (SettingsManager.dockMagnify
                ? (_maxIconSize * 0.82 + SettingsManager.dockPadding * 2 + 16)
                : (SettingsManager.dockIconSize + SettingsManager.dockPadding * 2))
            + _labelExtra

        implicitWidth:  screen.width
        implicitHeight: _expandedHeight + SettingsManager.dockMargin
        color:          "transparent"
        anchors {
            bottom: true
        }

        property real _mouseX:      -1
        property real _mouseY:      -1
        property bool _dockVisible: !SettingsManager.dockAutoHide || _edgeDetector.active
        property int  _openPopups:  0

        property int _dragFromIndex:   -1
        property int _dragTargetIndex: -1

        // ── M3 Expressive motion tokens ──
        readonly property var _springFastSpatial: [0.42, 1.67, 0.21, 0.90, 1, 1]
        readonly property var _springSlowSpatial: [0.39, 1.29, 0.35, 0.98, 1, 1]
        readonly property var _springFastEffects: [0.31, 0.94, 0.34, 1.00, 1, 1]

        ListModel {
            id: dockModel
        }

        // ── Timers ──
        Timer {
            id: _hideTimer
            interval: 600; repeat: false
            onTriggered: {
                if (!_bgHover.hovered && dockWindow._openPopups <= 0 && dockWindow._dragFromIndex < 0) {
                    _edgeDetector.active    = false
                    dockWindow._dockVisible = false
                }
            }
        }
        Timer { id: _delayedRebuild; interval: 120; repeat: false; onTriggered: dockWindow._rebuild() }
        Timer { id: _bootRebuild;    interval: 600; repeat: false; onTriggered: dockWindow._rebuild() }

        // ── تنظيف وتوحيد اسم الكلاس ──
        function normalizeClass(raw): string {
            let text = String(raw ?? "").trim().toLowerCase()
            if (text === "") return ""

            text = text.replace(/\.desktop$/i, "")

            const rdns = text.match(/^[a-z0-9_-]+\.[a-z0-9_-]+\.(.+)$/)
            if (rdns) text = rdns[1]

            if (text === "google-chrome" ||
                text === "google-chrome-stable" ||
                text === "google-chrome-beta" ||
                text === "google-chrome-unstable" ||
                text === "chrome" ||
                text.startsWith("chrome-") ||
                text.startsWith("crx_")) {
                return "google-chrome"
            }

            if (text === "chromium-browser" || text === "chromium")
                return "chromium"

            if (text === "spotify" || text === "spotify-launcher" || text === "client")
                return "spotify"

            return text
        }

        function resolveClass(toplevel): string {
            if (!toplevel) return ""
            const ipc = toplevel.lastIpcObject
            const raw = (ipc?.class && ipc.class !== "") ? ipc.class
                      : (ipc?.initialClass && ipc.initialClass !== "") ? ipc.initialClass
                      : (toplevel.wayland?.appId && toplevel.wayland.appId !== "") ? toplevel.wayland.appId
                      : (toplevel.appId ?? "")
            return raw.toLowerCase().trim()
        }

        // ── Connections ──
        Connections {
            target: DesktopEntries.applications
            function onValuesChanged() {
                const apps = DesktopEntries.applications.values ?? []
                if (apps.length > 0) {
                    Qt.callLater(dockWindow._rebuild)
                    _bootRebuild.restart()
                }
            }
        }

        QtObject {
            property bool desktopReady: DesktopEntries.ready ?? false
            onDesktopReadyChanged: {
                if (DesktopEntries.ready) {
                    Qt.callLater(dockWindow._rebuild)
                    _bootRebuild.restart()
                }
            }
        }

        Connections {
            target: Hyprland.toplevels
            function onValuesChanged() {
                _delayedRebuild.restart()
            }
        }

        // إعادة البناء فقط عند فتح أو إغلاق أو نقل نافذة، دون إهدار الموارد عند activewindow/windowtitle
        Connections {
            target: Hyprland
            function onRawEvent(event) {
                if (event.name === "openwindow" ||
                    event.name === "closewindow" ||
                    event.name === "movewindow") {
                    Qt.callLater(() => {
                        Hyprland.refreshToplevels()
                        _delayedRebuild.restart()
                    })
                }
            }
        }

        Connections {
            target: DockPinnedStore
            function onPinnedAppsChanged() {
                if (dockWindow._dragFromIndex >= 0) return
                Qt.callLater(dockWindow._rebuild)
            }
        }

        // باقي الإعدادات مربوطة تفاعلياً مباشرة دون الحاجة لإعادة بناء القائمة
        Connections {
            target: SettingsManager
            function onDockShowRunningChanged() { Qt.callLater(dockWindow._rebuild) }
            function onDockAutoHideChanged()    { dockWindow._dockVisible = !SettingsManager.dockAutoHide }
        }

        Component.onCompleted: {
            Hyprland.refreshToplevels()
            const apps = DesktopEntries.applications.values ?? []
            if (DesktopEntries.ready && apps.length > 0) {
                Qt.callLater(_rebuild)
                _bootRebuild.restart()
            } else {
                _bootRebuild.restart()
            }
        }

        // ── دوال المطابقة الذكية ──
        function _match(app, classes): bool {
            if (!app || !classes || !classes.length) return false

            const rawId    = (app.id ?? "").toLowerCase()
            const cleanId  = dockWindow.normalizeClass(rawId)
            const wmClass  = dockWindow.normalizeClass(app.startupClass ?? app.wmClass ?? "")
            const iconName = dockWindow.normalizeClass(app.icon ?? "")
            const appName  = (app.name ?? "").toLowerCase().trim()

            let execBin = ""
            if (app.command && app.command.length > 0) {
                execBin = String(app.command[0] ?? "").split("/").pop().toLowerCase()
            }
            const cleanExec = dockWindow.normalizeClass(execBin)

            const candidates = [rawId, cleanId, wmClass, iconName, cleanExec, execBin, appName].filter(Boolean)

            return classes.some(rawCls => {
                const normCls = dockWindow.normalizeClass(rawCls)
                if (!normCls) return false

                return candidates.some(c => {
                    if (c === rawCls || c === normCls) return true
                    if (normCls.length >= 4 && (c.includes(normCls) || normCls.includes(c))) return true
                    return false
                })
            })
        }

        // مزامنة ذكية لـ ListModel بدون تدمير العناصر القائمة
        function _syncModel(items) {
            const newKeys = new Set(items.map(it => it.uniqueKey))

            // 1. حذف العناصر التي لم تعد موجودة
            for (let i = dockModel.count - 1; i >= 0; --i) {
                if (!newKeys.has(dockModel.get(i).uniqueKey))
                    dockModel.remove(i)
            }

            // 2. إدراج أو تحريك وتحديث الخصائص في مكانها
            for (let i = 0; i < items.length; ++i) {
                const target = items[i]
                let foundIdx = -1
                for (let j = i; j < dockModel.count; ++j) {
                    if (dockModel.get(j).uniqueKey === target.uniqueKey) {
                        foundIdx = j
                        break
                    }
                }

                if (foundIdx === -1) {
                    dockModel.insert(i, target)
                } else {
                    if (foundIdx !== i)
                        dockModel.move(foundIdx, i, 1)

                    const cur = dockModel.get(i)
                    if (cur.isRunning !== target.isRunning)
                        dockModel.setProperty(i, "isRunning", target.isRunning)
                    if (cur.isPinned !== target.isPinned)
                        dockModel.setProperty(i, "isPinned", target.isPinned)
                    if (cur.appName !== target.appName)
                        dockModel.setProperty(i, "appName", target.appName)
                    if (cur.appIcon !== target.appIcon)
                        dockModel.setProperty(i, "appIcon", target.appIcon)
                }
            }
        }

        function _rebuild() {
            const apps = DesktopEntries.applications.values ?? []
            const tops = Hyprland.toplevels.values ?? []

            const classes = []
            const classToplevelMap = ({})

            for (let i = 0; i < tops.length; i++) {
                const top = tops[i]
                const cls = dockWindow.resolveClass(top)
                if (!cls) continue
                const norm = dockWindow.normalizeClass(cls)
                const key = norm || cls
                if (!classes.includes(key)) {
                    classes.push(key)
                    classToplevelMap[key] = top
                }
            }

            let items = []
            const pinned = DockPinnedStore.pinnedApps
            for (let i = 0; i < pinned.length; i++) {
                const id  = pinned[i].appId
                const app = apps.find(a => a && (a.id === id || dockWindow.normalizeClass(a.id) === dockWindow.normalizeClass(id)))
                if (!app) continue
                items.push({
                    uniqueKey: "pinned_" + app.id,
                    appId:     app.id,
                    appName:   app.name ?? "",
                    appIcon:   app.icon ?? "",
                    isPinned:  true,
                    isRunning: SettingsManager.dockShowRunning && _match(app, classes)
                })
            }

            if (SettingsManager.dockShowRunning) {
                const shownIds   = items.map(x => x.appId)
                const shownNorms = items.map(x => dockWindow.normalizeClass(x.appId))

                classes.forEach(cls => {
                    const alreadyPinned = items.some(item => {
                        const pinnedApp = apps.find(a => a && a.id === item.appId)
                        return (pinnedApp && _match(pinnedApp, [cls])) || dockWindow.normalizeClass(item.appId) === cls
                    })
                    if (alreadyPinned) return

                    const override = dockWindow.manualClassOverrides[cls]
                    if (override) {
                        if (shownIds.includes(override.appId)) return
                        shownIds.push(override.appId)
                        items.push({
                            uniqueKey: "override_" + override.appId,
                            appId:     override.appId,
                            appName:   override.appName,
                            appIcon:   override.appIcon,
                            isPinned:  false,
                            isRunning: true
                        })
                        return
                    }

                    const app = apps.find(a => a && _match(a, [cls]))
                    if (app) {
                        if (shownIds.includes(app.id) || shownNorms.includes(dockWindow.normalizeClass(app.id)))
                            return
                        shownIds.push(app.id)
                        shownNorms.push(dockWindow.normalizeClass(app.id))
                        items.push({
                            uniqueKey: "running_" + app.id,
                            appId:     app.id,
                            appName:   app.name ?? "",
                            appIcon:   app.icon ?? "",
                            isPinned:  false,
                            isRunning: true
                        })
                        return
                    }

                    if (shownNorms.includes(cls)) return
                    shownNorms.push(cls)
                    const topRef = classToplevelMap[cls]
                    const fallbackName = topRef?.title || (cls.charAt(0).toUpperCase() + cls.slice(1))
                    items.push({
                        uniqueKey: "running_raw_" + cls,
                        appId:     cls,
                        appName:   fallbackName,
                        appIcon:   cls,
                        isPinned:  false,
                        isRunning: true
                    })
                })
            }

            dockWindow._syncModel(items)
        }

        function isPinned(appId): bool { return DockPinnedStore.isPinned(appId) }
        function togglePin(appId)      { DockPinnedStore.togglePin(appId, appId, "") }

        function _findTargetIndex(fromIndex, dropX): int {
            const delegates = _row.children
            let targetIndex = fromIndex
            let minDist     = Infinity
            for (let i = 0; i < delegates.length; i++) {
                const del = delegates[i]
                if (typeof del.itemIndex === "undefined") continue
                if (!del.isPinned) continue
                const midX = del.x + del.width / 2
                const dist = Math.abs(dropX - midX)
                if (dist < minDist) {
                    minDist     = dist
                    targetIndex = del.itemIndex
                }
            }
            return targetIndex
        }

        function _dragMove(fromIndex, dropX) {
            if (fromIndex < 0) return
            dockWindow._dragTargetIndex = _findTargetIndex(fromIndex, dropX)
        }

        function _reorder(fromIndex, dropX) {
            dockWindow._dragFromIndex   = -1
            dockWindow._dragTargetIndex = -1
            if (fromIndex < 0 || fromIndex >= dockModel.count) return
            const fromItem = dockModel.get(fromIndex)
            if (!fromItem || !fromItem.isPinned) return
            const target = _findTargetIndex(fromIndex, dropX)
            if (target !== fromIndex)
                DockPinnedStore.movePin(fromItem.appId, target)
            else
                Qt.callLater(dockWindow._rebuild)
        }

        function _dragStart(fromIndex) {
            dockWindow._dragFromIndex   = fromIndex
            dockWindow._dragTargetIndex = fromIndex
        }

        function _onPopupStateChanged(isOpen) {
            dockWindow._openPopups = Math.max(0, dockWindow._openPopups + (isOpen ? 1 : -1))
            if (dockWindow._openPopups > 0) {
                _hideTimer.stop()
                dockWindow._dockVisible = true
            } else if (!_bgHover.hovered && SettingsManager.dockAutoHide) {
                _hideTimer.restart()
            }
        }

        // ══════════════════════════════════════════════════════
        Item {
            anchors.fill: parent

            Item {
                id: _fullDockHit
                x:              _bg.x
                width:          _bg.width
                anchors.top:    parent.top
                anchors.bottom: parent.bottom
            }

            // ── كاشف حافة الشاشة (AutoHide) ──
            Item {
                id: _edgeDetector
                visible: SettingsManager.dockAutoHide
                anchors { bottom: parent.bottom; left: parent.left; right: parent.right }
                height: 2
                property bool active: false

                HoverHandler {
                    onHoveredChanged: {
                        if (hovered) {
                            _edgeDetector.active    = true
                            dockWindow._dockVisible = true
                            _hideTimer.stop()
                        }
                    }
                }
            }

            Item {
                id: _bgContainer
                anchors {
                    left:   parent.left
                    right:  parent.right
                    bottom: parent.bottom
                }
                height: _bg.implicitHeight

                transform: Translate {
                    y: dockWindow._dockVisible
                       ? -SettingsManager.dockMargin
                       : _bg.implicitHeight + SettingsManager.dockMargin + 8
                    Behavior on y {
                        NumberAnimation {
                            duration: dockWindow._dockVisible ? 350 : 250
                            easing.type: dockWindow._dockVisible
                                         ? Easing.BezierSpline : Easing.InCubic
                            easing.bezierCurve: dockWindow._springFastSpatial
                        }
                    }
                }

                Rectangle {
                    id: _bg

                    readonly property real _targetWidth: SettingsManager.dockFullWidth
                        ? parent.width
                        : _row.implicitWidth + SettingsManager.dockPadding * 2

                    width: _targetWidth
                    Behavior on width {
                        NumberAnimation {
                            duration: 350
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: dockWindow._springFastSpatial
                        }
                    }

                    x: (parent.width - width) / 2
                    anchors.bottom: parent.bottom

                    implicitHeight: SettingsManager.dockIconSize
                                    + SettingsManager.dockPadding * 2
                                    + dockWindow._labelExtraAnim
                    clip: false

                    radius:       Math.min(SettingsManager.dockRadius, height / 2)
                    color:        Qt.alpha(Theme.m3_surfaceContainerHigh, SettingsManager.dockBgOpacity)
                    border.color: Qt.alpha(Theme.m3_outlineVariant, 0.18)
                    border.width: 1

                    Behavior on color {
                        ColorAnimation {
                            duration: 150
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: dockWindow._springFastEffects
                        }
                    }
                    Behavior on border.color {
                        ColorAnimation {
                            duration: 150
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: dockWindow._springFastEffects
                        }
                    }
                    Behavior on radius {
                        NumberAnimation {
                            duration: 350
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: dockWindow._springFastSpatial
                        }
                    }

                    layer.enabled: true
                    layer.effect: MultiEffect {
                        shadowEnabled:        true
                        shadowColor:          Qt.rgba(0, 0, 0, 0.22)
                        shadowBlur:           1.0
                        shadowVerticalOffset: 6
                    }

                    HoverHandler {
                        id: _bgHover
                        onPointChanged: {
                            if (!hovered) return
                            const mapped       = _bg.mapToItem(_row, point.position.x, point.position.y)
                            dockWindow._mouseX = mapped.x
                            dockWindow._mouseY = mapped.y
                        }
                        onHoveredChanged: {
                            if (hovered) {
                                _hideTimer.stop()
                                _edgeDetector.active    = false
                                dockWindow._dockVisible = true
                            } else {
                                dockWindow._mouseX = -1
                                dockWindow._mouseY = -1
                                if (SettingsManager.dockAutoHide && dockWindow._openPopups <= 0)
                                    _hideTimer.restart()
                            }
                        }
                    }

                    Row {
                        id: _row

                        anchors.verticalCenter: parent.verticalCenter

                        readonly property real _alignTarget: {
                            if (!SettingsManager.dockFullWidth) return 0.5
                            switch (SettingsManager.dockAlignment) {
                                case "left":  return 0.0
                                case "right": return 1.0
                                default:      return 0.5
                            }
                        }

                        property real _alignFactor: _alignTarget

                        Behavior on _alignFactor {
                            enabled: SettingsManager.dockFullWidth
                            NumberAnimation {
                                duration: 350
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: dockWindow._springFastSpatial
                            }
                        }

                        x: SettingsManager.dockPadding
                           + (_bg.width - width - SettingsManager.dockPadding * 2) * _alignFactor

                        spacing: SettingsManager.dockSpacing

                        Repeater {
                            model: dockModel
                            delegate: DockItem {
                                id: dockItemDelegate
                                required property int index

                                itemIndex:  index
                                isVertical: false
                                dragLayer:  _row

                                // ربط مباشر بالإعدادات لحركة ناعمة دون إعادة بناء
                                iconSz:     SettingsManager.dockIconSize
                                showLabel:  SettingsManager.dockShowLabels
                                magnify:    SettingsManager.dockMagnify
                                magnifyScl: SettingsManager.dockMagnifyScale
                                magnifySpd: SettingsManager.dockMagnifySpread
                                bounce:     SettingsManager.dockBounce

                                dockMouseX: dockWindow._mouseX
                                dockMouseY: dockWindow._mouseY

                                dragFromIndex:   dockWindow._dragFromIndex
                                dragTargetIndex: dockWindow._dragTargetIndex

                                isDragTarget: dockWindow._dragFromIndex >= 0
                                    && dockWindow._dragTargetIndex === index
                                    && dockWindow._dragFromIndex   !== index

                                onTogglePin:         dockWindow.togglePin(dockItemDelegate.appId)
                                onDragStarted:       (from)        => dockWindow._dragStart(from)
                                onDragMoved:         (from, dropX) => dockWindow._dragMove(from, dropX)
                                onRequestReorder:    (from, dropX) => dockWindow._reorder(from, dropX)
                                onPopupStateChanged: (isOpen)      => dockWindow._onPopupStateChanged(isOpen)
                            }
                        }

                        Rectangle {
                            visible: SettingsManager.dockShowSep && dockModel.count > 0
                            width:   3
                            height:  SettingsManager.dockIconSize * 0.5
                            radius:  width / 2
                            anchors.verticalCenter: parent.verticalCenter
                            color: Qt.alpha(Theme.m3_outlineVariant, 0.5)
                        }

                        DockTrashBtn {
                            isVertical: false
                            iconSz:     SettingsManager.dockIconSize
                            showLabel:  SettingsManager.dockShowLabels
                            magnify:    SettingsManager.dockMagnify
                            magnifyScl: SettingsManager.dockMagnifyScale
                            magnifySpd: SettingsManager.dockMagnifySpread
                            bounce:     SettingsManager.dockBounce
                            dockMouseX: dockWindow._mouseX
                            dockMouseY: dockWindow._mouseY
                            onPopupStateChanged: (isOpen) => dockWindow._onPopupStateChanged(isOpen)
                        }

                        DockLauncherBtn {
                            isVertical: false
                            iconSz:     SettingsManager.dockIconSize
                            showLabel:  SettingsManager.dockShowLabels
                            magnify:    SettingsManager.dockMagnify
                            magnifyScl: SettingsManager.dockMagnifyScale
                            magnifySpd: SettingsManager.dockMagnifySpread
                            bounce:     SettingsManager.dockBounce
                            dockMouseX: dockWindow._mouseX
                            dockMouseY: dockWindow._mouseY
                        }

                    }
                }
            }
        }
    }
}