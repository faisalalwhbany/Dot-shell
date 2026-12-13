// HeadsUpNotifications.qml — نافذة إشعارات منبثقة مستقلة عن الجزيرة
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import qs.themes 1.0
import qs.services

PanelWindow {
    id: win

    required property var source          // NotificationActivitySource
    property int maxVisible: 3
    property int displayMs: 5000
    property real topOffset: 56           // أسفل الجزيرة
    property real cardWidth: 380

    screen: ScreenService.primaryMonitorInfo
    color: "transparent"
    visible: toastModel.count > 0

    WlrLayershell.layer: WlrLayershell.Overlay
    WlrLayershell.keyboardFocus: WlrLayershell.None
    WlrLayershell.exclusiveZone: 0
    WlrLayershell.namespace: "heads-up-notifications"

    anchors { top: true }
    margins.top: win.topOffset
    implicitWidth: win.cardWidth + 24
    implicitHeight: 560

    // النقر خارج البطاقات يمرّ للتطبيقات تحتها
    mask: Region { item: stack }

    ListModel { id: toastModel }

    function entryFor(nid) { return win.source.items.find(i => i.id === nid) ?? null }

    function push(entry) {
        if (NotificationService.isSilent) return
        for (let i = 0; i < toastModel.count; ++i)
            if (toastModel.get(i).nid === entry.id) return
        toastModel.insert(0, {
            nid: entry.id,
            appName: entry.appName,
            summary: entry.summary,
            body: entry.body,
            appIcon: entry.raw?.appIcon ?? ""
        })
        while (toastModel.count > win.maxVisible)
            toastModel.remove(toastModel.count - 1)
    }

    function removeToast(nid) {
        for (let i = 0; i < toastModel.count; ++i) {
            if (toastModel.get(i).nid === nid) { toastModel.remove(i); return }
        }
    }

    Connections {
        target: win.source
        function onReceived(entry) { win.push(entry) }
    }

    Column {
        id: stack
        width: win.cardWidth
        anchors.horizontalCenter: parent.horizontalCenter
        y: 0
        spacing: 8

        move: Transition {
            NumberAnimation { properties: "y"; duration: 260; easing.type: Easing.OutCubic }
        }

        Repeater {
            model: toastModel

            delegate: Item {
                id: slot

                required property string nid
                required property string appName
                required property string summary
                required property string body
                required property string appIcon

                width: stack.width
                height: card.height
                opacity: 0

                property bool expanded: false
                property bool leaving: false
                property real offX: 0
                property real offY: -180
                property real exitToX: 0
                property real exitToY: -140

                readonly property bool hovered: hover.hovered

                function actionList() {
                    const a = win.entryFor(slot.nid)?.raw?.actions
                    const out = []
                    if (a) for (let i = 0; i < Math.min(2, a.length); ++i) out.push(a[i])
                    return out
                }

                // إخفاء فقط (يبقى الإشعار في القائمة)
                function hide() {
                    if (slot.leaving) return
                    slot.leaving = true
                    slot.exitToX = slot.offX
                    slot.exitToY = -140
                    exitAnim.start()
                }

                // حذف نهائي
                function deleteNow(dirX) {
                    if (slot.leaving) return
                    slot.leaving = true
                    slot.exitToX = dirX >= 0 ? 520 : -520
                    slot.exitToY = slot.offY
                    win.source.dismissItem(slot.nid)
                    exitAnim.start()
                }

                Component.onCompleted: enterAnim.start()

                ParallelAnimation {
                    id: enterAnim
                    NumberAnimation {
                        target: slot; property: "offY"; to: 0
                        duration: 460; easing.type: Easing.OutBack; easing.overshoot: 0.9
                    }
                    NumberAnimation { target: slot; property: "opacity"; to: 1; duration: 200 }
                }

                SequentialAnimation {
                    id: exitAnim
                    ParallelAnimation {
                        NumberAnimation { target: slot; property: "offX"; to: slot.exitToX; duration: 240; easing.type: Easing.InCubic }
                        NumberAnimation { target: slot; property: "offY"; to: slot.exitToY; duration: 240; easing.type: Easing.InCubic }
                        NumberAnimation { target: slot; property: "opacity"; to: 0; duration: 220 }
                    }
                    ScriptAction { script: win.removeToast(slot.nid) }
                }

                ParallelAnimation {
                    id: snapBack
                    NumberAnimation { target: slot; property: "offX"; to: 0; duration: 320; easing.type: Easing.OutBack }
                    NumberAnimation { target: slot; property: "offY"; to: 0; duration: 320; easing.type: Easing.OutBack }
                }

                // مهلة الإخفاء التلقائي: تتوقف مع التحويم أو التوسيع أو السحب
                Timer {
                    interval: win.displayMs
                    running: !slot.hovered && !slot.expanded && !slot.leaving && !drag.active
                    onTriggered: slot.hide()
                }

                HoverHandler { id: hover }

                Rectangle {
                    id: card
                    width: parent.width
                    height: content.implicitHeight + 28
                    radius: 24
                    color: Qt.alpha(Theme.m3_surfaceContainerHigh, 0.98)
                    border.color: Qt.alpha(Theme.m3_outlineVariant, 0.35)
                    border.width: 1
                    opacity: 1 - Math.min(0.6, Math.abs(slot.offX) / 400)
                    rotation: slot.offX / 40
                    transform: Translate { x: slot.offX; y: slot.offY }

                    Behavior on height { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }

                    layer.enabled: true
                    layer.effect: MultiEffect {
                        shadowEnabled: true
                        shadowBlur: 0.8
                        shadowVerticalOffset: 4
                        shadowColor: Qt.rgba(0, 0, 0, 0.28)
                    }

                    ColumnLayout {
                        id: content
                        anchors.fill: parent
                        anchors.margins: 14
                        spacing: 10

                        // ── الرأس والنص: منطقة النقر للتوسيع ──
                        Item {
                            Layout.fillWidth: true
                            implicitHeight: textCol.implicitHeight

                            MouseArea {
                                anchors.fill: parent
                                onClicked: slot.expanded = !slot.expanded
                            }

                            RowLayout {
                                id: textCol
                                anchors.left: parent.left
                                anchors.right: parent.right
                                spacing: 12

                                Rectangle {
                                    Layout.preferredWidth: 42
                                    Layout.preferredHeight: 42
                                    Layout.alignment: Qt.AlignTop
                                    radius: 14
                                    color: Qt.alpha(Theme.m3_primary, 0.18)
                                    clip: true

                                    Image {
                                        id: appImg
                                        anchors.fill: parent
                                        anchors.margins: 6
                                        source: slot.appIcon !== "" ? "image://icon/" + slot.appIcon : ""
                                        sourceSize: Qt.size(36, 36)
                                        fillMode: Image.PreserveAspectFit
                                        visible: status === Image.Ready
                                    }
                                    Text {
                                        anchors.centerIn: parent
                                        visible: appImg.status !== Image.Ready
                                        text: (slot.appName || "?").charAt(0).toUpperCase()
                                        color: Theme.m3_primary
                                        font.pixelSize: 18
                                        font.bold: true
                                    }
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 3

                                    RowLayout {
                                        Layout.fillWidth: true
                                        Text {
                                            Layout.fillWidth: true
                                            text: slot.appName || "إشعار"
                                            color: Theme.m3_primary
                                            font.pixelSize: 11
                                            font.weight: Font.Medium
                                            elide: Text.ElideRight
                                        }
                                        Text {
                                            text: "الآن"
                                            color: Qt.alpha(Theme.m3_onSurface, 0.45)
                                            font.pixelSize: 10
                                        }
                                    }
                                    Text {
                                        Layout.fillWidth: true
                                        text: slot.summary
                                        color: Theme.m3_onSurface
                                        font.pixelSize: 14
                                        font.weight: Font.DemiBold
                                        wrapMode: Text.WordWrap
                                        maximumLineCount: slot.expanded ? 4 : 1
                                        elide: Text.ElideRight
                                    }
                                    Text {
                                        Layout.fillWidth: true
                                        visible: slot.body !== ""
                                        text: slot.body
                                        color: Qt.alpha(Theme.m3_onSurface, 0.75)
                                        font.pixelSize: 12
                                        lineHeight: 1.3
                                        wrapMode: Text.WordWrap
                                        maximumLineCount: slot.expanded ? 12 : 2
                                        elide: Text.ElideRight
                                    }
                                }
                            }
                        }

                        // ── الإجراءات (عند التوسيع فقط) ──
                        RowLayout {
                            Layout.fillWidth: true
                            visible: slot.expanded
                            spacing: 8

                            Repeater {
                                model: slot.expanded ? slot.actionList() : []
                                delegate: Rectangle {
                                    required property var modelData
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 34
                                    radius: 17
                                    color: actMouse.pressed ? Qt.alpha(Theme.m3_primary, 0.28)
                                                            : Qt.alpha(Theme.m3_primary, 0.14)
                                    Behavior on color { ColorAnimation { duration: 150 } }
                                    Text {
                                        anchors.centerIn: parent
                                        text: parent.modelData.text
                                        color: Theme.m3_primary
                                        font.pixelSize: 12
                                        font.bold: true
                                        elide: Text.ElideRight
                                    }
                                    MouseArea {
                                        id: actMouse
                                        anchors.fill: parent
                                        onClicked: {
                                            parent.modelData.invoke()
                                            slot.hide()
                                        }
                                    }
                                }
                            }

                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 34
                                radius: 17
                                color: delMouse.pressed ? Qt.alpha(Theme.m3_error, 0.25)
                                                        : Qt.alpha(Theme.m3_error, 0.12)
                                Behavior on color { ColorAnimation { duration: 150 } }
                                Text {
                                    anchors.centerIn: parent
                                    text: "حذف"
                                    color: Theme.m3_error
                                    font.pixelSize: 12
                                    font.bold: true
                                }
                                MouseArea {
                                    id: delMouse
                                    anchors.fill: parent
                                    onClicked: slot.deleteNow(1)
                                }
                            }
                        }
                    }

                    // ── السحب: لأعلى = إخفاء، أفقيًا = حذف ──
                    DragHandler {
                        id: drag
                        target: null
                        grabPermissions: PointerHandler.CanTakeOverFromAnything
                        onTranslationChanged: {
                            if (!active) return
                            slot.offX = translation.x
                            slot.offY = Math.min(0, translation.y)
                        }
                        onActiveChanged: {
                            if (active) return
                            if (translation.y < -40) slot.hide()
                            else if (Math.abs(translation.x) > 130) slot.deleteNow(translation.x)
                            else snapBack.start()
                        }
                    }
                }
            }
        }
    }
}