import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.SystemTray
import qs.themes 1.0
import qs.modules
import qs.services

QtObject {
    id: renderer

    // ═════════ الحالة المشتركة ═════════


    function idOf(it) { return it.id || it.title || "" }
    function isAttention(it) { return it.status === Status.NeedsAttention }

    readonly property var hiddenSet: {
        const o = {}
        for (const k of SettingsManager.systemTrayHiddenIds.split("|")) if (k) o[k] = true
        return o
    }
    function isHidden(it) { return hiddenSet[idOf(it)] === true }
    function toggleHidden(it) {
        const id = idOf(it)
        const list = SettingsManager.systemTrayHiddenIds.split("|").filter(k => k)
        const i = list.indexOf(id)
        if (i >= 0) list.splice(i, 1)
        else list.push(id)
        SettingsManager.systemTrayHiddenIds = list.join("|")
    }

    // كل العناصر: التنبيهات أولاً ثم بحسب الاسم
    readonly property var allSorted: {
        const v = SystemTray.items.values
        const arr = []
        for (let i = 0; i < v.length; i++) arr.push(v[i])
        arr.sort((a, b) => {
            const aa = renderer.isAttention(a) ? 0 : 1
            const bb = renderer.isAttention(b) ? 0 : 1
            if (aa !== bb) return aa - bb
            return (a.title || a.id || "").localeCompare(b.title || b.id || "")
        })
        return arr
    }
    readonly property var visibleItems: allSorted.filter(it => !renderer.isHidden(it))
    readonly property int trayCount: visibleItems.length
    readonly property int hiddenCount: allSorted.length - visibleItems.length
    readonly property int attentionCount: visibleItems.filter(it => renderer.isAttention(it)).length
    readonly property int shownCompact: Math.min(4, trayCount)

    property real compactWidth: Math.min(250, 36 + shownCompact * 26 + (trayCount > 4 ? 30 : 0))
    property size expandedSize: Qt.size(380,
        Math.min(460, Math.max(250, 120 + Math.ceil(Math.max(1, trayCount) / 4) * 82)))

    // ═════════ مكوّنات مساعدة ═════════
    component TrayIcon: Item {
        id: ti
        property var trayItem: null
        property real size: 20
        implicitWidth: size
        implicitHeight: size

        Image {
            id: src
            visible: false
            width: ti.size; height: ti.size
            sourceSize: Qt.size(ti.size, ti.size)
            asynchronous: true
            mipmap: true
            smooth: true
            source: (ti.trayItem?.icon ?? "") !== "" ? ti.trayItem.icon : ""
        }
        AdaptiveIcon {
            anchors.centerIn: parent
            size: ti.size
            visible: src.status === Image.Ready
            iconItem: src
        }
        Rectangle {
            anchors.centerIn: parent
            visible: src.status === Image.Error || src.status === Image.Null
            width: ti.size; height: ti.size; radius: ti.size * 0.3
            color: Qt.alpha(Theme.m3_primary, 0.15)
            Text {
                anchors.centerIn: parent
                text: (ti.trayItem?.title ?? "?").charAt(0).toUpperCase()
                font.pixelSize: ti.size * 0.55
                font.weight: Font.Medium
                color: Theme.m3_primary
            }
        }
    }

    component RoundButton: Rectangle {
        id: rb
        property string glyph: ""
        property bool highlighted: false
        signal clicked()
        implicitWidth: 30; implicitHeight: 30; radius: rbMouse.pressed ? 10 : 15
        color: highlighted ? Theme.m3_primary
             : Qt.alpha(Theme.m3_onSurface, rbMouse.containsMouse ? 0.14 : 0.08)
        scale: rbMouse.pressed ? 0.9 : 1
        Behavior on color { ColorAnimation { duration: 150 } }
        Behavior on radius { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
        Behavior on scale { SpringAnimation { spring: 6; damping: 0.3 } }
        Text {
            anchors.centerIn: parent
            text: rb.glyph
            font.pixelSize: 15
            color: rb.highlighted ? Theme.m3_onPrimary : Theme.m3_onSurface
        }
        MouseArea {
            id: rbMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: rb.clicked()
        }
    }

    // ═════════ مضغوط ═════════
    property Component compact: Component {
        Item {
            id: c
            property var activity: null
            anchors.fill: parent

            Rectangle {
                anchors.fill: parent
                radius: height / 2
                visible: renderer.attentionCount > 0
                color: Qt.alpha(Theme.m3_tertiary, 0.18)
                SequentialAnimation on opacity {
                    running: renderer.attentionCount > 0
                    loops: Animation.Infinite
                    NumberAnimation { to: 0.4; duration: 700; easing.type: Easing.InOutSine }
                    NumberAnimation { to: 1.0; duration: 700; easing.type: Easing.InOutSine }
                }
            }

            Row {
                anchors.centerIn: parent
                spacing: 8

                Repeater {
                    model: renderer.shownCompact
                    delegate: Item {
                        id: ci
                        required property int index
                        readonly property var it: renderer.visibleItems[index]
                        width: 18; height: 18
                        anchors.verticalCenter: parent.verticalCenter

                        TrayIcon { anchors.fill: parent; trayItem: ci.it; size: 18 }
                        Rectangle {
                            visible: ci.it ? renderer.isAttention(ci.it) : false
                            width: 7; height: 7; radius: 3.5
                            color: Theme.m3_tertiary
                            anchors.right: parent.right
                            anchors.top: parent.top
                            anchors.margins: -2
                        }
                    }
                }
                Text {
                    visible: renderer.trayCount > 4
                    anchors.verticalCenter: parent.verticalCenter
                    text: "+" + (renderer.trayCount - 4)
                    color: Theme.m3_onSurfaceVariant
                    font.pixelSize: 11
                    font.weight: Font.DemiBold
                }
            }
        }
    }

    // ═════════ حبّة دائرية ═════════
    property Component bead: Component {
        Item {
            id: b
            property var activity: null
            anchors.fill: parent
            readonly property bool alert: renderer.attentionCount > 0

            Rectangle {
                anchors.fill: parent
                radius: width / 2
                color: Qt.alpha(b.alert ? Theme.m3_tertiary : Theme.m3_primary, 0.2)
                Behavior on color { ColorAnimation { duration: 200 } }
            }
            Text {
                anchors.centerIn: parent
                text: b.alert ? String(renderer.attentionCount) : String(renderer.trayCount)
                color: b.alert ? Theme.m3_tertiary : Theme.m3_primary
                font.pixelSize: Math.max(10, b.height * 0.4)
                font.weight: Font.Bold
            }
        }
    }

    // ═════════ موسّع ═════════
    property Component expanded: Component {
        Item {
            id: root
            property var activity: null
            anchors.fill: parent

            property bool editMode: false
            property string hoverTitle: ""
            property string hoverDesc: ""
            property var menuStack: []   // [{handle, title, item}]

            readonly property bool inMenu: menuStack.length > 0
            readonly property var currentHandle:
                inMenu ? menuStack[menuStack.length - 1].handle : null
            readonly property string currentTitle:
                inMenu ? menuStack[menuStack.length - 1].title : ""
            readonly property var menuOwner: inMenu ? menuStack[0].item : null
            readonly property var gridItems: editMode ? renderer.allSorted : renderer.visibleItems

            function itemTitle(it) { return it.tooltipTitle || it.title || it.id || "" }
            function openMenuFor(it) {
                if (!it.hasMenu) return
                menuStack = [{ handle: it.menu, title: root.itemTitle(it), item: it }]
            }
            function pushEntry(entry) {
                menuStack = menuStack.concat([{ handle: entry, title: entry.text, item: menuStack[0].item }])
            }
            function pop() { menuStack = menuStack.slice(0, -1) }
            function closeMenu() { menuStack = [] }

            QsMenuOpener { id: opener; menu: root.currentHandle }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 14
                spacing: 10

                // ── الرأس ──
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    RoundButton {
                        visible: root.inMenu
                        glyph: "󰁍"
                        onClicked: root.pop()
                    }

                    TrayIcon {
                        visible: root.inMenu
                        trayItem: root.menuOwner
                        size: 20
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0
                        Text {
                            Layout.fillWidth: true
                            text: root.inMenu ? root.currentTitle
                                : (root.editMode ? "تخصيص الأيقونات"
                                : (root.hoverTitle !== "" ? root.hoverTitle : "أيقونات النظام"))
                            color: Theme.m3_onSurface
                            font.pixelSize: 14
                            font.weight: Font.DemiBold
                            elide: Text.ElideRight
                        }
                        Text {
                            Layout.fillWidth: true
                            visible: text !== ""
                            text: root.inMenu ? ""
                                : (root.editMode ? "اضغط على أيقونة لإخفائها أو إظهارها"
                                : (root.hoverDesc !== "" ? root.hoverDesc
                                : (renderer.attentionCount > 0
                                    ? renderer.attentionCount + " تحتاج انتباهك"
                                    : (renderer.hiddenCount > 0 ? renderer.hiddenCount + " مخفية" : ""))))
                            color: renderer.attentionCount > 0 && !root.editMode && root.hoverDesc === ""
                                   ? Theme.m3_tertiary : Theme.m3_onSurfaceVariant
                            font.pixelSize: 10
                            elide: Text.ElideRight
                        }
                    }

                    RoundButton {
                        visible: !root.inMenu
                        glyph: root.editMode ? "󰄬" : "󰏫"
                        highlighted: root.editMode
                        onClicked: root.editMode = !root.editMode
                    }
                }

                // ── المحتوى: طبقتان بانتقال انزلاقي ──
                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true

                    // طبقة الشبكة
                    Flickable {
                        id: gridLayer
                        anchors.fill: parent
                        opacity: root.inMenu ? 0 : 1
                        x: root.inMenu ? -30 : 0
                        visible: opacity > 0.01
                        Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                        Behavior on x { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
                        contentHeight: grid.implicitHeight
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds

                        Flow {
                            id: grid
                            width: parent.width
                            spacing: 8

                            Repeater {
                                model: root.gridItems

                                delegate: Item {
                                    id: cell
                                    required property var modelData
                                    required property int index
                                    readonly property bool attn: renderer.isAttention(modelData)
                                    readonly property bool hid: renderer.isHidden(modelData)
                                    width: (grid.width - 24) / 4
                                    height: 74

                                    NumberAnimation on opacity {
                                        from: 0; to: 1
                                        duration: 200 + Math.min(cell.index, 8) * 35
                                        easing.type: Easing.OutCubic
                                    }

                                    Rectangle {
                                        id: card
                                        anchors.fill: parent
                                        radius: ma.pressed ? 14 : 20
                                        color: cell.attn ? Qt.alpha(Theme.m3_tertiary, ma.containsMouse ? 0.24 : 0.16)
                                             : ma.pressed ? Qt.alpha(Theme.m3_primary, 0.20)
                                             : ma.containsMouse ? Qt.alpha(Theme.m3_primary, 0.10)
                                             : Qt.alpha(Theme.m3_onSurface, 0.05)
                                        border.width: cell.attn ? 1.5 : 0
                                        border.color: Theme.m3_tertiary
                                        opacity: cell.hid ? 0.45 : 1
                                        scale: ma.pressed ? 0.92 : 1
                                        Behavior on color { ColorAnimation { duration: 150 } }
                                        Behavior on radius { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                                        Behavior on scale { SpringAnimation { spring: 6; damping: 0.3 } }
                                        Behavior on opacity { NumberAnimation { duration: 150 } }

                                        SequentialAnimation on border.color {
                                            running: cell.attn
                                            loops: Animation.Infinite
                                            ColorAnimation { to: Qt.alpha(Theme.m3_tertiary, 0.25); duration: 800 }
                                            ColorAnimation { to: Theme.m3_tertiary; duration: 800 }
                                        }

                                        ColumnLayout {
                                            anchors.fill: parent
                                            anchors.margins: 6
                                            spacing: 4

                                            TrayIcon {
                                                Layout.alignment: Qt.AlignHCenter
                                                Layout.topMargin: 4
                                                trayItem: cell.modelData
                                                size: 28
                                            }
                                            Text {
                                                Layout.fillWidth: true
                                                horizontalAlignment: Text.AlignHCenter
                                                text: root.itemTitle(cell.modelData)
                                                color: Theme.m3_onSurfaceVariant
                                                font.pixelSize: 10
                                                elide: Text.ElideRight
                                            }
                                        }

                                        // نقطة التنبيه
                                        Rectangle {
                                            visible: cell.attn && !root.editMode
                                            width: 9; height: 9; radius: 4.5
                                            color: Theme.m3_tertiary
                                            anchors.top: parent.top
                                            anchors.right: parent.right
                                            anchors.margins: 7
                                        }
                                    }

                                    // مؤشر الإخفاء في نمط التحرير
                                    Rectangle {
                                        visible: root.editMode
                                        width: 22; height: 22; radius: 11
                                        color: cell.hid ? Qt.alpha(Theme.m3_onSurface, 0.2) : Theme.m3_primary
                                        anchors.top: parent.top
                                        anchors.right: parent.right
                                        anchors.margins: -4
                                        Text {
                                            anchors.centerIn: parent
                                            text: cell.hid ? "󰈉" : "󰈈"
                                            font.pixelSize: 12
                                            color: cell.hid ? Theme.m3_onSurface : Theme.m3_onPrimary
                                        }
                                    }

                                    MouseArea {
                                        id: ma
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton

                                        onContainsMouseChanged: {
                                            if (containsMouse) {
                                                root.hoverTitle = root.itemTitle(cell.modelData)
                                                root.hoverDesc = cell.modelData.tooltipDescription ?? ""
                                            } else {
                                                root.hoverTitle = ""
                                                root.hoverDesc = ""
                                            }
                                        }
                                        onClicked: (mouse) => {
                                            if (root.editMode) {
                                                renderer.toggleHidden(cell.modelData)
                                            } else if (mouse.button === Qt.RightButton) {
                                                root.openMenuFor(cell.modelData)
                                            } else if (mouse.button === Qt.MiddleButton) {
                                                cell.modelData.secondaryActivate()
                                            } else if (cell.modelData.onlyMenu) {
                                                root.openMenuFor(cell.modelData)
                                            } else {
                                                cell.modelData.activate()
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // طبقة القائمة
                    Flickable {
                        id: menuLayer
                        anchors.fill: parent
                        opacity: root.inMenu ? 1 : 0
                        x: root.inMenu ? 0 : 30
                        visible: opacity > 0.01
                        Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                        Behavior on x { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
                        contentHeight: menuCol.implicitHeight
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds

                        Column {
                            id: menuCol
                            width: parent.width
                            spacing: 2

                            Repeater {
                                model: opener.children

                                delegate: Item {
                                    id: entryRoot
                                    required property var modelData
                                    readonly property bool sep: modelData?.isSeparator ?? false
                                    readonly property bool on: modelData?.enabled ?? true
                                    readonly property int bt: modelData?.buttonType ?? 0
                                    readonly property bool checked: (modelData?.checkState ?? Qt.Unchecked) === Qt.Checked

                                    width: menuCol.width
                                    height: sep ? 9 : 38

                                    Rectangle {
                                        visible: entryRoot.sep
                                        anchors.centerIn: parent
                                        width: parent.width - 24
                                        height: 1
                                        color: Qt.alpha(Theme.m3_outlineVariant, 0.5)
                                    }

                                    Rectangle {
                                        visible: !entryRoot.sep
                                        anchors.fill: parent
                                        radius: em.pressed ? 10 : 14
                                        color: em.containsMouse && entryRoot.on
                                               ? Qt.alpha(Theme.m3_primary, 0.12) : "transparent"
                                        Behavior on color { ColorAnimation { duration: 150 } }
                                        Behavior on radius { NumberAnimation { duration: 120 } }

                                        RowLayout {
                                            anchors.fill: parent
                                            anchors.leftMargin: 12
                                            anchors.rightMargin: 12
                                            spacing: 10

                                            // مؤشر الخانة/الخيار
                                            Rectangle {
                                                visible: entryRoot.bt !== QsMenuButtonType.None
                                                Layout.preferredWidth: 18
                                                Layout.preferredHeight: 18
                                                radius: entryRoot.bt === QsMenuButtonType.RadioButton ? 9 : 5
                                                color: entryRoot.checked ? Theme.m3_primary : "transparent"
                                                border.width: entryRoot.checked ? 0 : 1.5
                                                border.color: Qt.alpha(Theme.m3_onSurface, 0.5)
                                                Text {
                                                    visible: entryRoot.checked && entryRoot.bt === QsMenuButtonType.CheckBox
                                                    anchors.centerIn: parent
                                                    text: "󰄬"
                                                    font.pixelSize: 12
                                                    color: Theme.m3_onPrimary
                                                }
                                                Rectangle {
                                                    visible: entryRoot.checked && entryRoot.bt === QsMenuButtonType.RadioButton
                                                    anchors.centerIn: parent
                                                    width: 8; height: 8; radius: 4
                                                    color: Theme.m3_onPrimary
                                                }
                                            }

                                            IconImage {
                                                visible: (entryRoot.modelData?.icon ?? "") !== ""
                                                Layout.preferredWidth: 18
                                                Layout.preferredHeight: 18
                                                source: entryRoot.modelData?.icon ?? ""
                                                mipmap: true
                                            }
                                            Text {
                                                Layout.fillWidth: true
                                                text: entryRoot.modelData?.text ?? ""
                                                color: entryRoot.on ? Theme.m3_onSurface
                                                                    : Qt.alpha(Theme.m3_onSurface, 0.38)
                                                font.pixelSize: 13
                                                elide: Text.ElideRight
                                            }
                                            Text {
                                                visible: entryRoot.modelData?.hasChildren ?? false
                                                text: "›"
                                                color: Qt.alpha(Theme.m3_onSurfaceVariant, 0.6)
                                                font.pixelSize: 18
                                            }
                                        }

                                        MouseArea {
                                            id: em
                                            anchors.fill: parent
                                            hoverEnabled: entryRoot.on
                                            enabled: entryRoot.on
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: {
                                                if (entryRoot.modelData.hasChildren) {
                                                    root.pushEntry(entryRoot.modelData)
                                                } else {
                                                    entryRoot.modelData.triggered()
                                                    root.closeMenu()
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
    }
}