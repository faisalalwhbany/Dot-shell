// ActionChip.qml
import QtQuick
import QtQuick.Layouts
import qs.themes 1.0
import qs.modules

Rectangle {
    id: chip

    property string label: ""
    property string icon: ""
    property color  bg: Qt.alpha(Theme.m3_onSurface, 0.09)
    property color  fg: Theme.m3_onSurface
    signal activated()

    readonly property bool isSymbolIcon: icon.length > 2 && /^[a-z0-9_]+$/.test(icon)

    implicitHeight: 32
    implicitWidth: chipRow.implicitWidth + 24
    height: 32
    width: implicitWidth
    activeFocusOnTab: true
    clip: true

    // M3 Expressive Shape Morphing
    radius: !chip.enabled ? 16
          : chipMouse.pressed ? 9
          : chipMouse.containsMouse ? 13
          : 16

    color: !chip.enabled
           ? Qt.rgba(Theme.m3_onSurface.r, Theme.m3_onSurface.g, Theme.m3_onSurface.b, 0.06)
           : bg

    scale: !chip.enabled ? 1.0
         : chipMouse.pressed ? 0.93
         : chipMouse.containsMouse ? 1.03
         : 1.0

    Behavior on radius {
        SpringAnimation { spring: 4.4; damping: 0.48; epsilon: 0.05 }
    }
    Behavior on scale {
        SpringAnimation { spring: 4.8; damping: 0.44; epsilon: 0.002 }
    }
    Behavior on color {
        ColorAnimation { duration: 150; easing.type: Easing.OutCubic }
    }

    // M3 State Layer
    Rectangle {
        anchors.fill: parent
        radius: chip.radius
        color: chip.fg
        opacity: !chip.enabled ? 0.0
               : chipMouse.pressed ? 0.14
               : chip.activeFocus ? 0.10
               : chipMouse.containsMouse ? 0.08
               : 0.0
        Behavior on opacity { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
    }

    // M3 Expressive Ripple
    Rectangle {
        id: chipRipple
        property real targetSize: Math.max(chip.width, chip.height) * 2.2
        width: 0
        height: 0
        radius: width / 2
        color: chip.fg
        opacity: 0
        visible: opacity > 0

        function trigger(cx, cy) {
            x = cx - width / 2
            y = cy - height / 2
            chipRippleAnim.restart()
        }

        ParallelAnimation {
            id: chipRippleAnim
            NumberAnimation {
                target: chipRipple
                properties: "width,height"
                from: 0
                to: chipRipple.targetSize
                duration: 340
                easing.type: Easing.OutCubic
            }
            SequentialAnimation {
                NumberAnimation { target: chipRipple; property: "opacity"; from: 0.0; to: 0.16; duration: 70 }
                NumberAnimation { target: chipRipple; property: "opacity"; from: 0.16; to: 0.0; duration: 270; easing.type: Easing.OutQuad }
            }
        }

        onWidthChanged: {
            if (chipMouse.pressed) {
                x = chipMouse.pressX - width / 2
                y = chipMouse.pressY - height / 2
            }
        }
    }

    // M3 Focus Ring
    Rectangle {
        anchors.fill: parent
        anchors.margins: 2
        radius: Math.max(0, chip.radius - 2)
        color: "transparent"
        border.width: chip.activeFocus ? 1.5 : 0
        border.color: Theme.m3_secondary || chip.fg
        opacity: chip.activeFocus ? 0.85 : 0.0
        Behavior on opacity { NumberAnimation { duration: 120 } }
    }

    RowLayout {
        id: chipRow
        anchors.centerIn: parent
        layoutDirection: Qt.RightToLeft
        spacing: 5
        opacity: chip.enabled ? 1.0 : 0.38

        MaterialSymbol {
            visible: chip.icon !== "" && chip.isSymbolIcon
            icon: chip.icon
            size: 15
            filled: chipMouse.containsMouse
            animateChange: true
            color: chip.fg
            scale: chipMouse.pressed ? 0.90 : 1.0
            Behavior on scale { SpringAnimation { spring: 5.0; damping: 0.45; epsilon: 0.002 } }
        }

        Text {
            visible: chip.icon !== "" && !chip.isSymbolIcon
            text: chip.icon
            font.pixelSize: 13
            color: chip.fg
        }

        Text {
            text: chip.label
            font.pixelSize: 11
            font.weight: Font.ExtraBold
            color: chip.fg
        }
    }

    MouseArea {
        id: chipMouse
        anchors.fill: parent
        enabled: chip.enabled
        hoverEnabled: true
        cursorShape: chip.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor

        property real pressX: width / 2
        property real pressY: height / 2

        onPressed: (m) => {
            pressX = m.x
            pressY = m.y
            chipRipple.trigger(m.x, m.y)
        }
        onClicked: chip.activated()
    }

    Keys.onPressed: (event) => {
        if (!chip.enabled) return
        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
            event.accepted = true
            chipRipple.trigger(chip.width / 2, chip.height / 2)
            chip.activated()
        }
    }
}