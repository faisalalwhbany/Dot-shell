import QtQuick
import QtQuick.Layouts
import qs.themes 1.0

Rectangle {
    id: root

    // ── API ──────────────────────────────────────────────────
    property string label:     ""
    property string icon:      ""
    property string colorRole: "primary"   // "primary" | "secondary" | "error"

    signal clicked()

    // ── color helpers ────────────────────────────────────────
    readonly property color _accent: {
        switch (colorRole) {
            case "secondary": return Theme.m3_secondary
            case "error":     return Theme.m3_error
            default:          return Theme.m3_primary
        }
    }
    readonly property color _container: {
        switch (colorRole) {
            case "secondary": return Theme.m3_secondaryContainer
            case "error":     return Theme.m3_error
            default:          return Theme.m3_primaryContainer
        }
    }

    // ── layout ───────────────────────────────────────────────
    Layout.fillWidth:   true
    Layout.leftMargin:  4
    Layout.rightMargin: 4
    height: 44; radius: 12

    color: _mouse.containsMouse
        ? Qt.alpha(_container, colorRole === "error" ? 0.18 : 0.70)
        : Qt.alpha(colorRole === "error" ? _accent : Theme.m3_onSurface, 0.06)

    border.color: Qt.alpha(_accent,
        _mouse.containsMouse
            ? (colorRole === "error" ? 0.35 : 0.30)
            : (colorRole === "error" ? 0.15 : 0.10))
    border.width: 1

    Behavior on color       { ColorAnimation { duration: 150 } }
    Behavior on border.color { ColorAnimation { duration: 150 } }

    scale: _mouse.pressed ? 0.97 : 1.0
    Behavior on scale { NumberAnimation { duration: 150; easing.type: Easing.OutBack } }

    RowLayout {
        anchors.centerIn: parent
        spacing: 8
        Text { text: root.icon;  font.pixelSize: 14; color: root._accent }
        Text { text: root.label; font.pixelSize: 12; font.weight: Font.DemiBold; color: root._accent }
    }

    MouseArea {
        id: _mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape:  Qt.PointingHandCursor
        onClicked:    root.clicked()
    }
}
