import QtQuick
import QtQuick.Effects
import qs.themes 1.0


RectangularShadow {
    required property var target

    anchors.fill: target
    radius:  20
    blur:    18
    offset:  Qt.vector2d(0.0, 2.0)
    spread:  1
    color:   Qt.alpha(Theme.m3_shadow, 0.30)
    cached:  true
}
