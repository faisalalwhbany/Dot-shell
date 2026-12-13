// IslandIconButton.qml
import QtQuick
import QtQuick.Layouts
import qs.themes 1.0
import qs.modules

Rectangle {
    id: btn

    property string glyph: ""
    property string iconName: ""
    property bool danger: false
    property bool enabledBtn: true
    property color customTone: danger ? Theme.m3_error : Theme.m3_primary

    readonly property bool useMaterial: iconName !== "" || (glyph !== "" && /^[a-z0-9_]+$/.test(glyph))
    readonly property string resolvedIcon: iconName !== "" ? iconName : glyph

    signal clicked()

    Layout.preferredWidth: 36
    Layout.preferredHeight: 36
    radius: area.containsPress ? 10 : (area.containsMouse ? 14 : 18)
    scale: area.containsPress ? 0.92 : 1.0
    opacity: enabledBtn ? 1.0 : 0.38

    color: area.containsMouse
           ? Qt.alpha(btn.customTone, 0.24)
           : Qt.alpha(btn.customTone, 0.13)
    border.color: Qt.alpha(btn.customTone, area.containsMouse ? 0.45 : 0.25)
    border.width: 1

    Behavior on radius       { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
    Behavior on scale        { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
    Behavior on color        { ColorAnimation  { duration: 150 } }
    Behavior on border.color { ColorAnimation  { duration: 150 } }
    Behavior on opacity      { NumberAnimation { duration: 150 } }

    MaterialSymbol {
        visible: btn.useMaterial
        anchors.centerIn: parent
        icon: btn.resolvedIcon
        size: 17
        filled: area.containsMouse
        iconWeight: area.containsMouse ? 600 : 500
        color: btn.customTone
    }

    Text {
        visible: !btn.useMaterial
        anchors.centerIn: parent
        text: btn.glyph
        font.family: "JetBrainsMono Nerd Font"
        font.pixelSize: 15
        color: btn.customTone
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        enabled: btn.enabledBtn
        cursorShape: Qt.PointingHandCursor
        onClicked: btn.clicked()
    }
}