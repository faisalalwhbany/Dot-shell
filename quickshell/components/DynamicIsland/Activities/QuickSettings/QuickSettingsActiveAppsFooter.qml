// QuickSettingsActiveAppsFooter.qml
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import qs.themes 1.0
import qs.modules
import qs.components.controlcenter

Rectangle {
    id: activeAppsFooter

    property var qsRoot: null

    Layout.fillWidth: true
    Layout.preferredHeight: 52
    radius: 26
    enabled: (qsRoot?.activeMenu ?? "") === ""
    visible: Hyprland.toplevels.values.length > 0
    color: footerMouse.pressed
        ? Theme.m3_surfaceContainerHighest
        : (footerMouse.containsMouse ? Theme.m3_surfaceContainerHigh : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.7))

    scale: footerMouse.pressed ? 0.98 : 1.0
    Behavior on color { ColorAnimation { duration: 150 } }
    Behavior on scale { SpringAnimation { spring: 8; damping: 0.4 } }

    readonly property var allToplevels: Hyprland.toplevels.values
    readonly property int maxIcons: 5
    readonly property var visibleToplevels: {
        const list = allToplevels.slice()
        if (list.length <= maxIcons) return list
        const act = Hyprland.activeToplevel
        let head = list.slice(0, maxIcons)
        if (act && !head.some(t => t.address === act.address))
            head[head.length - 1] = act
        return head
    }

    function resolveIconName(raw) {
        if (!raw || raw === "") return ""
        const lower = raw.toLowerCase()
        const m = lower.match(/^[a-z]+\.[a-z]+\.(.+)$/)
        return m ? m[1].toLowerCase() : lower
    }

    function addrOf(tl) {
        const a = tl.address ?? ""
        return a.startsWith("0x") ? a : "0x" + a
    }

    MouseArea {
        id: footerMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: activeAppsFooter.qsRoot?.openMenu("activeApps")
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 18
        anchors.rightMargin: 10
        spacing: 10

        // السهم في أقصى اليسار (<)
        MaterialSymbol {
            icon: "chevron_left"
            size: 20
            color: Qt.alpha(Theme.m3_onSurface, 0.75)
        }

        Item { Layout.fillWidth: true }

        // نص عدد النوافذ النشطة
        Text {
            text: activeAppsFooter.allToplevels.length + " نوافذ"
            color: Theme.m3_onSurface
            font.pixelSize: 14
            font.weight: Font.Medium
        }

        // صف أيقونات التطبيقات النشطة داخل دوائر
        Row {
            spacing: 6
            Layout.alignment: Qt.AlignVCenter

            Repeater {
                model: ScriptModel { values: activeAppsFooter.visibleToplevels }

                delegate: Rectangle {
                    id: appBadge
                    required property var modelData
                    readonly property bool isActive: Hyprland.activeToplevel?.address === modelData.address
                    readonly property bool isMin: modelData.workspace?.name === "special:minimized"
                    readonly property string iconName: activeAppsFooter.resolveIconName(
                        modelData.lastIpcObject?.class ?? modelData.appId ?? "")

                    width: 36
                    height: 36
                    radius: 18
                    color: isActive
                        ? Qt.alpha(Theme.m3_primary, 0.22)
                        : Qt.alpha(Theme.m3_onSurface, 0.08)
                    border.width: isActive ? 1.5 : 0
                    border.color: Theme.m3_primary
                    scale: badgeMouse.pressed ? 0.88 : (badgeMouse.containsMouse ? 1.08 : 1.0)

                    Behavior on scale { SpringAnimation { spring: 8; damping: 0.4 } }
                    Behavior on color { ColorAnimation { duration: 150 } }

                    Image {
                        id: badgeIcon
                        anchors.centerIn: parent
                        width: 22
                        height: 22
                        opacity: appBadge.isMin ? 0.5 : 1.0
                        source: appBadge.iconName !== "" ? "image://icon/" + appBadge.iconName : ""
                        sourceSize: Qt.size(22, 22)
                        mipmap: true
                        onStatusChanged: if (status === Image.Error && appBadge.iconName !== "")
                            source = "file:///usr/share/icons/Papirus/48x48/apps/" + appBadge.iconName + ".svg"
                    }

                    // حرف بديل في حال عدم توفر الأيقونة
                    Text {
                        anchors.centerIn: parent
                        visible: badgeIcon.status !== Image.Ready
                        text: (appBadge.modelData.title ?? "?").charAt(0).toUpperCase()
                        color: Theme.m3_primary
                        font.pixelSize: 13
                        font.bold: true
                    }

                    MouseArea {
                        id: badgeMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            activeAppsFooter.qsRoot?.activity?.meta?.controls?.markLocalSwitch?.()
                            const addr = activeAppsFooter.addrOf(appBadge.modelData)
                            if (appBadge.isMin)
                                Hyprland.dispatch(`hl.dsp.window.move({ workspace = "e+0", follow = true, window = "address:${addr}" })`)
                            else
                                Hyprland.dispatch(`hl.dsp.focus({window = "address:${addr}"})`)
                        }
                    }
                }
            }
        }
    }
}