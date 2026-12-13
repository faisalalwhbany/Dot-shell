// Ripple.qml
// مكوّن مساعد بسيط لتأثير الضغط (ripple) بأسلوب Material Design 3
// يستخدم داخل M3MenuItem و M3MenuToggleItem
import QtQuick

Item {
    id: root
    property Item anchor: parent
    property color color: "#ffffff"

    anchors.fill: anchor
    z: 10

    Rectangle {
        id: ripple
        width: 0
        height: width
        radius: width / 2
        color: root.color
        opacity: 0
        anchors.centerIn: parent
    }

    function trigger() {
        ripple.opacity = 0.25
        ripple.width = 0
        rippleAnim.start()
    }

    ParallelAnimation {
        id: rippleAnim
        NumberAnimation {
            target: ripple
            property: "width"
            to: Math.max(root.width, root.height) * 1.4
            duration: 350
            easing.type: Easing.OutCubic
        }
        NumberAnimation {
            target: ripple
            property: "opacity"
            to: 0
            duration: 350
            easing.type: Easing.OutCubic
        }
    }

    Connections {
        target: anchor
        function onPressed() { root.trigger() }
    }
}