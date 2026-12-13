// ProgressBar.qml
import QtQuick
import QtQuick.Layouts
import qs.themes 1.0

Item {
    id: root

    required property real value

    enum Orientation { Horizontal, Vertical }
    property int orientation: ProgressBar.Orientation.Horizontal
    readonly property bool isVertical: orientation === ProgressBar.Orientation.Vertical

    property color barColor: Theme.m3_primary
    property color trackColor: Theme.m3_surfaceContainerHighest

    // ── توكنز M3 Expressive الرسمية ──
    property int barHeight: 4          // سماكة المسار — رسمي: 4dp
    property int gapSize: 4            // الفجوة — رسمي: 4dp
    property int stopDotSize: 4        // قطر نقطة التوقف — رسمي: 4dp
    property int stopDotOffset: 2      // إزاحة النقطة عن الحافة — رسمي: 2dp
    property bool showStopDot: true

    property int animationDuration: 500

    Layout.fillWidth:  !isVertical
    Layout.fillHeight: isVertical
    implicitWidth:  isVertical ? barHeight : 0
    implicitHeight: isVertical ? 0 : barHeight

    // يمنع تجاوز أي عنصر لحدود المكوّن أثناء تغيّر الحجم
    clip: true

    readonly property real trackLength: isVertical ? root.height : root.width
    readonly property real clampedValue: Math.max(0.0, Math.min(root.value, 1.0))

    // الأنيميشن على القيمة فقط (وليس على العرض) حتى لا يتأخر الشريط
    // عن تغيّر حجم الكبسولة، ولا يتحرك عند الإنشاء الأول
    property bool animationsReady: false
    Component.onCompleted: Qt.callLater(() => root.animationsReady = true)

    property real displayValue: clampedValue
    Behavior on displayValue {
        enabled: root.animationsReady
        NumberAnimation {
            duration: root.animationDuration
            easing.type: Easing.OutQuint
        }
    }

    // 1. الشريط النشط
    Rectangle {
        id: activeBar
        radius: root.barHeight / 2
        color: root.barColor

        x: root.isVertical ? (root.width - root.barHeight) / 2 : 0
        y: root.isVertical ? (root.trackLength - height) : 0
        width:  root.isVertical ? root.barHeight : root.trackLength * root.displayValue
        height: root.isVertical ? root.trackLength * root.displayValue : root.barHeight
    }

    // 2. المسار الخلفي
    Rectangle {
        id: trackBar
        radius: root.barHeight / 2
        color: root.trackColor

        property real dynamicGap: Math.min(
            root.gapSize,
            root.isVertical ? activeBar.height : activeBar.width
        )

        x: root.isVertical
           ? (root.width - root.barHeight) / 2
           : Math.min(activeBar.width + dynamicGap, root.trackLength)
        y: 0
        width:  root.isVertical
                ? root.barHeight
                : Math.max(0, root.trackLength - x)
        height: root.isVertical
                ? Math.max(0, root.trackLength - activeBar.height - dynamicGap)
                : root.barHeight
    }

    // 3. نقطة التوقف
    Rectangle {
        id: stopDot
        visible: root.showStopDot
        width: root.stopDotSize
        height: root.stopDotSize
        radius: width / 2
        color: root.barColor

        x: root.isVertical
           ? (root.width - width) / 2
           : (root.trackLength - width - root.stopDotOffset)

        y: root.isVertical
           ? root.stopDotOffset
           : (root.barHeight - height) / 2

        opacity: {
            if (root.isVertical)
                return (root.trackLength - activeBar.height) <= (y + root.gapSize) ? 0.0 : 1.0
            return activeBar.width >= (x - root.gapSize) ? 0.0 : 1.0
        }

        Behavior on opacity {
            NumberAnimation { duration: 250; easing.type: Easing.InOutQuad }
        }
    }
}