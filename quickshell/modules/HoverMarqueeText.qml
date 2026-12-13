//HoverMarqueeText.qml
import QtQuick

Item {
    id: root

    property string text: ""
    property color textColor: "white"
    property int fontPixelSize: 12
    property int fontWeight: Font.Medium
    property bool hoverActive: false
    property int pauseStart: 700
    property int pauseEnd: 450
    property int backDuration: 850
    property real speedFactor: 34
    property int horizontalAlignmentMode: Text.AlignLeft
    property real inactiveOpacity: 1.0

    implicitWidth: 120
    implicitHeight: marqueeText.implicitHeight
    clip: true

    Text {
        id: marqueeText
        anchors.verticalCenter: parent.verticalCenter
        text: root.text
        wrapMode: Text.NoWrap
        font.pixelSize: root.fontPixelSize
        font.weight: root.fontWeight
        color: root.textColor
        opacity: root.inactiveOpacity

        readonly property bool overflow: contentWidth > root.width
        readonly property real travel: Math.max(0, contentWidth - root.width)

        x: overflow
           ? 0
           : (root.horizontalAlignmentMode === Text.AlignHCenter
                ? Math.round((root.width - contentWidth) / 2)
                : 0)

        Behavior on color { ColorAnimation { duration: 250 } }
        Behavior on font.pixelSize {
            NumberAnimation { duration: 200; easing.type: Easing.OutCubic }
        }

        SequentialAnimation {
            running: root.visible && marqueeText.overflow && root.hoverActive
            loops: Animation.Infinite

            PauseAnimation { duration: root.pauseStart }
            NumberAnimation {
                target: marqueeText
                property: "x"
                from: 0
                to: -marqueeText.travel
                duration: Math.max(1600, marqueeText.travel * root.speedFactor)
                easing.type: Easing.InOutSine
            }
            PauseAnimation { duration: root.pauseEnd }
            NumberAnimation {
                target: marqueeText
                property: "x"
                from: -marqueeText.travel
                to: 0
                duration: root.backDuration
                easing.type: Easing.InOutSine
            }
        }
    }
}