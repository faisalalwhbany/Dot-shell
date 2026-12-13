// OverviewWidget.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import "./common"
import "./common/widgets"
import qs.services
import qs.themes
import "."

Item {
    id: root

    required property var panelWindow
    readonly property HyprlandMonitor monitor: Hyprland.monitorFor(panelWindow.screen)
    readonly property var toplevels: ToplevelManager.toplevels
    readonly property int workspacesShown: Config.options.overview.rows * Config.options.overview.columns
    readonly property int workspaceGroup: Math.floor((monitor.activeWorkspace?.id - 1) / workspacesShown)
    property bool monitorIsFocused: (Hyprland.focusedMonitor?.name == monitor.name)
    property var windows: HyprlandData.windowList
    property var windowByAddress: HyprlandData.windowByAddress
    property var windowAddresses: HyprlandData.addresses
    property var monitorData: HyprlandData.monitors.find(m => m.id === root.monitor?.id)
    property real scale: Config.options.overview.scale

    property color activeBorderColor: Theme.m3_primary

    property real workspaceImplicitWidth: (monitorData?.transform % 2 === 1) ?
        ((monitor.height / monitor.scale - (monitorData?.reserved?.[0] ?? 0) - (monitorData?.reserved?.[2] ?? 0)) * root.scale) :
        ((monitor.width  / monitor.scale - (monitorData?.reserved?.[0] ?? 0) - (monitorData?.reserved?.[2] ?? 0)) * root.scale)
    property real workspaceImplicitHeight: (monitorData?.transform % 2 === 1) ?
        ((monitor.width  / monitor.scale - (monitorData?.reserved?.[1] ?? 0) - (monitorData?.reserved?.[3] ?? 0)) * root.scale) :
        ((monitor.height / monitor.scale - (monitorData?.reserved?.[1] ?? 0) - (monitorData?.reserved?.[3] ?? 0)) * root.scale)

    property real workspaceNumberMargin: 80
    property real workspaceNumberSize:   250 * monitor.scale
    property int  workspaceZ:            0
    property int  windowZ:               1
    property int  windowDraggingZ:       99999
    property real workspaceSpacing:      12 // زيادة التباعد قليلاً لراحة العين

    property int draggingFromWorkspace:   -1
    property int draggingTargetWorkspace: -1

    property var rowsWithContent: {
        if (!Config.options.overview.hideEmptyRows) return null
        let rows = new Set()
        const firstWorkspace   = root.workspaceGroup * root.workspacesShown + 1
        const lastWorkspace    = (root.workspaceGroup + 1) * root.workspacesShown
        const currentWorkspace = monitor.activeWorkspace?.id ?? 1
        if (currentWorkspace >= firstWorkspace && currentWorkspace <= lastWorkspace)
            rows.add(Math.floor((currentWorkspace - firstWorkspace) / Config.options.overview.columns))
        for (let addr in windowByAddress) {
            const win  = windowByAddress[addr]
            const wsId = win?.workspace?.id
            if (wsId >= firstWorkspace && wsId <= lastWorkspace)
                rows.add(Math.floor((wsId - firstWorkspace) / Config.options.overview.columns))
        }
        return rows
    }

    implicitWidth:  overviewBackground.implicitWidth  + 40
    implicitHeight: overviewBackground.implicitHeight + 40

    property Component            windowComponent: OverviewWindow {}
    property list<OverviewWindow> windowWidgets:   []


    // ── ظل خارجي عميق للوحة بأكملها ────────────────────────────
    Rectangle {
        anchors.fill:    overviewBackground
        anchors.margins: -2
        radius:          overviewBackground.radius + 2
        color:           "transparent"

        layer.enabled: true
        layer.effect: MultiEffect {
            shadowEnabled:          true
            shadowBlur:             1.5 // ظل أنعم وأكثر انتشاراً
            shadowVerticalOffset:   16
            shadowHorizontalOffset: 0
            shadowColor:            Qt.rgba(0, 0, 0, 0.35)
        }
    }


    // ── الخلفية الرئيسية (اللوحة) ──────────────────────────
    Rectangle {
        id: overviewBackground
        property real padding: 16

        anchors.centerIn: parent

        implicitWidth:  workspaceColumnLayout.implicitWidth  + padding * 2
        implicitHeight: workspaceColumnLayout.implicitHeight + padding * 2

        // زوايا منحنية بشكل كبير (M3 Large Component)
        radius: Math.max(24, 20 * root.scale + padding)

        // تدرج لوني يعطي إحساساً بعمق السطح
        gradient: Gradient {
            orientation: Gradient.Vertical
            GradientStop { position: 0.0; color: Qt.alpha(Theme.m3_surfaceContainerHigh, 0.98) }
            GradientStop { position: 1.0; color: Qt.alpha(Theme.m3_surfaceContainer,      0.98) }
        }

        border.width: 1
        border.color: Qt.alpha(Theme.m3_outlineVariant, 0.40)

        // لمسة إضاءة علوية (Inner Highlight)
        Rectangle {
            anchors { top: parent.top; left: parent.left; right: parent.right; margins: 1 }
            height: 1
            radius: parent.radius
            color: Qt.alpha(Theme.m3_onSurface, 0.08)
        }

        // ── شبكة مساحات العمل (Workspaces Grid) ───────────────────────
        ColumnLayout {
            id:               workspaceColumnLayout
            z:                root.workspaceZ
            anchors.centerIn: parent
            spacing:          root.workspaceSpacing

            Repeater {
                model: Config.options.overview.rows
                delegate: RowLayout {
                    id:       row
                    property int rowIndex: index
                    spacing:  root.workspaceSpacing
                    visible:  !Config.options.overview.hideEmptyRows ||
                              (root.rowsWithContent && root.rowsWithContent.has(rowIndex))
                    height:   visible ? implicitHeight : 0

                    Repeater {
                        model: Config.options.overview.columns
                        delegate: Rectangle {
                            id: workspace

                            property int colIndex:       index
                            property int workspaceValue: root.workspaceGroup * workspacesShown
                                                         + rowIndex * Config.options.overview.columns
                                                         + colIndex + 1
                            property bool isActive:      monitor.activeWorkspace?.id === workspaceValue
                            property bool hoveredWhileDragging: false

                            implicitWidth:  root.workspaceImplicitWidth
                            implicitHeight: root.workspaceImplicitHeight

                            // ألوان تتفاعل بقوة أثناء سحب النوافذ إليها
                            color: hoveredWhileDragging
                                   ? Qt.alpha(Theme.m3_primaryContainer, 0.6)
                                   : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.4)

                            radius:       16 * root.scale
                            border.width: hoveredWhileDragging ? 2 : 1
                            border.color: hoveredWhileDragging
                                          ? Theme.m3_primary
                                          : Qt.alpha(Theme.m3_outlineVariant, 0.3)

                            // حركات ارتدادية عند التفاعل
                            scale: hoveredWhileDragging ? 0.98 : 1.0
                            Behavior on scale { NumberAnimation { duration: 250; easing.type: Easing.OutBack } }
                            Behavior on color { ColorAnimation { duration: 200 } }
                            Behavior on border.color { ColorAnimation { duration: 200 } }

                            // رقم مساحة العمل (علامة مائية بالخلفية)
                            Text {
                                anchors.centerIn: parent
                                text:             workspaceValue
                                font.pixelSize:   root.workspaceNumberSize * root.scale
                                font.weight:      Font.Black
                                color:            Qt.alpha(Theme.m3_onSurface, workspace.isActive ? 0.15 : 0.05)
                                Behavior on color { ColorAnimation { duration: 250 } }
                                
                                // حركة تكبير بسيطة للرقم عند تنشيط المساحة
                                scale: workspace.isActive ? 1.05 : 1.0
                                Behavior on scale { NumberAnimation { duration: 400; easing.type: Easing.OutBack } }
                            }

                            MouseArea {
                                anchors.fill:    parent
                                acceptedButtons: Qt.LeftButton
                                cursorShape:     Qt.PointingHandCursor
                                onClicked: {
                                    if (root.draggingTargetWorkspace === -1) {
                                        GlobalStates.overviewOpen = false
                                        //Hyprland.dispatch(`workspace ${workspaceValue}`)
                                         // ✅ صيغة dispatch المحدّثة لهايبرلاند 0.55+
                                        Hyprland.dispatch(`hl.dsp.focus({ workspace = ${workspaceValue} })`)
                                    }
                                }
                            }

                            DropArea {
                                anchors.fill: parent
                                onEntered: {
                                    root.draggingTargetWorkspace = workspaceValue
                                    if (root.draggingFromWorkspace == root.draggingTargetWorkspace) return
                                    hoveredWhileDragging = true
                                }
                                onExited: {
                                    hoveredWhileDragging = false
                                    if (root.draggingTargetWorkspace == workspaceValue)
                                        root.draggingTargetWorkspace = -1
                                }
                            }
                        }
                    }
                }
            }
        }


        // ── طبقة النوافذ (Windows Layer) ─────────────────────────
        Item {
            id: windowSpace
            anchors.centerIn: parent
            implicitWidth:    workspaceColumnLayout.implicitWidth
            implicitHeight:   workspaceColumnLayout.implicitHeight

            Repeater {
                model: ScriptModel {
                    values: {
                        return ToplevelManager.toplevels.values.filter(toplevel => {
                            const address = `0x${toplevel.HyprlandToplevel.address}`
                            const win = windowByAddress[address]
                            return (root.workspaceGroup * root.workspacesShown < win?.workspace?.id
                                    && win?.workspace?.id <= (root.workspaceGroup + 1) * root.workspacesShown)
                        }).sort((a, b) => {
                            const winA = windowByAddress[`0x${a.HyprlandToplevel.address}`]
                            const winB = windowByAddress[`0x${b.HyprlandToplevel.address}`]
                            if (winA?.pinned   !== winB?.pinned)   return winA?.pinned   ? 1 : -1
                            if (winA?.floating !== winB?.floating) return winA?.floating ? 1 : -1
                            return (winB?.focusHistoryID ?? 0) - (winA?.focusHistoryID ?? 0)
                        })
                    }
                }

                delegate: OverviewWindow {
                    id: window
                    required property var modelData
                    required property int index

                    property int monitorId: windowData?.monitor
                    property var monitor:   HyprlandData.monitors.find(m => m.id === monitorId)
                    property var address:   `0x${modelData.HyprlandToplevel.address}`

                    windowData:  windowByAddress[address]
                    toplevel:    modelData
                    monitorData: monitor

                    property real sourceMonitorWidth: (monitor?.transform % 2 === 1) ?
                        (monitor?.height ?? 1920) / (monitor?.scale ?? 1) - (monitor?.reserved?.[0] ?? 0) - (monitor?.reserved?.[2] ?? 0) :
                        (monitor?.width  ?? 1920) / (monitor?.scale ?? 1) - (monitor?.reserved?.[0] ?? 0) - (monitor?.reserved?.[2] ?? 0)
                    property real sourceMonitorHeight: (monitor?.transform % 2 === 1) ?
                        (monitor?.width  ?? 1080) / (monitor?.scale ?? 1) - (monitor?.reserved?.[1] ?? 0) - (monitor?.reserved?.[3] ?? 0) :
                        (monitor?.height ?? 1080) / (monitor?.scale ?? 1) - (monitor?.reserved?.[1] ?? 0) - (monitor?.reserved?.[3] ?? 0)

                    scale: Math.min(
                        root.workspaceImplicitWidth  / sourceMonitorWidth,
                        root.workspaceImplicitHeight / sourceMonitorHeight
                    )

                    availableWorkspaceWidth:  root.workspaceImplicitWidth
                    availableWorkspaceHeight: root.workspaceImplicitHeight
                    widgetMonitorId:          root.monitor.id

                    property bool atInitPosition: (initX == x && initY == y)

                    property int workspaceColIndex: (windowData?.workspace.id - 1) % Config.options.overview.columns
                    property int workspaceRowIndex: Math.floor((windowData?.workspace.id - 1) % root.workspacesShown / Config.options.overview.columns)

                    xOffset: (root.workspaceImplicitWidth  + root.workspaceSpacing) * workspaceColIndex
                    yOffset: (root.workspaceImplicitHeight + root.workspaceSpacing) * workspaceRowIndex

                    Timer {
                        id:       updateWindowPosition
                        interval: Config.options.hacks.arbitraryRaceConditionDelay
                        repeat:   false
                        running:  false
                        onTriggered: {
                            window.x = Math.round(Math.max((windowData?.at[0] - (monitor?.x ?? 0) - (monitorData?.reserved?.[0] ?? 0)) * root.scale, 0) + xOffset)
                            window.y = Math.round(Math.max((windowData?.at[1] - (monitor?.y ?? 0) - (monitorData?.reserved?.[1] ?? 0)) * root.scale, 0) + yOffset)
                        }
                    }

                    z:              atInitPosition ? (root.windowZ + index) : root.windowDraggingZ
                    Drag.hotSpot.x: targetWindowWidth  / 2
                    Drag.hotSpot.y: targetWindowHeight / 2

                    MouseArea {
                        id:           dragArea
                        anchors.fill: parent
                        hoverEnabled: true
                        onEntered:    hovered = true
                        onExited:     hovered = false
                        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                        drag.target:  parent

                        onPressed: mouse => {
                            root.draggingFromWorkspace = windowData?.workspace.id
                            window.pressed        = true
                            window.Drag.active    = true
                            window.Drag.source    = window
                            window.Drag.hotSpot.x = mouse.x
                            window.Drag.hotSpot.y = mouse.y
                        }
                        onReleased: {
                            const targetWorkspace = root.draggingTargetWorkspace
                            window.pressed     = false
                            window.Drag.active = false
                            root.draggingFromWorkspace = -1
                            if (targetWorkspace !== -1 && targetWorkspace !== windowData?.workspace.id) {
                                //Hyprland.dispatch(`movetoworkspacesilent ${targetWorkspace}, address:${window.windowData?.address}`)
                                 // ✅ صيغة dispatch المحدّثة لهايبرلاند 0.55+
                                Hyprland.dispatch(`hl.dsp.window.move({ workspace = ${targetWorkspace}, follow = false, window = "address:${window.windowData?.address}" })`)
                                updateWindowPosition.restart()
                            } else {
                                // عودة مرنة لمكانها الأصلي إذا أُفلتت في مكان خاطئ
                                window.x = window.initX
                                window.y = window.initY
                            }
                        }
                        onClicked: event => {
                            if (!windowData) return
                            if (event.button === Qt.LeftButton) {
                                GlobalStates.overviewOpen = false
                                //Hyprland.dispatch(`focuswindow address:${windowData.address}`)
                                 // ✅ صيغة dispatch المحدّثة لهايبرلاند 0.55+
                                Hyprland.dispatch(`hl.dsp.focus({window = "address:${windowData.address}"})`)
                                event.accepted = true
                            } else if (event.button === Qt.MiddleButton) {
                                //Hyprland.dispatch(`closewindow address:${windowData.address}`)
                                // ✅ صيغة dispatch المحدّثة لهايبرلاند 0.55+
                                Hyprland.dispatch(`hl.dsp.window.close({window = "address:${windowData.address}"})`)
                                event.accepted = true
                            }
                        }

                        StyledToolTip {
                            extraVisibleCondition:       false
                            alternativeVisibleCondition: dragArea.containsMouse && !window.Drag.active
                            text: `${windowData?.title ?? "Unknown"}\n[${windowData?.class ?? "unknown"}] ${windowData?.xwayland ? "[XWayland] " : ""}`
                        }
                    }
                }
            }


            // ── مؤشر الـ workspace النشط (يطفو فوق المساحة المحددة) ─────────
            Rectangle {
                id: focusedWorkspaceIndicator

                property int activeWorkspaceInGroup:  monitor.activeWorkspace?.id - (root.workspaceGroup * root.workspacesShown)
                property int activeWorkspaceRowIndex: Math.floor((activeWorkspaceInGroup - 1) / Config.options.overview.columns)
                property int activeWorkspaceColIndex: (activeWorkspaceInGroup - 1) % Config.options.overview.columns

                x: (root.workspaceImplicitWidth  + root.workspaceSpacing) * activeWorkspaceColIndex
                y: (root.workspaceImplicitHeight + root.workspaceSpacing) * activeWorkspaceRowIndex
                z: root.windowZ

                width:  root.workspaceImplicitWidth
                height: root.workspaceImplicitHeight

                color:        "transparent"
                radius:       16 * root.scale
                border.width: 3
                border.color: Theme.m3_primary

                // انزلاق حريري عند التنقل بين المساحات
                Behavior on x { NumberAnimation { duration: 350; easing.type: Easing.OutQuint } }
                Behavior on y { NumberAnimation { duration: 350; easing.type: Easing.OutQuint } }

                // توهج داخلي
                Rectangle {
                    anchors.fill:    parent
                    anchors.margins: 0
                    radius:          parent.radius
                    color:           Qt.alpha(Theme.m3_primary, 0.08)
                }

                // توهج خارجي لمزيد من البروز
                layer.enabled: true
                layer.effect: MultiEffect {
                    shadowEnabled:          true
                    shadowBlur:             1.2
                    shadowVerticalOffset:   0
                    shadowHorizontalOffset: 0
                    shadowColor:            Qt.alpha(Theme.m3_primary, 0.5)
                }
            }
        }
    }
}