import QtQuick
import qs.themes 1.0


Text {
    id: root

    property bool animateChange: false

    renderType:         Text.NativeRendering
    verticalAlignment:  Text.AlignVCenter

    font {
        hintingPreference: Font.PreferFullHinting
        family:            "sans-serif"
        pixelSize:         13
    }

    color: Theme.m3_onBackground

    Behavior on color {
        enabled: animateChange
        ColorAnimation { duration: 200; easing.type: Easing.OutCubic }
    }
}
