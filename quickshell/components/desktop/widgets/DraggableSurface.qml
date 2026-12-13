// DraggableSurface.qml
import QtQuick

Item {
    id: root

    property string   widgetKey:    ""
    property bool     active:       true
    property bool     dragEnabled:  true
    property bool     held:         false
    property bool     dragging:     false
    property bool     resizing:     false
    property point    pressPos:     Qt.point(0, 0)
    property real     startX:       0
    property real     startY:       0
    property int      holdDuration: 550
    property int      borderRadius: 32
    property bool     preDragHint:  false
    property alias    content:      contentLoader.sourceComponent
    property QtObject editState:    null

    property alias contentSource: contentLoader.source   // ★ جديد
    property alias loadedItem:    contentLoader.item 

    property real widgetWidth: {
        if (WidgetPositions.getSize) {
            const s = WidgetPositions.getSize(widgetKey)
            if (s.w > 0) return s.w
        }
        return contentLoader.item
            ? (contentLoader.item.implicitWidth  || contentLoader.item.width  || 300)
            : 300
    }

    property real widgetHeight: {
        if (WidgetPositions.getSize) {
            const s = WidgetPositions.getSize(widgetKey)
            if (s.h > 0) return s.h
        }
        return contentLoader.item
            ? (contentLoader.item.implicitHeight || contentLoader.item.height || 200)
            : 200
    }

    property real minWidth:  220
    property real minHeight: 140
    property real maxWidth:  root.parent ? root.parent.width  : 2000
    property real maxHeight: root.parent ? root.parent.height : 2000

    width:   widgetWidth
    height:  widgetHeight
    x:       WidgetPositions.getPos(widgetKey).x
    y:       WidgetPositions.getPos(widgetKey).y
    z:       held ? 1000 : 1
    visible: active

    Component.onCompleted: {
        if (editState && editState.widgets)
            editState.widgets.push(root)
    }

    Component.onDestruction: {
        if (!editState || !editState.widgets) return
        const i = editState.widgets.indexOf(root)
        if (i >= 0) editState.widgets.splice(i, 1)
    }

    onHeldChanged: {
        if (held && editState)
            editState.activeWidgetKey = widgetKey
        else if (!held && editState && editState.activeWidgetKey === widgetKey)
            editState.activeWidgetKey = ""
    }

    function clampX(v)      { return Math.max(0, Math.min(root.parent.width  - root.width,  v)) }
    function clampY(v)      { return Math.max(0, Math.min(root.parent.height - root.height, v)) }
    function clampWidth(v)  { return Math.max(root.minWidth,  Math.min(root.maxWidth,  v)) }
    function clampHeight(v) { return Math.max(root.minHeight, Math.min(root.maxHeight, v)) }

    function persistPosition() { WidgetPositions.setPos(root.widgetKey, root.x, root.y) }
    function persistSize() {
        if (WidgetPositions.setSize)
            WidgetPositions.setSize(root.widgetKey, root.width, root.height)
    }
    function persistGeometry() { persistPosition(); persistSize() }

    function containsScenePoint(sceneX, sceneY) {
        const p = root.mapFromItem(root.parent, sceneX, sceneY)
        return p.x >= 0 && p.x <= root.width && p.y >= 0 && p.y <= root.height
    }

    function exitEditMode() {
        root.dragging    = false
        root.resizing    = false
        root.preDragHint = false
        root.held        = false
        root.persistGeometry()
    }

    // ── المحتوى — يُنشأ/يُدمر حسب active ───────────────────────────────
    Loader {
        id: contentLoader
        anchors.fill: parent
        active:  root.active
        enabled: !root.held
        asynchronous:  true
    }

    // ── إطار وضع التعديل ─────────────────────────────────────────────────
    Rectangle {
        anchors.fill: parent
        visible: root.held
        color: "transparent"
        radius: root.borderRadius
        border.width: 2
        border.color: Qt.rgba(1, 1, 1, 0.48)
        z: 2
    }

    Rectangle {
        visible: root.held
        width: 34; height: 34
        radius: 17
        anchors.top:         parent.top
        anchors.right:       parent.right
        anchors.topMargin:   -10
        anchors.rightMargin: -10
        color:        Qt.rgba(0.06, 0.06, 0.06, 0.92)
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.18)
        z: 3

        Text {
            anchors.centerIn: parent
            text: "⋮⋮"
            color: "white"
            font.pixelSize: 14
            font.weight: Font.Bold
        }
    }

    Rectangle {
        id: ghost
        parent:  (root.dragging && root.parent) ? root.parent : root
        visible: root.dragging
        x:       parent === root ? 0 : root.x
        y:       parent === root ? 0 : root.y
        width:   root.width
        height:  root.height
        radius:  root.borderRadius
        color:        Qt.rgba(1, 1, 1, 0.06)
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.12)
        z: 900
    }

    // ── مكوّنات المقابض ───────────────────────────────────────────────────
    component CornerHandle: Rectangle {
        width: 22; height: 22
        radius: 6
        visible: root.held
        color:        Qt.rgba(0.06, 0.06, 0.06, 0.88)
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.35)
        z: 5

        Text {
            anchors.centerIn: parent
            text: "⤡"
            color: "white"
            font.pixelSize: 13
        }
    }

    component EdgeHandle: Rectangle {
        property bool horizontal: false
        visible: root.held
        width:  horizontal ? 36 : 10
        height: horizontal ? 10 : 36
        radius: 5
        color:        Qt.rgba(0.06, 0.06, 0.06, 0.75)
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.28)
        z: 5
    }

    // ── زاوية أسفل يمين ──────────────────────────────────────────────────
    CornerHandle {
        anchors.bottom:       parent.bottom
        anchors.right:        parent.right
        anchors.bottomMargin: -8
        anchors.rightMargin:  -8
        MouseArea {
            anchors.fill: parent; anchors.margins: -6
            cursorShape: Qt.SizeFDiagCursor
            preventStealing: true
            property real startW:  0
            property real startH:  0
            property real startMX: 0
            property real startMY: 0
            onPressed: function(mouse) {
                root.resizing = true
                const p = parent.mapToItem(root.parent, mouse.x, mouse.y)
                startMX = p.x; startMY = p.y
                startW = root.width; startH = root.height
            }
            onPositionChanged: function(mouse) {
                if (!pressed) return
                const p = parent.mapToItem(root.parent, mouse.x, mouse.y)
                root.widgetWidth  = root.clampWidth(startW  + (p.x - startMX))
                root.widgetHeight = root.clampHeight(startH + (p.y - startMY))
            }
            onReleased: { root.resizing = false; root.persistGeometry() }
            onCanceled: { root.resizing = false; root.persistGeometry() }
        }
    }

    // ── زاوية أسفل يسار ──────────────────────────────────────────────────
    CornerHandle {
        anchors.bottom:      parent.bottom
        anchors.left:        parent.left
        anchors.bottomMargin: -8
        anchors.leftMargin:  -8
        rotation: 90
        MouseArea {
            anchors.fill: parent; anchors.margins: -6
            cursorShape: Qt.SizeBDiagCursor
            preventStealing: true
            property real startW:     0
            property real startH:     0
            property real startMX:    0
            property real startMY:    0
            property real startRootX: 0
            onPressed: function(mouse) {
                root.resizing = true
                const p = parent.mapToItem(root.parent, mouse.x, mouse.y)
                startMX = p.x; startMY = p.y
                startW = root.width; startH = root.height
                startRootX = root.x
            }
            onPositionChanged: function(mouse) {
                if (!pressed) return
                const p = parent.mapToItem(root.parent, mouse.x, mouse.y)
                const newW = root.clampWidth(startW + (startMX - p.x))
                root.x = root.clampX(startRootX + (startW - newW))
                root.widgetWidth  = newW
                root.widgetHeight = root.clampHeight(startH + (p.y - startMY))
            }
            onReleased: { root.resizing = false; root.persistGeometry() }
            onCanceled: { root.resizing = false; root.persistGeometry() }
        }
    }

    // ── زاوية أعلى يمين ──────────────────────────────────────────────────
    CornerHandle {
        anchors.top:         parent.top
        anchors.right:       parent.right
        anchors.topMargin:   -8
        anchors.rightMargin: -8
        rotation: 90
        MouseArea {
            anchors.fill: parent; anchors.margins: -6
            cursorShape: Qt.SizeBDiagCursor
            preventStealing: true
            property real startW:     0
            property real startH:     0
            property real startMX:    0
            property real startMY:    0
            property real startRootY: 0
            onPressed: function(mouse) {
                root.resizing = true
                const p = parent.mapToItem(root.parent, mouse.x, mouse.y)
                startMX = p.x; startMY = p.y
                startW = root.width; startH = root.height
                startRootY = root.y
            }
            onPositionChanged: function(mouse) {
                if (!pressed) return
                const p = parent.mapToItem(root.parent, mouse.x, mouse.y)
                const newH = root.clampHeight(startH + (startMY - p.y))
                root.y = root.clampY(startRootY + (startH - newH))
                root.widgetWidth  = root.clampWidth(startW + (p.x - startMX))
                root.widgetHeight = newH
            }
            onReleased: { root.resizing = false; root.persistGeometry() }
            onCanceled: { root.resizing = false; root.persistGeometry() }
        }
    }

    // ── زاوية أعلى يسار ──────────────────────────────────────────────────
    CornerHandle {
        anchors.top:        parent.top
        anchors.left:       parent.left
        anchors.topMargin:  -8
        anchors.leftMargin: -8
        MouseArea {
            anchors.fill: parent; anchors.margins: -6
            cursorShape: Qt.SizeFDiagCursor
            preventStealing: true
            property real startW:     0
            property real startH:     0
            property real startMX:    0
            property real startMY:    0
            property real startRootX: 0
            property real startRootY: 0
            onPressed: function(mouse) {
                root.resizing = true
                const p = parent.mapToItem(root.parent, mouse.x, mouse.y)
                startMX = p.x; startMY = p.y
                startW = root.width; startH = root.height
                startRootX = root.x; startRootY = root.y
            }
            onPositionChanged: function(mouse) {
                if (!pressed) return
                const p = parent.mapToItem(root.parent, mouse.x, mouse.y)
                const newW = root.clampWidth(startW  + (startMX - p.x))
                const newH = root.clampHeight(startH + (startMY - p.y))
                root.x = root.clampX(startRootX + (startW - newW))
                root.y = root.clampY(startRootY + (startH - newH))
                root.widgetWidth  = newW
                root.widgetHeight = newH
            }
            onReleased: { root.resizing = false; root.persistGeometry() }
            onCanceled: { root.resizing = false; root.persistGeometry() }
        }
    }

    // ── حافة يمين ────────────────────────────────────────────────────────
    EdgeHandle {
        anchors.right:          parent.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.rightMargin:    -4
        MouseArea {
            anchors.fill: parent; anchors.margins: -5
            cursorShape: Qt.SizeHorCursor
            preventStealing: true
            property real startW:  0
            property real startMX: 0
            onPressed: function(mouse) {
                root.resizing = true
                const p = parent.mapToItem(root.parent, mouse.x, mouse.y)
                startMX = p.x; startW = root.width
            }
            onPositionChanged: function(mouse) {
                if (!pressed) return
                const p = parent.mapToItem(root.parent, mouse.x, mouse.y)
                root.widgetWidth = root.clampWidth(startW + (p.x - startMX))
            }
            onReleased: { root.resizing = false; root.persistGeometry() }
            onCanceled: { root.resizing = false; root.persistGeometry() }
        }
    }

    // ── حافة يسار ────────────────────────────────────────────────────────
    EdgeHandle {
        anchors.left:           parent.left
        anchors.verticalCenter: parent.verticalCenter
        anchors.leftMargin:     -4
        MouseArea {
            anchors.fill: parent; anchors.margins: -5
            cursorShape: Qt.SizeHorCursor
            preventStealing: true
            property real startW:     0
            property real startMX:    0
            property real startRootX: 0
            onPressed: function(mouse) {
                root.resizing = true
                const p = parent.mapToItem(root.parent, mouse.x, mouse.y)
                startMX = p.x; startW = root.width; startRootX = root.x
            }
            onPositionChanged: function(mouse) {
                if (!pressed) return
                const p = parent.mapToItem(root.parent, mouse.x, mouse.y)
                const newW = root.clampWidth(startW + (startMX - p.x))
                root.x = root.clampX(startRootX + (startW - newW))
                root.widgetWidth = newW
            }
            onReleased: { root.resizing = false; root.persistGeometry() }
            onCanceled: { root.resizing = false; root.persistGeometry() }
        }
    }

    // ── حافة أسفل ────────────────────────────────────────────────────────
    EdgeHandle {
        horizontal: true
        anchors.bottom:           parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottomMargin:     -4
        MouseArea {
            anchors.fill: parent; anchors.margins: -5
            cursorShape: Qt.SizeVerCursor
            preventStealing: true
            property real startH:  0
            property real startMY: 0
            onPressed: function(mouse) {
                root.resizing = true
                const p = parent.mapToItem(root.parent, mouse.x, mouse.y)
                startMY = p.y; startH = root.height
            }
            onPositionChanged: function(mouse) {
                if (!pressed) return
                const p = parent.mapToItem(root.parent, mouse.x, mouse.y)
                root.widgetHeight = root.clampHeight(startH + (p.y - startMY))
            }
            onReleased: { root.resizing = false; root.persistGeometry() }
            onCanceled: { root.resizing = false; root.persistGeometry() }
        }
    }

    // ── حافة أعلى ────────────────────────────────────────────────────────
    EdgeHandle {
        horizontal: true
        anchors.top:              parent.top
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.topMargin:        -4
        MouseArea {
            anchors.fill: parent; anchors.margins: -5
            cursorShape: Qt.SizeVerCursor
            preventStealing: true
            property real startH:     0
            property real startMY:    0
            property real startRootY: 0
            onPressed: function(mouse) {
                root.resizing = true
                const p = parent.mapToItem(root.parent, mouse.x, mouse.y)
                startMY = p.y; startH = root.height; startRootY = root.y
            }
            onPositionChanged: function(mouse) {
                if (!pressed) return
                const p = parent.mapToItem(root.parent, mouse.x, mouse.y)
                const newH = root.clampHeight(startH + (startMY - p.y))
                root.y = root.clampY(startRootY + (startH - newH))
                root.widgetHeight = newH
            }
            onReleased: { root.resizing = false; root.persistGeometry() }
            onCanceled: { root.resizing = false; root.persistGeometry() }
        }
    }

    // ── أنيميشن ───────────────────────────────────────────────────────────
    scale:   held ? 1.03 : 1.0
    opacity: held ? 0.92 : 1.0

    Behavior on scale   { NumberAnimation { duration: 140; easing.type: Easing.OutBack } }
    Behavior on opacity { NumberAnimation { duration: 120 } }

    // ── منطقة السحب الرئيسية ─────────────────────────────────────────────
    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled:            root.held || root.preDragHint
        acceptedButtons:         Qt.LeftButton
        enabled:                 root.dragEnabled && !root.resizing
        propagateComposedEvents: true
        preventStealing:         true
        cursorShape: root.dragging
            ? Qt.ClosedHandCursor
            : (root.held || root.preDragHint ? Qt.OpenHandCursor : Qt.ArrowCursor)
        z: root.held ? 4 : -1

        onPressed: function(mouse) {
            root.pressPos = Qt.point(mouse.x, mouse.y)
            root.startX   = root.x
            root.startY   = root.y

            if (root.held) {
                root.dragging = true
                return
            }

            dragTimer.restart()
            hintTimer.restart()
            root.preDragHint = false
        }

        onPositionChanged: function(mouse) {
            if (!root.dragging) return
            const mapped = root.mapToItem(root.parent, mouse.x, mouse.y)
            root.x = root.clampX(mapped.x - root.pressPos.x)
            root.y = root.clampY(mapped.y - root.pressPos.y)
        }

        onReleased: function(mouse) {
            dragTimer.stop()
            hintTimer.stop()
            root.preDragHint = false
            if (root.dragging) {
                root.dragging = false
                root.persistGeometry()
            }
        }

        onCanceled: {
            dragTimer.stop()
            hintTimer.stop()
            root.preDragHint = false
            if (root.dragging) {
                root.dragging = false
                root.persistGeometry()
            }
        }
    }

    Timer {
        id: hintTimer
        interval: Math.max(180, Math.floor(root.holdDuration * 0.5))
        repeat: false
        onTriggered: { if (!root.held) root.preDragHint = true }
    }

    Timer {
        id: dragTimer
        interval: root.holdDuration
        repeat: false
        onTriggered: {
            root.preDragHint = false
            root.held        = true
            root.dragging    = false
            if (editState)
                editState.activeWidgetKey = root.widgetKey
            ma.forceActiveFocus()
        }
    }
}