// DownloadProgressRing.qml
// ── حلقة دائرية لتقدّم التحميل/التثبيت — نفس بنية MediaArtRing.qml
//    (CircularProgressRing) لكن بنسبة مئوية نصّية ثابتة في المركز
//    بدل صورة الغلاف أو أيقونة دوّارة أو هالة نبض ──
import QtQuick
import qs.themes 1.0
import qs.modules

Item {
    id: root

    property real size: 34
    property real progress: 0
    property color ringColor: Theme.m3_primary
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

        Behavior on progress { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
    }

    Rectangle {
        anchors.centerIn: parent
        width: Math.max(4, root.size - (root.strokeWidth + root.strokeMargin) * 4)
        height: width
        radius: width / 2
        color: Theme.m3_surfaceContainerLow

        Text {
            anchors.centerIn: parent
            text: Math.round(root.progress * 100) + "%"
            font.pixelSize: root.size * 0.26
            font.bold: true
            color: root.ringColor
        }
    }
}