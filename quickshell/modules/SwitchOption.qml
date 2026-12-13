// SwitchOption.qml
import QtQuick
import QtQuick.Layouts
import qs.themes 1.0


Rectangle {
    id: root
    property string title:       ""
    property string description: ""
    property string icon:        ""
    property bool   checked:     false
    property bool   enabled:     true
    signal toggled(bool value)

    Layout.fillWidth: true
    height: description !== "" ? 72 : 58
    radius: 16
    color: swMouse.containsMouse
        ? Qt.alpha(Theme.m3_onSurface, 0.05)
        : "transparent"
    opacity: root.enabled ? 1.0 : 0.45

    Behavior on color { ColorAnimation { duration: 150 } }

    scale: swMouse.pressed ? 0.985 : 1.0
    Behavior on scale {
        NumberAnimation { duration: 250; easing.type: Easing.OutBack; easing.overshoot: 0.6 }
    }

    RowLayout {
        anchors.fill:        parent
        anchors.leftMargin:  16
        anchors.rightMargin: 16
        spacing: 14

        // ══════════════════════════════
        // ── الأيقونة ──
        // ══════════════════════════════
        Rectangle {
            width:  40
            height: 40
            radius: 14

            color: root.checked
                ? Theme.m3_primaryContainer
                : Qt.alpha(Theme.m3_onSurface, 0.08)

            Behavior on color { ColorAnimation { duration: 280 } }

            // الأيقونة الرئيسية
            Text {
                anchors.centerIn: parent
                text:             root.icon
                font.pixelSize:   18
                color: root.checked
                    ? Theme.m3_onPrimaryContainer
                    : Qt.alpha(Theme.m3_onSurface, 0.55)
                Behavior on color { ColorAnimation { duration: 280 } }
            }
        }

        // ══════════════════════════════
        // ── النصوص ──
        // ══════════════════════════════
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2

            Text {
                text:             root.title
                font.pixelSize:   14
                font.weight:      Font.DemiBold
                color:            Theme.m3_onSurface
                Layout.fillWidth: true
                wrapMode:         Text.WordWrap
            }

            Text {
                visible:          root.description !== ""
                text:             root.description
                font.pixelSize:   11
                color:            Qt.alpha(Theme.m3_onSurface, 0.55)
                Layout.fillWidth: true
                wrapMode:         Text.WordWrap
            }
        }

        // ══════════════════════════════════════════
        // ── Switch M3 Expressive ──
        // ══════════════════════════════════════════
        Rectangle {
            id: _track
            width:  56
            height: 32
            radius: 16

            color: root.checked
                ? Theme.m3_primary
                : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.9)

            border.color: root.checked
                ? "transparent"
                : Qt.alpha(Theme.m3_outline, 0.55)
            border.width: root.checked ? 0 : 2

            Behavior on color        { ColorAnimation { duration: 280 } }
            Behavior on border.color { ColorAnimation { duration: 280 } }
            Behavior on border.width { NumberAnimation { duration: 180 } }

            // ── الإبهام ──
            Rectangle {
                id: _thumb

                // M3: الإبهام يكبر عند الضغط (pressed state)
                readonly property real _baseSize: root.checked ? 24 : 16
                readonly property real _pressedSize: root.checked ? 28 : 20

                width:  swMouse.pressed ? _pressedSize : _baseSize
                height: width
                radius: width / 2

                anchors.verticalCenter: parent.verticalCenter

                // M3: الإبهام يرتكز على اليمين عند التفعيل
                x: root.checked
                    ? _track.width - width - 4
                    : _track.border.width + 4

                color: root.checked
                    ? Theme.m3_onPrimary
                    : (swMouse.containsMouse
                        ? Theme.m3_onSurfaceVariant
                        : Qt.alpha(Theme.m3_outline, 0.85))

                Behavior on x {
                    NumberAnimation {
                        duration:             350
                        easing.type:          Easing.BezierSpline
                        easing.bezierCurve:   [0.38, 1.21, 0.22, 1.0, 1, 1]
                    }
                }
                Behavior on width  {
                    NumberAnimation { duration: 200; easing.type: Easing.OutBack; easing.overshoot: 0.5 }
                }
                Behavior on color  { ColorAnimation { duration: 250 } }

                // ── أيقونة داخل الإبهام ──
                // ✓ عند التفعيل — ✕ عند الإيقاف
                Text {
                    anchors.centerIn: parent
                    font.pixelSize:   root.checked ? 13 : 11
                    font.weight:      Font.Black

                    // nerd-font icons: ✓ = 󰄬  ✕ = 󰅖
                    text:  root.checked ? "󰅖" : "󰅖"

                    color: root.checked
                        ? Theme.m3_primary
                        : Qt.alpha(Theme.m3_surfaceContainerHighest, 0.9)

                    // تظهر الأيقونة فقط عندما يكون الإبهام بحجمه الكامل
                    opacity: (root.checked ? _thumb.width >= 20 : _thumb.width >= 16)
                        ? 1.0 : 0.0

                    Behavior on opacity {
                        NumberAnimation { duration: 150; easing.type: Easing.OutCubic }
                    }
                    Behavior on color {
                        ColorAnimation { duration: 250 }
                    }
                    Behavior on font.pixelSize {
                        NumberAnimation { duration: 200; easing.type: Easing.OutBack }
                    }
                }
            }
        }
    }

    MouseArea {
        id: swMouse
        anchors.fill:  parent
        enabled:       root.enabled
        hoverEnabled:  true
        cursorShape:   Qt.PointingHandCursor
        onClicked:     root.toggled(!root.checked)
    }
}