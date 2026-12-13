// M3Ripple.qml
import QtQuick
import qs.themes 1.0

Item {
    id: root

    property color color: Theme.m3_onSurface
    property real  maxOpacity: 0.16
    property int   duration: 340

    anchors.fill: parent
    clip: true

    property real _cx: width / 2
    property real _cy: height / 2

    function trigger(cx, cy) {
        _cx = (cx !== undefined) ? cx : width / 2
        _cy = (cy !== undefined) ? cy : height / 2
        anim.restart()
    }

    Rectangle {
        id: circle
        readonly property real targetSize: Math.hypot(root.width, root.height) * 2.0

        width: targetSize
        height: targetSize
        radius: targetSize / 2
        x: root._cx - (targetSize / 2)
        y: root._cy - (targetSize / 2)
        color: root.color
        opacity: 0
        scale: 0
        visible: opacity > 0
        transformOrigin: Item.Center

        ParallelAnimation {
            id: anim
            NumberAnimation {
                target: circle
                property: "scale"
                from: 0.08
                to: 1.0
                duration: root.duration
                easing.type: Easing.OutCubic
            }
            SequentialAnimation {
                NumberAnimation {
                    target: circle
                    property: "opacity"
                    from: 0.0
                    to: root.maxOpacity
                    duration: Math.round(root.duration * 0.20)
                    easing.type: Easing.OutCubic
                }
                NumberAnimation {
                    target: circle
                    property: "opacity"
                    from: root.maxOpacity
                    to: 0.0
                    duration: Math.round(root.duration * 0.80)
                    easing.type: Easing.OutQuad
                }
            }
        }
    }
}