// DockMenuItem.qml
import QtQuick
import QtQuick.Layouts
import qs.themes 1.0

Rectangle {
    id: root

    property string icon:      ""
    property string label:     ""
    property string subLabel:  ""
    property bool   isDanger:  false
    property bool   enabled:   true

    property color textColor: isDanger ? Theme.m3_error : Theme.m3_onSurface
    property color iconColor: isDanger ? Theme.m3_error : Theme.m3_onSurfaceVariant

    signal act()

    width:  parent ? parent.width : 164
    height: subLabel !== "" ? 42 : 34
    radius: 10

    scale: (_mA.containsPress && root.enabled) ? 0.98 : 1.0

    color: !enabled
        ? "transparent"
        : _mA.containsPress
          ? Qt.alpha(
                isDanger ? Theme.m3_errorContainer : Theme.m3_onSurface,
                isDanger ? 0.70 : 0.14
            )
          : _mA.containsMouse
            ? Qt.alpha(
                  isDanger ? Theme.m3_errorContainer : Theme.m3_onSurface,
                  isDanger ? 0.50 : 0.08
              )
            : "transparent"

    opacity: enabled ? 1.0 : 0.45

    Behavior on color   { ColorAnimation  { duration: 120 } }
    Behavior on opacity { NumberAnimation { duration: 120 } }
    Behavior on scale   { NumberAnimation { duration: 100; easing.type: Easing.OutCubic } }

    RowLayout {
        anchors {
            fill: parent
            leftMargin: 10
            rightMargin: 10
            topMargin: subLabel !== "" ? 4 : 0
            bottomMargin: subLabel !== "" ? 4 : 0
        }
        spacing: 8

        Text {
            text:             root.icon
            font.pixelSize:   15
            Layout.alignment: Qt.AlignVCenter

            color: !root.enabled
                ? Qt.alpha(root.iconColor, 0.65)
                : root.isDanger
                  ? (_mA.containsMouse ? Theme.m3_onErrorContainer : root.iconColor)
                  : (_mA.containsMouse ? Theme.m3_onSurface : root.iconColor)

            Behavior on color { ColorAnimation { duration: 120 } }
        }

        Column {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: 1

            Text {
                width:          parent.width
                text:           root.label
                font.pixelSize: 12
                font.weight:    Font.Medium
                elide:          Text.ElideRight

                color: !root.enabled
                    ? Qt.alpha(root.textColor, 0.65)
                    : root.isDanger
                      ? (_mA.containsMouse ? Theme.m3_onErrorContainer : root.textColor)
                      : (_mA.containsMouse ? Theme.m3_onSurface : root.textColor)

                Behavior on color { ColorAnimation { duration: 120 } }
            }

            Text {
                visible:        root.subLabel !== ""
                width:          parent.width
                text:           root.subLabel
                font.pixelSize: 10
                elide:          Text.ElideRight
                color:          Qt.alpha(Theme.m3_onSurfaceVariant, root.enabled ? 0.85 : 0.55)

                Behavior on color { ColorAnimation { duration: 120 } }
            }
        }
    }

    MouseArea {
        id: _mA
        anchors.fill: parent
        hoverEnabled: root.enabled
        enabled:      root.enabled
        cursorShape:  root.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked:    root.act()
    }
}