// components/StepSlider.qml
import QtQuick
import QtQuick.Controls
import qs.themes 1.0

Item {
    id: root

    implicitWidth:  parent ? parent.width : 300
    implicitHeight: trackThickness

    property var    steps:        []
    property int    currentIndex: 0
    readonly property var currentValue: steps.length > 0 ? steps[currentIndex] : null

    property real   trackThickness: 35
    property real   handleWidth:    5
    property real   handleHeight:   50
    property real   handleGap:      6
    property real   dotSize:        6
    property bool   showToolTip:    true
    property bool   scrollEnabled:  true
    property string iconText:       ""
    property int    iconSize:       20
    property bool   useAnim:        true

    property color colPrimary:              Theme.m3_primary
    property color colOnPrimary:            Theme.m3_onPrimary
    property color colSecondaryContainer:   Theme.m3_secondaryContainer
    property color colOnSecondaryContainer: Theme.m3_onSecondaryContainer

    signal picked(int index, var value)

    readonly property int  _count:   steps.length
    readonly property real _usable:  width - handleGap * 2
    
    // 1. المركز المنطقي (يقفز فوراً)
    readonly property real _logicalCenter: _count > 1
        ? handleGap + (currentIndex / (_count - 1)) * _usable
        : width / 2

    // 2. المركز الحركي (يتحرك بنعومة، يلغي أي اهتزاز)
    property real _animCenter: _logicalCenter
    Behavior on _animCenter {
        NumberAnimation { duration: root.useAnim ? 150 : 0; easing.type: Easing.OutQuad }
    }

    // 3. الفراغ الحركي (يتقلص بنعومة)
    property real baseVisualGap: 6
    property real _currentGap: dragArea.pressed ? (baseVisualGap - 1) : baseVisualGap
    Behavior on _currentGap {
        NumberAnimation { duration: root.useAnim ? 120 : 0; easing.type: Easing.OutQuad }
    }

    // 4. عرض المقبض الحركي (يتقلص بنعومة)
    property real _currentHandleWidth: dragArea.pressed ? Math.max(3, root.handleWidth * 0.6) : root.handleWidth
    Behavior on _currentHandleWidth {
        NumberAnimation { duration: root.useAnim ? 120 : 0; easing.type: Easing.OutQuad }
    }

    function _indexFromX(px) {
        if (_count <= 1) return 0
        const rel = (px - handleGap) / _usable
        return Math.max(0, Math.min(_count - 1, Math.round(rel * (_count - 1))))
    }

    // ── الخلفية (Track) ───────────────────────────────────
    Item {
        id: trackContainer
        anchors.fill: parent

        // الجزء النشط (يسار الـ handle)
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            anchors.left: parent.left
            
            // نستخدم المتغيرات الحركية مباشرة بدون Behavior
            width: Math.max(0, root._animCenter - (root.handleWidth / 2) - root._currentGap)
            height: root.trackThickness
            color:  root.colPrimary
            radius: 10
            topRightRadius:    2
            bottomRightRadius: 2
        }

        // الجزء غير النشط (يمين الـ handle)
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            anchors.right: parent.right
            
            width: Math.max(0, root.width - root._animCenter - (root.handleWidth / 2) - root._currentGap)
            height: root.trackThickness
            color:  root.colSecondaryContainer
            radius: 10
            topLeftRadius:    2
            bottomLeftRadius: 2
        }

        // نقاط الـ stops
        Repeater {
            model: root._count
            delegate: Rectangle {
                required property int index
                readonly property real dotX: root._count > 1
                    ? root.handleGap + (index / (root._count - 1)) * root._usable
                    : root.handleGap
                readonly property bool isActive: index <= root.currentIndex

                width:  root.dotSize
                height: root.dotSize
                radius: root.dotSize / 2
                x:      dotX - width / 2
                anchors.verticalCenter: parent.verticalCenter
                color: isActive ? root.colOnPrimary : Qt.alpha(root.colOnSecondaryContainer, 0.5)
                z: 2
                
                visible: Math.abs(dotX - root._animCenter) > (root.handleWidth / 2 + root.baseVisualGap - 2)

                Behavior on color {
                    ColorAnimation { duration: root.useAnim ? 150 : 0 }
                }
            }
        }
    }

    // الأيقونة
    Text {
        visible: root.iconText !== ""
        text:    root.iconText
        font.pixelSize: root.iconSize
        color: (root._animCenter > x - 15) ? root.colOnPrimary : root.colPrimary
        anchors.verticalCenter: parent.verticalCenter
        anchors.right:          parent.right
        anchors.rightMargin:    15
        z: 2
        Behavior on color { ColorAnimation { duration: 120 } }
    }

    // الـ Handle
    Rectangle {
        id: handle
        width:  root._currentHandleWidth
        height: root.handleHeight
        radius: width / 2
        x:      root._animCenter - width / 2
        anchors.verticalCenter: parent.verticalCenter
        color:  root.colPrimary
        z: 3

        ToolTip {
            id: tip
            visible: root.showToolTip && (dragArea.pressed || dragArea.containsMouse)
            text:    root.currentValue !== null ? String(root.currentValue) : ""
            x:       (handle.width - width) / 2
            y:       -height - 10

            contentItem: Text {
                text: tip.text
                color: root.colOnSecondaryContainer
                font.pixelSize: 12
                font.bold: true
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment:   Text.AlignVCenter
            }

            background: Rectangle {
                implicitWidth:  tip.contentItem.implicitWidth + 16
                implicitHeight: tip.contentItem.implicitHeight + 10
                color:  root.colSecondaryContainer
                radius: 8

                Rectangle {
                    width: 10; height: 10
                    color: parent.color
                    rotation: 45
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: -4
                    z: -1
                }
            }
        }
    }

    // التفاعل بالماوس / العجلة
    MouseArea {
        id: dragArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape:  pressed ? Qt.ClosedHandCursor : Qt.PointingHandCursor

        onPressed: (mouse) => {
            const idx = root._indexFromX(mouse.x)
            if (idx !== root.currentIndex) {
                root.currentIndex = idx
                root.picked(idx, root.steps[idx])
            }
        }

        onPositionChanged: (mouse) => {
            if (!pressed) return
            const idx = root._indexFromX(mouse.x)
            if (idx !== root.currentIndex) {
                root.currentIndex = idx
                root.picked(idx, root.steps[idx])
            }
        }

        onWheel: (wheel) => {
            if (!root.scrollEnabled) { wheel.accepted = false; return }
            const dir  = wheel.angleDelta.y > 0 ? -1 : 1
            const next = Math.max(0, Math.min(root._count - 1, root.currentIndex + dir))
            if (next !== root.currentIndex) {
                root.currentIndex = next
                root.picked(next, root.steps[next])
            }
            wheel.accepted = true
        }
    }
}