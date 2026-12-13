import QtQuick
import QtQuick.Layouts
import qs.themes 1.0
import qs.services
import qs.modules
import qs.Config

Rectangle {
    id: root

    radius: 28
    color: Qt.alpha(Theme.m3_surfaceContainerLow, 0.68)
    border.width: 1
    border.color: _mouse.containsMouse
                  ? Qt.alpha(Theme.m3_primary, 0.40)
                  : Qt.alpha(Theme.m3_outlineVariant, 0.16)
    scale: _mouse.containsMouse ? 1.02 : 1.0
    

    Behavior on scale {
        NumberAnimation {
            duration: 250
            easing.type: Easing.OutBack
            easing.overshoot: 2.0
        }
    }

    Behavior on border.color {
        ColorAnimation { duration: 200 }
    }

    MouseArea {
        id: _mouse
        anchors.fill: parent
        hoverEnabled: true
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.leftMargin: 18
        anchors.rightMargin: 18
        anchors.topMargin: 20
        anchors.bottomMargin: 20
        spacing: 8

        Text {
            text: ClockTimeService.dayName.toUpperCase()
            font.family: "monospace"
            font.pixelSize: 14
            font.weight: Font.Black
            font.letterSpacing: 1.5
            color: Theme.m3_primary
            horizontalAlignment: Text.AlignHCenter
            Layout.fillWidth: true
        }

        Item { Layout.fillHeight: true }

        Text {
            font.family: Appearance.fontchang
            text: ClockTimeService.digitalTimeStacked
            font.pixelSize: 120//SettingsManager.clock24h ? 82 : 64
            lineHeight: 0.95
            font.weight: Font.Black
            font.letterSpacing: 8
            color: Theme.m3_onSurface
            horizontalAlignment: Text.AlignHCenter
            Layout.fillWidth: true
        }

        Item { Layout.fillHeight: true }

        Text {
            text: ClockTimeService.dateStr
            font.family: "monospace"
            font.pixelSize: 13
            font.weight: Font.DemiBold
            color: Qt.alpha(Theme.m3_onSurfaceVariant, 0.75)
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
        }
    }
}