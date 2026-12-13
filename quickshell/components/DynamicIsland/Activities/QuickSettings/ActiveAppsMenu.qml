// ActiveAppsMenu.qml
// ── قائمة النوافذ النشطة بتصميم Material 3 Expressive ──
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import qs.themes 1.0
import qs.modules
import qs.components.controlcenter

Item {
    id: menuRoot

    property var qsRoot: null
    readonly property var allToplevels: Hyprland.toplevels.values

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

    function closeAllWindows() {
        const list = menuRoot.allToplevels.slice()
        for (const tl of list) {
            Hyprland.dispatch(`hl.dsp.window.close({window = "address:${menuRoot.addrOf(tl)}"})`)
        }
        menuRoot.qsRoot?.closeMenu()
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 12

        // ── شريط فرعي علوي: عداد النوافذ + زر إغلاق الكل (M3 Expressive Pill) ──
        RowLayout {
            Layout.fillWidth: true
            visible: menuRoot.allToplevels.length > 0
            spacing: 8

            // شارة عدد التطبيقات النشطة
            Rectangle {
                height: 30
                radius: 15
                Layout.preferredWidth: countRow.implicitWidth + 20
                color: Qt.alpha(Theme.m3_primary, 0.12)

                RowLayout {
                    id: countRow
                    anchors.centerIn: parent
                    spacing: 6

                    MaterialSymbol {
                        icon: "stacks"
                        size: 16
                        color: Theme.m3_primary
                    }

                    Text {
                        text: menuRoot.allToplevels.length + " قيد التشغيل"
                        color: Theme.m3_primary
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                    }
                }
            }

            Item { Layout.fillWidth: true }

            // زر إغلاق جميع النوافذ بتأثير Shape Morphing
            Rectangle {
                id: clearAllBtn
                visible: menuRoot.allToplevels.length > 1
                height: 32
                Layout.preferredWidth: clearAllRow.implicitWidth + 24
                radius: clearAllMouse.pressed ? 10 : 16
                color: clearAllMouse.pressed
                    ? Theme.m3_error
                    : (clearAllMouse.containsMouse ? Theme.m3_errorContainer : Qt.alpha(Theme.m3_onSurface, 0.06))
                scale: clearAllMouse.pressed ? 0.94 : (clearAllMouse.containsMouse ? 1.03 : 1.0)

                Behavior on radius { SpringAnimation { spring: 6; damping: 0.45 } }
                Behavior on scale { SpringAnimation { spring: 8; damping: 0.4 } }
                Behavior on color { ColorAnimation { duration: 150 } }

                RowLayout {
                    id: clearAllRow
                    anchors.centerIn: parent
                    spacing: 6

                    MaterialSymbol {
                        icon: "clear_all"
                        size: 17
                        color: clearAllMouse.pressed
                            ? Theme.m3_onError
                            : (clearAllMouse.containsMouse ? Theme.m3_onErrorContainer : Theme.m3_onSurfaceVariant)
                    }

                    Text {
                        text: "إغلاق الكل"
                        font.pixelSize: 12
                        font.weight: Font.Medium
                        color: clearAllMouse.pressed
                            ? Theme.m3_onError
                            : (clearAllMouse.containsMouse ? Theme.m3_onErrorContainer : Theme.m3_onSurfaceVariant)
                    }
                }

                MouseArea {
                    id: clearAllMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: menuRoot.closeAllWindows()
                }
            }
        }

        // ── قائمة النوافذ القابلة للتمرير ──
        Flickable {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: menuRoot.allToplevels.length > 0
            clip: true
            contentWidth: width
            contentHeight: appsListCol.implicitHeight
            boundsBehavior: Flickable.DragAndOvershootBounds

            ColumnLayout {
                id: appsListCol
                width: parent.width
                spacing: 10

                Repeater {
                    model: ScriptModel { values: menuRoot.allToplevels }

                    delegate: Rectangle {
                        id: appRow
                        required property var modelData
                        required property int index

                        readonly property bool isActive: Hyprland.activeToplevel?.address === modelData.address
                        readonly property bool isMin: modelData.workspace?.name === "special:minimized"
                        readonly property string appClass: modelData.lastIpcObject?.class ?? modelData.appId ?? ""
                        readonly property string icon: menuRoot.resolveIconName(appClass)

                        Layout.fillWidth: true
                        implicitHeight: 74

                        // تحول استدارة البطاقة (Expressive Shape Morphing)
                        radius: appRowMouse.pressed ? 34 : (isActive ? 30 : 22)

                        // تدرج الألوان حسب الحالة (M3 Tonal Surfaces)
                        color: appRowMouse.pressed
                            ? Qt.alpha(Theme.m3_primary, 0.24)
                            : (isActive
                                ? Qt.alpha(Theme.m3_primary, 0.15)
                                : (appRowMouse.containsMouse
                                    ? Theme.m3_surfaceContainerHigh
                                    : Theme.m3_surfaceContainer))

                        border.width: isActive ? 1.5 : (appRowMouse.containsMouse ? 1 : 0)
                        border.color: isActive
                            ? Qt.alpha(Theme.m3_primary, 0.55)
                            : Qt.alpha(Theme.m3_outline, 0.25)

                        scale: appRowMouse.pressed ? 0.96 : (appRowMouse.containsMouse ? 1.01 : 1.0)

                        Behavior on radius { SpringAnimation { spring: 6; damping: 0.45 } }
                        Behavior on scale { SpringAnimation { spring: 8; damping: 0.45 } }
                        Behavior on color { ColorAnimation { duration: 180 } }
                        Behavior on border.color { ColorAnimation { duration: 180 } }

                        MouseArea {
                            id: appRowMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                menuRoot.qsRoot?.activity?.meta?.controls?.markLocalSwitch?.()
                                const addr = menuRoot.addrOf(appRow.modelData)
                                if (appRow.isMin)
                                    Hyprland.dispatch(`hl.dsp.window.move({ workspace = "e+0", follow = true, window = "address:${addr}" })`)
                                else
                                    Hyprland.dispatch(`hl.dsp.focus({window = "address:${addr}"})`)
                                menuRoot.qsRoot?.closeMenu()
                            }
                        }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 14
                            anchors.rightMargin: 14
                            spacing: 14

                            // ── حاوية الأيقونة التعبيرية (Expressive Squircle Container) ──
                            Rectangle {
                                id: iconContainer
                                Layout.preferredWidth: 48
                                Layout.preferredHeight: 48
                                radius: appRow.isActive ? 24 : (appRowMouse.containsMouse ? 20 : 16)
                                color: appRow.isActive
                                    ? Theme.m3_primaryContainer
                                    : Qt.alpha(Theme.m3_onSurface, 0.07)
                                scale: appRowMouse.containsMouse ? 1.06 : 1.0

                                Behavior on radius { SpringAnimation { spring: 6; damping: 0.45 } }
                                Behavior on scale { SpringAnimation { spring: 7; damping: 0.4 } }
                                Behavior on color { ColorAnimation { duration: 180 } }

                                Image {
                                    id: rowIc
                                    anchors.centerIn: parent
                                    width: 30
                                    height: 30
                                    opacity: appRow.isMin ? 0.55 : 1.0
                                    source: appRow.icon !== "" ? "image://icon/" + appRow.icon : ""
                                    sourceSize: Qt.size(32, 32)
                                    mipmap: true
                                    onStatusChanged: if (status === Image.Error && appRow.icon !== "")
                                        source = "file:///usr/share/icons/Papirus/48x48/apps/" + appRow.icon + ".svg"
                                }

                                // الحرف البديل عند غياب الأيقونة
                                Text {
                                    anchors.centerIn: parent
                                    visible: rowIc.status !== Image.Ready
                                    text: (appRow.modelData.title ?? "?").charAt(0).toUpperCase()
                                    color: appRow.isActive ? Theme.m3_onPrimaryContainer : Theme.m3_primary
                                    font.pixelSize: 18
                                    font.bold: true
                                }

                                // نقطة مضيئة للنافذة النشطة حالياً
                                Rectangle {
                                    visible: appRow.isActive
                                    anchors.bottom: parent.bottom
                                    anchors.right: parent.right
                                    anchors.bottomMargin: -2
                                    anchors.rightMargin: -2
                                    width: 14
                                    height: 14
                                    radius: 7
                                    color: Theme.m3_primary
                                    border.width: 2
                                    border.color: Theme.m3_surfaceContainerHighest
                                }
                            }

                            // ── تفاصيل النافذة (العنوان + شارات الحالة) ──
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 5

                                Text {
                                    Layout.fillWidth: true
                                    text: appRow.modelData.title ?? "بدون عنوان"
                                    color: Theme.m3_onSurface
                                    font.pixelSize: 14
                                    font.weight: appRow.isActive ? Font.Bold : Font.DemiBold
                                    elide: Text.ElideRight
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 6

                                    // شارة مساحة العمل أو التصغير (M3 Tonal Chip)
                                    Rectangle {
                                        height: 22
                                        radius: 11
                                        Layout.preferredWidth: wsBadgeRow.implicitWidth + 14
                                        color: appRow.isActive
                                            ? Qt.alpha(Theme.m3_primary, 0.2)
                                            : Qt.alpha(Theme.m3_onSurface, 0.08)

                                        RowLayout {
                                            id: wsBadgeRow
                                            anchors.centerIn: parent
                                            spacing: 4

                                            MaterialSymbol {
                                                icon: appRow.isMin ? "minimize" : "space_dashboard"
                                                size: 13
                                                color: appRow.isActive ? Theme.m3_primary : Theme.m3_onSurfaceVariant
                                            }

                                            Text {
                                                text: appRow.isMin
                                                    ? "مصغّرة"
                                                    : "مساحة " + (appRow.modelData.workspace?.name ?? "1")
                                                color: appRow.isActive ? Theme.m3_primary : Theme.m3_onSurfaceVariant
                                                font.pixelSize: 11
                                                font.weight: appRow.isActive ? Font.DemiBold : Font.Medium
                                            }
                                        }
                                    }

                                    // شارة "نشط الآن"
                                    Rectangle {
                                        visible: appRow.isActive
                                        height: 22
                                        radius: 11
                                        Layout.preferredWidth: activeLabel.implicitWidth + 14
                                        color: Theme.m3_primary

                                        Text {
                                            id: activeLabel
                                            anchors.centerIn: parent
                                            text: "نشط الآن"
                                            color: Theme.m3_onPrimary
                                            font.pixelSize: 10
                                            font.weight: Font.Bold
                                        }
                                    }

                                    // اسم التطبيق المختصر
                                    Text {
                                        Layout.fillWidth: true
                                        visible: appRow.appClass !== ""
                                        text: "• " + appRow.appClass
                                        color: Qt.alpha(Theme.m3_onSurface, 0.45)
                                        font.pixelSize: 11
                                        elide: Text.ElideRight
                                    }
                                }
                            }

                            // ── زر إغلاق النافذة (Expressive Morphing Action Button) ──
                            Rectangle {
                                id: closeBtn
                                Layout.preferredWidth: 38
                                Layout.preferredHeight: 38
                                radius: closeAppMouse.pressed ? 12 : (closeAppMouse.containsMouse ? 14 : 19)

                                color: closeAppMouse.pressed
                                    ? Theme.m3_error
                                    : (closeAppMouse.containsMouse
                                        ? Theme.m3_errorContainer
                                        : Qt.alpha(Theme.m3_onSurface, 0.06))

                                scale: closeAppMouse.pressed ? 0.86 : (closeAppMouse.containsMouse ? 1.08 : 1.0)

                                Behavior on radius { SpringAnimation { spring: 6; damping: 0.45 } }
                                Behavior on scale { SpringAnimation { spring: 8; damping: 0.4 } }
                                Behavior on color { ColorAnimation { duration: 150 } }

                                MaterialSymbol {
                                    anchors.centerIn: parent
                                    icon: "close"
                                    size: 18
                                    iconWeight: closeAppMouse.containsMouse ? 600 : 400
                                    color: closeAppMouse.pressed
                                        ? Theme.m3_onError
                                        : (closeAppMouse.containsMouse
                                            ? Theme.m3_onErrorContainer
                                            : Theme.m3_onSurfaceVariant)
                                }

                                MouseArea {
                                    id: closeAppMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: Hyprland.dispatch(
                                        `hl.dsp.window.close({window = "address:${menuRoot.addrOf(appRow.modelData)}"})`)
                                }
                            }
                        }
                    }
                }
            }
        }

        // ── حالة عدم وجود نوافذ نشطة (M3 Expressive Empty State) ──
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: menuRoot.allToplevels.length === 0

            ColumnLayout {
                anchors.centerIn: parent
                spacing: 12

                Rectangle {
                    Layout.alignment: Qt.AlignHCenter
                    width: 68
                    height: 68
                    radius: 24
                    color: Qt.alpha(Theme.m3_primary, 0.12)

                    MaterialSymbol {
                        anchors.centerIn: parent
                        icon: "web_asset_off"
                        size: 32
                        color: Theme.m3_primary
                    }
                }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: "لا توجد نوافذ نشطة حالياً"
                    color: Theme.m3_onSurface
                    font.pixelSize: 15
                    font.weight: Font.DemiBold
                }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: "جميع التطبيقات مغلقة في مساحة العمل"
                    color: Theme.m3_onSurfaceVariant
                    font.pixelSize: 12
                }
            }
        }
    }
}