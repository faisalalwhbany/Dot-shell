import QtQuick
import QtQuick.Effects
import qs.themes 1.0


Item {
    id: root

    required property string text
    property bool  shown:             false
    property real  horizontalPadding: 12
    property real  verticalPadding:   7

    implicitWidth:  tooltipText.implicitWidth  + 2 * root.horizontalPadding
    implicitHeight: tooltipText.implicitHeight + 2 * root.verticalPadding


    // ── ظل خارجي ─────────────────────────────────
    Rectangle {
        anchors.fill:    bg
        anchors.margins: -1
        radius:          bg.radius + 1
        color:           "transparent"
        visible:         root.shown
        opacity:         root.shown ? 1.0 : 0.0
        Behavior on opacity { NumberAnimation { duration: 180 } }

        layer.enabled: true
        layer.effect: MultiEffect {
            shadowEnabled:        true
            shadowBlur:           0.6
            shadowVerticalOffset: 3
            shadowColor:          Qt.alpha(Theme.m3_shadow, 0.25)
        }
    }


    // ── الخلفية ───────────────────────────────────
    Rectangle {
        id: bg
        anchors.bottom:           parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter

        implicitWidth:  root.shown ? (tooltipText.implicitWidth  + 2 * root.horizontalPadding) : 0
        implicitHeight: root.shown ? (tooltipText.implicitHeight + 2 * root.verticalPadding)   : 0
        opacity:        root.shown ? 1.0 : 0.0
        clip:           true

        radius: 10

        // ✅ M3: inverseSurface هو اللون الرسمي للـ tooltip
        color:        Theme.m3_inverseSurface
        border.color: Qt.alpha(Theme.m3_outline, 0.12)
        border.width: 1

        Behavior on implicitWidth  { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
        Behavior on implicitHeight { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
        Behavior on opacity        { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

        // ✅ shimmer خفيف على الحافة العليا
        Rectangle {
            anchors.top:   parent.top
            anchors.left:  parent.left
            anchors.right: parent.right
            height:        parent.radius
            radius:        parent.radius
            gradient: Gradient {
                orientation: Gradient.Vertical
                GradientStop { position: 0.0; color: Qt.alpha(Theme.m3_inverseOnSurface, 0.08) }
                GradientStop { position: 1.0; color: "transparent" }
            }
        }

        Text {
            id:               tooltipText
            anchors.centerIn: parent
            text:             root.text
            font.pixelSize:   11
            font.weight:      Font.Medium
            font.hintingPreference: Font.PreferNoHinting
            // ✅ M3: inverseOnSurface هو لون النص الرسمي فوق inverseSurface
            color:      Theme.m3_inverseOnSurface
            wrapMode:   Text.Wrap
        }
    }
}
