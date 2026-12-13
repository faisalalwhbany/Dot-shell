// NotifImagePreview.qml
import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import qs.themes 1.0
import qs.modules

Item {
    id: root

    property string source: ""
    property real   maxHeight: 185
    property real   radius: 20
    signal clicked()

    readonly property bool ready:   img.status === Image.Ready
    readonly property bool loading: img.status === Image.Loading
    readonly property bool failed:  img.status === Image.Error
    readonly property real ratio:   (ready && img.implicitWidth > 0) ? img.implicitHeight / img.implicitWidth : 0.58

    implicitHeight: Math.min(maxHeight, Math.max(96, width * ratio))
    height: implicitHeight

    ClippingRectangle {
        id: clipBox
        anchors.fill: parent
        radius: area.pressed ? (root.radius - 4) : root.radius
        color: Theme.m3_surfaceContainerHighest
        border.width: 1
        border.color: Qt.alpha(Theme.m3_outlineVariant || Theme.m3_outline, area.containsMouse ? 0.45 : 0.22)
        layer.enabled: true
        layer.smooth: true

        Behavior on radius       { NumberAnimation { duration: 220; easing.type: Easing.OutBack } }
        Behavior on border.color { ColorAnimation  { duration: 160 } }

        // حالة التحميل أو الخطأ التعبيرية
        Item {
            anchors.centerIn: parent
            visible: !root.ready
            width: 44; height: 44

            Rectangle {
                anchors.fill: parent
                radius: 22
                color: root.failed ? Theme.m3_errorContainer : Qt.alpha(Theme.m3_primary, 0.12)

                SequentialAnimation on opacity {
                    running: root.loading
                    loops: Animation.Infinite
                    NumberAnimation { from: 0.4; to: 1.0; duration: 750; easing.type: Easing.InOutSine }
                    NumberAnimation { from: 1.0; to: 0.4; duration: 750; easing.type: Easing.InOutSine }
                }
            }

            MaterialSymbol {
                anchors.centerIn: parent
                icon: root.failed ? "broken_image" : "image"
                size: 24
                color: root.failed ? Theme.m3_onErrorContainer : Theme.m3_primary
            }
        }

        // الصورة مع تكبير طفيف ناعم عند التمرير
        Image {
            id: img
            anchors.fill: parent
            source: root.source
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: false
            smooth: true
            opacity: root.ready ? 1 : 0
            scale: area.pressed ? 0.98 : (area.containsMouse && root.ready ? 1.04 : 1.0)

            Behavior on opacity { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
            Behavior on scale   { NumberAnimation { duration: 320; easing.type: Easing.OutQuint } }
        }

        // طبقة تظليل خفيفة جداً عند التمرير
        Rectangle {
            anchors.fill: parent
            color: Qt.rgba(0, 0, 0, area.containsMouse && root.ready ? 0.16 : 0)
            Behavior on color { ColorAnimation { duration: 160 } }
        }

        // كبسولة عائمة (M3 Floating Action Pill) لفتح الصورة
        Rectangle {
            visible: root.ready
            anchors.left: parent.left
            anchors.bottom: parent.bottom
            anchors.margins: 10
            height: 28
            width: area.containsMouse ? (expandRow.implicitWidth + 16) : 28
            radius: 14
            color: area.containsMouse ? Theme.m3_primaryContainer : Qt.alpha(Theme.m3_surfaceContainerLowest || "#141218", 0.78)
            border.width: 1
            border.color: Qt.alpha(Theme.m3_outlineVariant || Theme.m3_outline, 0.3)
            clip: true

            Behavior on width { NumberAnimation { duration: 240; easing.type: Easing.OutBack; easing.overshoot: 1.1 } }
            Behavior on color { ColorAnimation  { duration: 150 } }

            RowLayout {
                id: expandRow
                anchors.centerIn: parent
                layoutDirection: Qt.RightToLeft
                spacing: 4

                MaterialSymbol {
                    icon: "open_in_full"
                    size: 14
                    color: area.containsMouse ? Theme.m3_onPrimaryContainer : Theme.m3_onSurface
                }
                Text {
                    visible: area.containsMouse
                    text: qsTr("معاينة")
                    font.pixelSize: 10
                    font.weight: Font.ExtraBold
                    color: Theme.m3_onPrimaryContainer
                }
            }
        }

        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: root.ready ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: if (root.ready) root.clicked()
        }
    }
}