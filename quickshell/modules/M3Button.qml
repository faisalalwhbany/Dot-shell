// M3Button.qml
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.themes 1.0
import qs.modules

Rectangle {
    id: btn

    property string icon: ""
    property real   iconSize: -1
    property real   iconRotation: 0
    property bool   filledIcon: false
    property string label: ""

    // filled | tonal | outlined | text | elevated | danger | subtle | ghost | subtleDanger
    property string variant: "tonal"

    // M3 Expressive: xs (32) | s (40) | m (56) | l (96) | xl (136)
    property string size: "s"

    // M3 Expressive: round | square
    property string shape: "round"

    property bool   active: false
    property bool   vertical: false
    property int    buttons: Qt.LeftButton
    property string tooltip: ""
    property bool   tooltipBelow: false

    // تجاوز الألوان (اختياري)
    property var restBgOverride: undefined
    property var restFgOverride: undefined
    property var activeBgOverride: undefined
    property var activeFgOverride: undefined

    readonly property bool hasIcon: icon !== ""
    readonly property bool hasLabel: label !== ""
    readonly property real minSide: Math.min(width, height)
    property alias hovered: area.containsMouse
    default property alias content: holder.data

    signal clicked(var mouse)

    readonly property bool _dangerHover: variant === "subtleDanger" && area.containsMouse

    // مقاسات M3 Expressive القياسية
    readonly property real _sizeHeight: size === "xs" ? 32
                                      : size === "m"  ? 56
                                      : size === "l"  ? 96
                                      : size === "xl" ? 136
                                      : 40

    readonly property real _sizePaddingH: size === "xs" ? 12
                                        : size === "m"  ? 24
                                        : size === "l"  ? 48
                                        : size === "xl" ? 64
                                        : 16

    readonly property real _effectiveIconSize: iconSize > 0 ? iconSize
                                             : size === "xs" ? 16
                                             : size === "m"  ? 22
                                             : size === "l"  ? 32
                                             : size === "xl" ? 40
                                             : 18

    readonly property real _effectiveFontSize: (vertical && hasIcon) ? 11
                                             : size === "xs" ? 11
                                             : size === "m"  ? 14
                                             : size === "l"  ? 18
                                             : size === "xl" ? 22
                                             : 12

    // ألوان الحاوية حسب النمط والحالة
    readonly property color restBg: restBgOverride !== undefined ? restBgOverride
                                  : variant === "filled"   ? Theme.m3_primary
                                  : variant === "elevated" ? Theme.m3_surfaceContainerLow
                                  : variant === "danger"   ? Theme.m3_errorContainer
                                  : variant === "outlined" ? "transparent"
                                  : variant === "text"     ? "transparent"
                                  : variant === "ghost"    ? "transparent"
                                  : (variant === "subtle" || variant === "subtleDanger")
                                                           ? Qt.alpha(Theme.m3_onSurface, 0.08)
                                  : Theme.m3_surfaceContainerHigh

    readonly property color activeBg: activeBgOverride !== undefined ? activeBgOverride
                                    : variant === "danger" ? Theme.m3_error
                                    : variant === "filled" ? Theme.m3_primary
                                    : Theme.m3_primaryContainer

    readonly property color restFg: restFgOverride !== undefined ? restFgOverride
                                  : variant === "filled"   ? Theme.m3_onPrimary
                                  : variant === "elevated" ? Theme.m3_primary
                                  : variant === "danger"   ? Theme.m3_onErrorContainer
                                  : variant === "outlined" ? Theme.m3_primary
                                  : variant === "text"     ? Theme.m3_primary
                                  : Theme.m3_onSurface

    readonly property color activeFg: activeFgOverride !== undefined ? activeFgOverride
                                    : variant === "danger" ? Theme.m3_onError
                                    : variant === "filled" ? Theme.m3_onPrimary
                                    : Theme.m3_onPrimaryContainer

    readonly property color currentFg: !btn.enabled
                                     ? Qt.rgba(Theme.m3_onSurface.r, Theme.m3_onSurface.g, Theme.m3_onSurface.b, 0.38)
                                     : (btn.active ? activeFg
                                        : _dangerHover ? Theme.m3_onErrorContainer
                                        : restFg)

    // حساب زوايا M3 Expressive حسب الحجم والحالة
    readonly property real _squareRadius: size === "xs" ? 10
                                        : size === "m"  ? 16
                                        : (size === "l" || size === "xl") ? 28
                                        : 12

    readonly property real _pressedRadius: size === "xs" ? 8
                                         : size === "m"  ? 12
                                         : (size === "l" || size === "xl") ? 16
                                         : 8

    readonly property real _restRadius: (shape === "square") ? _squareRadius : (minSide / 2)

    implicitWidth: hasLabel ? (contentGrid.implicitWidth + (_sizePaddingH * 2)) : _sizeHeight
    implicitHeight: (vertical && hasIcon && hasLabel) ? Math.max(54, _sizeHeight + 14) : _sizeHeight
    activeFocusOnTab: true
    clip: true

    // M3 Expressive Shape Morphing
    radius: !btn.enabled       ? _restRadius
          : area.pressed       ? Math.min(_pressedRadius, minSide * 0.28)
          : btn.active         ? (shape === "square" ? (minSide / 2) : _squareRadius)
          : area.containsMouse ? Math.max(_squareRadius, minSide * 0.42)
          : _restRadius

    color: !btn.enabled
           ? ((variant === "outlined" || variant === "text" || variant === "ghost")
              ? "transparent"
              : Qt.rgba(Theme.m3_onSurface.r, Theme.m3_onSurface.g, Theme.m3_onSurface.b, 0.12))
           : (btn.active ? activeBg : (_dangerHover ? Theme.m3_errorContainer : restBg))

    border.width: variant === "outlined" ? 1 : (variant === "elevated" ? 1 : 0)
    border.color: !btn.enabled
                  ? Qt.rgba(Theme.m3_onSurface.r, Theme.m3_onSurface.g, Theme.m3_onSurface.b, 0.12)
                  : variant === "elevated"
                    ? Qt.alpha(Theme.m3_outlineVariant || Theme.m3_onSurface, 0.16)
                    : (btn.active ? Theme.m3_primary : (Theme.m3_outline || Theme.m3_outlineVariant))

    scale: !btn.enabled       ? 1.0
         : area.pressed       ? 0.95
         : area.containsMouse ? 1.02
         : 1.0

    // M3E Fast Spatial Springs (للأشكال والأحجام)
    Behavior on radius { SpringAnimation { spring: 4.8; damping: 0.52; epsilon: 0.05 } }
    Behavior on scale  { SpringAnimation { spring: 5.2; damping: 0.48; epsilon: 0.002 } }

    // M3E Fast Effects (للألوان بدون ارتداد)
    Behavior on color  { ColorAnimation  { duration: 150; easing.type: Easing.OutCubic } }

    // M3 State Layer
    Rectangle {
        anchors.fill: parent
        radius: btn.radius
        color: btn.currentFg
        opacity: !btn.enabled       ? 0.0
               : area.pressed       ? 0.12
               : btn.activeFocus    ? 0.10
               : area.containsMouse ? 0.08
               : 0.0
        Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
    }

    // M3 Expressive Ripple
    M3Ripple {
        id: ripple
        color: btn.currentFg
    }

    // M3 Focus Ring
    Rectangle {
        anchors.fill: parent
        anchors.margins: 2
        radius: Math.max(0, btn.radius - 2)
        color: "transparent"
        border.width: btn.activeFocus ? 2 : 0
        border.color: Theme.m3_secondary || btn.currentFg
        opacity: btn.activeFocus ? 0.90 : 0.0
        Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
    }

    // المحتوى الأساسي (أيقونة + نص)
    GridLayout {
        id: contentGrid
        anchors.centerIn: parent
        layoutDirection: Qt.RightToLeft
        columns: (btn.vertical && btn.hasIcon && btn.hasLabel) ? 1 : 2
        rowSpacing: 4
        columnSpacing: btn.size === "xs" ? 5 : 8

        MaterialSymbol {
            visible: btn.hasIcon
            Layout.alignment: Qt.AlignHCenter | Qt.AlignVCenter
            icon: btn.icon
            size: btn._effectiveIconSize
            filled: btn.filledIcon || btn.active || area.containsMouse
            animateChange: true
            color: btn.currentFg
            rotation: btn.iconRotation
            scale: area.pressed ? 0.90 : 1.0
            Behavior on scale    { SpringAnimation { spring: 5.2; damping: 0.46; epsilon: 0.002 } }
            Behavior on rotation { SpringAnimation { spring: 4.0; damping: 0.48; epsilon: 0.1 } }
        }

        Text {
            visible: btn.hasLabel
            Layout.alignment: Qt.AlignHCenter | Qt.AlignVCenter
            text: btn.label
            font.pixelSize: btn._effectiveFontSize
            font.weight: Font.DemiBold
            color: btn.currentFg
            elide: Text.ElideLeft
        }
    }

    // حاوية للمحتوى المخصص الإضافي
    Item {
        id: holder
        anchors.fill: parent
        opacity: btn.enabled ? 1.0 : 0.38
    }

    MouseArea {
        id: area
        anchors.fill: parent
        enabled: btn.enabled
        hoverEnabled: true
        acceptedButtons: btn.buttons
        cursorShape: btn.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor

        onPressed: (m) => ripple.trigger(m.x, m.y)
        onClicked: (m) => btn.clicked(m)
    }

    Keys.onPressed: (event) => {
        if (!btn.enabled) return
        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
            event.accepted = true
            ripple.trigger()
            btn.clicked({ button: Qt.LeftButton, modifiers: event.modifiers })
        }
    }

    ToolTip {
        visible: btn.enabled && area.containsMouse && btn.tooltip !== ""
        delay: 350
        x: (btn.width - width) / 2
        y: btn.tooltipBelow ? btn.height + 8 : -height - 8
        padding: 8
        leftPadding: 12
        rightPadding: 12

        contentItem: Text {
            text: btn.tooltip
            font.pixelSize: 11
            font.weight: Font.DemiBold
            color: Theme.m3_inverseOnSurface || Theme.m3_surface
        }
        background: Rectangle {
            radius: 10
            color: Theme.m3_inverseSurface || Theme.m3_onSurface
        }
    }
}