// CircularProgressRing.qml
import QtQuick
import QtQuick.Shapes
import qs.themes 1.0

Item {
    id: root

    required property real progress

    property real  strokeWidth:   6
    property real  strokeMargin:  4
    property color trackColor:    Qt.alpha(Theme.m3_primary, 0.15)
    property color ringColor:     Theme.m3_primary
    property real  gapMultiplier: 0.8

    // الحد الأدنى 1% حتى لا يختفي القوس عند الصفر
    readonly property real safeProgress: Math.max(0.01, Math.min(1.0, progress))
    readonly property bool full: safeProgress >= 0.99
    readonly property real arcRadius: Math.max(1, Math.min(width, height) / 2 - strokeMargin)

    // الفجوة بالدرجات، مع تعويض امتداد الأطراف المستديرة (نصف السماكة من كل جهة)
    readonly property real gapDeg: ((strokeWidth * (gapMultiplier + 1.0)) / arcRadius) * 180 / Math.PI
    readonly property real progDeg: 360 * safeProgress
    readonly property real trackStartDeg: -90 + progDeg + gapDeg
    readonly property real trackSweepDeg: Math.max(0, 360 - progDeg - 2 * gapDeg)

    Shape {
        anchors.fill: parent
        antialiasing: true
        preferredRendererType: Shape.CurveRenderer

        // المسار المتبقي
        ShapePath {
            strokeColor: (!root.full && root.trackSweepDeg > 0) ? root.trackColor : "transparent"
            strokeWidth: root.strokeWidth
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap

            PathAngleArc {
                centerX: root.width / 2
                centerY: root.height / 2
                radiusX: root.arcRadius
                radiusY: root.arcRadius
                startAngle: root.trackStartDeg
                sweepAngle: root.trackSweepDeg
            }
        }

        // قوس التقدّم
        ShapePath {
            strokeColor: root.ringColor
            strokeWidth: root.strokeWidth
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap

            PathAngleArc {
                centerX: root.width / 2
                centerY: root.height / 2
                radiusX: root.arcRadius
                radiusY: root.arcRadius
                startAngle: -90
                sweepAngle: root.full ? 359.99 : root.progDeg
            }
        }
    }
}