import QtQuick
import QtQuick.Layouts
import qs.themes 1.0

WidgetCard {
    id: clockRoot

    radius:          36
    backgroundStyle: "gradient"

    property string currentHours:   "00"
    property string currentMinutes: "00"
    property string currentDate:    ""
    property string currentDay:     ""

    Timer {
        interval: 1000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: {
            let date = new Date()
            let westernLocale = Qt.locale("en_US")
            let hours = date.getHours()
            hours = hours % 12
            hours = hours ? hours : 12
            clockRoot.currentHours   = hours < 10 ? "0" + hours : hours.toString()
            clockRoot.currentMinutes = date.toLocaleTimeString(westernLocale, "mm")
            clockRoot.currentDate    = date.toLocaleDateString(Qt.locale("ar_SA"), "d MMMM")
            clockRoot.currentDay     = date.toLocaleDateString(Qt.locale("ar_SA"), "dddd")
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.topMargin: 25; anchors.bottomMargin: 30
        anchors.leftMargin: 20; anchors.rightMargin: 20
        spacing: 0

        Text {
            text: clockRoot.currentDay
            font.pixelSize: 14; font.weight: Font.Bold
            color: Theme.m3_primary
            Layout.alignment: Qt.AlignHCenter
        }

        Item { Layout.fillHeight: true }

        ColumnLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: -18
            Text {
                text: clockRoot.currentHours
                font.pixelSize: 82; font.weight: Font.Black
                color: Theme.m3_onSurface
                Layout.alignment: Qt.AlignHCenter
            }
            Text {
                text: clockRoot.currentMinutes
                font.pixelSize: 82; font.weight: Font.Black
                color: Theme.m3_primary
                Layout.alignment: Qt.AlignHCenter
            }
        }

        Item { Layout.fillHeight: true }

        Text {
            text: clockRoot.currentDate
            font.pixelSize: 13; font.weight: Font.Medium
            color: Theme.m3_onSurfaceVariant; opacity: 0.8
            Layout.alignment: Qt.AlignHCenter
        }
    }
}