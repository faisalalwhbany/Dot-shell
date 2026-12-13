import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.themes 1.0
import qs.services
import qs.modules   // عدّل المسار حسب مكان ProgressBar.qml الفعلي

WidgetCard {
    id: resRoot

    radius:          24
    backgroundStyle: "solid"
    solidColor:      Theme.m3_surfaceContainer
    accentColor:     Theme.m3_outlineVariant
    borderOpacity:   0.20
    innerBorder:     false

    readonly property real cpuVal:  SystemManager.cpuLoad
    readonly property real memVal:  SystemManager.ramLoad
    readonly property real diskVal: SystemManager.diskLoad

    ColumnLayout {
        anchors.fill: parent; anchors.margins: 18; spacing: 12

        RowLayout {
            Layout.alignment: Qt.AlignHCenter; spacing: 8
            Rectangle {
                width: 28; height: 28; radius: 10
                color: Qt.alpha(Theme.m3_primary, 0.15)
                Text { anchors.centerIn: parent; text: "󰒋"; font.pixelSize: 14; color: Theme.m3_primary }
            }
            Text { text: "حالة النظام"; font.pixelSize: 14; font.weight: Font.Black; color: Theme.m3_onSurface }
        }

        Item { Layout.fillHeight: true }

        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: parent.height * 0.58
            Layout.alignment: Qt.AlignHCenter
            spacing: 28
            VerticalBar { label: "CPU";  value: resRoot.cpuVal;  icon: "󰈐"; baseColor: "#81A1C1" }
            VerticalBar { label: "RAM";  value: resRoot.memVal;  icon: "󰍛"; baseColor: "#A3BE8C" }
            VerticalBar { label: "Disk"; value: resRoot.diskVal; icon: "󰋊"; baseColor: "#EBCB8B" }
        }

        Item { Layout.fillHeight: true }
    }

    component VerticalBar: ColumnLayout {
        property string label; property real value
        property string icon;  property color baseColor
        readonly property bool  isCritical:  value > 0.90
        readonly property color activeColor: isCritical ? Theme.m3_error : baseColor
        Layout.fillHeight: true; Layout.preferredWidth: 38; spacing: 8

        Text {
            text: Math.round(value * 100) + "%"
            font.pixelSize: 11; font.family: "Monospace"; font.weight: Font.Black
            color: isCritical ? Theme.m3_error : Theme.m3_onSurface
            Layout.alignment: Qt.AlignHCenter
            Behavior on color { ColorAnimation { duration: 300 } }
        }

        ProgressBar {
            id: vBar
            Layout.fillHeight: true
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignHCenter

            orientation: ProgressBar.Orientation.Vertical
            value: parent.value        // ✅ صريح ولا لبس فيه
            barHeight: 15
            barColor: activeColor
            trackColor: Qt.alpha(activeColor, 0.12)

            Behavior on barColor { ColorAnimation { duration: 400 } }
        }

        Item {
            Layout.preferredWidth: 24; Layout.preferredHeight: 24; Layout.alignment: Qt.AlignHCenter
            Text { anchors.centerIn: parent; text: icon; font.pixelSize: 22; color: activeColor; Behavior on color { ColorAnimation { duration: 400 } } }
            SequentialAnimation on scale {
                running: isCritical; loops: Animation.Infinite
                NumberAnimation { to: 1.35; duration: 250; easing.type: Easing.OutSine }
                NumberAnimation { to: 1.0;  duration: 250; easing.type: Easing.InSine }
            }
        }
    }
}