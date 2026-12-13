// MonitorArrangeCanvas.qml — نسخة محسنة التصميم ومنطق السحب

import QtQuick
import QtQuick.Layouts
import qs.themes 1.0
import qs.services

Rectangle {
    id: root
    Layout.fillWidth: true
    Layout.leftMargin: 4
    Layout.rightMargin: 4
    height: 190
    radius: 16
    color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.4)
    border.color: Qt.alpha(Theme.m3_outline, 0.15)
    border.width: 1
    clip: true

    readonly property real snapReal: 60
    readonly property real margin: 24
    readonly property real hintHeight: 28
    readonly property real viewW: width - margin * 2
    readonly property real viewH: height - margin * 2 - hintHeight

    readonly property real minScaleFactor: 0.55
    property var dragOverride: null

    function logicalRect(m) {
        const s = m.scale || 1
        return { x: m.x, y: m.y, w: Math.round(m.width / s), h: Math.round(m.height / s) }
    }

    readonly property var committedRects: ScreenService.monitors.map(logicalRect)
    readonly property real cMinX: committedRects.length ? Math.min(...committedRects.map(r => r.x)) : 0
    readonly property real cMinY: committedRects.length ? Math.min(...committedRects.map(r => r.y)) : 0
    readonly property real cMaxX: committedRects.length ? Math.max(...committedRects.map(r => r.x + r.w)) : 1
    readonly property real cMaxY: committedRects.length ? Math.max(...committedRects.map(r => r.y + r.h)) : 1
    readonly property real cW: Math.max(1, cMaxX - cMinX)
    readonly property real cH: Math.max(1, cMaxY - cMinY)

    readonly property real baseScale: Math.min(viewW / cW, viewH / cH) * 0.9
    readonly property real minScale: baseScale * minScaleFactor
    readonly property real maxBboxW: (viewW * 1) / minScale
    readonly property real maxBboxH: (viewH * 1) / minScale

    function clampExtent(ox, oy, w, h) {
        let cx = ox, cy = oy

        const candMinX = Math.min(cMinX, cx)
        const candMaxX = Math.max(cMaxX, cx + w)
        if ((candMaxX - candMinX) > maxBboxW) {
            const excess = (candMaxX - candMinX) - maxBboxW
            if (cx < cMinX) cx += excess
            else if (cx + w > cMaxX) cx -= excess
        }

        const candMinY = Math.min(cMinY, cy)
        const candMaxY = Math.max(cMaxY, cy + h)
        if ((candMaxY - candMinY) > maxBboxH) {
            const excess = (candMaxY - candMinY) - maxBboxH
            if (cy < cMinY) cy += excess
            else if (cy + h > cMaxY) cy -= excess
        }

        return { x: cx, y: cy }
    }

    readonly property var rects: ScreenService.monitors.map(m => {
        const lg = logicalRect(m)
        if (dragOverride && dragOverride.name === m.name)
            return { name: m.name, x: dragOverride.x, y: dragOverride.y, w: lg.w, h: lg.h }
        return { name: m.name, x: lg.x, y: lg.y, w: lg.w, h: lg.h }
    })

    readonly property real bboxMinX: rects.length ? Math.min(...rects.map(r => r.x)) : 0
    readonly property real bboxMinY: rects.length ? Math.min(...rects.map(r => r.y)) : 0
    readonly property real bboxMaxX: rects.length ? Math.max(...rects.map(r => r.x + r.w)) : 1
    readonly property real bboxMaxY: rects.length ? Math.max(...rects.map(r => r.y + r.h)) : 1
    readonly property real bboxW: Math.max(1, bboxMaxX - bboxMinX)
    readonly property real bboxH: Math.max(1, bboxMaxY - bboxMinY)

    readonly property real canvasScale: Math.max(minScale, Math.min(viewW / bboxW, viewH / bboxH) * 0.9)
    readonly property real offsetX: margin + (viewW - bboxW * canvasScale) / 2
    readonly property real offsetY: margin + (viewH - bboxH * canvasScale) / 2

    

    function realToCanvasX(rx) { return offsetX + (rx - bboxMinX) * canvasScale }
    function realToCanvasY(ry) { return offsetY + (ry - bboxMinY) * canvasScale }

    function resolvePosition(name, x, y, w, h) {
        const others = ScreenService.monitors.filter(m => m.name !== name).map(logicalRect)
        let rx = x, ry = y

        for (const o of others) {
            if (Math.abs(rx - (o.x + o.w)) < snapReal) rx = o.x + o.w
            else if (Math.abs((rx + w) - o.x) < snapReal) rx = o.x - w

            if (Math.abs(ry - (o.y + o.h)) < snapReal) ry = o.y + o.h
            else if (Math.abs((ry + h) - o.y) < snapReal) ry = o.y - h

            const touchingH = Math.abs(rx - (o.x + o.w)) < 2 || Math.abs((rx + w) - o.x) < 2
            const touchingV = Math.abs(ry - (o.y + o.h)) < 2 || Math.abs((ry + h) - o.y) < 2

            if (touchingH) {
                if (Math.abs(ry - o.y) < snapReal) ry = o.y
                else if (Math.abs((ry + h) - (o.y + o.h)) < snapReal) ry = o.y + o.h - h
            }
            if (touchingV) {
                if (Math.abs(rx - o.x) < snapReal) rx = o.x
                else if (Math.abs((rx + w) - (o.x + o.w)) < snapReal) rx = o.x + o.w - w
            }
        }

        for (const o of others) {
            const overlapX = Math.min(rx + w, o.x + o.w) - Math.max(rx, o.x)
            const overlapY = Math.min(ry + h, o.y + o.h) - Math.max(ry, o.y)
            if (overlapX > 0 && overlapY > 0) {
                if (overlapX < overlapY) {
                    rx = (rx + w / 2 < o.x + o.w / 2) ? (o.x - w) : (o.x + o.w)
                } else {
                    ry = (ry + h / 2 < o.y + o.h / 2) ? (o.y - h) : (o.y + o.h)
                }
            }
        }
        return { x: rx, y: ry }
    }

    Timer {
        id: releaseSettleTimer
        interval: 2000
        repeat: false
        onTriggered: root.dragOverride = null
    }

    // تلميح سفلي بتصميم أنظف
    Rectangle {
        anchors { bottom: parent.bottom; left: parent.left; right: parent.right }
        height: hintHeight
        color: "transparent"
        Text {
            anchors.centerIn: parent
            text: "اسحب الشاشات لترتيبها"
            font.pixelSize: 11
            font.weight: Font.Medium
            color: Qt.alpha(Theme.m3_onSurface, 0.6)
        }
    }

    Repeater {
        model: ScreenService.monitors
        delegate: Rectangle {
            id: monTile
            required property var modelData
            required property int index

            readonly property bool isDraggingThis: root.dragOverride !== null && root.dragOverride.name === modelData.name
            readonly property var lg: {
                const found = root.rects.find(r => r.name === modelData.name)
                return found || root.logicalRect(modelData)
            }

            width: lg.w * root.canvasScale
            height: lg.h * root.canvasScale
            radius: 8
            
            x: root.realToCanvasX(lg.x)
            y: root.realToCanvasY(lg.y)

            Behavior on x { enabled: !monTile.isDraggingThis; NumberAnimation { duration: 180; easing.type: Easing.OutQuad } }
            Behavior on y { enabled: !monTile.isDraggingThis; NumberAnimation { duration: 180; easing.type: Easing.OutQuad } }
            Behavior on width { NumberAnimation { duration: 180; easing.type: Easing.OutQuad } }
            Behavior on height { NumberAnimation { duration: 180; easing.type: Easing.OutQuad } }

            color: dragArea.pressed 
                ? Qt.alpha(Theme.m3_primary, 0.35) 
                : (ScreenService.isPrimary(modelData.name) ? Qt.alpha(Theme.m3_primary, 0.20) : Qt.alpha(Theme.m3_onSurface, 0.12))
            
            border.color: dragArea.pressed ? Theme.m3_primary : Qt.alpha(Theme.m3_outline, 0.3)
            border.width: dragArea.pressed ? 2 : 1
            
            // تأثير الظل الخفيف عند السحب
            scale: dragArea.pressed ? 1.05 : 1.0
            Behavior on scale { NumberAnimation { duration: 150 } }
            Behavior on color { ColorAnimation { duration: 150 } }

            z: dragArea.pressed ? 10 : (monTile.isDraggingThis ? 5 : 1)

            ColumnLayout {
                anchors.centerIn: parent
                spacing: 4
                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: modelData.name
                    font.pixelSize: Math.max(10, Math.min(13, monTile.width / 5))
                    font.weight: dragArea.pressed ? Font.Bold : Font.DemiBold
                    color: Theme.m3_onSurface
                    elide: Text.ElideRight
                }
                Text {
                    Layout.alignment: Qt.AlignHCenter
                    visible: monTile.width > 75 && monTile.height > 50
                    text: modelData.width + "×" + modelData.height
                    font.pixelSize: 10
                    color: Qt.alpha(Theme.m3_onSurface, 0.7)
                }
            }

            MouseArea {
                id: dragArea
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                preventStealing: true

                property point pressRootPos
                property real startDragRealX
                property real startDragRealY
                property real lockedScale

                onPressed: function(mouse) {
                    releaseSettleTimer.stop()
                    pressRootPos = dragArea.mapToItem(root, mouse.x, mouse.y)
                    
                    // الاعتماد على المقياس الفعلي لحظة النقر لمنع الاهتزاز
                    lockedScale = root.canvasScale
                    const initialReal = root.logicalRect(modelData)
                    startDragRealX = initialReal.x
                    startDragRealY = initialReal.y

                    root.dragOverride = {
                        name: modelData.name,
                        x: startDragRealX,
                        y: startDragRealY
                    }
                }

                onPositionChanged: function(mouse) {
                    if (!pressed) return
                    const curRootPos = dragArea.mapToItem(root, mouse.x, mouse.y)
                    
                    // حساب الفرق الحقيقي بناءً على المقياس المثبت
                    const deltaX = (curRootPos.x - pressRootPos.x) / lockedScale
                    const deltaY = (curRootPos.y - pressRootPos.y) / lockedScale

                    const targetRealX = startDragRealX + deltaX
                    const targetRealY = startDragRealY + deltaY

                    const resolved = root.resolvePosition(modelData.name, targetRealX, targetRealY, monTile.lg.w, monTile.lg.h)
                    const clamped = root.clampExtent(resolved.x, resolved.y, monTile.lg.w, monTile.lg.h)

                    root.dragOverride = { name: modelData.name, x: clamped.x, y: clamped.y }
                }

                onReleased: {
                    if (root.dragOverride && root.dragOverride.name === modelData.name) {
                        const fx = Math.round(root.dragOverride.x)
                        const fy = Math.round(root.dragOverride.y)
                        ScreenService.setMonitorPosition(modelData.name, fx, fy)
                        releaseSettleTimer.restart()
                    }
                }

                onCanceled: {
                    root.dragOverride = null
                    releaseSettleTimer.stop()
                }
            }
        }
    }
}