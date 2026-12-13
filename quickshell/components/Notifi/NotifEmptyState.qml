// NotifEmptyState.qml
import QtQuick
import QtQuick.Layouts
import qs.themes 1.0
import qs.modules

ColumnLayout {
    id: root
    property string icon: "notifications"
    property string title: ""
    property string subtitle: ""
    property bool   squared: false
    property bool   filledIcon: false
    spacing: 14

    opacity: 0
    scale: 0.94
    Component.onCompleted: enterAnim.start()

    ParallelAnimation {
        id: enterAnim
        NumberAnimation { target: root; property: "opacity"; to: 1.0; duration: 300; easing.type: Easing.OutCubic }
        NumberAnimation { target: root; property: "scale";   to: 1.0; duration: 360; easing.type: Easing.OutBack; easing.overshoot: 1.1 }
    }

    // حاوية الأيقونة التعبيرية مع هالة تنفس محيطية (M3 Expressive Ambient Halo)
    Item {
        Layout.alignment: Qt.AlignHCenter
        width: 112
        height: 112

        // الحلقة الخارجية النابضة
        Rectangle {
            id: outerHalo
            anchors.centerIn: parent
            width: 108
            height: 108
            radius: root.squared ? 30 : 54
            color: "transparent"
            border.width: 1.5
            border.color: Qt.alpha(Theme.m3_primary, 0.16)

            SequentialAnimation on scale {
                running: root.visible
                loops: Animation.Infinite
                NumberAnimation { from: 0.94; to: 1.04; duration: 1800; easing.type: Easing.InOutSine }
                NumberAnimation { from: 1.04; to: 0.94; duration: 1800; easing.type: Easing.InOutSine }
            }
        }

        // الكبسولة الرئيسية المتشكلة (Morphing Squircle / Circle)
        Rectangle {
            id: badgeContainer
            anchors.centerIn: parent
            width: 86
            height: 86
            radius: emptyHover.hovered ? (root.squared ? 28 : 34) : (root.squared ? 22 : 43)
            color: Theme.m3_primaryContainer
            border.width: 1.5
            border.color: Qt.alpha(Theme.m3_primary, 0.25)
            rotation: emptyHover.hovered ? (root.squared ? 6 : -6) : 0
            scale: emptyHover.hovered ? 1.05 : 1.0

            Behavior on radius   { NumberAnimation { duration: 320; easing.type: Easing.OutBack; easing.overshoot: 1.3 } }
            Behavior on rotation { NumberAnimation { duration: 340; easing.type: Easing.OutBack } }
            Behavior on scale    { NumberAnimation { duration: 240; easing.type: Easing.OutBack } }

            HoverHandler { id: emptyHover }

            MaterialSymbol {
                anchors.centerIn: parent
                icon: root.icon
                size: 38
                filled: root.filledIcon
                animateChange: true
                color: Theme.m3_onPrimaryContainer
            }
        }
    }

    ColumnLayout {
        Layout.alignment: Qt.AlignHCenter
        spacing: 4

        Text {
            Layout.alignment: Qt.AlignHCenter
            text: root.title
            font.pixelSize: 15
            font.weight: Font.ExtraBold
            color: Theme.m3_onSurface
        }

        Text {
            Layout.alignment: Qt.AlignHCenter
            visible: root.subtitle !== ""
            text: root.subtitle
            font.pixelSize: 12
            font.weight: Font.Medium
            color: Qt.alpha(Theme.m3_onSurface, 0.6)
        }
    }
}