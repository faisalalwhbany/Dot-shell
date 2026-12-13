// BatteryRing.qml
// حلقة تقدّم دائرية حول أيقونة البطارية + نبض عند الانخفاض.

import QtQuick
import qs.themes 1.0
import qs.modules

Item {
    id: root

    property real size: 26
    property real progress: 0          // 0..1
    property bool charging: false
    property bool isLow: false
    property string icon: ""
    property color ringColor: Theme.m3_primary
    property color trackColor: Qt.alpha(root.ringColor, 0.15)
    property real strokeWidth: 2
    property real strokeMargin: 1
    property real gapMultiplier: 1.5

    // ── النبض ──
    property bool pulsing: false
    property int pulseDuration: 1000

    Behavior on ringColor { ColorAnimation { duration: 300; easing.type: Easing.OutCubic } }

    implicitWidth: size
    implicitHeight: size

    readonly property string resolvedIcon: {
        if (root.icon !== "" && root.icon !== "🔋" && root.icon !== "⚡") {
            return root.icon
        }
        if (root.charging || root.icon === "⚡") return "bolt"
        if (root.isLow || root.progress <= 0.15) return "battery_alert"
        if (root.progress >= 0.95) return "battery_full"
        if (root.progress >= 0.80) return "battery_6_bar"
        if (root.progress >= 0.65) return "battery_5_bar"
        if (root.progress >= 0.50) return "battery_4_bar"
        if (root.progress >= 0.35) return "battery_3_bar"
        if (root.progress >= 0.20) return "battery_2_bar"
        return "battery_1_bar"
    }

    // هالة النبض (خلف الحلقة)
    Rectangle {
        id: halo
        anchors.centerIn: parent
        width: root.size
        height: root.size
        radius: width / 2
        color: "transparent"
        border.width: Math.max(1.5, root.strokeWidth * 0.75)
        border.color: root.ringColor
        opacity: 0
        scale: 1
        visible: root.pulsing

        ParallelAnimation {
            running: root.pulsing && root.visible
            loops: Animation.Infinite
            onRunningChanged: if (!running) { halo.opacity = 0; halo.scale = 1 }

            NumberAnimation {
                target: halo; property: "scale"
                from: 1.0; to: 1.45
                duration: root.pulseDuration
                easing.type: Easing.OutCubic
            }
            SequentialAnimation {
                NumberAnimation {
                    target: halo; property: "opacity"
                    from: 0.55; to: 0.0
                    duration: root.pulseDuration
                    easing.type: Easing.OutQuad
                }
            }
        }
    }

    // الحلقة + الأيقونة (تتنفّس مع النبض)
    Item {
        id: content
        anchors.fill: parent

        SequentialAnimation on opacity {
            running: root.pulsing && root.visible
            loops: Animation.Infinite
            onRunningChanged: if (!running) content.opacity = 1

            NumberAnimation { to: 0.55; duration: root.pulseDuration / 2; easing.type: Easing.InOutSine }
            NumberAnimation { to: 1.0;  duration: root.pulseDuration / 2; easing.type: Easing.InOutSine }
        }

        CircularProgressRing {
            anchors.fill: parent
            progress: root.progress
            strokeWidth: root.strokeWidth
            strokeMargin: root.strokeMargin
            trackColor: root.trackColor
            ringColor: root.ringColor
            gapMultiplier: root.gapMultiplier

            Behavior on progress { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
        }

        MaterialSymbol {
            anchors.centerIn: parent
            icon: root.resolvedIcon
            size: Math.round(root.size * 0.48)
            filled: true
            iconWeight: root.charging ? 600 : 500
            animateChange: true
            color: root.ringColor
        }
    }
}