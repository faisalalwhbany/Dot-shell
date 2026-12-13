// SecondaryActivityPill.qml
import QtQuick
import QtQuick.Layouts
import qs.themes 1.0
import qs.services
import qs.modules

PillBase {
    id: root

    required property var registry          // ActivityRegistry
    required property var renderers         // ActivityRenderers
    required property var queueController   // QueueController

    readonly property real dismissThreshold: 26

    // ── ضبط وضع الصفّ ──
    property bool sideBySide: SettingsManager.islandSideBySide
    property real rowItemWidth: 200
    property real rowSpacing: 2
    property real rowMaxWidth: 2500
    property real rowHorizontalPadding: 14
    contentPaddingEnabled: true
    horizontalPadding: 12

    property string hoveredItemId: ""

    onRightClicked: {
        const targetId = (root.sideBySide && root.hoveredItemId !== "")
            ? root.hoveredItemId
            : root.queueController.currentId

        //SettingsManager.islandSideBySide = !SettingsManager.islandSideBySide

        if (targetId !== "")
            root.queueController.focus(targetId)
    }

    onTouchLongPressed: {
        console.log("[secondary] toggle side-by-side")
        SettingsManager.islandSideBySide = !SettingsManager.islandSideBySide
    }

    hasContent: queueController.count > 0
    expandedSize: queueController.currentItem
        ? renderers.expandedSizeFor(queueController.currentItem.kind)
        : Qt.size(260, 150)

    compactWidthOverride: {
        if (!root.sideBySide) {
            const k = root.queueController.currentItem
                ? root.queueController.currentItem.kind : null
            return k ? root.renderers.compactWidthFor(k) : 220
        }
        const count = root.queueController.count
        if (count === 0) return 220
        const natural = count * root.rowItemWidth
                      + (count - 1) * root.rowSpacing
                      + root.rowHorizontalPadding
        return Math.min(root.rowMaxWidth, natural)
    }

    compactView: Component {
        Item {
            anchors.fill: parent
            clip: true

            Loader {
                anchors.fill: parent
                sourceComponent: root.sideBySide ? rowCompactContent : queueCompactContent
            }
        }
    }

    // ── وضع الطابور: الكاروسيل الأصلي + التنقل بعجلة الفأرة ──
    Component {
        id: queueCompactContent

        Item {
            id: compactRoot
            anchors.fill: parent
            clip: true

            property real offsetX: 0
            property real offsetY: dismissDrag.active
                ? Math.min(0, dismissDrag.translation.y)
                : 0
            property bool suppressSpring: false
            readonly property real swipeProgress: Math.min(1, Math.abs(offsetX) / Math.max(1, root.width))

            Behavior on offsetX {
                enabled: !peekDrag.active && !compactRoot.suppressSpring
                SpringAnimation { spring: 3.6; damping: 0.42; mass: 0.35 }
            }
            Behavior on offsetY {
                enabled: !dismissDrag.active && !compactRoot.suppressSpring
                SpringAnimation { spring: 3.6; damping: 0.42; mass: 0.35 }
            }

            function slide(dir) {
                if (root.queueController.count <= 1 || carousel.running) return
                suppressSpring = true
                carousel.exitTo = dir < 0 ? -root.width : root.width
                carousel.restart()
            }

            SequentialAnimation {
                id: carousel
                property real exitTo: 0

                NumberAnimation {
                    target: compactRoot; property: "offsetX"
                    to: carousel.exitTo
                    duration: 200
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: root.mEffectsDefault
                }
                ScriptAction {
                    script: {
                        if (carousel.exitTo < 0) root.queueController.next()
                        else root.queueController.prev()
                        compactRoot.offsetX = -carousel.exitTo
                    }
                }
                NumberAnimation {
                    target: compactRoot; property: "offsetX"
                    to: 0
                    duration: 350
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: root.mSpatialFast
                }
                onStopped: compactRoot.suppressSpring = false
            }

            Item {
                id: track
                anchors.fill: parent
                opacity: Math.max(0.15, 1 - Math.abs(compactRoot.offsetY) / 34)
                         * (1 - 0.4 * compactRoot.swipeProgress)
                scale: 1 - 0.08 * compactRoot.swipeProgress
                transform: Translate { x: compactRoot.offsetX; y: compactRoot.offsetY }

                Loader {
                    anchors.fill: parent
                    sourceComponent: root.queueController.currentItem
                        ? root.renderers.compactFor(root.queueController.currentItem.kind)
                        : null
                    onLoaded: if (item) item.activity = Qt.binding(() => root.queueController.currentItem)
                }

                ActivityPeek {
                    x: -parent.width
                    width: parent.width; height: parent.height
                    opacity: Math.min(1, Math.abs(compactRoot.offsetX) / (root.width * 0.35))
                    activity: root.queueController.count > 1
                        ? root.queueController.queue[(root.queueController.currentIndex - 1 + root.queueController.count) % root.queueController.count]
                        : null
                }
                ActivityPeek {
                    x: parent.width
                    width: parent.width; height: parent.height
                    opacity: Math.min(1, Math.abs(compactRoot.offsetX) / (root.width * 0.35))
                    activity: root.queueController.count > 1
                        ? root.queueController.queue[(root.queueController.currentIndex + 1) % root.queueController.count]
                        : null
                }
            }

            // ── مؤشر الصفحات: النقطة النشطة تتحول إلى كبسولة ──
            Row {
                id: pageDots
                visible: root.queueController.count > 1 && root.queueController.count <= 6
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 3
                spacing: 3
                opacity: 1 - compactRoot.swipeProgress * 0.6

                Repeater {
                    model: pageDots.visible ? root.queueController.count : 0

                    Rectangle {
                        required property int index
                        readonly property bool active: index === root.queueController.currentIndex
                        height: 4
                        width: active ? 12 : 4
                        radius: 2
                        color: active ? Theme.m3_primary : Qt.alpha(Theme.m3_onSurface, 0.3)

                        Behavior on width {
                            NumberAnimation {
                                duration: 350
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: root.mSpatialFast
                            }
                        }
                        Behavior on color {
                            ColorAnimation {
                                duration: 200
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: root.mEffectsDefault
                            }
                        }
                    }
                }
            }

            DragHandler {
                id: peekDrag
                target: null
                xAxis.enabled: true
                yAxis.enabled: false
                grabPermissions: PointerHandler.CanTakeOverFromAnything

                property real lastX: 0
                onTranslationChanged: {
                    if (active) {
                        lastX = translation.x
                        compactRoot.offsetX = root.rubberBand(translation.x, root.width)
                    }
                }

                onActiveChanged: {
                    root.isDragging = active || dismissDrag.active
                    if (!active) {
                        const w = root.width
                        const commit = Math.abs(lastX) > w * 0.28 && root.queueController.count > 1
                        if (commit) {
                            compactRoot.suppressSpring = true
                            carousel.exitTo = lastX < 0 ? -w : w
                            carousel.restart()
                        } else {
                            compactRoot.offsetX = 0
                        }
                        lastX = 0
                    }
                }
            }

            DragHandler {
                id: dismissDrag
                target: null
                xAxis.enabled: false
                yAxis.enabled: true
                grabPermissions: PointerHandler.CanTakeOverFromAnything

                property real lastY: 0
                onTranslationChanged: if (active) lastY = translation.y

                onActiveChanged: {
                    root.isDragging = active || peekDrag.active
                    if (!active) {
                        if (lastY < -root.dismissThreshold) {
                            compactRoot.suppressSpring = true
                            root.queueController.dismissCurrent()
                            Qt.callLater(() => compactRoot.suppressSpring = false)
                        }
                        lastY = 0
                    }
                }
            }

            // ── التنقل عبر عجلة الفأرة ──
            WheelHandler {
                target: null
                acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                onWheel: (event) => {
                    const delta = event.angleDelta.y !== 0 ? event.angleDelta.y : event.angleDelta.x
                    if (delta < 0) compactRoot.slide(-1)
                    else if (delta > 0) compactRoot.slide(1)
                }
            }
        }
    }

    // ── وضع الصفّ: كل الأنشطة معاً بجانب بعضها ──
    Component {
        id: rowCompactContent

        Item {
            id: rowRoot
            anchors.fill: parent
            clip: true

            readonly property real maxScroll: Math.max(0, rowLayout.implicitWidth - rowRoot.width)
            property real scrollX: 0

            onMaxScrollChanged: scrollX = Math.max(0, Math.min(scrollX, maxScroll))

            Behavior on scrollX { SpringAnimation { spring: 3.6; damping: 0.5; mass: 0.3 } }

            // مؤشر العنصر الحالي: فهرس متحرك بنابض مستقل
            /*Rectangle {
                id: currentIndicator
                readonly property int idx: Math.max(0, root.queueController.currentIndex)
                property real animIdx: idx
                //Behavior on animIdx { SpringAnimation { spring: 4.2; damping: 0.55; mass: 0.35 } }

                readonly property real travel: Math.min(1, Math.abs(animIdx - idx))
                readonly property real stretch: travel * 14

                x: 3 + animIdx * (root.rowItemWidth + root.rowSpacing) - rowRoot.scrollX - stretch / 2
                y: 3
                width: root.rowItemWidth - 6 + stretch
                height: rowRoot.height - 6
                radius: height / 2
                visible: root.queueController.count > 0
                color: Qt.alpha(Theme.m3_primary, 0.2)
                border.width: 1
                border.color: Qt.alpha(Theme.m3_primary, 0.32)
            }*/

            Row {
                id: rowLayout
                x: -rowRoot.scrollX
                anchors.verticalCenter: parent.verticalCenter
                height: rowRoot.height
                spacing: root.rowSpacing

                Repeater {
                    model: root.queueController.count

                    Item {
                        id: rowItem
                        required property int index
                        width: root.rowItemWidth
                        height: rowLayout.height
                        clip: true

                        readonly property var itemData: root.queueController.queue[index]
                        readonly property string kind: itemData?.kind ?? ""
                        readonly property string itemId: itemData?.id ?? ""

                        readonly property bool isCurrent: itemId !== ""
                            && root.queueController.currentId === itemId
                        readonly property bool isLast: index === root.queueController.count - 1

                        // طبقة الحالة (hover) بحسب M3
                        Rectangle {
                            anchors.fill: parent
                            anchors.margins: 3
                            radius: height / 2
                            color: Theme.m3_onSurface
                            opacity: itemHover.hovered && !rowItem.isCurrent ? 0.08 : 0
                            Behavior on opacity {
                                NumberAnimation {
                                    duration: 150
                                    easing.type: Easing.BezierSpline
                                    easing.bezierCurve: root.mEffectsFast
                                }
                            }
                        }

                        Loader {
                            anchors.fill: parent
                            anchors.margins: 6
                            sourceComponent: rowItem.kind !== ""
                                ? root.renderers.compactFor(rowItem.kind)
                                : null
                            onLoaded: {
                                if (item) item.activity = Qt.binding(() => rowItem.itemData)
                            }
                        }

                        // الفاصل يختفي بجوار العنصر الحالي لأن المؤشر يحيط به
                        Rectangle {
                            visible: !rowItem.isLast
                            opacity: (rowItem.isCurrent
                                      || rowItem.index === root.queueController.currentIndex - 1) ? 0 : 1
                            anchors.right: parent.right
                            anchors.top: parent.top
                            anchors.bottom: parent.bottom
                            anchors.topMargin: 10
                            anchors.bottomMargin: 10
                            width: 1
                            color: Qt.alpha(Theme.m3_outline, 0.18)
                            Behavior on opacity {
                                NumberAnimation {
                                    duration: 200
                                    easing.type: Easing.BezierSpline
                                    easing.bezierCurve: root.mEffectsDefault
                                }
                            }
                        }

                        // التركيز عبر hover فقط — بلا TapHandler لتجنّب التنازع مع PillBase.
                        // داخل Repeater في rowCompactContent (بدلاً من HoverHandler القديم)
                        HoverHandler {
                            id: itemHover
                            enabled: !root.isExpanded && !root.isDragging
                            onHoveredChanged: {
                                if (hovered) {
                                    root.hoveredItemId = rowItem.itemId
                                } else if (root.hoveredItemId === rowItem.itemId) {
                                    root.hoveredItemId = ""
                                }
                            }
                        }

                        PointHandler {
                            id: itemPressPoint
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            onActiveChanged: {
                                if (active && rowItem.itemId !== "") {
                                    root.hoveredItemId = rowItem.itemId
                                    root.queueController.focus(rowItem.itemId)
                                }
                            }
                        }
                    }
                }
            }

            WheelHandler {
                target: null
                acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                onWheel: (event) => {
                    const delta = event.angleDelta.y !== 0 ? event.angleDelta.y : event.angleDelta.x
                    rowRoot.scrollX = Math.max(0, Math.min(rowRoot.maxScroll, rowRoot.scrollX - delta))
                }
            }
        }
    }

    // ── موسّعة: تعرض دائماً currentItem بالتفصيل ──
    expandedView: Component {
        Item {
            id: expandedRoot
            anchors.fill: parent
            clip: true

            // التقدّم مشتق من progress في PillBase (يعمل للتوسع والطي)
            // [تعديل] الرأس يظهر أولاً ثم المحتوى، وعند الطي يختفيان بالعكس
            readonly property real enter: root.expandT
            readonly property real headerT:  Math.max(0, Math.min(1, (enter - 0.10) / 0.40))
            readonly property real contentT: Math.max(0, Math.min(1, (enter - 0.25) / 0.65))

            // تبديل النشاط داخل الموسّعة
            property real switchT: 1
            property int switchDir: 1
            property int lastIndex: root.queueController.currentIndex

            property real dismissY: dismissDragExpanded.active
                ? Math.min(0, dismissDragExpanded.translation.y)
                : 0
            readonly property real dismissP: Math.min(1, Math.abs(dismissY) / 34)

            Behavior on dismissY {
                enabled: !dismissDragExpanded.active
                SpringAnimation { spring: 3.6; damping: 0.42; mass: 0.35 }
            }

            NumberAnimation {
                id: switchAnim
                target: expandedRoot; property: "switchT"
                from: 0; to: 1; duration: 380
                easing.type: Easing.BezierSpline
                easing.bezierCurve: root.mSpatialFast
            }

            // مقبض السحب
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 4
                width: 28; height: 3; radius: 2
                color: Qt.alpha(Theme.m3_onSurface, 0.22)
                opacity: (1 - expandedRoot.dismissP) * expandedRoot.headerT
            }

            ColumnLayout {
                anchors.fill: parent
                spacing: 0
                opacity: Math.max(0.15, 1 - expandedRoot.dismissP)
                scale: 1 - 0.04 * expandedRoot.dismissP
                transform: Translate { y: expandedRoot.dismissY }

                RowLayout {
                    Layout.fillWidth: true
                    Layout.topMargin: 12
                    Layout.leftMargin: 10
                    Layout.rightMargin: 10
                    spacing: 6
                    opacity: expandedRoot.headerT
                    transform: Translate { y: (1 - expandedRoot.headerT) * -8 }

                    M3Button {
                        size: "xs"
                        shape: "round"
                        variant: "subtle"
                        icon: "chevron_left"
                        color: "transparent"
                        iconSize: 18
                        enabled: root.queueController.count > 1
                        onClicked: root.queueController.prev()
                    }
                    Item { Layout.fillWidth: true }

                    // شريحة العدّاد
                    Rectangle {
                        visible: root.queueController.count > 1
                        Layout.preferredHeight: 22
                        Layout.preferredWidth: counterRow.implicitWidth + 20
                        radius: height / 2
                        color: Qt.alpha(Theme.m3_onSurface, 0.07)

                        Behavior on Layout.preferredWidth {
                            NumberAnimation {
                                duration: 350
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: root.mSpatialFast
                            }
                        }

                        Row {
                            id: counterRow
                            anchors.centerIn: parent
                            spacing: 4

                            // [تعديل] يظهر دائماً (كان يظهر فقط عند count > 6 فتبقى الشريحة فارغة)
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: (root.queueController.currentIndex + 1) + " / " + root.queueController.count
                                color: Qt.alpha(Theme.m3_onSurface, 0.7)
                                font.pixelSize: 10
                                font.weight: Font.Medium
                            }
                        }
                    }

                    Item { Layout.fillWidth: true }

                    // زر الإغلاق بنمط tonal-error
                    /*M3Button {
                        size: "xs"
                        shape: "round"
                        variant: "subtleDanger"
                        icon: "close"
                        iconSize: 17
                        enabled: root.queueController.currentItem?.dismissible !== false
                        onClicked: root.queueController.dismissCurrent()
                    }*/

                    M3Button {
                        size: "xs"
                        shape: "round"
                        variant: "subtle"
                        icon: "chevron_right"
                        color: "transparent"
                        iconSize: 18
                        enabled: root.queueController.count > 1
                        onClicked: root.queueController.next()
                    }
                }

                Loader {
                    id: expandedLoader
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    transformOrigin: Item.Top

                    sourceComponent: root.queueController.currentItem
                        ? root.renderers.expandedFor(root.queueController.currentItem.kind)
                        : null
                    onLoaded: {
                        if (!item) return
                        // لوحة الإعدادات السريعة تشتق activity من خدمتها بنفسها (readonly)
                        if (root.queueController.currentItem?.kind === "quicksettings") return
                        item.activity = Qt.binding(() => root.queueController.currentItem)
                    }

                    // الشفافية والمقياس: تقدّم التوسع × تبديل النشاط
                    opacity: expandedRoot.contentT * Math.min(1, expandedRoot.switchT * 1.6)
                    scale: (0.96 + 0.04 * expandedRoot.contentT) * (0.94 + 0.06 * expandedRoot.switchT)
                    transform: Translate {
                        x: (1 - expandedRoot.switchT) * expandedRoot.switchDir * 18
                        y: (1 - expandedRoot.contentT) * 10
                    }

                    Connections {
                        target: root.queueController
                        ignoreUnknownSignals: true
                        function onCurrentIdChanged() {
                            const n = root.queueController.count
                            const cur = root.queueController.currentIndex
                            let d = cur - expandedRoot.lastIndex
                            // التفاف دائري: من الأخير للأول يُعدّ "تالي"
                            if (n > 2 && Math.abs(d) > n / 2) d = -d
                            expandedRoot.switchDir = d >= 0 ? 1 : -1
                            expandedRoot.lastIndex = cur
                            switchAnim.restart()
                        }
                    }
                }
            }

            DragHandler {
                id: dismissDragExpanded
                target: null
                xAxis.enabled: false
                yAxis.enabled: true
                grabPermissions: PointerHandler.CanTakeOverFromAnything

                property real lastY: 0
                onTranslationChanged: if (active) lastY = translation.y

                onActiveChanged: {
                    if (!active) {
                        if (lastY < -root.dismissThreshold) root.queueController.dismissCurrent()
                        lastY = 0
                    }
                }
            }
        }
    }
}