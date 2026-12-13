// TaskbarActivityRenderer.qml
// ── عارض نشاط شريط المهام والنوافذ بتصميم Material 3 Expressive ──
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import qs.themes 1.0
import qs.modules
import qs.components.Bar.modules

QtObject {
    id: renderer

    // مساحة رحبة تتناسب مع بطاقات M3 Expressive
    property var expandedSize: Qt.size(520, 550)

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
        const list = Hyprland.toplevels.values.slice()
        for (const tl of list) {
            Hyprland.dispatch(`hl.dsp.window.close({window = "address:${renderer.addrOf(tl)}"})`)
        }
    }

    // ── مضغوط: صف أيقونات مع شارة كبسولية ──
    property Component compact: Component {
        Item {
            id: root
            property var activity: null
            anchors.fill: parent

            readonly property var all: Hyprland.toplevels.values
            readonly property real slotW: 42
            readonly property int maxVisible: Math.max(1, Math.floor((width - 32) / slotW)
                                                       - (all.length > 4 ? 1 : 0))

            readonly property var visibleList: {
                const list = all.slice()
                if (list.length <= maxVisible) return list
                const act = Hyprland.activeToplevel
                let head = list.slice(0, maxVisible)
                if (act && !head.some(t => t.address === act.address))
                    head[head.length - 1] = act
                return head
            }
            readonly property int hiddenCount: Math.max(0, all.length - visibleList.length)

            Row {
                anchors.centerIn: parent
                spacing: 8

                Repeater {
                    model: ScriptModel { values: root.visibleList }

                    delegate: TaskItemDelegate {
                        required property var modelData
                        toplevel:    modelData
                        onActivated: root.activity?.meta?.controls?.markLocalSwitch?.()
                        isActive:    Hyprland.activeToplevel?.address === modelData.address
                        isMinimized: modelData.workspace?.name === "special:minimized"
                        iconName:    renderer.resolveIconName(
                                         modelData.lastIpcObject?.class ?? modelData.appId ?? "")
                    }
                }

                // شارة العداد المخفي (Expressive Pill Badge)
                Rectangle {
                    visible: root.hiddenCount > 0
                    width: Math.max(34, hiddenText.implicitWidth + 18)
                    height: 32
                    radius: 16
                    anchors.verticalCenter: parent.verticalCenter
                    color: Qt.alpha(Theme.m3_primary, 0.16)
                    border.width: 1
                    border.color: Qt.alpha(Theme.m3_primary, 0.3)

                    Behavior on width { SpringAnimation { spring: 6; damping: 0.45 } }

                    Text {
                        id: hiddenText
                        anchors.centerIn: parent
                        text: "+" + root.hiddenCount
                        color: Theme.m3_primary
                        font.pixelSize: 13
                        font.weight: Font.Bold
                    }
                }
            }
        }
    }

    // ── موسّع: قائمة النوافذ بتصميم Material 3 Expressive ──
    property Component expanded: Component {
        Item {
            id: root
            property var activity: null
            anchors.fill: parent

            readonly property var allToplevels: Hyprland.toplevels.values

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 18
                spacing: 14

                // ── 1. ترويسة القائمة (Expressive Header) ──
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
                            icon: "stacks"
                            size: 20
                            color: Theme.m3_primary
                        }
                    }

                    Text {
                        text: "النوافذ النشطة"
                        color: Theme.m3_onSurface
                        font.pixelSize: 19
                        font.weight: Font.Bold
                    }

                    // شارة العدد
                    Rectangle {
                        visible: root.allToplevels.length > 0
                        radius: 13
                        Layout.preferredHeight: 26
                        Layout.preferredWidth: Math.max(26, cnt.implicitWidth + 16)
                        color: Theme.m3_primaryContainer

                        Text {
                            id: cnt
                            anchors.centerIn: parent
                            text: root.allToplevels.length
                            color: Theme.m3_onPrimaryContainer
                            font.pixelSize: 13
                            font.weight: Font.Bold
                        }
                    }

                    Item { Layout.fillWidth: true }

                    // زر إغلاق الكل
                    M3Button {
                        visible: root.allToplevels.length > 1
                        size: "xs"
                        shape: "round"
                        variant: "subtleDanger"
                        icon: "clear_all"
                        iconSize: 17
                        label: qsTr("إغلاق الكل")
                        onClicked: renderer.closeAllWindows()
                    }
                }

                // ── 2. قائمة النوافذ القابلة للتمرير ──
                Flickable {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    visible: root.allToplevels.length > 0
                    clip: true
                    contentWidth: width
                    contentHeight: listCol.implicitHeight
                    boundsBehavior: Flickable.DragAndOvershootBounds

                    ColumnLayout {
                        id: listCol
                        width: parent.width
                        spacing: 10

                        Repeater {
                            model: ScriptModel { values: root.allToplevels }

                            delegate: Rectangle {
                                id: row
                                required property var modelData
                                readonly property bool isActive: Hyprland.activeToplevel?.address === modelData.address
                                readonly property bool isMin: modelData.workspace?.name === "special:minimized"
                                readonly property string appClass: modelData.lastIpcObject?.class ?? modelData.appId ?? ""
                                readonly property string icon: renderer.resolveIconName(appClass)

                                Layout.fillWidth: true
                                implicitHeight: 74

                                // تحول استدارة البطاقة (Expressive Shape Morphing)
                                radius: rowMouse.pressed ? 34 : (isActive ? 30 : 22)

                                // الطبقات اللونية التفاعلية (M3 Tonal Surfaces - تباين أوضح مع الخلفية)
                                color: rowMouse.pressed
                                    ? Qt.alpha(Theme.m3_primaryContainer, 0.65)
                                    : (isActive
                                        ? Qt.alpha(Theme.m3_primaryContainer, 0.42)
                                        : (rowMouse.containsMouse
                                            ? Theme.m3_surfaceContainerHighest
                                            : Theme.m3_surfaceContainerHigh))

                                border.width: isActive ? 1.5 : 1
                                border.color: isActive
                                    ? Qt.alpha(Theme.m3_primary, 0.65)
                                    : (rowMouse.containsMouse
                                        ? Qt.alpha(Theme.m3_primary, 0.35)
                                        : Qt.alpha(Theme.m3_outlineVariant, 0.22))

                                scale: rowMouse.pressed ? 0.96 : (rowMouse.containsMouse ? 1.01 : 1.0)

                                Behavior on radius { SpringAnimation { spring: 6; damping: 0.45 } }
                                Behavior on scale { SpringAnimation { spring: 8; damping: 0.45 } }
                                Behavior on color { ColorAnimation { duration: 180 } }
                                Behavior on border.color { ColorAnimation { duration: 180 } }

                                MouseArea {
                                    id: rowMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        root.activity?.meta?.controls?.markLocalSwitch?.()
                                        const addr = renderer.addrOf(row.modelData)
                                        if (row.isMin)
                                            Hyprland.dispatch(`hl.dsp.window.move({ workspace = "e+0", follow = true, window = "address:${addr}" })`)
                                        else
                                            Hyprland.dispatch(`hl.dsp.focus({window = "address:${addr}"})`)
                                    }
                                }

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 14
                                    anchors.rightMargin: 12
                                    spacing: 14

                                    // ── حاوية الأيقونة (Expressive Squircle Container) ──
                                    Rectangle {
                                        Layout.preferredWidth: 48
                                        Layout.preferredHeight: 48
                                        radius: row.isActive ? 24 : (rowMouse.containsMouse ? 20 : 16)
                                        color: row.isActive
                                            ? Theme.m3_primaryContainer
                                            : Qt.alpha(Theme.m3_onSurface, 0.07)
                                        scale: rowMouse.containsMouse ? 1.06 : 1.0

                                        Behavior on radius { SpringAnimation { spring: 6; damping: 0.45 } }
                                        Behavior on scale { SpringAnimation { spring: 7; damping: 0.4 } }
                                        Behavior on color { ColorAnimation { duration: 180 } }

                                        Image {
                                            id: ic
                                            anchors.centerIn: parent
                                            width: 30
                                            height: 30
                                            opacity: row.isMin ? 0.55 : 1.0
                                            source: row.icon !== "" ? "image://icon/" + row.icon : ""
                                            sourceSize: Qt.size(32, 32)
                                            mipmap: true
                                            onStatusChanged: if (status === Image.Error && row.icon !== "")
                                                source = "file:///usr/share/icons/Papirus/48x48/apps/" + row.icon + ".svg"
                                        }

                                        // الحرف البديل عند عدم توفر الأيقونة
                                        Text {
                                            anchors.centerIn: parent
                                            visible: ic.status !== Image.Ready
                                            text: (row.modelData.title ?? "?").charAt(0).toUpperCase()
                                            color: row.isActive ? Theme.m3_onPrimaryContainer : Theme.m3_primary
                                            font.pixelSize: 18
                                            font.bold: true
                                        }

                                        // مؤشر مضيء للنافذة النشطة
                                        Rectangle {
                                            visible: row.isActive
                                            anchors.bottom: parent.bottom
                                            anchors.right: parent.right
                                            anchors.bottomMargin: -2
                                            anchors.rightMargin: -2
                                            width: 14
                                            height: 14
                                            radius: 7
                                            color: Theme.m3_primary
                                            border.width: 2
                                            border.color: Theme.m3_surface
                                        }
                                    }

                                    // ── النصوص وشارات الحالة ──
                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 5

                                        Text {
                                            Layout.fillWidth: true
                                            text: row.modelData.title ?? "بدون عنوان"
                                            color: Theme.m3_onSurface
                                            font.pixelSize: 14
                                            font.weight: row.isActive ? Font.Bold : Font.DemiBold
                                            elide: Text.ElideRight
                                        }

                                        RowLayout {
                                            Layout.fillWidth: true
                                            spacing: 6

                                            // شارة مساحة العمل (Tonal Pill Chip)
                                            Rectangle {
                                                height: 22
                                                radius: 11
                                                Layout.preferredWidth: wsChipRow.implicitWidth + 14
                                                color: row.isActive
                                                    ? Qt.alpha(Theme.m3_primary, 0.2)
                                                    : Qt.alpha(Theme.m3_onSurface, 0.08)

                                                RowLayout {
                                                    id: wsChipRow
                                                    anchors.centerIn: parent
                                                    spacing: 4

                                                    MaterialSymbol {
                                                        icon: row.isMin ? "minimize" : "space_dashboard"
                                                        size: 13
                                                        color: row.isActive ? Theme.m3_primary : Theme.m3_onSurfaceVariant
                                                    }

                                                    Text {
                                                        text: row.isMin
                                                            ? "مصغّرة"
                                                            : "مساحة " + (row.modelData.workspace?.name ?? "1")
                                                        color: row.isActive ? Theme.m3_primary : Theme.m3_onSurfaceVariant
                                                        font.pixelSize: 11
                                                        font.weight: row.isActive ? Font.DemiBold : Font.Medium
                                                    }
                                                }
                                            }

                                            // شارة "نشط الآن"
                                            Rectangle {
                                                visible: row.isActive
                                                height: 22
                                                radius: 11
                                                Layout.preferredWidth: activeTxt.implicitWidth + 14
                                                color: Theme.m3_primary

                                                Text {
                                                    id: activeTxt
                                                    anchors.centerIn: parent
                                                    text: "نشط"
                                                    color: Theme.m3_onPrimary
                                                    font.pixelSize: 10
                                                    font.weight: Font.Bold
                                                }
                                            }

                                            // اسم الكلاس المختصر
                                            Text {
                                                Layout.fillWidth: true
                                                visible: row.appClass !== ""
                                                text: "• " + row.appClass
                                                color: Qt.alpha(Theme.m3_onSurface, 0.45)
                                                font.pixelSize: 11
                                                elide: Text.ElideRight
                                            }
                                        }
                                    }

                                    // ── أزرار الإجراءات السريعة (تصغير/استعادة + إغلاق) ──
                                    RowLayout {
                                        spacing: 6

                                        M3Button {
                                            Layout.preferredWidth: 34
                                            Layout.preferredHeight: 34
                                            shape: "round"
                                            variant: "subtle"
                                            icon: row.isMin ? "open_in_full" : "minimize"
                                            iconSize: 16
                                            active: row.isMin
                                            tooltip: row.isMin ? qsTr("استعادة") : qsTr("تصغير")
                                            onClicked: {
                                                const addr = renderer.addrOf(row.modelData)
                                                if (row.isMin)
                                                    Hyprland.dispatch(`hl.dsp.window.move({ workspace = "e+0", follow = true, window = "address:${addr}" })`)
                                                else
                                                    Hyprland.dispatch(`hl.dsp.window.move({ workspace = "special:minimized", follow = false, window = "address:${addr}" })`)
                                            }
                                        }

                                        M3Button {
                                            Layout.preferredWidth: 36
                                            Layout.preferredHeight: 36
                                            shape: "round"
                                            variant: "subtleDanger"
                                            icon: "close"
                                            iconSize: 17
                                            tooltip: qsTr("إغلاق")
                                            onClicked: Hyprland.dispatch(
                                                `hl.dsp.window.close({window = "address:${renderer.addrOf(row.modelData)}"})`)
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // ── 3. واجهة عدم وجود نوافذ مفتوحة (Expressive Empty State) ──
                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    visible: root.allToplevels.length === 0

                    ColumnLayout {
                        anchors.centerIn: parent
                        spacing: 12

                        Rectangle {
                            Layout.alignment: Qt.AlignHCenter
                            width: 72
                            height: 72
                            radius: 26
                            color: Qt.alpha(Theme.m3_primary, 0.12)

                            MaterialSymbol {
                                anchors.centerIn: parent
                                icon: "web_asset_off"
                                size: 34
                                color: Theme.m3_primary
                            }
                        }

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: "لا توجد نوافذ مفتوحة"
                            color: Theme.m3_onSurface
                            font.pixelSize: 16
                            font.weight: Font.Bold
                        }

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: "مساحة العمل فارغة وجاهزة لبدء تطبيق جديد"
                            color: Theme.m3_onSurfaceVariant
                            font.pixelSize: 12
                        }
                    }
                }
            }
        }
    }
}