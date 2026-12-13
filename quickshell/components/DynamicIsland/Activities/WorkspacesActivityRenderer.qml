// WorkspacesActivityRenderer.qml
// ── عارض نشاط مساحات العمل بتصميم Material 3 Expressive ──
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import qs.themes 1.0
import qs.modules
import qs.components.Bar.modules


QtObject {
    id: renderer

    // مساحة رحبة تستوعب الترويسة وشبكة بطاقات M3 Expressive
    property var expandedSize: Qt.size(520, 450)

    function maxOf(activity) { return activity?.meta?.maxWorkspaces ?? 5 }

    function wsFor(id) {
        const vals = Hyprland.workspaces.values
        for (let i = 0; i < vals.length; ++i)
            if (vals[i].id === id) return vals[i]
        return null
    }

    function focusedId() {
        const vals = Hyprland.workspaces.values
        for (let i = 0; i < vals.length; ++i)
            if (vals[i].focused) return vals[i].id
        return 1
    }

    function totalWindowsCount() {
        return Hyprland.toplevels.values.length
    }

    function goTo(id) {
        Hyprland.dispatch(`hl.dsp.focus({ workspace = ${id} })`)
    }

    function moveActiveWindowTo(id) {
        Hyprland.dispatch(`hl.dsp.window.move({ workspace = "${id}", follow = true })`)
    }

    function step(dir, max) {
        const cur = renderer.focusedId()
        const next = cur + dir
        if (next >= 1 && next <= max) renderer.goTo(next)
    }

    function iconOf(tl) {
        const raw = tl.lastIpcObject?.class ?? tl.appId ?? ""
        if (!raw) return ""
        const lower = raw.toLowerCase()
        const m = lower.match(/^[a-z]+\.[a-z]+\.(.+)$/)
        return m ? m[1] : lower
    }

    // ── 1. الوضع المضغوط: مؤشرات كبسولية نابضة (Expressive Morphing Pills) ──
    property Component compact: Component {
        Item {
            id: root
            property var activity: null
            anchors.fill: parent

            readonly property int maxWs: renderer.maxOf(activity)

            Row {
                anchors.centerIn: parent
                spacing: 6

                Repeater {
                    model: root.maxWs

                    delegate: Item {
                        id: wsItem
                        readonly property int wsId: index + 1
                        readonly property var ws: renderer.wsFor(wsId)
                        readonly property bool isActive: ws?.focused ?? false
                        readonly property int winCount: ws?.toplevels?.values?.length ?? 0
                        readonly property bool hasWindows: winCount > 0

                        width: isActive ? 46 : (m.containsMouse ? 28 : 22)
                        height: 32

                        Behavior on width { SpringAnimation { spring: 6.5; damping: 0.45 } }

                        // هالة التفاعل عند التمرير (Hover Halo)
                        Rectangle {
                            anchors.fill: parent
                            radius: 16
                            color: wsItem.isActive ? Theme.m3_primary : Theme.m3_onSurface
                            opacity: m.containsMouse ? 0.12 : 0
                            scale: m.pressed ? 0.88 : 1.0

                            Behavior on opacity { NumberAnimation { duration: 150 } }
                            Behavior on scale { SpringAnimation { spring: 8; damping: 0.4 } }
                        }

                        // الكبسولة الفعلية (Morphing Pill Indicator)
                        Rectangle {
                            id: pillIndicator
                            anchors.centerIn: parent
                            width: wsItem.isActive ? 36 : (m.containsMouse ? 18 : (wsItem.hasWindows ? 12 : 8))
                            height: wsItem.isActive ? 18 : (m.containsMouse ? 14 : (wsItem.hasWindows ? 12 : 8))
                            radius: m.pressed ? 5 : height / 2

                            color: wsItem.isActive
                                ? Theme.m3_primary
                                : (wsItem.hasWindows
                                    ? Qt.alpha(Theme.m3_primary, 0.5)
                                    : Qt.alpha(Theme.m3_onSurfaceVariant, 0.25))

                            scale: m.pressed ? 0.9 : 1.0

                            Behavior on width { SpringAnimation { spring: 6.5; damping: 0.45 } }
                            Behavior on height { SpringAnimation { spring: 6.5; damping: 0.45 } }
                            Behavior on radius { SpringAnimation { spring: 6.5; damping: 0.45 } }
                            Behavior on scale { SpringAnimation { spring: 8; damping: 0.4 } }
                            Behavior on color { ColorAnimation { duration: 200 } }

                            // رقم المساحة داخل الكبسولة النشطة
                            Text {
                                anchors.centerIn: parent
                                visible: wsItem.isActive
                                text: wsItem.wsId
                                color: Theme.m3_onPrimary
                                font.pixelSize: 10
                                font.weight: Font.ExtraBold
                            }
                        }

                        MouseArea {
                            id: m
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: renderer.goTo(wsItem.wsId)
                        }
                    }
                }
            }

            WheelHandler {
                acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                onWheel: (event) => {
                    if (event.angleDelta.y > 0) renderer.step(-1, root.maxWs)
                    else if (event.angleDelta.y < 0) renderer.step(1, root.maxWs)
                }
            }
        }
    }

    // ── 2. الوضع الموسّع: شبكة بطاقات تعبيرية (Expressive Bento Cards) ──
    property Component expanded: Component {
        Item {
            id: root
            property var activity: null
            anchors.fill: parent

            readonly property int maxWs: renderer.maxOf(activity)
            readonly property int curWs: renderer.focusedId()

            // دعم التمرير بعجلة الفأرة داخل النافذة الموسعة أيضاً
            WheelHandler {
                acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                onWheel: (event) => {
                    if (event.angleDelta.y > 0) renderer.step(-1, root.maxWs)
                    else if (event.angleDelta.y < 0) renderer.step(1, root.maxWs)
                }
            }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 18
                spacing: 14

                // ── الترويسة التعبيرية (Expressive Header) ──
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    // أيقونة الترويسة داخل Squircle
                    Rectangle {
                        Layout.preferredWidth: 38
                        Layout.preferredHeight: 38
                        radius: 13
                        color: Qt.alpha(Theme.m3_primary, 0.14)

                        MaterialSymbol {
                            anchors.centerIn: parent
                            icon: "space_dashboard"
                            size: 20
                            filled: true
                            color: Theme.m3_primary
                        }
                    }

                    ColumnLayout {
                        spacing: 1
                        Text {
                            text: "مساحات العمل"
                            color: Theme.m3_onSurface
                            font.pixelSize: 18
                            font.weight: Font.Bold
                        }
                        Text {
                            text: renderer.totalWindowsCount() > 0
                                ? renderer.totalWindowsCount() + " نوافذ موزعة"
                                : "لا توجد نوافذ مفتوحة"
                            color: Theme.m3_onSurfaceVariant
                            font.pixelSize: 11
                        }
                    }

                    Item { Layout.fillWidth: true }

                    // أزرار التنقل السريع (السابق / التالي) مع شارة المساحة الحالية
                    RowLayout {
                        spacing: 6

                        // زر المساحة السابقة
                        Rectangle {
                            Layout.preferredWidth: 30
                            Layout.preferredHeight: 30
                            radius: prevMouse.pressed ? 9 : 15
                            enabled: root.curWs > 1
                            opacity: enabled ? 1.0 : 0.35
                            color: prevMouse.containsMouse ? Theme.m3_surfaceContainerHigh : Theme.m3_surfaceContainer
                            scale: prevMouse.pressed ? 0.88 : 1.0

                            Behavior on radius { SpringAnimation { spring: 6; damping: 0.45 } }
                            Behavior on scale { SpringAnimation { spring: 8; damping: 0.4 } }

                            MaterialSymbol {
                                anchors.centerIn: parent
                                icon: "chevron_right"
                                size: 18
                                color: Theme.m3_onSurface
                            }

                            MouseArea {
                                id: prevMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: renderer.step(-1, root.maxWs)
                            }
                        }

                        // شارة المساحة الحالية
                        Rectangle {
                            radius: 15
                            Layout.preferredHeight: 30
                            Layout.preferredWidth: focusedText.implicitWidth + 20
                            color: Theme.m3_primaryContainer

                            Text {
                                id: focusedText
                                anchors.centerIn: parent
                                text: "مساحة " + root.curWs
                                color: Theme.m3_onPrimaryContainer
                                font.pixelSize: 12
                                font.weight: Font.Bold
                            }
                        }

                        // زر المساحة التالية
                        Rectangle {
                            Layout.preferredWidth: 30
                            Layout.preferredHeight: 30
                            radius: nextMouse.pressed ? 9 : 15
                            enabled: root.curWs < root.maxWs
                            opacity: enabled ? 1.0 : 0.35
                            color: nextMouse.containsMouse ? Theme.m3_surfaceContainerHigh : Theme.m3_surfaceContainer
                            scale: nextMouse.pressed ? 0.88 : 1.0

                            Behavior on radius { SpringAnimation { spring: 6; damping: 0.45 } }
                            Behavior on scale { SpringAnimation { spring: 8; damping: 0.4 } }

                            MaterialSymbol {
                                anchors.centerIn: parent
                                icon: "chevron_left"
                                size: 18
                                color: Theme.m3_onSurface
                            }

                            MouseArea {
                                id: nextMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: renderer.step(1, root.maxWs)
                            }
                        }
                    }
                }

                // ── شبكة بطاقات المساحات (Bento Workspace Grid) ──
                Flow {
                    id: cardsGrid
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 10

                    Repeater {
                        model: root.maxWs

                        delegate: Rectangle {
                            id: card
                            readonly property int wsId: index + 1
                            readonly property var ws: renderer.wsFor(wsId)
                            readonly property bool isActive: ws?.focused ?? false
                            readonly property var wins: ws?.toplevels?.values ?? []
                            readonly property bool hasWins: wins.length > 0
                            readonly property bool canMoveWindowHere: !isActive && Hyprland.activeToplevel !== null

                            // المؤشر فوق البطاقة أو فوق زر النقل (يمنع حلقة الارتعاش)
                            readonly property bool hovered: cm.containsMouse || moveMouse.containsMouse

                            // 3 بطاقات في الصف الواحد
                            width: Math.floor((cardsGrid.width - 20) / 3)
                            height: 112

                            // تحول شكل البطاقة (Expressive Shape Morphing)
                            radius: cm.pressed ? 34 : (isActive ? 30 : (hovered ? 26 : 20))

                            // التدرج اللوني (M3 Tonal Surfaces)
                            color: isActive
                                ? Theme.m3_primaryContainer
                                : (hovered
                                    ? Theme.m3_surfaceContainerHighest
                                    : (hasWins
                                        ? Theme.m3_surfaceContainerHigh
                                        : Theme.m3_surfaceContainer))

                            border.width: isActive ? 2 : (hovered ? 1.5 : 1)
                            border.color: isActive
                                ? Theme.m3_primary
                                : (hovered
                                    ? Qt.alpha(Theme.m3_primary, 0.45)
                                    : Qt.alpha(Theme.m3_outline, 0.15))

                            scale: cm.pressed ? 0.94 : (hovered ? 1.02 : 1.0)

                            Behavior on radius { SpringAnimation { spring: 6; damping: 0.45 } }
                            Behavior on scale { SpringAnimation { spring: 8; damping: 0.4 } }
                            Behavior on color { ColorAnimation { duration: 180 } }
                            Behavior on border.color { ColorAnimation { duration: 180 } }

                            MouseArea {
                                id: cm
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: renderer.goTo(card.wsId)
                            }

                            ColumnLayout {
                                anchors.fill: parent
                                anchors.margins: 12
                                spacing: 6

                                // ── الصف العلوي: شارة رقم المساحة + عداد النوافذ أو زر النقل ──
                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 6

                                    // حاوية رقم المساحة (Squircle Badge)
                                    Rectangle {
                                        Layout.preferredWidth: 32
                                        Layout.preferredHeight: 32
                                        radius: card.isActive ? 16 : 10
                                        color: card.isActive
                                            ? Theme.m3_primary
                                            : (card.hasWins
                                                ? Qt.alpha(Theme.m3_primary, 0.14)
                                                : Qt.alpha(Theme.m3_onSurface, 0.07))

                                        Behavior on radius { SpringAnimation { spring: 6; damping: 0.45 } }
                                        Behavior on color { ColorAnimation { duration: 180 } }

                                        Text {
                                            anchors.centerIn: parent
                                            text: card.wsId
                                            color: card.isActive
                                                ? Theme.m3_onPrimary
                                                : (card.hasWins ? Theme.m3_primary : Theme.m3_onSurfaceVariant)
                                            font.pixelSize: 15
                                            font.weight: Font.ExtraBold
                                        }
                                    }

                                    Item { Layout.fillWidth: true }

                                    // شارة عدد النوافذ (تختفي عند ظهور زر نقل النافذة)
                                    Rectangle {
                                        visible: !(card.hovered && card.canMoveWindowHere)
                                        height: 22
                                        radius: 11
                                        Layout.preferredWidth: countTxt.implicitWidth + 14
                                        color: card.isActive
                                            ? Qt.alpha(Theme.m3_onPrimaryContainer, 0.12)
                                            : Qt.alpha(Theme.m3_onSurface, 0.06)

                                        Text {
                                            id: countTxt
                                            anchors.centerIn: parent
                                            text: card.hasWins ? card.wins.length + " نافذة" : "فارغة"
                                            color: card.isActive
                                                ? Theme.m3_onPrimaryContainer
                                                : Theme.m3_onSurfaceVariant
                                            font.pixelSize: 10
                                            font.weight: card.isActive ? Font.Bold : Font.Medium
                                        }
                                    }

                                    // زر سريع لنقل النافذة النشطة إلى هذه المساحة (يظهر عند التمرير)
                                    Rectangle {
                                        id: moveHereBtn
                                        visible: card.hovered && card.canMoveWindowHere
                                        Layout.preferredWidth: 28
                                        Layout.preferredHeight: 28
                                        radius: moveMouse.pressed ? 8 : 14
                                        color: moveMouse.containsMouse ? Theme.m3_primary : Theme.m3_primaryContainer
                                        scale: moveMouse.pressed ? 0.88 : (moveMouse.containsMouse ? 1.08 : 1.0)

                                        Behavior on scale { SpringAnimation { spring: 8; damping: 0.4 } }
                                        Behavior on color { ColorAnimation { duration: 150 } }

                                        MaterialSymbol {
                                            anchors.centerIn: parent
                                            icon: "move_up"
                                            size: 15
                                            color: moveMouse.containsMouse ? Theme.m3_onPrimary : Theme.m3_onPrimaryContainer
                                        }

                                        MouseArea {
                                            id: moveMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: renderer.moveActiveWindowTo(card.wsId)
                                        }
                                    }
                                }

                                Item { Layout.fillHeight: true }

                                // ── الصف السفلي: أيقونات النوافذ المتراكبة أو حالة المساحة الفارغة ──
                                Item {
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 30

                                    // شريط الأيقونات المتراكبة (Overlapping Avatars)
                                    Row {
                                        visible: card.hasWins
                                        anchors.left: parent.left
                                        anchors.verticalCenter: parent.verticalCenter
                                        spacing: -7

                                        Repeater {
                                            model: card.wins.slice(0, 4)

                                            delegate: Rectangle {
                                                id: avatarBadge
                                                required property var modelData
                                                readonly property string icName: renderer.iconOf(modelData)

                                                width: 28
                                                height: 28
                                                radius: 14
                                                color: card.isActive
                                                    ? Theme.m3_surfaceContainerHighest
                                                    : Theme.m3_surfaceContainerLow
                                                border.color: card.color
                                                border.width: 2

                                                Image {
                                                    id: appIc
                                                    anchors.centerIn: parent
                                                    width: 17
                                                    height: 17
                                                    sourceSize: Qt.size(18, 18)
                                                    mipmap: true
                                                    source: avatarBadge.icName !== ""
                                                        ? "image://icon/" + avatarBadge.icName
                                                        : ""
                                                    onStatusChanged: if (status === Image.Error && avatarBadge.icName !== "")
                                                        source = "file:///usr/share/icons/Papirus/48x48/apps/" + avatarBadge.icName + ".svg"
                                                }

                                                // الحرف البديل عند غياب الأيقونة
                                                Text {
                                                    anchors.centerIn: parent
                                                    visible: appIc.status !== Image.Ready
                                                    text: (avatarBadge.modelData.title ?? "?").charAt(0).toUpperCase()
                                                    color: Theme.m3_primary
                                                    font.pixelSize: 11
                                                    font.weight: Font.Bold
                                                }
                                            }
                                        }

                                        // شارة النوافذ الإضافية (+N)
                                        Rectangle {
                                            visible: card.wins.length > 4
                                            width: 28
                                            height: 28
                                            radius: 14
                                            color: card.isActive
                                                ? Theme.m3_primary
                                                : Theme.m3_secondaryContainer
                                            border.color: card.color
                                            border.width: 2

                                            Text {
                                                anchors.centerIn: parent
                                                text: "+" + (card.wins.length - 4)
                                                color: card.isActive
                                                    ? Theme.m3_onPrimary
                                                    : Theme.m3_onSecondaryContainer
                                                font.pixelSize: 10
                                                font.weight: Font.Bold
                                            }
                                        }
                                    }

                                    // مؤشر أنيق للمساحة الفارغة
                                    RowLayout {
                                        visible: !card.hasWins
                                        anchors.left: parent.left
                                        anchors.verticalCenter: parent.verticalCenter
                                        spacing: 4
                                        opacity: card.isActive ? 0.85 : 0.45

                                        MaterialSymbol {
                                            icon: card.isActive ? "radio_button_checked" : "Horizontal_Rule"
                                            size: 14
                                            color: card.isActive ? Theme.m3_onPrimaryContainer : Theme.m3_onSurfaceVariant
                                        }

                                        Text {
                                            text: card.isActive ? "نشطة الآن" : "جاهزة"
                                            color: card.isActive ? Theme.m3_onPrimaryContainer : Theme.m3_onSurfaceVariant
                                            font.pixelSize: 11
                                            font.weight: Font.Medium
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
