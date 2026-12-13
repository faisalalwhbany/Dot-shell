// BezierCurveEditor.qml

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import qs.themes 1.0
import qs.Config
import qs.services
import qs.modules
import qs.components.Settings

Item {
    id: root

    property var controller
    property bool isNew: true
    property int editIndex: -1
    property real maxHeight: 700
    property real minCardWidth: 470

    property string curveName: "منحنى تعبيري جديد"
    property real p1x: 0.34
    property real p1y: 1.56
    property real p2x: 0.64
    property real p2y: 1.00

    property real previewProgress: 0
    property bool previewPlaying: true
    property int previewMode: 0 // 0: انتقال أفقي، 1: تكبير/تصغير، 2: تدوير
    property bool copiedFeedback: false
    readonly property int previewDuration: 1350
    readonly property int previewPause: 420

    // منحنيات فيزيائية بأسلوب Material 3 Expressive
    readonly property var springExpressive: [0.34, 1.56, 0.64, 1.00, 1, 1]
    readonly property var springSpatial: [0.38, 1.42, 0.45, 1.00, 1, 1]
    readonly property var springFast: [0.42, 1.67, 0.21, 0.90, 1, 1]

    signal requestClose()
    signal saved(var curve, bool wasNew)

    implicitWidth: card.width
    implicitHeight: card.height

    readonly property real dataMinY: Math.min(0, p1y, p2y, 1)
    readonly property real dataMaxY: Math.max(0, p1y, p2y, 1)
    readonly property real margin: 0.22
    readonly property real viewMin: Math.min(0, dataMinY) - margin
    readonly property real viewMax: Math.max(1, dataMaxY) + margin
    readonly property real viewSpan: Math.max(0.45, viewMax - viewMin)
    readonly property real graphPad: 24
    readonly property real innerSize: graphArea.width - graphPad * 2
    readonly property real unitScale: innerSize / viewSpan
    readonly property real xCenterOffset: (innerSize - unitScale) / 2
    readonly property bool anyDragging: drag1.pressed || drag2.pressed
    readonly property bool canSave: curveName && curveName.trim().length > 0

    property var presetsModel: []

    function refreshPresetsModel() {
        presetsModel = AnimationCurves.allCurvePresets().concat(AnimationCurves.bezierCurves)
    }

    function toPxX(v) { return graphPad + xCenterOffset + v * unitScale }
    function fromPxX(px) { return (px - graphPad - xCenterOffset) / unitScale }
    function toPxY(v) { return graphPad + innerSize - (v - viewMin) / viewSpan * innerSize }
    function fromPxY(py) { return viewMin + (innerSize - (py - graphPad)) / innerSize * viewSpan }
    function clampX(v) { return Math.max(0, Math.min(1, Math.round(v * 1000) / 1000)) }
    function clampY(v) { return Math.max(-2, Math.min(2, Math.round(v * 1000) / 1000)) }

    function computeYExtrema(a, b) {
        var minV = 0
        var maxV = 1
        for (var i = 1; i < 48; ++i) {
            var t = i / 48
            var mt = 1 - t
            var y = 3 * mt * mt * t * a + 3 * mt * t * t * b + t * t * t
            minV = Math.min(minV, y)
            maxV = Math.max(maxV, y)
        }
        return { min: minV, max: maxV }
    }

    readonly property var yExtrema: computeYExtrema(p1y, p2y)
    readonly property real overshootPos: Math.max(0, yExtrema.max - 1)
    readonly property real overshootNeg: Math.max(0, -yExtrema.min)

    function loadFromCurve(c, idx) {
        isNew = idx === undefined || idx === null || idx < 0
        editIndex = isNew ? -1 : idx
        curveName = c && c.name ? c.name : ""
        p1x = c ? clampX(c.x1) : 0.34
        p1y = c ? clampY(c.y1) : 1.56
        p2x = c ? clampX(c.x2) : 0.64
        p2y = c ? clampY(c.y2) : 1.00
        presetDropdown.close()
        presetDropdown.currentIndex = -1
        canvas.requestPaint()
    }

    function resetToExpressiveDefault() {
        p1x = 0.34
        p1y = 1.56
        p2x = 0.64
        p2y = 1.00
        cardBounce.restart()
    }

    function copyBezierFormula() {
        var text = "cubic-bezier(" + p1x.toFixed(2) + ", " + p1y.toFixed(2) + ", " + p2x.toFixed(2) + ", " + p2y.toFixed(2) + ")"
        clipboardHelper.text = text
        clipboardHelper.selectAll()
        clipboardHelper.copy()
        copiedFeedback = true
        copyResetTimer.restart()
    }

    function currentCurveObject() {
        return { name: curveName.trim(), type: "bezier", x1: p1x, y1: p1y, x2: p2x, y2: p2y }
    }

    function applyPreset(preset) {
        if (!preset || preset.type === "spring")
            return
        curveName = preset.name
        p1x = clampX(preset.x1)
        p1y = clampY(preset.y1)
        p2x = clampX(preset.x2)
        p2y = clampY(preset.y2)
        cardBounce.restart()
    }

    function save() {
        if (!canSave)
            return
        var curve = currentCurveObject()
        if (isNew)
            AnimationCurves.addCurveIfMissing(controller, curve)
        else
            AnimationCurves.updateCurve(controller, editIndex, curve)
        saved(curve, isNew)
    }

    function removeCurrent() {
        if (!isNew && editIndex >= 0)
            AnimationCurves.removeCurve(editIndex)
        requestClose()
    }

    Component.onCompleted: refreshPresetsModel()

    TextEdit {
        id: clipboardHelper
        visible: false
    }

    Timer {
        id: copyResetTimer
        interval: 1600
        onTriggered: root.copiedFeedback = false
    }

    Rectangle {
        id: card
        width: Math.max(root.minCardWidth, mainCol.implicitWidth + 40)
        height: Math.min(mainCol.implicitHeight + 40, root.maxHeight)
        radius: 36
        color: Theme.m3_surfaceContainer
        border.color: Qt.alpha(Theme.m3_outlineVariant, 0.5)
        border.width: 1
        clip: true

        // امتصاص النقرات في المناطق الفارغة داخل النافذة لمنع إغلاقها بالخطأ
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            onPressed: function(mouse) { mouse.accepted = true }
            onClicked: function(mouse) { mouse.accepted = true }
        }

        SequentialAnimation {
            id: cardBounce
            ParallelAnimation {
                NumberAnimation { target: card; property: "radius"; to: 24; duration: 140; easing.type: Easing.Bezier; easing.bezierCurve: root.springFast }
                NumberAnimation { target: card; property: "scale"; to: 0.982; duration: 140; easing.type: Easing.Bezier; easing.bezierCurve: root.springFast }
            }
            ParallelAnimation {
                NumberAnimation { target: card; property: "radius"; to: 36; duration: 380; easing.type: Easing.Bezier; easing.bezierCurve: root.springExpressive }
                NumberAnimation { target: card; property: "scale"; to: 1.0; duration: 380; easing.type: Easing.Bezier; easing.bezierCurve: root.springExpressive }
            }
        }

        Flickable {
            id: contentFlick
            anchors.fill: parent
            anchors.margins: 20
            contentWidth: width
            contentHeight: mainCol.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            flickableDirection: Flickable.VerticalFlick
            interactive: contentHeight > height

            ScrollBar.vertical: ScrollBar {
                policy: ScrollBar.AsNeeded
                width: 4
                contentItem: Rectangle {
                    radius: 2
                    color: Qt.alpha(Theme.m3_primary, 0.4)
                }
            }

            ColumnLayout {
                id: mainCol
                width: contentFlick.width
                spacing: 16

                // ─── 1. الترويسة التعبيرية (Expressive Header) ───
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 12

                    Rectangle {
                        width: 46; height: 46
                        radius: root.anyDragging ? 14 : 18
                        color: Theme.m3_primaryContainer
                        border.color: Qt.alpha(Theme.m3_primary, 0.25)
                        border.width: 1
                        Behavior on radius { NumberAnimation { duration: 240; easing.type: Easing.Bezier; easing.bezierCurve: root.springExpressive } }

                        Text {
                            anchors.centerIn: parent
                            text: "∿"
                            font.pixelSize: 22
                            font.weight: Font.Black
                            color: Theme.m3_onPrimaryContainer
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 3

                        RowLayout {
                            spacing: 8
                            Text {
                                text: "محرر منحنى Bezier"
                                font.pixelSize: 18
                                font.weight: Font.Black
                                color: Theme.m3_onSurface
                            }

                            Rectangle {
                                height: 20
                                width: statusLabel.implicitWidth + 14
                                radius: 10
                                color: root.isNew ? Theme.m3_tertiaryContainer : Theme.m3_secondaryContainer
                                Text {
                                    id: statusLabel
                                    anchors.centerIn: parent
                                    text: root.isNew ? "جديد" : "تعديل"
                                    font.pixelSize: 10
                                    font.weight: Font.Bold
                                    color: root.isNew ? Theme.m3_onTertiaryContainer : Theme.m3_onSecondaryContainer
                                }
                            }
                        }

                        Text {
                            text: "اسحب المقابض لتشكيل فيزياء الحركة والارتداد"
                            font.pixelSize: 11
                            color: Theme.m3_onSurfaceVariant
                        }
                    }

                    // زر إعادة الضبط السريع
                    Rectangle {
                        width: 36; height: 36
                        radius: resetM.pressed ? 10 : (resetM.containsMouse ? 14 : 18)
                        color: resetM.containsMouse ? Theme.m3_secondaryContainer : Theme.m3_surfaceContainerHigh
                        scale: resetM.pressed ? 0.88 : 1.0
                        rotation: resetM.pressed ? -90 : 0
                        Behavior on radius { NumberAnimation { duration: 220; easing.type: Easing.Bezier; easing.bezierCurve: root.springExpressive } }
                        Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.Bezier; easing.bezierCurve: root.springExpressive } }
                        Behavior on rotation { NumberAnimation { duration: 260; easing.type: Easing.Bezier; easing.bezierCurve: root.springExpressive } }

                        Text {
                            anchors.centerIn: parent
                            text: "↺"
                            color: resetM.containsMouse ? Theme.m3_onSecondaryContainer : Theme.m3_onSurfaceVariant
                            font.pixelSize: 16
                            font.weight: Font.Bold
                        }
                        MouseArea {
                            id: resetM
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.resetToExpressiveDefault()
                        }
                    }

                    // زر الإغلاق
                    Rectangle {
                        width: 36; height: 36
                        radius: closeM.pressed ? 10 : (closeM.containsMouse ? 14 : 18)
                        color: closeM.pressed
                               ? Theme.m3_errorContainer
                               : (closeM.containsMouse ? Qt.alpha(Theme.m3_onSurface, 0.12) : Theme.m3_surfaceContainerHigh)
                        scale: closeM.pressed ? 0.88 : 1.0
                        Behavior on radius { NumberAnimation { duration: 220; easing.type: Easing.Bezier; easing.bezierCurve: root.springExpressive } }
                        Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.Bezier; easing.bezierCurve: root.springExpressive } }
                        Behavior on color { ColorAnimation { duration: 150 } }

                        Text {
                            anchors.centerIn: parent
                            text: "✕"
                            color: closeM.pressed ? Theme.m3_onErrorContainer : Theme.m3_onSurfaceVariant
                            font.pixelSize: 13
                            font.weight: Font.Bold
                        }
                        MouseArea {
                            id: closeM
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.requestClose()
                        }
                    }
                }

                // ─── 2. القوالب الجاهزة واسم المنحنى ───
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    M3Dropdown {
                        id: presetDropdown
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        Layout.preferredHeight: 44

                        model: root.presetsModel
                        textRole: "name"
                        placeholderText: "القوالب الجاهزة…"
                        disabledType: "spring"
                        disabledBadgeText: "Spring"
                        enabledIcon: "✦"
                        disabledIcon: "〜"
                        popupMaxHeight: 280
                        popupMargin: 8

                        onActivated: function(index, item) {
                            root.applyPreset(item)
                        }
                    }

                    M3TextField {
                        id: nameField
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1.2
                        placeholderText: "اسم المنحنى"
                        text: root.curveName
                        onTextChanged: root.curveName = text
                    }
                }

                // ─── 3. منطقة الرسم البياني التفاعلية ───
                Rectangle {
                    id: graphArea
                    Layout.fillWidth: true
                    Layout.preferredHeight: width * 0.90
                    radius: root.anyDragging ? 24 : 32
                    color: Theme.m3_surfaceContainerLowest
                    border.color: root.anyDragging ? Theme.m3_primary : Qt.alpha(Theme.m3_outlineVariant, 0.5)
                    border.width: root.anyDragging ? 2 : 1

                    Behavior on radius { NumberAnimation { duration: 260; easing.type: Easing.Bezier; easing.bezierCurve: root.springExpressive } }
                    Behavior on border.color { ColorAnimation { duration: 180 } }
                    Behavior on border.width { NumberAnimation { duration: 180 } }

                    // شارة نسخ المعادلة
                    Rectangle {
                        anchors.top: parent.top
                        anchors.right: parent.right
                        anchors.margins: 12
                        z: 5
                        height: 28
                        width: formulaRow.implicitWidth + 18
                        radius: copyM.pressed ? 9 : 14
                        color: root.copiedFeedback
                               ? Theme.m3_tertiaryContainer
                               : (copyM.containsMouse ? Theme.m3_secondaryContainer : Qt.alpha(Theme.m3_surfaceContainerHigh, 0.9))
                        border.color: Qt.alpha(Theme.m3_outlineVariant, 0.35)
                        border.width: 1
                        scale: copyM.pressed ? 0.92 : 1.0

                        Behavior on radius { NumberAnimation { duration: 200; easing.type: Easing.Bezier; easing.bezierCurve: root.springFast } }
                        Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.Bezier; easing.bezierCurve: root.springFast } }
                        Behavior on color { ColorAnimation { duration: 180 } }

                        RowLayout {
                            id: formulaRow
                            anchors.centerIn: parent
                            spacing: 5
                            Text {
                                text: root.copiedFeedback ? "✓" : "⧉"
                                font.pixelSize: 11
                                font.weight: Font.Bold
                                color: root.copiedFeedback ? Theme.m3_onTertiaryContainer : Theme.m3_primary
                            }
                            Text {
                                text: root.copiedFeedback
                                      ? "تم النسخ!"
                                      : root.p1x.toFixed(2) + ", " + root.p1y.toFixed(2) + ", " + root.p2x.toFixed(2) + ", " + root.p2y.toFixed(2)
                                font.pixelSize: 10
                                font.weight: Font.Bold
                                color: root.copiedFeedback ? Theme.m3_onTertiaryContainer : Theme.m3_onSurface
                            }
                        }

                        MouseArea {
                            id: copyM
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.copyBezierFormula()
                        }
                    }

                    Canvas {
                        id: canvas
                        anchors.fill: parent
                        renderStrategy: Canvas.Threaded
                        renderTarget: Canvas.FramebufferObject
                        antialiasing: true
                        onWidthChanged: requestPaint()
                        onHeightChanged: requestPaint()
                        onPaint: {
                            var ctx = getContext("2d")
                            ctx.reset()
                            var pad = root.graphPad
                            var size = root.innerSize

                            ctx.strokeStyle = Qt.alpha(Theme.m3_onSurface, 0.045)
                            ctx.lineWidth = 1
                            ctx.beginPath()
                            for (var i = 0; i <= 10; ++i) {
                                var p = pad + size * i / 10
                                ctx.moveTo(p, pad); ctx.lineTo(p, pad + size)
                                ctx.moveTo(pad, p); ctx.lineTo(pad + size, p)
                            }
                            ctx.stroke()

                            var x0 = root.toPxX(0), y0 = root.toPxY(0)
                            var x3 = root.toPxX(1), y3 = root.toPxY(1)
                            var x1 = root.toPxX(root.p1x), y1 = root.toPxY(root.p1y)
                            var x2 = root.toPxX(root.p2x), y2 = root.toPxY(root.p2y)

                            var boxX = Math.min(x0, x3)
                            var boxY = Math.min(y0, y3)
                            var boxW = Math.abs(x3 - x0)
                            var boxH = Math.abs(y3 - y0)

                            ctx.fillStyle = Qt.alpha(Theme.m3_surfaceContainerHighest, 0.32)
                            ctx.fillRect(boxX, boxY, boxW, boxH)

                            ctx.strokeStyle = Qt.alpha(Theme.m3_primary, 0.22)
                            ctx.lineWidth = 1.2
                            ctx.strokeRect(boxX, boxY, boxW, boxH)

                            ctx.fillStyle = Qt.alpha(Theme.m3_onSurfaceVariant, 0.65)
                            ctx.font = "bold 9px sans-serif"
                            ctx.fillText("0.0", boxX - 18, y0 + 3)
                            ctx.fillText("1.0", boxX - 18, y3 + 3)

                            ctx.save()
                            ctx.setLineDash([4, 4])
                            ctx.strokeStyle = Qt.alpha(Theme.m3_onSurface, 0.22)
                            ctx.lineWidth = 1.2
                            ctx.beginPath()
                            ctx.moveTo(x0, y0)
                            ctx.lineTo(x3, y3)
                            ctx.stroke()
                            ctx.restore()

                            var topBound = Math.min(y0, y3, y1, y2)
                            var areaGrad = ctx.createLinearGradient(0, topBound, 0, y0)
                            areaGrad.addColorStop(0, Qt.alpha(Theme.m3_primary, 0.22))
                            areaGrad.addColorStop(0.7, Qt.alpha(Theme.m3_tertiary, 0.06))
                            areaGrad.addColorStop(1, Qt.alpha(Theme.m3_primary, 0.0))
                            ctx.fillStyle = areaGrad
                            ctx.beginPath()
                            ctx.moveTo(x0, y0)
                            ctx.bezierCurveTo(x1, y1, x2, y2, x3, y3)
                            ctx.lineTo(x3, y0)
                            ctx.closePath()
                            ctx.fill()

                            ctx.strokeStyle = drag1.pressed ? Theme.m3_primary : Qt.alpha(Theme.m3_primary, 0.6)
                            ctx.lineWidth = drag1.pressed ? 2.6 : 1.8
                            ctx.beginPath(); ctx.moveTo(x0, y0); ctx.lineTo(x1, y1); ctx.stroke()

                            ctx.strokeStyle = drag2.pressed ? Theme.m3_tertiary : Qt.alpha(Theme.m3_tertiary, 0.6)
                            ctx.lineWidth = drag2.pressed ? 2.6 : 1.8
                            ctx.beginPath(); ctx.moveTo(x3, y3); ctx.lineTo(x2, y2); ctx.stroke()

                            ctx.strokeStyle = Qt.alpha(Theme.m3_primary, root.anyDragging ? 0.25 : 0.14)
                            ctx.lineWidth = root.anyDragging ? 9 : 7
                            ctx.lineCap = "round"
                            ctx.beginPath()
                            ctx.moveTo(x0, y0)
                            ctx.bezierCurveTo(x1, y1, x2, y2, x3, y3)
                            ctx.stroke()

                            ctx.strokeStyle = Theme.m3_primary
                            ctx.lineWidth = 3.8
                            ctx.lineCap = "round"
                            ctx.beginPath()
                            ctx.moveTo(x0, y0)
                            ctx.bezierCurveTo(x1, y1, x2, y2, x3, y3)
                            ctx.stroke()

                            ctx.fillStyle = Theme.m3_surface
                            ctx.strokeStyle = Theme.m3_onSurfaceVariant
                            ctx.lineWidth = 2
                            ctx.beginPath(); ctx.arc(x0, y0, 4, 0, Math.PI * 2); ctx.fill(); ctx.stroke()
                            ctx.beginPath(); ctx.arc(x3, y3, 4, 0, Math.PI * 2); ctx.fill(); ctx.stroke()

                            var t = root.previewProgress
                            if (t > 0 && !root.anyDragging && root.previewPlaying) {
                                var mt = 1 - t
                                var bx = mt*mt*mt*x0 + 3*mt*mt*t*x1 + 3*mt*t*t*x2 + t*t*t*x3
                                var by = mt*mt*mt*y0 + 3*mt*mt*t*y1 + 3*mt*t*t*y2 + t*t*t*y3
                                var glow = ctx.createRadialGradient(bx, by, 0, bx, by, 16)
                                glow.addColorStop(0, Qt.alpha(Theme.m3_tertiary, 0.65))
                                glow.addColorStop(1, Qt.alpha(Theme.m3_tertiary, 0))
                                ctx.fillStyle = glow
                                ctx.beginPath(); ctx.arc(bx, by, 16, 0, Math.PI * 2); ctx.fill()

                                ctx.fillStyle = Theme.m3_tertiary
                                ctx.beginPath(); ctx.arc(bx, by, 5.5, 0, Math.PI * 2); ctx.fill()
                                ctx.strokeStyle = Theme.m3_surface
                                ctx.lineWidth = 1.8
                                ctx.stroke()
                            }
                        }
                    }

                    Connections {
                        target: root
                        function onP1xChanged() { canvas.requestPaint() }
                        function onP1yChanged() { canvas.requestPaint() }
                        function onP2xChanged() { canvas.requestPaint() }
                        function onP2yChanged() { canvas.requestPaint() }
                        function onPreviewProgressChanged() { canvas.requestPaint() }
                        function onViewSpanChanged() { canvas.requestPaint() }
                        function onAnyDraggingChanged() { canvas.requestPaint() }
                    }

                    // المقبض الأول (P1)
                    Item {
                        id: handle1Wrapper
                        width: 40; height: 40
                        x: root.toPxX(root.p1x) - width / 2
                        y: root.toPxY(root.p1y) - height / 2

                        Rectangle {
                            anchors.centerIn: parent
                            width: drag1.pressed ? 38 : (drag1.containsMouse ? 32 : 0)
                            height: width
                            radius: width / 2
                            color: Qt.alpha(Theme.m3_primary, 0.18)
                            Behavior on width { NumberAnimation { duration: 220; easing.type: Easing.Bezier; easing.bezierCurve: root.springExpressive } }
                        }

                        Rectangle {
                            id: handle1
                            anchors.centerIn: parent
                            width: 24; height: 24
                            radius: drag1.pressed ? 8 : (drag1.containsMouse ? 10 : 12)
                            color: Theme.m3_surface
                            border.color: Theme.m3_primary
                            border.width: drag1.pressed ? 5.5 : 4
                            scale: drag1.pressed ? 1.25 : (drag1.containsMouse ? 1.12 : 1.0)
                            rotation: drag1.pressed ? 45 : 0

                            Behavior on radius { NumberAnimation { duration: 220; easing.type: Easing.Bezier; easing.bezierCurve: root.springExpressive } }
                            Behavior on scale { NumberAnimation { duration: 240; easing.type: Easing.Bezier; easing.bezierCurve: root.springExpressive } }
                            Behavior on rotation { NumberAnimation { duration: 260; easing.type: Easing.Bezier; easing.bezierCurve: root.springExpressive } }

                            Rectangle {
                                anchors.centerIn: parent
                                width: 6; height: 6; radius: 3
                                color: Theme.m3_primary
                            }
                        }

                        MouseArea {
                            id: drag1
                            anchors.fill: parent
                            anchors.margins: -6
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            preventStealing: true
                            onPositionChanged: function(mouse) {
                                if (pressed) {
                                    var p = mapToItem(graphArea, mouse.x, mouse.y)
                                    root.p1x = root.clampX(root.fromPxX(p.x))
                                    root.p1y = root.clampY(root.fromPxY(p.y))
                                }
                            }
                        }
                    }

                    Rectangle {
                        visible: drag1.pressed
                        x: Math.max(10, Math.min(graphArea.width - width - 10, handle1Wrapper.x + handle1Wrapper.width / 2 - width / 2))
                        y: handle1Wrapper.y > 42 ? handle1Wrapper.y - height - 6 : handle1Wrapper.y + handle1Wrapper.height + 6
                        width: hud1Text.implicitWidth + 18
                        height: 26
                        radius: 13
                        color: Theme.m3_inverseSurface

                        Text {
                            id: hud1Text
                            anchors.centerIn: parent
                            text: "P1 (" + root.p1x.toFixed(2) + ", " + root.p1y.toFixed(2) + ")"
                            font.pixelSize: 10
                            font.weight: Font.Bold
                            color: Theme.m3_inverseOnSurface
                        }
                    }

                    // المقبض الثاني (P2)
                    Item {
                        id: handle2Wrapper
                        width: 40; height: 40
                        x: root.toPxX(root.p2x) - width / 2
                        y: root.toPxY(root.p2y) - height / 2

                        Rectangle {
                            anchors.centerIn: parent
                            width: drag2.pressed ? 38 : (drag2.containsMouse ? 32 : 0)
                            height: width
                            radius: width / 2
                            color: Qt.alpha(Theme.m3_tertiary, 0.18)
                            Behavior on width { NumberAnimation { duration: 220; easing.type: Easing.Bezier; easing.bezierCurve: root.springExpressive } }
                        }

                        Rectangle {
                            id: handle2
                            anchors.centerIn: parent
                            width: 24; height: 24
                            radius: drag2.pressed ? 8 : (drag2.containsMouse ? 10 : 12)
                            color: Theme.m3_surface
                            border.color: Theme.m3_tertiary
                            border.width: drag2.pressed ? 5.5 : 4
                            scale: drag2.pressed ? 1.25 : (drag2.containsMouse ? 1.12 : 1.0)
                            rotation: drag2.pressed ? 45 : 0

                            Behavior on radius { NumberAnimation { duration: 220; easing.type: Easing.Bezier; easing.bezierCurve: root.springExpressive } }
                            Behavior on scale { NumberAnimation { duration: 240; easing.type: Easing.Bezier; easing.bezierCurve: root.springExpressive } }
                            Behavior on rotation { NumberAnimation { duration: 260; easing.type: Easing.Bezier; easing.bezierCurve: root.springExpressive } }

                            Rectangle {
                                anchors.centerIn: parent
                                width: 6; height: 6; radius: 3
                                color: Theme.m3_tertiary
                            }
                        }

                        MouseArea {
                            id: drag2
                            anchors.fill: parent
                            anchors.margins: -6
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            preventStealing: true
                            onPositionChanged: function(mouse) {
                                if (pressed) {
                                    var p = mapToItem(graphArea, mouse.x, mouse.y)
                                    root.p2x = root.clampX(root.fromPxX(p.x))
                                    root.p2y = root.clampY(root.fromPxY(p.y))
                                }
                            }
                        }
                    }

                    Rectangle {
                        visible: drag2.pressed
                        x: Math.max(10, Math.min(graphArea.width - width - 10, handle2Wrapper.x + handle2Wrapper.width / 2 - width / 2))
                        y: handle2Wrapper.y > 42 ? handle2Wrapper.y - height - 6 : handle2Wrapper.y + handle2Wrapper.height + 6
                        width: hud2Text.implicitWidth + 18
                        height: 26
                        radius: 13
                        color: Theme.m3_inverseSurface

                        Text {
                            id: hud2Text
                            anchors.centerIn: parent
                            text: "P2 (" + root.p2x.toFixed(2) + ", " + root.p2y.toFixed(2) + ")"
                            font.pixelSize: 10
                            font.weight: Font.Bold
                            color: Theme.m3_inverseOnSurface
                        }
                    }
                }

                // ─── 4. بطاقة المعاينة الحية المنسقة بدون تداخل ───
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: previewCol.implicitHeight + 24
                    radius: 28
                    color: Theme.m3_surfaceContainerLow
                    border.color: Qt.alpha(Theme.m3_outlineVariant, 0.45)
                    border.width: 1

                    ColumnLayout {
                        id: previewCol
                        anchors.fill: parent
                        anchors.margins: 12
                        spacing: 10

                        // الصف الأول: زر التشغيل + العنوان + شارة الارتداد
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 10

                            Rectangle {
                                width: 34; height: 34
                                radius: playM.pressed ? 10 : (playM.containsMouse ? 13 : 17)
                                color: root.previewPlaying ? Theme.m3_secondaryContainer : Theme.m3_primary
                                scale: playM.pressed ? 0.88 : 1.0
                                Behavior on radius { NumberAnimation { duration: 220; easing.type: Easing.Bezier; easing.bezierCurve: root.springExpressive } }
                                Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.Bezier; easing.bezierCurve: root.springExpressive } }
                                Behavior on color { ColorAnimation { duration: 180 } }

                                Text {
                                    anchors.centerIn: parent
                                    text: root.previewPlaying ? "❚❚" : "▶"
                                    font.pixelSize: 11
                                    font.weight: Font.Bold
                                    color: root.previewPlaying ? Theme.m3_onSecondaryContainer : Theme.m3_onPrimary
                                }
                                MouseArea {
                                    id: playM
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.previewPlaying = !root.previewPlaying
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 1
                                Text {
                                    text: "معاينة إحساس الحركة"
                                    font.pixelSize: 12
                                    font.weight: Font.Black
                                    color: Theme.m3_onSurface
                                    elide: Text.ElideRight
                                    Layout.fillWidth: true
                                }
                                Text {
                                    text: root.previewPlaying ? "قيد التشغيل المستمر" : "متوقف مؤقتاً"
                                    font.pixelSize: 10
                                    color: Theme.m3_onSurfaceVariant
                                }
                            }

                            Rectangle {
                                visible: root.overshootPos > 0.01 || root.overshootNeg > 0.01
                                height: 24
                                width: ovText.implicitWidth + 16
                                radius: 12
                                color: Theme.m3_tertiaryContainer
                                border.color: Qt.alpha(Theme.m3_tertiary, 0.25)
                                border.width: 1
                                Text {
                                    id: ovText
                                    anchors.centerIn: parent
                                    text: "ارتداد +" + Math.round(Math.max(root.overshootPos, root.overshootNeg) * 100) + "%"
                                    font.pixelSize: 10
                                    font.weight: Font.Bold
                                    color: Theme.m3_onTertiaryContainer
                                }
                            }
                        }

                        // الصف الثاني: مسرح المعاينة الحركية
                        Rectangle {
                            Layout.fillWidth: true
                            height: 46
                            radius: 18
                            color: Theme.m3_surfaceContainerLowest
                            border.color: Qt.alpha(Theme.m3_outlineVariant, 0.3)
                            border.width: 1
                            clip: true

                            Item {
                                id: previewTrack
                                anchors.fill: parent
                                property real margin: 20
                                property real dotHalf: previewDot.width / 2
                                readonly property real fixedLeft: margin
                                readonly property real fixedRight: width - margin
                                readonly property real overshootSpan: 1 + root.overshootPos + root.overshootNeg
                                readonly property real solidLeftX: fixedLeft + root.overshootNeg / overshootSpan * (fixedRight - fixedLeft)
                                readonly property real solidRightX: fixedRight - root.overshootPos / overshootSpan * (fixedRight - fixedLeft)
                                readonly property real travelStart: solidLeftX - dotHalf
                                readonly property real travelEnd: solidRightX - dotHalf
                                property real animVal: 0

                                Canvas {
                                    id: trackCanvas
                                    visible: root.previewMode === 0
                                    anchors.left: parent.left; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; height: 6
                                    onWidthChanged: requestPaint()
                                    onPaint: {
                                        var ctx = getContext("2d"); ctx.reset(); var y = height / 2
                                        ctx.strokeStyle = Qt.alpha(Theme.m3_onSurface, 0.16); ctx.lineWidth = 3; ctx.lineCap = "round"
                                        ctx.save(); ctx.setLineDash([0.1, 3.2]); ctx.beginPath(); ctx.moveTo(previewTrack.fixedLeft, y); ctx.lineTo(previewTrack.solidLeftX, y); ctx.stroke(); ctx.beginPath(); ctx.moveTo(previewTrack.solidRightX, y); ctx.lineTo(previewTrack.fixedRight, y); ctx.stroke(); ctx.restore()
                                        ctx.beginPath(); ctx.moveTo(previewTrack.solidLeftX, y); ctx.lineTo(previewTrack.solidRightX, y); ctx.stroke()
                                    }
                                }
                                Connections {
                                    target: root
                                    function onOvershootPosChanged() { trackCanvas.requestPaint() }
                                    function onOvershootNegChanged() { trackCanvas.requestPaint() }
                                }

                                Rectangle { visible: root.previewMode === 0; width: 6; height: 6; radius: 3; anchors.verticalCenter: parent.verticalCenter; anchors.left: parent.left; anchors.leftMargin: previewTrack.margin - 3; color: Qt.alpha(Theme.m3_onSurface, 0.35) }
                                Rectangle { visible: root.previewMode === 0; width: 6; height: 6; radius: 3; anchors.verticalCenter: parent.verticalCenter; anchors.right: parent.right; anchors.rightMargin: previewTrack.margin - 3; color: Qt.alpha(Theme.m3_onSurface, 0.35) }

                                Rectangle {
                                    width: 34; height: 34
                                    radius: root.previewMode === 2 ? 11 : 17
                                    anchors.verticalCenter: parent.verticalCenter
                                    x: root.previewMode === 0
                                       ? (previewTrack.travelStart + previewTrack.animVal * (previewTrack.travelEnd - previewTrack.travelStart) - 6)
                                       : (parent.width / 2 - width / 2)
                                    scale: root.previewMode === 1 ? (0.50 + previewTrack.animVal * 0.70) : 1.0
                                    rotation: root.previewMode === 2 ? (previewTrack.animVal * 180) : 0
                                    color: Qt.alpha(Theme.m3_primary, 0.22)
                                }

                                Rectangle {
                                    id: previewDot
                                    width: 22; height: 22
                                    radius: root.previewMode === 2 ? 7 : 11
                                    anchors.verticalCenter: parent.verticalCenter
                                    x: root.previewMode === 0
                                       ? (previewTrack.travelStart + previewTrack.animVal * (previewTrack.travelEnd - previewTrack.travelStart))
                                       : (parent.width / 2 - width / 2)
                                    scale: root.previewMode === 1 ? (0.50 + previewTrack.animVal * 0.70) : 1.0
                                    rotation: root.previewMode === 2 ? (previewTrack.animVal * 180) : 0
                                    color: Theme.m3_primary
                                    border.color: Theme.m3_surface
                                    border.width: 2.5

                                    Rectangle {
                                        visible: root.previewMode === 2
                                        anchors.top: parent.top
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        anchors.topMargin: 3
                                        width: 4; height: 4; radius: 2
                                        color: Theme.m3_onPrimary
                                    }
                                }

                                SequentialAnimation {
                                    running: previewTrack.visible && root.visible && !root.anyDragging && root.previewPlaying
                                    loops: Animation.Infinite
                                    ParallelAnimation {
                                        NumberAnimation {
                                            target: previewTrack
                                            property: "animVal"
                                            from: 0; to: 1
                                            duration: root.previewDuration
                                            easing.type: Easing.Bezier
                                            easing.bezierCurve: [root.p1x, root.p1y, root.p2x, root.p2y, 1, 1]
                                        }
                                        NumberAnimation {
                                            target: root
                                            property: "previewProgress"
                                            from: 0; to: 1
                                            duration: root.previewDuration
                                            easing.type: Easing.Linear
                                        }
                                    }
                                    PauseAnimation { duration: root.previewPause }
                                    ScriptAction { script: { previewTrack.animVal = 0; root.previewProgress = 0 } }
                                    PauseAnimation { duration: root.previewPause }
                                }
                            }
                        }

                        // الصف الثالث: شريط مبدل أنماط المعاينة
                        Rectangle {
                            Layout.fillWidth: true
                            height: 36
                            radius: 18
                            color: Theme.m3_surfaceContainerHigh
                            border.color: Qt.alpha(Theme.m3_outlineVariant, 0.25)
                            border.width: 1

                            Item {
                                id: segContainer
                                anchors.fill: parent
                                anchors.margins: 3

                                readonly property real tabWidth: width / 3

                                Rectangle {
                                    width: segContainer.tabWidth
                                    height: parent.height
                                    radius: 15
                                    x: root.previewMode * segContainer.tabWidth
                                    color: Theme.m3_secondaryContainer
                                    border.color: Qt.alpha(Theme.m3_secondary, 0.25)
                                    border.width: 1

                                    Behavior on x {
                                        NumberAnimation {
                                            duration: 300
                                            easing.type: Easing.Bezier
                                            easing.bezierCurve: root.springExpressive
                                        }
                                    }
                                }

                                Row {
                                    anchors.fill: parent

                                    Repeater {
                                        model: [
                                            { icon: "⇄", label: "انتقال أفقي" },
                                            { icon: "⤢", label: "تكبير وحجم" },
                                            { icon: "↻", label: "تدوير وزاوية" }
                                        ]
                                        delegate: Item {
                                            required property int index
                                            required property var modelData
                                            width: segContainer.tabWidth
                                            height: segContainer.height

                                            RowLayout {
                                                anchors.centerIn: parent
                                                spacing: 5
                                                Text {
                                                    text: modelData.icon
                                                    font.pixelSize: 11
                                                    font.weight: Font.Bold
                                                    color: root.previewMode === index ? Theme.m3_onSecondaryContainer : Theme.m3_onSurfaceVariant
                                                }
                                                Text {
                                                    text: modelData.label
                                                    font.pixelSize: 11
                                                    font.weight: root.previewMode === index ? Font.Black : Font.Medium
                                                    color: root.previewMode === index ? Theme.m3_onSecondaryContainer : Theme.m3_onSurfaceVariant
                                                }
                                            }

                                            MouseArea {
                                                anchors.fill: parent
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: root.previewMode = index
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // ─── 5. بطاقات الإدخال الرقمي الدقيق (Tonal Cards) ───
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    Rectangle {
                        Layout.fillWidth: true
                        radius: 24
                        color: Qt.alpha(Theme.m3_primaryContainer, drag1.pressed ? 0.65 : 0.36)
                        border.color: drag1.pressed ? Theme.m3_primary : Qt.alpha(Theme.m3_primary, 0.25)
                        border.width: drag1.pressed ? 1.5 : 1
                        implicitHeight: p1Col.implicitHeight + 22
                        Behavior on color { ColorAnimation { duration: 180 } }

                        ColumnLayout {
                            id: p1Col
                            anchors.fill: parent
                            anchors.margins: 11
                            spacing: 8

                            RowLayout {
                                spacing: 6
                                Rectangle { width: 10; height: 10; radius: 5; color: Theme.m3_primary }
                                Text { text: "نقطة P1"; font.pixelSize: 11; font.weight: Font.Black; color: Theme.m3_onSurface }
                            }

                            RowLayout {
                                Layout.fillWidth: true; spacing: 6
                                Text { text: "X"; color: Theme.m3_primary; font.pixelSize: 11; font.weight: Font.Black }
                                M3SpinBox { Layout.fillWidth: true; realFrom: 0; realTo: 1; realStepSize: 0.01; decimals: 2; realValue: root.p1x; onRealValueChanged: root.p1x = root.clampX(realValue) }
                            }
                            RowLayout {
                                Layout.fillWidth: true; spacing: 6
                                Text { text: "Y"; color: Theme.m3_primary; font.pixelSize: 11; font.weight: Font.Black }
                                M3SpinBox { Layout.fillWidth: true; realFrom: -2; realTo: 2; realStepSize: 0.01; decimals: 2; realValue: root.p1y; onRealValueChanged: root.p1y = root.clampY(realValue) }
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        radius: 24
                        color: Qt.alpha(Theme.m3_tertiaryContainer, drag2.pressed ? 0.65 : 0.36)
                        border.color: drag2.pressed ? Theme.m3_tertiary : Qt.alpha(Theme.m3_tertiary, 0.25)
                        border.width: drag2.pressed ? 1.5 : 1
                        implicitHeight: p2Col.implicitHeight + 22
                        Behavior on color { ColorAnimation { duration: 180 } }

                        ColumnLayout {
                            id: p2Col
                            anchors.fill: parent
                            anchors.margins: 11
                            spacing: 8

                            RowLayout {
                                spacing: 6
                                Rectangle { width: 10; height: 10; radius: 5; color: Theme.m3_tertiary }
                                Text { text: "نقطة P2"; font.pixelSize: 11; font.weight: Font.Black; color: Theme.m3_onSurface }
                            }

                            RowLayout {
                                Layout.fillWidth: true; spacing: 6
                                Text { text: "X"; color: Theme.m3_tertiary; font.pixelSize: 11; font.weight: Font.Black }
                                M3SpinBox { Layout.fillWidth: true; realFrom: 0; realTo: 1; realStepSize: 0.01; decimals: 2; realValue: root.p2x; onRealValueChanged: root.p2x = root.clampX(realValue) }
                            }
                            RowLayout {
                                Layout.fillWidth: true; spacing: 6
                                Text { text: "Y"; color: Theme.m3_tertiary; font.pixelSize: 11; font.weight: Font.Black }
                                M3SpinBox { Layout.fillWidth: true; realFrom: -2; realTo: 2; realStepSize: 0.01; decimals: 2; realValue: root.p2y; onRealValueChanged: root.p2y = root.clampY(realValue) }
                            }
                        }
                    }
                }

                // ─── 6. شريط الأزرار السفلي التعبيري ───
                RowLayout {
                    Layout.fillWidth: true
                    Layout.topMargin: 4
                    spacing: 10

                    Rectangle {
                        width: 50; height: 50
                        radius: editM.pressed ? 14 : (editM.containsMouse ? 19 : 25)
                        color: editM.containsMouse ? Qt.alpha(Theme.m3_secondary, 0.28) : Theme.m3_secondaryContainer
                        scale: editM.pressed ? 0.90 : 1.0
                        Behavior on radius { NumberAnimation { duration: 240; easing.type: Easing.Bezier; easing.bezierCurve: root.springExpressive } }
                        Behavior on scale { NumberAnimation { duration: 240; easing.type: Easing.Bezier; easing.bezierCurve: root.springExpressive } }

                        Text { anchors.centerIn: parent; text: "✎"; font.pixelSize: 17; color: Theme.m3_onSecondaryContainer }
                        MouseArea { id: editM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: nameField.forceActiveFocus() }
                    }

                    Rectangle {
                        visible: !root.isNew
                        width: 50; height: 50
                        radius: delM.pressed ? 14 : (delM.containsMouse ? 19 : 25)
                        color: delM.containsMouse ? Theme.m3_errorContainer : Qt.alpha(Theme.m3_errorContainer, 0.7)
                        border.color: Qt.alpha(Theme.m3_error, 0.35)
                        border.width: 1
                        scale: delM.pressed ? 0.90 : 1.0
                        Behavior on radius { NumberAnimation { duration: 240; easing.type: Easing.Bezier; easing.bezierCurve: root.springExpressive } }
                        Behavior on scale { NumberAnimation { duration: 240; easing.type: Easing.Bezier; easing.bezierCurve: root.springExpressive } }

                        Text { anchors.centerIn: parent; text: "🗑"; font.pixelSize: 16; color: Theme.m3_onErrorContainer }
                        MouseArea { id: delM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.removeCurrent() }
                    }

                    Item { Layout.fillWidth: true }

                    Rectangle {
                        width: saveRow.implicitWidth + 42
                        height: 54
                        radius: saveM.pressed ? 16 : (saveM.containsMouse ? 21 : 27)
                        color: !root.canSave
                               ? Qt.alpha(Theme.m3_onSurface, 0.12)
                               : (saveM.containsMouse ? Qt.darker(Theme.m3_primary, 1.08) : Theme.m3_primary)
                        scale: (saveM.pressed && root.canSave) ? 0.94 : 1.0
                        opacity: root.canSave ? 1.0 : 0.65

                        Behavior on radius { NumberAnimation { duration: 260; easing.type: Easing.Bezier; easing.bezierCurve: root.springExpressive } }
                        Behavior on scale { NumberAnimation { duration: 260; easing.type: Easing.Bezier; easing.bezierCurve: root.springExpressive } }
                        Behavior on color { ColorAnimation { duration: 180 } }

                        RowLayout {
                            id: saveRow
                            anchors.centerIn: parent
                            spacing: 8
                            Text {
                                text: "✓"
                                color: root.canSave ? Theme.m3_onPrimary : Theme.m3_onSurfaceVariant
                                font.pixelSize: 16
                                font.weight: Font.Black
                            }
                            Text {
                                text: root.isNew ? "إضافة المنحنى" : "حفظ التعديلات"
                                color: root.canSave ? Theme.m3_onPrimary : Theme.m3_onSurfaceVariant
                                font.pixelSize: 14
                                font.weight: Font.Bold
                            }
                        }

                        MouseArea {
                            id: saveM
                            anchors.fill: parent
                            enabled: root.canSave
                            hoverEnabled: true
                            cursorShape: root.canSave ? Qt.PointingHandCursor : Qt.ForbiddenCursor
                            onClicked: {
                                root.save()
                                root.requestClose()
                            }
                        }
                    }
                }
            }
        }
    }
}