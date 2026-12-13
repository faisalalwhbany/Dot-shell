// QuickSettingsTilesGrid.qml

import QtQuick
import QtQuick.Layouts
import qs.themes 1.0
import qs.services
import qs.modules


Item {
    id: tilesContainer


    required property var qsRoot
    required property var tileRenderer


    property real tileSpacing: 10
    property real tileCellH: 72 // ارتفاع يناسب Material 3 Expressive
    property real tileCellW: (width - tileSpacing * 3) / 4


    Repeater {
        model: tilesContainer.qsRoot.order


        delegate: Rectangle {
            id: tile
            required property string modelData
            required property int index


            readonly property var def: tilesContainer.tileRenderer.tileDefFor(modelData, tilesContainer.qsRoot)
            readonly property var pos: tilesContainer.qsRoot.layoutFor(modelData)
            readonly property int span: pos.span
            readonly property real targetX: pos.col * (tilesContainer.tileCellW + tilesContainer.tileSpacing)
            readonly property real targetY: pos.row * (tilesContainer.tileCellH + tilesContainer.tileSpacing)
            readonly property real targetW: span * tilesContainer.tileCellW + (span - 1) * tilesContainer.tileSpacing


            // ── الانقسام لمنطقتين يعتمد فقط على وجود قائمة فعلية، لا الحجم ──
            readonly property bool showSplit: tile.def.hasSettings === true
            // ── خاصية بسيطة (bool) لضمان إشارة تغيّر دقيقة onIsActiveChanged ──
            readonly property bool isActive: tile.def.active === true
            readonly property bool hasBadge: (tile.def.badgeIcon ?? "") !== ""


            property real resizePreviewWidth: -1


            height: tilesContainer.tileCellH


            // ── منطق الانحناء (radius): مربع مدور عند التفعيل (20)، ودائرة كاملة عند الإطفاء (height / 2) ──
            radius: tile.isActive ? 20 : height / 2


            // ── منطق اللون (color) ──
            color: (tile.showSplit && tile.span > 1)
                ? Theme.m3_secondaryContainer
                : (tile.isActive ? Theme.m3_primary : Theme.m3_secondaryContainer)


            // ── إظهار الحدود (Outline) في وضع التعديل فقط ──
            border.width: tilesContainer.qsRoot.editMode ? 2 : 0
            border.color: Theme.m3_outline || "#7D8AA0"


            // ── تأثير الضغط البصري (Squish Effect) ──
            scale: (tileTap1.pressed || toggleTap.pressed) && !tilesContainer.qsRoot.editMode ? 0.94 : 1
            z: (dragHandler.active || resizeDrag.active) ? 10 : 1


            width: resizePreviewWidth >= 0 ? resizePreviewWidth : targetW
            x: targetX
            y: targetY


            // ── انيميشن انسيابي حديث ──
            Behavior on scale { SpringAnimation { spring: 4.5; damping: 0.20; mass: 0.8 } }
            Behavior on color { ColorAnimation { duration: 250; easing.type: Easing.OutCubic } }
            Behavior on radius { SpringAnimation { spring: 4.0; damping: 0.25 } }
            Behavior on width {
                enabled: !dragHandler.active && resizePreviewWidth < 0
                NumberAnimation { duration: 250; easing.type: Easing.OutQuart }
            }
            Behavior on x { enabled: !dragHandler.active; NumberAnimation { duration: 300; easing.type: Easing.OutExpo } }
            Behavior on y { enabled: !dragHandler.active; NumberAnimation { duration: 300; easing.type: Easing.OutExpo } }
            Behavior on border.width { NumberAnimation { duration: 250 } }
            Behavior on border.color { ColorAnimation { duration: 250 } }


            // ── حركة الاهتزاز في وضع التعديل ──
            SequentialAnimation {
                running: tilesContainer.qsRoot.editMode && !dragHandler.active && !resizeDrag.active
                loops: Animation.Infinite
                NumberAnimation { target: tile; property: "rotation"; from: -1.5; to: 1.5; duration: 220 + (tile.index % 3) * 30; easing.type: Easing.InOutSine }
                NumberAnimation { target: tile; property: "rotation"; from: 1.5; to: -1.5; duration: 220 + (tile.index % 3) * 30; easing.type: Easing.InOutSine }
            }


            Connections {
                target: tilesContainer.qsRoot
                function onEditModeChanged() {
                    if (!tilesContainer.qsRoot.editMode) {
                        tile.rotation = 0
                    }
                }
            }


            RotationAnimator {
                target: tileIconSymbol
                // [FIX] استخدام isActive (bool مضمون) بدل def.active (قد يكون undefined)
                running: tile.modelData === "colorpicker" && tile.isActive
                from: 0; to: 360; duration: 1500
                loops: Animation.Infinite
                easing.type: Easing.Linear
            }


            SequentialAnimation {
                id: unifiedPulse
                NumberAnimation { target: tile; property: "scale"; to: 1.06; duration: 150; easing.type: Easing.OutCubic }
                SpringAnimation { target: tile; property: "scale"; to: 1.0; spring: 5; damping: 0.25 }
            }


            SequentialAnimation {
                id: chipPulse
                NumberAnimation { target: tile; property: "scale"; to: 1.06; duration: 150; easing.type: Easing.OutCubic }
                SpringAnimation { target: tile; property: "scale"; to: 1.0; spring: 5; damping: 0.25 }
            }


            // ═══════════ 1. زر موحَّد (بدون قائمة منبثقة) ═══════════
            RowLayout {
                visible: !tile.showSplit
                anchors.fill: parent
                anchors.margins: 6
                spacing: 12


                Item {
                    id: toggleAreaUnified
                    Layout.fillWidth: tile.span === 1
                    Layout.preferredWidth: 64
                    Layout.fillHeight: true
                    Layout.alignment: tile.span > 1 ? Qt.AlignVCenter : Qt.AlignHCenter


                    RowLayout {
                        anchors.centerIn: parent
                        spacing: 3


                        MaterialSymbol {
                            id: tileIconSymbol
                            icon: tile.def.icon
                            size: tile.span > 1 ? (tile.isActive ? 24 : 22) : (tile.isActive ? 26 : 24)
                            filled: tile.isActive
                            iconWeight: tile.isActive ? 600 : 400
                            animateChange: true
                            color: tile.isActive ? Theme.m3_onPrimary : Theme.m3_onSecondaryContainer
                            Behavior on size { NumberAnimation { duration: 250; easing.type: Easing.OutBack } }
                        }


                        MaterialSymbol {
                            visible: tile.hasBadge
                            icon: tile.def.badgeIcon ?? ""
                            size: tile.span > 1 ? 15 : 14
                            filled: true
                            iconWeight: 600
                            animateChange: true
                            color: tile.isActive ? Theme.m3_onPrimary : Theme.m3_primary
                        }
                    }
                }


                Item {
                    id: labelAreaUnified
                    visible: tile.span > 1
                    Layout.fillWidth: true
                    Layout.fillHeight: true


                    ColumnLayout {
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.right: parent.right
                        spacing: 0


                        HoverMarqueeText {
                            Layout.fillWidth: true
                            Layout.leftMargin: 2
                            Layout.rightMargin: 10


                            text: tile.def.label
                            fontPixelSize: 13
                            fontWeight: Font.DemiBold
                            textColor: tile.isActive ? Theme.m3_onPrimary : Theme.m3_onSecondaryContainer
                            horizontalAlignmentMode: Text.AlignLeft
                            // [FIX] TapHandler لا يملك hovered، نستخدم HoverHandler
                            hoverActive: tileHover.hovered


                            speedFactor: 18
                            backDuration: 600
                            pauseStart: 500
                            pauseEnd: 300
                        }
                    }
                }
            }


            // ═══════════ TapHandler لدعم اللمس ═══════════
            // ReleaseWithinBounds: حجز حصري يلغي TapHandler الأب في PillBase
            // فلا يُطوى النشاط عند الضغط على الأزرار
            TapHandler {
                id: tileTap1
                enabled: !tilesContainer.qsRoot.editMode && !tile.showSplit
                gesturePolicy: TapHandler.ReleaseWithinBounds
                onTapped: tile.def.onTap()
            }


            // [FIX] مؤشر المرور للزر الموحّد
            HoverHandler {
                id: tileHover
                enabled: !tilesContainer.qsRoot.editMode && !tile.showSplit
            }


            // ═══════════ 2. زر بقائمة — منطقتا نقر (تبديل | فتح القائمة) ═══════════
            RowLayout {
                visible: tile.showSplit
                anchors.fill: parent
                anchors.margins: 6
                spacing: 10


                Item {
                    id: toggleArea
                    Layout.fillWidth: tile.span === 1
                    Layout.preferredWidth: 64
                    Layout.fillHeight: true
                    Layout.alignment: tile.span > 1 ? Qt.AlignVCenter : Qt.AlignHCenter
                    scale: toggleTap.pressed ? 0.90 : 1.0
                    Behavior on scale { SpringAnimation { spring: 5.5; damping: 0.25 } }


                    Rectangle {
                        id: iconChip
                        anchors.centerIn: parent
                        visible: tile.span > 1


                        width: 52
                        height: width
                        // ── تحول دائرة إلى Squircle عند التفعيل ──
                        radius: tile.isActive ? width * 0.28 : width * 0.5


                        color: tile.isActive
                            ? Theme.m3_primary
                            : Qt.alpha(Theme.m3_onSecondaryContainer, 0.08)


                        border.width: tilesContainer.qsRoot.editMode ? 2 : 0
                        border.color: Theme.m3_outline || "#7D8AA0"


                        Behavior on width  { SpringAnimation { spring: 4.5; damping: 0.28 } }
                        Behavior on radius { SpringAnimation { spring: 4.5; damping: 0.28 } }
                        Behavior on color  { ColorAnimation { duration: 250; easing.type: Easing.OutCubic } }
                        Behavior on border.width { NumberAnimation { duration: 250 } }
                        Behavior on border.color { ColorAnimation { duration: 250 } }
                    }


                    RowLayout {
                        anchors.centerIn: parent
                        spacing: 3


                        MaterialSymbol {
                            icon: tile.def.icon
                            size: tile.hasBadge
                                ? (tile.span > 1 ? 21 : 23)
                                : (tile.span > 1 ? (tile.isActive ? 24 : 22) : (tile.isActive ? 28 : 24))
                            filled: tile.isActive
                            iconWeight: tile.isActive ? 600 : 400
                            animateChange: true
                            color: tile.isActive ? Theme.m3_onPrimary : Theme.m3_onSecondaryContainer
                            Behavior on size { NumberAnimation { duration: 250; easing.type: Easing.OutBack } }
                        }


                        MaterialSymbol {
                            visible: tile.hasBadge
                            icon: tile.def.badgeIcon ?? ""
                            size: tile.span > 1 ? 14 : 15
                            filled: true
                            iconWeight: 600
                            animateChange: true
                            color: tile.isActive ? Theme.m3_onPrimary : Theme.m3_primary
                        }
                    }


                    TapHandler {
                        id: toggleTap
                        enabled: !tilesContainer.qsRoot.editMode && tile.showSplit
                        gesturePolicy: TapHandler.ReleaseWithinBounds
                        onTapped: tile.def.onTap()
                    }
                }


                Item {
                    id: labelArea
                    visible: tile.span > 1
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    opacity: labelTap.pressed ? 0.6 : 1.0
                    Behavior on opacity { NumberAnimation { duration: 150 } }


                    RowLayout {
                        anchors.fill: parent
                        anchors.rightMargin: 6
                        spacing: 4


                        ColumnLayout {
                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignVCenter
                            spacing: 0


                            HoverMarqueeText {
                                Layout.fillWidth: true
                                Layout.leftMargin: 2


                                text: tile.def.label
                                fontPixelSize: 13
                                fontWeight: Font.DemiBold
                                textColor: Theme.m3_onSecondaryContainer
                                horizontalAlignmentMode: Text.AlignLeft
                                // [FIX]
                                hoverActive: labelHover.hovered


                                speedFactor: 18
                                backDuration: 600
                                pauseStart: 500
                                pauseEnd: 300
                            }


                            HoverMarqueeText {
                                visible: tile.def.subLabel !== undefined && tile.def.subLabel !== ""
                                Layout.fillWidth: true
                                Layout.leftMargin: 2


                                text: tile.def.subLabel || ""
                                fontPixelSize: 11
                                textColor: Qt.alpha(Theme.m3_onSecondaryContainer, 0.7)
                                horizontalAlignmentMode: Text.AlignLeft
                                // [FIX]
                                hoverActive: labelHover.hovered


                                speedFactor: 18
                                backDuration: 600
                                pauseStart: 500
                                pauseEnd: 300
                            }
                        }
                    }


                    TapHandler {
                        id: labelTap
                        enabled: !tilesContainer.qsRoot.editMode && tile.showSplit && tile.span > 1
                        gesturePolicy: TapHandler.ReleaseWithinBounds
                        onTapped: tile.def.onOpenSettings?.()
                    }


                    // [FIX] مؤشر المرور لمنطقة التسمية
                    HoverHandler {
                        id: labelHover
                        enabled: !tilesContainer.qsRoot.editMode && tile.showSplit && tile.span > 1
                    }
                }
            }


            onIsActiveChanged: {
                if (tile.showSplit && tile.span > 1) chipPulse.restart()
                else unifiedPulse.restart()
            }


            // مقبض علوي صغير في وضع التعديل
            Rectangle {
                visible: tilesContainer.qsRoot.editMode
                anchors.top: parent.top
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.topMargin: 6
                width: 24; height: 4; radius: 2
                color: Qt.alpha(tile.isActive ? Theme.m3_onPrimary : Theme.m3_onSecondaryContainer, 0.4)
            }


            // ═══════════ منطقة لمس أكبر لمقبض تغيير الحجم ═══════════
            // منطقة لمس (32×44) للأصابع، مع إبقاء المؤشر البصري صغيرًا (8×18)
            Item {
                id: resizeTouchArea
                visible: tilesContainer.qsRoot.editMode
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.rightMargin: - (width / 2) + tile.border.width


                width: 32
                height: 44
                z: 20


                Rectangle {
                    id: resizeHandle
                    anchors.centerIn: parent


                    width: 8
                    height: 18
                    radius: 8


                    color: tile.border.color


                    Behavior on color { ColorAnimation { duration: 150 } }
                }


                DragHandler {
                    id: resizeDrag
                    target: null
                    xAxis.enabled: true
                    yAxis.enabled: false
                    grabPermissions: PointerHandler.CanTakeOverFromAnything


                    property real startWidth: 0


                    onActiveChanged: {
                        if (active) {
                            startWidth = tile.targetW
                            tile.resizePreviewWidth = startWidth
                        } else {
                            const stepW = tilesContainer.tileCellW + tilesContainer.tileSpacing
                            let spanResult = Math.round((tile.resizePreviewWidth + tilesContainer.tileSpacing) / stepW)
                            spanResult = Math.max(1, Math.min(4, spanResult))
                            tile.resizePreviewWidth = -1
                            tilesContainer.qsRoot.controls.setTileSize?.(tile.modelData, spanResult)
                        }
                    }
                    onTranslationChanged: {
                        if (active) {
                            const minW = tilesContainer.tileCellW * 0.6
                            const maxW = tilesContainer.width
                            tile.resizePreviewWidth = Math.max(minW, Math.min(maxW, startWidth + translation.x))
                        }
                    }
                }
            }


            DragHandler {
                id: dragHandler
                target: null
                enabled: tilesContainer.qsRoot.editMode
                grabPermissions: PointerHandler.CanTakeOverFromAnything


                property real startX: 0
                property real startY: 0


                onActiveChanged: {
                    if (active) {
                        tilesContainer.qsRoot.dragging = true
                        tilesContainer.qsRoot.visualOrder = [...tilesContainer.qsRoot.order]
                        startX = tile.x
                        startY = tile.y
                    } else {
                        const finalIndex = tilesContainer.qsRoot.visualOrder.indexOf(tile.modelData)
                        tilesContainer.qsRoot.controls.reorderTile?.(tile.modelData, finalIndex)
                        tilesContainer.qsRoot.dragging = false


                        tile.x = Qt.binding(() => tile.targetX)
                        tile.y = Qt.binding(() => tile.targetY)
                    }
                }


                onTranslationChanged: {
                    if (active) {
                        const maxX = Math.max(0, tilesContainer.width - tile.width)
                        const maxY = Math.max(0, tilesContainer.height - tile.height)


                        tile.x = Math.max(0, Math.min(maxX, startX + translation.x))
                        tile.y = Math.max(0, Math.min(maxY, startY + translation.y))


                        const stepX = tilesContainer.tileCellW + tilesContainer.tileSpacing
                        const stepY = tilesContainer.tileCellH + tilesContainer.tileSpacing


                        const centerX = tile.x + tile.width / 2
                        const centerY = tile.y + tile.height / 2


                        let targetKey = null


                        for (const l of tilesContainer.qsRoot.layout) {
                            if (l.key === tile.modelData) continue


                            const lX = l.col * stepX
                            const lY = l.row * stepY
                            const lW = l.span * tilesContainer.tileCellW + (l.span - 1) * tilesContainer.tileSpacing
                            const lH = tilesContainer.tileCellH


                            const lCenterX = lX + lW / 2
                            const lCenterY = lY + lH / 2


                            const dragCenterInTarget = (centerX >= lX && centerX <= lX + lW && centerY >= lY && centerY <= lY + lH)
                            const targetCenterInDrag = (lCenterX >= tile.x && lCenterX <= tile.x + tile.width &&
                                                        lCenterY >= tile.y && lCenterY <= tile.y + tile.height)


                            if (dragCenterInTarget || targetCenterInDrag) {
                                targetKey = l.key
                                break
                            }
                        }


                        if (targetKey) {
                            tilesContainer.qsRoot.moveVisualOrder(tile.modelData, targetKey)
                        }
                    }
                }
            }


            // ── توست تأكيد نسخ اللون ──
            Rectangle {
                id: colorCopiedToast
                visible: tile.modelData === "colorpicker" && opacity > 0.01
                opacity: 0
                anchors.bottom: parent.bottom
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottomMargin: -35
                implicitWidth: toastTxt2.implicitWidth + 24
                height: 26; radius: 13
                color: Theme.m3_inverseSurface || "#313033"
                z: 30


                property int _lastTick: -1
                Component.onCompleted: {
                    _lastTick = tilesContainer.qsRoot.activity?.meta?.colorCopiedTick ?? 0
                }


                Behavior on opacity { NumberAnimation { duration: 250; easing.type: Easing.OutCubic } }


                Text {
                    id: toastTxt2
                    anchors.centerIn: parent
                    text: "تم نسخ " + (tilesContainer.qsRoot.activity?.meta?.lastColor ?? "")
                    font.pixelSize: 11; font.weight: Font.Medium
                    color: Theme.m3_inverseOnSurface || "#F4EFF4"
                }


                Timer { id: hideToast2; interval: 2000; onTriggered: colorCopiedToast.opacity = 0 }


                Connections {
                    target: tilesContainer.qsRoot
                    function onActivityChanged() {
                        if (tile.modelData !== "colorpicker") return
                        const tick = tilesContainer.qsRoot.activity?.meta?.colorCopiedTick
                        if (tick !== undefined && tick !== colorCopiedToast._lastTick) {
                            colorCopiedToast._lastTick = tick
                            colorCopiedToast.opacity = 1
                            hideToast2.restart()
                        }
                    }
                }
            }


            // ── زر الحذف في وضع التحرير ──
            Rectangle {
                id: removeHandle
                visible: tilesContainer.qsRoot.editMode
                opacity: visible ? 1 : 0
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.topMargin: -8
                anchors.leftMargin: -8
                width: 22; height: 22; radius: 11
                z: 40


                color: Theme.m3_error || "#B3261E"
                border.width: 1.5
                border.color: Theme.m3_surface || "#FFFFFF"


                scale: removeTap.pressed ? 0.85 : 1.0
                Behavior on scale { SpringAnimation { spring: 6.5; damping: 0.28 } }
                Behavior on opacity { NumberAnimation { duration: 150 } }


                MaterialSymbol {
                    anchors.centerIn: parent
                    icon: "remove"
                    size: 14
                    iconWeight: 700
                    color: Theme.m3_onError || "#FFFFFF"
                }


                // Item شفاف يوسّع منطقة اللمس إلى 34×34
                Item {
                    anchors.fill: parent
                    anchors.margins: -6
                    TapHandler {
                        id: removeTap
                        enabled: tilesContainer.qsRoot.editMode
                        gesturePolicy: TapHandler.ReleaseWithinBounds
                        onTapped: tilesContainer.qsRoot.controls.removeTile?.(tile.modelData)
                    }
                }
            }
        }
    }
}