// ToggleRow.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import qs.themes 1.0

Rectangle {
    id: root

    // ── Properties ────────────────────────────────────────────
    property string trLabel:   ""
    property string trIcon:    ""
    property bool   trChecked: false

    signal trToggled()

    // ── Layout ────────────────────────────────────────────────
    Layout.fillWidth: true        // ← المفتاح: يملأ عرض الـ ColumnLayout
    implicitHeight: 44
    implicitWidth:  200           // حد أدنى لتجنب الانهيار
    radius: 12
    color: tM.containsMouse
        ? Qt.alpha(Theme.m3_onSurface, 0.06)
        : "transparent"
    Behavior on color { ColorAnimation { duration: 140 } }

    RowLayout {
        anchors.fill:        parent
        anchors.leftMargin:  12
        anchors.rightMargin: 12
        spacing: 10
        layoutDirection: Qt.RightToLeft  // ← عربي: النص يمين، السويتش يسار

        // ── Icon ──────────────────────────────────────────────
        Rectangle {
            width: 30; height: 30; radius: 10
            color: Qt.alpha(Theme.m3_secondaryContainer, 0.7)
            visible: root.trIcon !== ""
            Text {
                anchors.centerIn: parent
                text:            root.trIcon
                font.pixelSize:  14
                color:           Theme.m3_onSecondaryContainer
            }
        }

        // ── Label ─────────────────────────────────────────────
        Text {
            Layout.fillWidth: true
            text:             root.trLabel
            font.pixelSize:   13
            color:            Theme.m3_onSurface
            elide:            Text.ElideRight
            verticalAlignment: Text.AlignVCenter
        }

        // ── Switch ────────────────────────────────────────────
        Switch {
            id: sw
            checked: root.trChecked
            onToggled: root.trToggled()

            indicator: Rectangle {
                implicitWidth:  44
                implicitHeight: 24
                radius:         12
                color: sw.checked ? Theme.m3_primary : Theme.m3_surfaceContainerHighest
                border.color:   sw.checked ? "transparent" : Theme.m3_outline
                border.width:   sw.checked ? 0 : 2
                Behavior on color { ColorAnimation { duration: 200; easing.type: Easing.OutCubic } }

                Rectangle {
                    x: sw.checked
                        ? parent.width - width - 4
                        : 4
                    y: (parent.height - height) / 2
                    width:  sw.checked ? 18 : 14
                    height: sw.checked ? 18 : 14
                    radius: width / 2
                    color:  sw.checked ? Theme.m3_onPrimary : Theme.m3_outline
                    Behavior on x     { NumberAnimation { duration: 220; easing.type: Easing.OutBack; easing.overshoot: 1.2 } }
                    Behavior on width  { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                    Behavior on height { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                    Behavior on color  { ColorAnimation  { duration: 200 } }
                }
            }

            background: Item {}  // إزالة الـ background الافتراضي
        }
    }

    MouseArea {
        id: tM
        anchors.fill:  parent
        hoverEnabled:  true
        cursorShape:   Qt.PointingHandCursor
        onClicked:     root.trToggled()
    }
}