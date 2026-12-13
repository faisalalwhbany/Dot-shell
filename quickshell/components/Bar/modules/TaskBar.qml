// TaskBar.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import Quickshell.Hyprland
import qs.themes 1.0

Item {
    id: taskbarRoot

    implicitWidth:  taskRow.implicitWidth + 24
    implicitHeight: 35

    // يختفي فقط إذا كان العرض صغيراً جداً
    visible: taskRow.implicitWidth > 0
    opacity: taskRow.implicitWidth > 0 ? 1.0 : 0.0
    Behavior on opacity {
        NumberAnimation { duration: 200; easing.type: Easing.OutCubic }
    }
    Behavior on implicitWidth {
        NumberAnimation { duration: 400; easing.type: Easing.OutBack; easing.overshoot: 1.2 }
    }

    function resolveIconName(raw): string {
        if (!raw || raw === "") return ""
        const lower = raw.toLowerCase()
        const reverseDns = lower.match(/^[a-z]+\.[a-z]+\.(.+)$/)
        if (reverseDns) return reverseDns[1].toLowerCase()
        return lower
    }

    // تحديث البيانات عند فتح نافذة جديدة
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "openwindow" || event.name === "windowtitle") {
                Qt.callLater(() => Hyprland.refreshToplevels())
            }
        }
    }

    // ===== الحاوية الرئيسية (الدوك) =====
    Rectangle {
        anchors.fill: parent
        radius:       height / 2
        color:        Qt.alpha(Theme.m3_surfaceContainerLow, 0.92) // شفافية أنيقة
        border.color: Qt.alpha(Theme.m3_outlineVariant, 0.3)
        border.width: 1

        // 3. لمسة إضاءة علوية (Inner Highlight) لتعطي إحساساً راقياً بالعمق
        Rectangle {
            anchors { top: parent.top; left: parent.left; right: parent.right; margins: 1 }
            height: 1
            radius: parent.radius
            color: Qt.alpha(Theme.m3_onSurface, 0.08)
        }

        layer.enabled: true
        layer.effect: MultiEffect {
            shadowEnabled:        true
            shadowBlur:           1.2   // 4. ظل ناعم ومنتشر (Elevation Level 3)
            shadowVerticalOffset: 4
            shadowColor:          Qt.rgba(0, 0, 0, 0.18)
        }
    }

    // 5. حركة ارتدادية (Bouncy) مرنة عند اتساع الشريط أو تقلصه
    Behavior on implicitWidth {
        NumberAnimation { duration: 400; easing.type: Easing.OutBack; easing.overshoot: 1.2 }
    }

    RowLayout {
        id:               taskRow
        anchors.centerIn: parent
        spacing:          6 // 6. تباعد أفضل بين أيقونات التطبيقات لمنع التزاحم

        Repeater {
            model: Hyprland.toplevels
            delegate: TaskItemDelegate {
                required property HyprlandToplevel modelData

                toplevel:    modelData
                isActive:    Hyprland.activeToplevel?.address === modelData.address
                isMinimized: modelData.workspace?.name === "special:minimized"

                Binding on iconName {
                    value: taskbarRoot.resolveIconName(
                               modelData.lastIpcObject?.class
                               ?? modelData.appId
                               ?? ""
                           )
                }
            }
        }
    }
}