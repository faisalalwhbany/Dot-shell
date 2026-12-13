// Workspaces.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Hyprland
import qs.themes 1.0

Item {
    id: workspacesRoot

    property int maxWorkspaces: 5

    // تم إضافة هوامش مريحة للعين
    implicitWidth: workspacesRow.implicitWidth + 16
    implicitHeight: 36 // أنحف قليلاً لمظهر أكثر أناقة

    Behavior on implicitWidth {
        NumberAnimation { duration: 400; easing.type: Easing.OutQuint }
    }

    // خريطة مشتركة للحفاظ على الأداء
    readonly property var wsMap: {
        const map = {}
        const vals = Hyprland.workspaces.values
        for (let i = 0; i < vals.length; ++i) {
            map[vals[i].id] = vals[i]
        }
        return map
    }

    readonly property int focusedWsId: {
        const vals = Hyprland.workspaces.values
        for (let i = 0; i < vals.length; ++i) {
            if (vals[i].focused) return vals[i].id
        }
        return 1
    }

    // ===== خلفية الشريط =====
    Rectangle {
        id: bgLayer
        anchors.fill: parent
        radius: height / 2

        color: Qt.alpha(Theme.m3_surfaceContainerLow, 0.85)
        border.color: Qt.alpha(Theme.m3_outlineVariant, 0.4)
        border.width: 1

        layer.enabled: true
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: Qt.rgba(0, 0, 0, 0.12)
            shadowBlur: 1.0
            shadowVerticalOffset: 3
        }
    }

    Connections {
        target: Hyprland

        function onRawEvent(event) {
            const n = event.name
            switch (n) {
                case "workspace":
                case "moveworkspace":
                case "moveworkspacev2":
                case "activespecial":
                case "focusedmon":
                case "createworkspace":
                case "createworkspacev2":
                case "destroyworkspace":
                case "destroyworkspacev2":
                    Hyprland.refreshWorkspaces()
                    Hyprland.refreshMonitors()
                    break
                case "configreloaded":
                    Hyprland.refreshWorkspaces()
                    Hyprland.refreshMonitors()
                    Hyprland.refreshToplevels()
                    break
            }
        }
    }

    Component.onCompleted: {
        Hyprland.refreshMonitors()
        Hyprland.refreshWorkspaces()
        Hyprland.refreshToplevels()
    }

    RowLayout {
        id: workspacesRow
        anchors.fill: parent
        anchors.margins: 4
        spacing: 4 // مساحة تنفس أفضل بين العناصر

        Repeater {
            model: workspacesRoot.maxWorkspaces

            delegate: Item {
                id: wsItem

                readonly property int wsId: index + 1
                readonly property var wsObject: workspacesRoot.wsMap[wsId] ?? null

                readonly property bool isActive: wsObject?.focused ?? false
                readonly property int windowsCount: wsObject?.toplevels?.values?.length ?? 0
                readonly property bool hasWindows: windowsCount > 0
                readonly property bool isHovered: wsMouseArea.containsMouse

                // عرض ديناميكي لتوسعة العنصر النشط
                Layout.preferredWidth: isActive ? 42 : 28
                Layout.fillHeight: true
                
                Behavior on Layout.preferredWidth {
                    NumberAnimation { duration: 350; easing.type: Easing.OutQuint }
                }

                // ===== طبقة التحويم (Hover State Layer) =====
                // تصميم مستطيل بحواف دائرية بدل الدائرة لمظهر احترافي
                Rectangle {
                    id: stateLayer
                    anchors.fill: parent
                    radius: 8
                    
                    // استخدام onSurface مع شفافية خفيفة جداً كما في M3
                    color: Theme.m3_onSurface 
                    opacity: isHovered ? 0.08 : 0
                    scale: isHovered ? 1.0 : 0.9

                    Behavior on opacity { NumberAnimation { duration: 150 } }
                    Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutBack; easing.overshoot: 1.2 } }
                }

                // ===== المؤشر البصري (Pill) =====
                Rectangle {
                    id: wsPill
                    anchors.centerIn: parent

                    // الارتفاع ثابت (8) والعرض يتغير لخلق تأثير تمدد أنيق
                    width: wsItem.isActive ? 30 : (wsItem.hasWindows ? 16 : 8)
                    height: 8
                    radius: 4

                    color: wsItem.isActive
                        ? Theme.m3_primary
                        : wsItem.hasWindows
                            ? Qt.alpha(Theme.m3_primary, 0.4)
                            : Qt.alpha(Theme.m3_onSurfaceVariant, 0.25)

                    scale: wsMouseArea.containsPress ? 0.8 : 1.0

                    Behavior on width { NumberAnimation { duration: 350; easing.type: Easing.OutQuint } }
                    Behavior on color { ColorAnimation { duration: 200 } }
                    Behavior on scale { NumberAnimation { duration: 150 } }
                }

                BarTooltip {
                    id: wsTip
                    callerItem: wsItem
                    showDelay: 300 // زيادة بسيطة لمنع الوميض المزعج عند المرور السريع
                    text: wsItem.isActive ? `مساحة ${wsItem.wsId} · نشطة`
                         : wsItem.hasWindows ? `مساحة ${wsItem.wsId} · ${wsItem.windowsCount} نافذة`
                         : `مساحة ${wsItem.wsId} · فارغة`
                }

                MouseArea {
                    id: wsMouseArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor

                    onContainsMouseChanged: {
                        if (containsMouse) wsTip.show()
                        else               wsTip.hide()
                    }

                    onClicked: {
                        Hyprland.dispatch(`hl.dsp.focus({ workspace = ${wsItem.wsId} })`)
                    }

                    onWheel: (wheel) => {
                        const currentWs = workspacesRoot.focusedWsId

                        if (wheel.angleDelta.y > 0 && currentWs > 1) {
                            Hyprland.dispatch(`hl.dsp.focus({workspace = ${currentWs - 1}})`)
                        } else if (wheel.angleDelta.y < 0 && currentWs < workspacesRoot.maxWorkspaces) {
                            Hyprland.dispatch(`hl.dsp.focus({workspace = ${currentWs + 1}})`)
                        }
                    }
                }
            }
        }
    }
}