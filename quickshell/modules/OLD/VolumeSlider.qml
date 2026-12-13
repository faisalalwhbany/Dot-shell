//modules/VolumeSlider.qml
import QtQuick
import QtQuick.Controls
import qs.themes 1.0

Slider {
    id: root

    // ===== خصائص قابلة للتخصيص =====
    property color colPrimary:            Theme.m3_primary
    property color colSecondaryContainer: Qt.alpha(Theme.m3_onSurface, 0.10)
    property color handleBorderColor:     Qt.alpha(Theme.m3_outline, 0.25)
    property int   handleBorderWidth:     1
    property real  trackHeightDiff:       14
    property real  handleGap:             6
    property real  trackNearHandleRadius: 3
    property bool  useAnim:               true

    signal userMoved(real value)
    signal userReleased(real value)

    from: 0.0
    to:   1.0

    // ===== cursor =====
    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: root.pressed ? Qt.ClosedHandCursor : Qt.PointingHandCursor
        onPressed: (mouse) => mouse.accepted = false
    }

    onMoved:          userMoved(value)
    onPressedChanged: if (!pressed) userReleased(value)

    // ===== المسار =====
    background: Item {
        anchors.verticalCenter: parent.verticalCenter
        width:  parent.width
        height: parent.height

        // الجزء المملوء (يسار)
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            anchors.left: parent.left
            width: Math.max(
                root.trackNearHandleRadius,
                root.handleGap
                + (root.visualPosition * (root.width - root.handleGap * 2))
                - ((root.pressed ? 1.5 : 3) / 2 + root.handleGap)
            )
            height: root.height - root.trackHeightDiff
            //topLeftRadius: 12; bottomLeftRadius: 12
            radius: 12
            topRightRadius: root.trackNearHandleRadius
            bottomRightRadius: root.trackNearHandleRadius
            color: root.colPrimary

            Behavior on color { ColorAnimation { duration: 300 } }
            Behavior on width {
                NumberAnimation {
                    duration: root.useAnim ? 120 : 0
                    easing.type: Easing.OutCubic
                }
            }
        }

        // الجزء الفارغ (يمين)
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            anchors.right: parent.right
            width: Math.max(
                root.trackNearHandleRadius,
                root.handleGap
                + ((1 - root.visualPosition) * (root.width - root.handleGap * 2))
                - ((root.pressed ? 1.5 : 3) / 2 + root.handleGap)
            )
            height: root.height - root.trackHeightDiff
            radius: 12
            //topRightRadius: 12; bottomRightRadius: 12
            topLeftRadius: root.trackNearHandleRadius
            bottomLeftRadius: root.trackNearHandleRadius
            color: root.colSecondaryContainer

            Behavior on color { ColorAnimation { duration: 300 } }
            Behavior on width {
                NumberAnimation {
                    duration: root.useAnim ? 120 : 0
                    easing.type: Easing.OutCubic
                }
            }
        }
    }

    // ===== المقبض =====
    handle: Rectangle {
        id: handleRect
        width: root.pressed ? 4 : 6
        height: root.height
        radius: width / 2
        x: root.handleGap
           + (root.visualPosition * (root.width - root.handleGap * 2))
           - width / 2
        anchors.verticalCenter: parent.verticalCenter
        color: root.colPrimary
        border.color: root.handleBorderColor
        border.width: root.handleBorderWidth

        Behavior on color { ColorAnimation { duration: 200 } }
        Behavior on width {
            NumberAnimation { duration: 100; easing.type: Easing.OutCubic }
        }
        Behavior on x {
            NumberAnimation {
                duration: root.useAnim ? 120 : 0
                easing.type: Easing.OutCubic
            }
        }

        // توهج عند الضغط
        Rectangle {
            anchors.centerIn: parent
            width: parent.width + 8
            height: parent.height - 8
            radius: 6
            color: Qt.alpha(root.colPrimary, root.pressed ? 0.2 : 0.0)
            Behavior on color { ColorAnimation { duration: 150 } }
        }
    }
}
