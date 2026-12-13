import QtQuick
import QtQuick.Layouts
import qs.themes 1.0
import qs.Config
import qs.components.desktop.widgets

M3WidgetSurface {
    id: root

    property var _now: new Date()
    property int _hours24: _now.getHours()
    property int _minutes: _now.getMinutes()
    property int _hours12: {
        let h = _hours24 % 12
        return h === 0 ? 12 : h
    }
    property string hourText: (_hours12 < 10 ? "0" : "") + _hours12
    property string minuteText: (_minutes < 10 ? "0" : "") + _minutes
    property string meridiemText: _hours24 >= 12 ? "PM" : "AM"

    function refreshClock() {
        _now = new Date()
        _hours24 = _now.getHours()
        _minutes = _now.getMinutes()
    }

    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: root.refreshClock()
    }

    Component.onCompleted: refreshClock()

    implicitWidth: 300
    implicitHeight: 245
    width: implicitWidth
    height: implicitHeight

    backgroundGradient: Gradient {
        orientation: Gradient.Horizontal
        GradientStop { position: 0.0; color: Qt.alpha(Theme.m3_primaryContainer, 0.78 * root.effectiveOpacity) }
        GradientStop { position: 1.0; color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.92 * root.effectiveOpacity) }
    }

    Rectangle {
        anchors.fill: parent
        anchors.margins: 1
        radius: root.radius - 1
        color: Qt.alpha(Theme.m3_surface, 0.05)
        border.width: 1
        border.color: Qt.alpha(Theme.m3_surface, 0.05)
    }

    Item {
        anchors.fill: parent
        anchors.leftMargin: 24
        anchors.rightMargin: 22
        anchors.topMargin: 18
        anchors.bottomMargin: 18

        Text {
            id: hourLabel
            text: root.hourText
            anchors.left: parent.left
            anchors.bottom: parent.bottom
            anchors.bottomMargin: -18
            width: 170
            font.family: Appearance.fontchang
            font.pixelSize: 250
            font.weight: Font.Black
            font.letterSpacing: 1
            color: Qt.alpha(Theme.m3_onPrimaryContainer, 0.68)
            renderType: Text.NativeRendering
            horizontalAlignment: Text.AlignLeft
            verticalAlignment: Text.AlignBottom
        }

        Column {
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.topMargin: 10
            spacing: 8

            Text {
                text: root.minuteText
                anchors.horizontalCenter: parent.horizontalCenter
                font.family: Appearance.fontchang
                font.pixelSize: 100
                font.weight: Font.ExtraLight
                font.letterSpacing: 1
                lineHeight: 1.2
                color: Qt.alpha(Theme.m3_onSurface, 0.82)
                renderType: Text.NativeRendering
            }

            Rectangle {
                width: 68
                height: 74
                radius: 22
                anchors.horizontalCenter: parent.horizontalCenter
                color: Qt.alpha(Theme.m3_error, 0.88)

                Text {
                    anchors.centerIn: parent
                    text: root.meridiemText
                    font.family: Appearance.fontchang
                    font.pixelSize: 65
                    font.weight: Font.ExtraLight
                    font.letterSpacing: 1
                    color: Qt.alpha(Theme.m3_onError, 0.96)
                    renderType: Text.NativeRendering
                }
            }
        }
    }
}