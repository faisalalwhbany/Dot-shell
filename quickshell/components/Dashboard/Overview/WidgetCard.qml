import QtQuick
import QtQuick.Effects
import qs.themes 1.0

Rectangle {
    id: root

    radius: 24
    clip:   true

    property string backgroundStyle: "solid"
    property color  solidColor:          Qt.alpha(Theme.m3_surfaceContainerHigh, 0.95)
    property color  accentColor:         Theme.m3_primary
    property real   accentOpacityStart:  0.22
    property real   accentOpacityEnd:    0.60
    property real   borderOpacity:       0.20
    property bool   innerBorder:         true
    property bool   cardShadow:          true
    property real   shadowBlurAmount:    1.0
    property real   shadowVerticalAmount: 5
    property real   shadowOpacityAmount: 0.13

    color: backgroundStyle === "solid" ? solidColor : "transparent"

    gradient: {
        if (backgroundStyle === "gradient")       return _neutralGrad
        if (backgroundStyle === "accentGradient") return _accentGrad
        return null
    }

    Gradient {
        id: _neutralGrad
        orientation: Gradient.Horizontal
        GradientStop { position: 0.0; color: Theme.m3_surfaceContainerHigh }
        GradientStop { position: 1.0; color: Qt.darker(Theme.m3_surfaceContainerHigh, 1.08) }
    }

    Gradient {
        id: _accentGrad
        orientation: Gradient.Horizontal
        GradientStop { position: 0.0; color: Qt.alpha(root.accentColor, root.accentOpacityStart) }
        GradientStop { position: 1.0; color: Qt.alpha(Theme.m3_surfaceContainerHigh, root.accentOpacityEnd) }
    }

    border.color: Qt.alpha(accentColor, borderOpacity)
    border.width: 1

    Rectangle {
        visible:         root.innerBorder
        anchors.fill:    parent
        anchors.margins: 1
        radius:          parent.radius - 1
        color:           "transparent"
        border.color:    Qt.alpha(Theme.m3_onSurface, 0.07)
        border.width:    1
    }

    layer.enabled: cardShadow
    layer.effect: MultiEffect {
        shadowEnabled:        root.cardShadow
        shadowBlur:           root.shadowBlurAmount
        shadowVerticalOffset: root.shadowVerticalAmount
        shadowColor:          Qt.rgba(0, 0, 0, root.shadowOpacityAmount)
    }
}