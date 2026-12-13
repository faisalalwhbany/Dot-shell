import QtQuick
import QtQuick.Layouts
import qs.themes 1.0
import qs.modules

WidgetCard {
    id: calendarRoot

    radius: 36
    backgroundStyle: "solid"
    solidColor: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.88)
    accentColor: Theme.m3_outlineVariant
    borderOpacity: 0.24
    shadowBlurAmount: 1.5
    shadowVerticalAmount: 8
    shadowOpacityAmount: 0.15

    Layout.fillWidth: true
    Layout.fillHeight: true

    Rectangle {
        anchors.fill: parent
        radius: parent.radius
        color: "transparent"
        gradient: Gradient {
            GradientStop { position: 0.0; color: Qt.alpha(Theme.m3_primary, 0.12) }
            GradientStop { position: 0.55; color: Qt.alpha(Theme.m3_surfaceContainerHighest, 0.05) }
            GradientStop { position: 1.0; color: Qt.alpha(Theme.m3_tertiary, 0.08) }
        }
    }

    Rectangle {
        width: 160
        height: 160
        radius: 80
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.leftMargin: -60
        anchors.topMargin: -50
        color: Qt.alpha(Theme.m3_primaryContainer, 0.15)
    }

    Rectangle {
        width: 130
        height: 130
        radius: 65
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.rightMargin: -40
        anchors.bottomMargin: -38
        color: Qt.alpha(Theme.m3_tertiaryContainer, 0.10)
    }

    CalendarMonthView {
        anchors.fill: parent
        anchors.margins: 18
        color: "transparent"
    }
}