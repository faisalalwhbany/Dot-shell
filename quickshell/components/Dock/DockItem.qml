// DockItem.qml
// Lazy DockContextMenu + DockWindowPreview, with safe automatic icon resolution.

import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Widgets
import Quickshell.Hyprland
import Quickshell.Io
import qs.themes 1.0
import qs.services
import qs.modules
import qs.components.Bar.modules

Item {
    id: root

    required property string appId
    required property string appName
    required property string appIcon
    required property bool isPinned
    required property bool isRunning
    required property int itemIndex
    required property bool isVertical

    property real iconSz: 48
    property real dockMouseX: -1
    property real dockMouseY: -1
    property bool magnify: true
    property real magnifyScl: 1.5
    property int magnifySpd: 3
    property bool bounce: true
    property bool showLabel: false
    property bool isDragTarget: false
    property Item dragLayer: root

    property bool _held: false
    property int dragFromIndex: -1
    property int dragTargetIndex: -1
    property real _bounceY: 0
    property url _resolvedIconUrl: ""
    property string _resolvingIconName: ""
    property string _lastIconKey: ""
    property bool _iconResolving: false
    property bool _popupActive: false

    signal togglePin()
    signal dragStarted(int fromIndex)
    signal dragMoved(int fromIndex, real dropPosition)
    signal requestReorder(int fromIndex, real dropPosition)
    signal popupStateChanged(bool isOpen)

    z: root._held ? 100 : (mouseArea.containsMouse ? 10 : 1)

    readonly property real _sz: iconSz > 4 ? iconSz : 48
    readonly property real _iconSz: _sz * 0.82
    readonly property var _toplevelList: Hyprland.toplevels && Hyprland.toplevels.values
                                        ? Hyprland.toplevels.values : []

    readonly property real _labelHeight: 20

    property real _labelProgress: showLabel ? 1 : 0
    Behavior on _labelProgress {
        NumberAnimation { duration: 300; easing.type: Easing.OutCubic }
    }

    implicitWidth: _sz * 1.2
    implicitHeight: _sz + 14 + _labelHeight * _labelProgress

    Behavior on x {
        enabled: !root._held
        NumberAnimation { duration: 280; easing.type: Easing.OutBack; easing.overshoot: 1.7 }
    }
    Behavior on y {
        enabled: !root._held
        NumberAnimation { duration: 280; easing.type: Easing.OutBack; easing.overshoot: 1.7 }
    }

    function stringValue(value) {
        return value === undefined || value === null ? "" : String(value)
    }

    function resolveClass(value) {
        let text = root.stringValue(value).trim().toLowerCase()
        text = text.replace(/\.desktop$/i, "")
        const match = text.match(/^[a-z0-9_-]+\.[a-z0-9_-]+\.(.+)$/)
        if (match) text = match[1]

        if (text === "google-chrome-stable" || text === "chrome") return "google-chrome"
        if (text === "spotify-launcher" || text === "client") return "spotify"
        return text
    }

    function normalizedIconValue(value) {
        const name = root.stringValue(value).trim()
        if (name.length === 0)
            return ""
        if (name.startsWith("file://") || name.startsWith("qrc:/") || name.charAt(0) === "/")
            return name
        if (name.includes("://") || name.includes("/") || name.includes("\\") || name.includes(".."))
            return ""
        return name
    }

    function desktopEntry() {
        const apps = DesktopEntries.applications && DesktopEntries.applications.values
                   ? DesktopEntries.applications.values : []
        const wantedRaw = root.stringValue(root.appId).trim().toLowerCase()
        const wantedClean = root.resolveClass(root.appId)

        for (let i = 0; i < apps.length; ++i) {
            const app = apps[i]
            if (!app) continue
            const entryId = root.stringValue(app.id).trim().toLowerCase()
            const entryClean = root.resolveClass(entryId)
            const wmClass = root.resolveClass(app.startupClass || app.wmClass || "")

            if (entryId === wantedRaw ||
                entryId === wantedRaw + ".desktop" ||
                entryClean === wantedClean ||
                (wmClass !== "" && wmClass === wantedClean)) {
                return app
            }
        }
        return null
    }

    function isAppToplevel(toplevel) {
        if (!toplevel)
            return false
        const wanted = root.resolveClass(root.appId)
        if (wanted.length === 0)
            return false

        const ipc = toplevel.lastIpcObject
        const candidates = [
            ipc && ipc.class ? ipc.class : "",
            ipc && ipc.initialClass ? ipc.initialClass : "",
            toplevel.appId,
            toplevel.wayland && toplevel.wayland.appId ? toplevel.wayland.appId : ""
        ]

        const entry = root._desktopEntry
        const entryWmClass = entry ? root.resolveClass(entry.startupClass || entry.wmClass || "") : ""

        for (let i = 0; i < candidates.length; ++i) {
            const actual = root.resolveClass(candidates[i])
            if (actual.length === 0)
                continue
            if (actual === wanted || (entryWmClass !== "" && actual === entryWmClass))
                return true
            if ((wanted.includes("chrome") && actual.includes("chrome")) ||
                (wanted.includes("spotify") && actual.includes("spotify")))
                return true
        }
        return false
    }

    function resolveIcon() {
        let rawIcon = root.stringValue(root.appIcon).trim()
        if (rawIcon.length === 0 && root._desktopEntry && root._desktopEntry.icon)
            rawIcon = root.stringValue(root._desktopEntry.icon).trim()
        if (rawIcon.length === 0)
            rawIcon = root.resolveClass(root.appId)

        const value = root.normalizedIconValue(rawIcon)
        const iconKey = value + "|" + root.appId
        if (iconKey === root._lastIconKey && root._resolvedIconUrl !== "")
            return
        root._lastIconKey = iconKey

        root._resolvedIconUrl = ""
        root._resolvingIconName = value
        root._iconResolving = false
        if (iconResolver.running)
            iconResolver.running = false

        if (value.length === 0)
            return
        if (value.startsWith("file://") || value.startsWith("qrc:/")) {
            root._resolvedIconUrl = value
            return
        }
        if (value.charAt(0) === "/") {
            root._resolvedIconUrl = "file://" + value
            return
        }

        const tryNames = [value, value.toLowerCase(), root.resolveClass(root.appId)]
        for (let i = 0; i < tryNames.length; ++i) {
            const candidate = tryNames[i]
            if (!candidate) continue
            const qsPath = Quickshell.iconPath(candidate, true)
            if (qsPath && String(qsPath).length > 0) {
                const p = String(qsPath)
                root._resolvedIconUrl = (p.startsWith("file://") || p.startsWith("qrc:/") || p.startsWith("image://"))
                                      ? p : "file://" + p
                return
            }
        }

        root._iconResolving = true
        iconResolver.command = [
            "bash", "-lc",
            "icon_name=\"$1\"; "
            + "find \"$HOME/.local/share/icons\" \"$HOME/.icons\" "
            + "\"$HOME/.local/share/flatpak/exports/share/icons\" "
            + "\"/usr/local/share/icons\" \"/usr/share/icons\" \"/usr/share/pixmaps\" "
            + "\"/var/lib/flatpak/exports/share/icons\" \\( -type f -o -type l \\) "
            + "\\( -iname \"$icon_name.svg\" -o -iname \"$icon_name.png\" -o -iname \"$icon_name.xpm\" \\) "
            + "-print -quit 2>/dev/null",
            "bash", value
        ]
        iconResolver.running = true
    }

    function addressOf(toplevel) {
        const address = root.stringValue(toplevel && toplevel.address)
        return address.length === 0 ? "" : (address.startsWith("0x") ? address : "0x" + address)
    }

    function isMinimizedToplevel(toplevel) {
        return !!toplevel && !!toplevel.workspace && toplevel.workspace.name === "special:minimized"
    }

    readonly property var _desktopEntry: root.desktopEntry()

    readonly property var _matchedToplevels: {
        const matches = []
        for (let i = 0; i < root._toplevelList.length; ++i) {
            if (root.isAppToplevel(root._toplevelList[i]))
                matches.push(root._toplevelList[i])
        }
        return matches
    }
    readonly property var _matchedToplevel: root._matchedToplevels.length > 0 ? root._matchedToplevels[0] : null
    readonly property string _runningAddress: root.addressOf(root._matchedToplevel)
    readonly property bool _isMinimized: root.isMinimizedToplevel(root._matchedToplevel)
    readonly property int _windowCount: root._matchedToplevels.length

    readonly property int _activeToplevelIndex: {
        if (!Hyprland.activeToplevel) return -1
        const activeAddr = Hyprland.activeToplevel.address
        for (let i = 0; i < root._matchedToplevels.length; ++i) {
            if (root._matchedToplevels[i].address === activeAddr)
                return i
        }
        return -1
    }

    readonly property bool _supportsMultiInstance: {
        const app = root._desktopEntry
        if (!app || app.singleMainWindow === true)
            return false
        const actions = app.actions || []
        for (let i = 0; i < actions.length; ++i) {
            const action = actions[i]
            const id = root.stringValue(action.id).toLowerCase()
            const name = root.stringValue(action.name).toLowerCase()
            const exec = root.stringValue(action.execString || action.exec).toLowerCase()
            if (id.includes("new-window") || id.includes("newwindow") || name.includes("new window") || exec.includes("--new-window"))
                return true
        }
        return app.singleMainWindow !== true
    }

    readonly property real _factor: {
        if (!root.magnify || root._held)
            return 1
        const pointer = root.isVertical ? root.dockMouseY : root.dockMouseX
        if (pointer < 0)
            return 1
        const center = root.isVertical ? root.y + root.height / 2 : root.x + root.width / 2
        const limit = root._sz * Math.max(1, root.magnifySpd)
        const distance = Math.abs(pointer - center)
        if (distance >= limit)
            return 1
        const t = 1 - distance / limit
        return 1 + (Math.max(1, root.magnifyScl) - 1) * t * t * (3 - 2 * t)
    }

    readonly property real _liftY: !root.magnify || root._held ? 0 : -(root._factor - 1) * root._iconSz * 0.5

    readonly property real _makeWayOffset: {
        const from = root.dragFromIndex
        const to = root.dragTargetIndex
        if (from < 0 || to < 0 || from === to || root.itemIndex === from)
            return 0
        const step = root.isVertical ? root.height + 8 : root.width + 8
        if (from < to)
            return root.itemIndex > from && root.itemIndex <= to ? -step : 0
        return root.itemIndex >= to && root.itemIndex < from ? step : 0
    }

    function _setPopupActive(active) {
        if (root._popupActive === active) return
        root._popupActive = active
        root.popupStateChanged(active)
    }

    function cycleWindow(step) {
        const list = root._matchedToplevels
        if (list.length === 0) return
        const idx = root._activeToplevelIndex
        const nextIdx = idx < 0 ? 0 : (idx + step + list.length) % list.length
        root.focusToplevel(list[nextIdx])
    }

    function launch() {
        const list = root._matchedToplevels
        if (list.length === 0) {
            if (!root._desktopEntry)
                return
            if (root.bounce)
                bounceAnimation.restart()
            LauncherUsageStore.bump(root.appId)
            root._desktopEntry.execute()
            return
        }

        // عند وجود أكثر من نافذة، التنقل بينها بدلاً من تصغير الأولى
        if (list.length > 1) {
            root.cycleWindow(1)
            return
        }

        const running = list[0]
        const address = root.addressOf(running)
        if (address.length === 0)
            return
        if (root.isMinimizedToplevel(running))
            Hyprland.dispatch(`hl.dsp.window.move({ workspace = "e+0", follow = true, window = "address:${address}" })`)
        else if (Hyprland.activeToplevel && Hyprland.activeToplevel.address === running.address)
            Hyprland.dispatch(`hl.dsp.window.move({ workspace = "special:minimized", follow = false, window = "address:${address}" })`)
        else
            Hyprland.dispatch(`hl.dsp.focus({window = "address:${address}"})`)
    }

    function newWindow() {
        if (!root._desktopEntry)
            return
        if (root.bounce)
            bounceAnimation.restart()
        LauncherUsageStore.bump(root.appId)
        root._desktopEntry.execute()
    }

    function focusToplevel(toplevel) {
        const address = root.addressOf(toplevel)
        if (address.length === 0)
            return
        if (root.isMinimizedToplevel(toplevel))
            Hyprland.dispatch(`hl.dsp.window.move({ workspace = "e+0", follow = true, window = "address:${address}" })`)
        else
            Hyprland.dispatch(`hl.dsp.focus({window = "address:${address}"})`)
    }

    function closeToplevel(toplevel) {
        const address = root.addressOf(toplevel)
        if (address.length > 0)
            Hyprland.dispatch(`hl.dsp.window.close({window = "address:${address}"})`)
    }

    function toggleMinimize() {
        if (root._runningAddress.length === 0)
            return
        if (root._isMinimized)
            Hyprland.dispatch(`hl.dsp.window.move({ workspace = "e+0", follow = true, window = "address:${root._runningAddress}" })`)
        else
            Hyprland.dispatch(`hl.dsp.window.move({ workspace = "special:minimized", follow = false, window = "address:${root._runningAddress}" })`)
    }

    function forceKill() {
        if (root._runningAddress.length > 0)
            Hyprland.dispatch(`hl.dsp.window.kill({window = "address:${root._runningAddress}"})`)
    }

    function copyName() {
        copyProcess.command = ["wl-copy", root.appName]
        copyProcess.running = true
    }

    function dragPosition(mouse) {
        const point = root.mapToItem(root.dragLayer || root, mouse.x, mouse.y)
        return root.isVertical ? point.y : point.x
    }

    function moveGhost(mouse) {
        const point = root.mapToItem(root, mouse.x, mouse.y)
        ghost.x = point.x - ghost.width / 2
        ghost.y = point.y - ghost.height / 2
    }

    function showContextMenu() {
        contextMenuLoader.active = true
        contextMenuLoader.openAfterLoad = true
        if (contextMenuLoader.status === Loader.Ready && contextMenuLoader.item) {
            contextMenuLoader.openAfterLoad = false
            contextMenuLoader.item.pinned = root.isPinned
            contextMenuLoader.item.toggle()
        }
    }

    function showWindowPreview() {
        if (root._matchedToplevels.length === 0)
            return
        previewLoader.active = true
        previewLoader.showAfterLoad = true
        if (previewLoader.status === Loader.Ready && previewLoader.item) {
            previewLoader.showAfterLoad = false
            previewLoader.item.requestShow()
        }
    }

    function hideWindowPreview() {
        previewLoader.showAfterLoad = false
        if (!previewLoader.item)
            return
        previewLoader.item.cancelShow()
        previewLoader.item.requestHide()
    }

    function forceHideWindowPreview() {
        previewLoader.showAfterLoad = false
        if (previewLoader.item)
            previewLoader.item.forceHide()
    }

    Component.onCompleted: root.resolveIcon()
    Component.onDestruction: root._setPopupActive(false)
    onAppIconChanged: root.resolveIcon()
    onAppIdChanged: root.resolveIcon()
    on_DesktopEntryChanged: if (root._resolvedIconUrl === "") root.resolveIcon()

    Process {
        id: iconResolver
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                const path = text.trim()
                root._iconResolving = false
                root._resolvedIconUrl = path.length > 0 ? "file://" + path : ""
            }
        }
        stderr: StdioCollector { onStreamFinished: {} }
    }

    Process {
        id: copyProcess
        command: ["wl-copy", ""]
    }

    SequentialAnimation on _bounceY {
        id: bounceAnimation
        running: false
        NumberAnimation { to: -14; duration: 120; easing.type: Easing.OutQuad }
        NumberAnimation { to: 6;   duration: 100; easing.type: Easing.InQuad }
        NumberAnimation { to: -8;  duration: 90;  easing.type: Easing.OutQuad }
        NumberAnimation { to: 3;   duration: 80;  easing.type: Easing.InQuad }
        NumberAnimation { to: 0;   duration: 70;  easing.type: Easing.OutQuad }
    }

    BarTooltip {
        id: tooltip
        callerItem: root
        text: root.appName
        anchor.edges: Edges.Top
        anchor.gravity: Edges.Top
        anchor.margins.bottom: 5
    }

    Component {
        id: contextMenuComponent
        DockContextMenu {
            callerItem: root
            appId: root.appId
            appName: root.appName
            appIcon: root.appIcon
            pinned: root.isPinned
            isRunning: root._matchedToplevel !== null || root.isRunning
            runningAddress: root._runningAddress
            isMinimized: root._isMinimized
            windowCount: Math.max(root._windowCount, root.isRunning ? 1 : 0)
            supportsMultiInstance: root._supportsMultiInstance
            onIsOpenChanged: root._setPopupActive(isOpen)
            onRequestLaunch: root.launch()
            onRequestClose: root.closeToplevel(root._matchedToplevel)
            onRequestTogglePin: root.togglePin()
            onRequestNewWindow: root.newWindow()
            onRequestMinimize: root.toggleMinimize()
            onRequestCopyName: root.copyName()
            onRequestForceKill: root.forceKill()
        }
    }

    Loader {
        id: contextMenuLoader
        active: false
        asynchronous: true
        sourceComponent: contextMenuComponent
        property bool openAfterLoad: false
        onLoaded: {
            if (item && openAfterLoad) {
                openAfterLoad = false
                item.pinned = root.isPinned
                item.toggle()
            }
        }
    }

    Component {
        id: windowPreviewComponent
        DockWindowPreview {
            callerItem: root
            toplevels: root._matchedToplevels
            appIcon: root.appIcon
            appName: root.appName
            onFocusRequested: function(toplevel) { root.focusToplevel(toplevel) }
            onCloseRequested: function(toplevel) { root.closeToplevel(toplevel) }
        }
    }

    Loader {
        id: previewLoader
        active: false
        asynchronous: true
        sourceComponent: windowPreviewComponent
        property bool showAfterLoad: false
        onLoaded: {
            if (item && showAfterLoad) {
                showAfterLoad = false
                item.requestShow()
            }
        }
    }

    Rectangle {
        id: ghost
        visible: root._held
        z: 999
        width: root._iconSz
        height: root._iconSz
        radius: root._iconSz * 0.22
        color: Qt.alpha(Theme.m3_primaryContainer, 0.95)
        border.color: Qt.alpha(Theme.m3_primary, 0.55)
        border.width: 1
        Behavior on x { NumberAnimation { duration: 16 } }
        Behavior on y { NumberAnimation { duration: 16 } }
        layer.enabled: true
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: Qt.rgba(0, 0, 0, 0.4)
            shadowBlur: 0.9
            shadowVerticalOffset: 6
        }
        Image {
            anchors.centerIn: parent
            width: parent.width * 0.78
            height: width
            source: iconImage.status === Image.Ready ? iconImage.source : ""
            fillMode: Image.PreserveAspectFit
            asynchronous: true
            mipmap: true
            smooth: true
        }
    }

    Rectangle {
        anchors.fill: root
        radius: root._iconSz * 0.24
        color: Qt.alpha(Theme.m3_primary, 0.18)
        border.color: Qt.alpha(Theme.m3_primary, 0.55)
        border.width: 2
        visible: root.isDragTarget
        z: 5
    }

    Item {
        id: visual
        anchors.fill: root
        opacity: root._held ? 0.28 : 1
        scale: root.isDragTarget ? 1.08 : 1
        transform: Translate {
            x: root.isVertical ? 0 : root._makeWayOffset
            y: root._bounceY + (root.isVertical ? root._makeWayOffset : 0)
            Behavior on x { NumberAnimation { duration: 240; easing.type: Easing.OutBack; easing.overshoot: 1.7 } }
            Behavior on y { NumberAnimation { duration: 240; easing.type: Easing.OutBack; easing.overshoot: 1.7 } }
        }
        Behavior on opacity { NumberAnimation { duration: 150 } }
        Behavior on scale { NumberAnimation { duration: 150; easing.type: Easing.OutBack; easing.overshoot: 1.5 } }

        // طبقة التحويم (M3 State Layer)
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 10 + root._liftY - (height - root._iconSz) / 2
            width: root._iconSz * 1.15
            height: root._iconSz * 1.15
            radius: root._iconSz * 0.26
            opacity: (mouseArea.containsMouse && !(contextMenuLoader.item && contextMenuLoader.item.isOpen) && !root._held) ? 1 : 0
            color: Qt.alpha(Theme.m3_onSurface, 0.08)
            Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
            Behavior on y { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
        }

        Image {
            id: iconImage
            visible: false
            width: root._iconSz
            height: root._iconSz
            sourceSize: Qt.size(96, 96)
            source: root._resolvedIconUrl
            fillMode: Image.PreserveAspectFit
            asynchronous: true
            mipmap: true
            smooth: true
            onStatusChanged: {
                if (status === Image.Error)
                    console.warn("[DockItem] Resolved icon could not be loaded:", source)
            }
        }

        AdaptiveIcon {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 10 + root._liftY
            size: root._iconSz
            showBackground: true
            visible: iconImage.status === Image.Ready && root._resolvedIconUrl !== ""
            iconItem: iconImage
            transformOrigin: Item.Bottom
            scale: (mouseArea.containsPress && !root._held) ? root._factor * 0.88 : root._factor
            Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutBack; easing.overshoot: 1.3 } }
            Behavior on y { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
        }

        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 10 + root._liftY
            width: root._iconSz
            height: root._iconSz
            radius: root._iconSz * 0.22
            visible: !root._iconResolving && (root._resolvedIconUrl === "" || iconImage.status === Image.Error)
            color: Qt.alpha(Theme.m3_primaryContainer, 0.85)
            border.color: Qt.alpha(Theme.m3_primary, 0.25)
            border.width: 1
            transformOrigin: Item.Bottom
            scale: (mouseArea.containsPress && !root._held) ? root._factor * 0.88 : root._factor
            Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutBack; easing.overshoot: 1.3 } }
            Behavior on y { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
            Text {
                anchors.centerIn: parent
                text: root.appName.length > 0 ? root.appName.charAt(0).toUpperCase() : "?"
                font.pixelSize: root._iconSz * 0.42
                font.weight: Font.Bold
                color: Theme.m3_onPrimaryContainer
            }
        }

        // مؤشر التشغيل مع إبراز النافذة النشطة فعلياً
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 2 + root._labelHeight * root._labelProgress
            spacing: 3
            Repeater {
                model: Math.min(Math.max(root._windowCount, root.isRunning ? 1 : 0), 4)
                delegate: Rectangle {
                    required property int index
                    readonly property int effectiveCount: Math.max(root._windowCount, root.isRunning ? 1 : 0)
                    readonly property bool isThisActive: root._activeToplevelIndex === index
                                                         || (root._activeToplevelIndex >= 4 && index === 3)
                    width: effectiveCount === 1
                           ? (mouseArea.containsMouse ? 16 : 12)
                           : (isThisActive ? 8 : 4)
                    height: 3
                    radius: 2
                    color: root._isMinimized && effectiveCount === 1
                           ? Qt.alpha(Theme.m3_onSurface, 0.3)
                           : isThisActive
                             ? Theme.m3_primary
                             : Qt.alpha(Theme.m3_onSurfaceVariant, 0.55)
                    Behavior on width { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                    Behavior on color { ColorAnimation { duration: 200 } }
                }
            }
        }

        Text {
            visible: root._labelProgress > 0.01
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 3
            width: root.implicitWidth - 4
            text: root.appName
            font.pixelSize: 10
            font.weight: Font.Medium
            color: Theme.m3_onSurfaceVariant
            elide: Text.ElideRight
            maximumLineCount: 1
            horizontalAlignment: Text.AlignHCenter

            opacity: Math.max(0, (root._labelProgress - 0.35) / 0.65)
            transform: Translate { y: (1 - root._labelProgress) * 6 }
        }
    }

    MouseArea {
        id: mouseArea
        anchors.fill: root
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        onEntered: {
            if (root._matchedToplevels.length > 0)
                root.showWindowPreview()
            else if (root._labelProgress < 0.5)
                tooltip.show()
        }
        onExited: {
            dragTimer.stop()
            tooltip.hide()
            root.hideWindowPreview()
        }
        onPressed: function(mouse) {
            root.forceHideWindowPreview()
            if (mouse.button === Qt.LeftButton && root.isPinned)
                dragTimer.restart()
        }
        onPositionChanged: function(mouse) {
            if (!root._held)
                return
            root.moveGhost(mouse)
            root.dragMoved(root.itemIndex, root.dragPosition(mouse))
        }
        onReleased: function(mouse) {
            dragTimer.stop()
            if (!root._held)
                return
            const position = root.dragPosition(mouse)
            root._held = false
            root.requestReorder(root.itemIndex, position)
        }
        onClicked: function(mouse) {
            if (root._held)
                return
            root.forceHideWindowPreview()
            if (mouse.button === Qt.RightButton) {
                tooltip.hide()
                root.showContextMenu()
            } else if (mouse.button === Qt.MiddleButton) {
                tooltip.hide()
                root.newWindow()
            } else {
                root.launch()
            }
        }
        onWheel: function(wheel) {
            if (root._matchedToplevels.length > 1) {
                root.cycleWindow(wheel.angleDelta.y > 0 ? -1 : 1)
                wheel.accepted = true
            }
        }
    }

    Timer {
        id: dragTimer
        interval: 350
        repeat: false
        onTriggered: {
            root._held = true
            ghost.x = root.width / 2 - ghost.width / 2
            ghost.y = root.height / 2 - ghost.height / 2
            root.dragStarted(root.itemIndex)
        }
    }
}