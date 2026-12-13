// WeatherRing.qml
// نفس فكرة BatteryRing/MediaArtRing تماماً — حلقة CircularProgressRing
// حول أيقونة الطقس بدل نص عادي. progress تُستخدم لعرض الرطوبة كنسبة
// دائرية (إن توفّرت)، ولون الحلقة يتحوّل لأحمر مع نبض عند حالة تنبيه
// طقس شديد (isAlert)، بنفس أسلوب تلوين BatteryRing عند meta.low.

import QtQuick
import qs.themes 1.0
import qs.modules

Item {
    id: root

    property real size: 26
    property real progress: 0          // 0..1 (نستخدم الرطوبة عادةً)
    property string icon: "🌡️"
    property bool isAlert: false
    property color ringColor: root.isAlert ? Theme.m3_error : Theme.m3_primary
    property color trackColor: Qt.alpha(Theme.m3_onSurface, 0.1)
    property real strokeWidth: 2
    property real strokeMargin: 1
    property real gapMultiplier: 1.5

    implicitWidth: size
    implicitHeight: size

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

    Text {
        anchors.centerIn: parent
        text: root.icon
        font.pixelSize: root.size * 0.42
        color: root.ringColor

        SequentialAnimation on opacity {
            loops: Animation.Infinite
            running: root.isAlert
            NumberAnimation { to: 0.4; duration: 500 }
            NumberAnimation { to: 1.0; duration: 500 }
        }
    }
}